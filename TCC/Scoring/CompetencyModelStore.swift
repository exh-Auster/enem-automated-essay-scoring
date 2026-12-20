//
//  CompetencyModelStore.swift
//  TCC
//
//  Created by Felipe Ribeiro on 09/12/26.
//

import BackgroundAssets
import CoreML
import CryptoKit
import Foundation
import OSLog
import System

/// Downloads the competency models through Background Assets and compiles them on the device.
///
/// The models ship in the Apple-hosted asset pack `enem-aes-models` as `.mlpackage` folders, not in the app bundle.
@Observable
final class CompetencyModelStore {
    enum Phase: Equatable {
        /// Not checked yet.
        case unknown
        case notDownloaded
        case downloading(fractionCompleted: Double)
        case compiling
        case ready
    }

    nonisolated static let assetPackID = "enem-aes-models"

    /// The model names, in competency order. Each is a `<name>.mlpackage` folder at the root of the asset pack.
    nonisolated static let modelNames = (1...5).map { "EnemEssayC\($0)Classifier" }

    nonisolated private static let compiledModelsDirectory = URL.cachesDirectory
        .appending(path: "CompetencyModels", directoryHint: .isDirectory)

    private(set) var phase: Phase

    /// The space the asset pack and the compiled models take on the device, in bytes. Known once `refresh()` finds
    /// the models.
    private(set) var diskUsage: Int64?

    /// Whether `refresh()` checks the device for the asset pack. Previews keep the state they pass in.
    private let checksDevice: Bool

    /// Whether `compiledModelURLs()` is downloading or compiling. `refresh()` leaves `phase` alone meanwhile.
    @ObservationIgnored private var isPreparing = false

    init() {
        self.phase = .unknown
        self.diskUsage = nil
        self.checksDevice = true
    }

    /// Creates a store that keeps the given state and never checks the device, for previews.
    init(phase: Phase, diskUsage: Int64? = nil) {
        self.phase = phase
        self.diskUsage = diskUsage
        self.checksDevice = false
    }

    /// Checks whether the asset pack is on the device, without downloading it.
    func refresh() async {
        guard checksDevice, !isPreparing else { return }

        let isAvailable = await Self.isAvailableLocally()

        // A download or compile may have started during the check.
        guard !isPreparing else { return }

        phase = isAvailable ? .ready : .notDownloaded

        let usage = isAvailable ? await Self.measureDiskUsage() : nil

        guard !isPreparing, phase == (isAvailable ? .ready : .notDownloaded) else { return }

        diskUsage = usage
    }

    /// Downloads the asset pack if it isn't on the device, compiles any models that aren't compiled yet,
    /// and returns the compiled models' URLs in competency order.
    ///
    /// Throws `ScoringError.modelsUnavailable` if the asset pack can't be downloaded, for example offline.
    func compiledModelURLs() async throws -> [URL] {
        let manager = AssetPackManager.shared

        isPreparing = true
        defer { isPreparing = false }

        do {
            // `assetPack(withID:)` asks the server, so it's only called when the pack needs downloading. Calling it
            // first would fail offline even with the pack on the device.
            if await !Self.isAvailableLocally() {
                let assetPack = try await manager.assetPack(withID: Self.assetPackID)

                phase = .downloading(fractionCompleted: 0)

                let progressTask = Task { await trackDownloadProgress() }
                defer { progressTask.cancel() }

                try await manager.ensureLocalAvailability(of: assetPack)
            }
        } catch {
            Logger.mlPipeline.error("Failed to download the models: \(error.localizedDescription, privacy: .public)")
            phase = .notDownloaded
            throw ScoringError.modelsUnavailable
        }

        do {
            let versionDirectory = Self.compiledModelsDirectory.appending(path: try Self.localVersionKey(), directoryHint: .isDirectory)

            var urls: [URL] = []

            for name in Self.modelNames {
                // Stops between models when `ScoringService.unload()` cancels the load.
                try Task.checkCancellation()

                let compiledURL = versionDirectory.appending(path: "\(name).mlmodelc", directoryHint: .isDirectory)

                if !FileManager.default.fileExists(atPath: compiledURL.path(percentEncoded: false)) {
                    phase = .compiling

                    try await Self.compileModel(named: name, to: compiledURL)
                }

                urls.append(compiledURL)
            }

            await Self.removeCompiledModels(except: versionDirectory)
            phase = .ready

            return urls
        } catch {
            // Leaves `.compiling` or `.downloading` behind otherwise, and `refresh()` wouldn't change it.
            phase = await Self.isAvailableLocally() ? .ready : .notDownloaded
            throw error
        }
    }

    /// Removes the asset pack and the compiled models. Scoring downloads them again when it needs them.
    ///
    /// Call it through `ScoringService.removeModels(using:)`, so no model is in use.
    func remove() async throws {
        try await AssetPackManager.shared.remove(assetPackWithID: Self.assetPackID)
        await Self.removeAllCompiledModels()

        phase = .notDownloaded
        diskUsage = nil
    }

    private func trackDownloadProgress() async {
        for await update in AssetPackManager.shared.statusUpdates(forAssetPackWithID: Self.assetPackID) {
            // An update that arrives as the download ends can run after `compiledModelURLs()` moved on to compiling.
            guard !Task.isCancelled else { return }

            switch update {
            case .downloading(_, let progress):
                phase = .downloading(fractionCompleted: progress.fractionCompleted)
            case .finished, .failed:
                return
            default:
                break
            }
        }
    }

    /// Whether the asset pack is on the device.
    nonisolated private static func isAvailableLocally() async -> Bool {
        if #available(iOS 26.4, *) {
            return AssetPackManager.shared.assetPackIsAvailableLocally(withID: assetPackID)
        }

        let status = try? await AssetPackManager.shared.status(ofAssetPackWithID: assetPackID)

        return status?.contains(.downloaded) ?? false
    }

    /// Names the folder that holds the models compiled from the asset pack on the device.
    ///
    /// iOS 27.2 and later report the local version. Earlier versions can't, and the manifest's version may be
    /// newer than the one on the device, so they hash the packages' `Manifest.json` files instead, which get new
    /// identifiers each time a package is saved.
    nonisolated private static func localVersionKey() throws -> String {
        if #available(iOS 27.2, *) {
            return "v\(try AssetPackManager.shared.localVersion(ofAssetPackWithID: assetPackID))"
        }

        var hash = SHA256()

        for name in modelNames {
            hash.update(data: try AssetPackManager.shared.contents(
                at: FilePath("\(name).mlpackage/Manifest.json"),
                searchingInAssetPackWithID: assetPackID
            ))
        }

        let digest = hash.finalize().prefix(8).map { String(format: "%02x", $0) }.joined()

        return "h\(digest)"
    }

    /// Compiles a model package from the asset pack and moves the compiled model to `destinationURL`.
    @concurrent
    nonisolated private static func compileModel(named name: String, to destinationURL: URL) async throws {
        let start = ContinuousClock.now
        let packagePath = FilePath("\(name).mlpackage")
        let temporaryURL: URL

        do {
            // Only `url(for:)` gives access to a whole folder, such as a package. It's slow, so it's called here, off
            // the main actor.
            let packageURL = try AssetPackManager.shared.url(for: packagePath)

            temporaryURL = try await MLModel.compileModel(at: packageURL)
        } catch {
            Logger.mlPipeline.error("Failed to compile \(packagePath.string, privacy: .public) from the asset pack: \(error.localizedDescription, privacy: .public)")
            throw error
        }

        let fileManager = FileManager.default

        try fileManager.createDirectory(at: destinationURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        if fileManager.fileExists(atPath: destinationURL.path(percentEncoded: false)) {
            try fileManager.removeItem(at: destinationURL)
        }

        try fileManager.moveItem(at: temporaryURL, to: destinationURL)

        Logger.mlPipeline.notice("\(name, privacy: .public) compiled in \(String(describing: ContinuousClock.now - start), privacy: .public)")
    }

    /// Adds up the space the model packages in the asset pack and the compiled models take.
    @concurrent
    nonisolated private static func measureDiskUsage() async -> Int64 {
        var total = allocatedSize(of: compiledModelsDirectory)

        for name in modelNames {
            // Only `url(for:)` gives access to a whole folder, such as a package.
            if let packageURL = try? AssetPackManager.shared.url(for: FilePath("\(name).mlpackage")) {
                total += allocatedSize(of: packageURL)
            }
        }

        return total
    }

    /// The space the files in a folder take on disk, in bytes.
    nonisolated private static func allocatedSize(of directory: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.totalFileAllocatedSizeKey]
        ) else { return 0 }

        var total: Int64 = 0

        for case let fileURL as URL in enumerator {
            let size = try? fileURL.resourceValues(forKeys: [.totalFileAllocatedSizeKey]).totalFileAllocatedSize
            total += Int64(size ?? 0)
        }

        return total
    }

    /// Deletes all compiled models.
    @concurrent
    nonisolated private static func removeAllCompiledModels() async {
        try? FileManager.default.removeItem(at: compiledModelsDirectory)
    }

    /// Deletes models compiled from older asset pack versions.
    @concurrent
    nonisolated private static func removeCompiledModels(except versionDirectory: URL) async {
        let fileManager = FileManager.default

        guard let directories = try? fileManager.contentsOfDirectory(
            at: compiledModelsDirectory,
            includingPropertiesForKeys: nil
        ) else { return }

        for directory in directories where directory.lastPathComponent != versionDirectory.lastPathComponent {
            try? fileManager.removeItem(at: directory)
        }
    }
}

// MARK: - Previews

extension CompetencyModelStore {
    static let preview = CompetencyModelStore(phase: .ready)
}
