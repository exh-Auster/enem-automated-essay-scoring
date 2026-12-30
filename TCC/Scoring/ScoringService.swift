//
//  ScoringService.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import OSLog

/// Loads the scorer once and scores essay iterations. Views read `state` to show loading and errors.
@Observable
final class ScoringService {
    enum State {
        case notLoaded
        case loading
        case ready
        case failed(any Error)
    }

    private(set) var state: State = .notLoaded

    var isReady: Bool {
        if case .ready = state { true } else { false }
    }

    var isLoading: Bool {
        if case .loading = state { true } else { false }
    }

    /// Whether `removeModels(using:)` is running. Loading and scoring fail with `ScoringError.modelsUnavailable`
    /// meanwhile.
    private(set) var isRemovingModels = false

    @ObservationIgnored private let makeScorer: () async throws -> any EssayScorer
    @ObservationIgnored private var scorer: (any EssayScorer)?
    @ObservationIgnored private var loadTask: Task<any EssayScorer, any Error>?

    /// Scorings in progress, so `unload()` can stop them before the models are removed.
    @ObservationIgnored private var scoringTasks: [UUID: Task<EssayScores, any Error>] = [:]

    init(makeScorer: @escaping () async throws -> any EssayScorer) {
        self.makeScorer = makeScorer
    }

    /// Starts loading the scorer if it isn't loaded or loading. Failures are reported through `state`.
    func load() async {
        _ = try? await loadedScorer()
    }

    /// Scores an iteration, waiting for the scorer to load first. Retries loading after a failure.
    ///
    /// Throws `ScoringError.missingTopic` instead of scoring without the topic's stimulus texts.
    func score(_ iteration: EssayIteration) async throws -> EssayScores {
        guard let stimulusTexts = iteration.essay?.topic?.stimulusTexts else {
            throw ScoringError.missingTopic
        }

        let scorer = try await loadedScorer()

        // The user may have cancelled during the load and deleted the essay.
        try Task.checkCancellation()

        // A removal may have started while the scorer loaded.
        guard !isRemovingModels else {
            throw ScoringError.modelsUnavailable
        }

        let paragraphs = iteration.paragraphs

        let id = UUID()
        let task = Task { try await scorer.score(paragraphs: paragraphs, stimulusTexts: stimulusTexts) }

        scoringTasks[id] = task
        defer { scoringTasks[id] = nil }

        do {
            return try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
        } catch is CancellationError where !Task.isCancelled {
            // `unload()` cancelled the scoring, for example to remove the models.
            throw ScoringError.modelsUnavailable
        }
    }

    /// Drops the loaded scorer, so the next score loads the models again.
    ///
    /// Cancels a load and any scorings in progress and waits for them to stop. Their callers get
    /// `ScoringError.modelsUnavailable`.
    func unload() async {
        if let loadTask {
            loadTask.cancel()
            _ = try? await loadTask.value
        }

        for task in scoringTasks.values {
            task.cancel()
            _ = try? await task.value
        }

        scorer = nil
        loadTask = nil
        state = .notLoaded
    }

    /// Unloads the scorer and runs `remove`, which deletes the models. Loads and scorings that start meanwhile fail
    /// instead of using the models being removed.
    func removeModels(using remove: () async throws -> Void) async throws {
        guard !isRemovingModels else { return }

        isRemovingModels = true
        defer { isRemovingModels = false }

        await unload()
        try await remove()
    }

    /// Tokenizer details for the debug screen, or `nil` while the scorer isn't loaded.
    func tokenDebugInfo(for iteration: EssayIteration) -> TokenDebugInfo? {
        scorer?.tokenDebugInfo(
            paragraphs: iteration.paragraphs,
            stimulusTexts: iteration.essay?.topic?.stimulusTexts ?? []
        )
    }

    private func loadedScorer() async throws -> any EssayScorer {
        guard !isRemovingModels else {
            throw ScoringError.modelsUnavailable
        }

        if let scorer {
            return scorer
        }

        do {
            return try await (loadTask ?? startLoading()).value
        } catch is CancellationError {
            // `unload()` cancelled the load, for example to remove the models.
            throw ScoringError.modelsUnavailable
        }
    }

    private func startLoading() -> Task<any EssayScorer, any Error> {
        state = .loading

        let task = Task {
            do {
                let scorer = try await makeScorer()
                try Task.checkCancellation()

                self.scorer = scorer
                state = .ready

                return scorer
            } catch where Task.isCancelled {
                // `unload()` resets the state once the load stops.
                throw CancellationError()
            } catch {
                Logger.mlPipeline.error("Failed to load scorer: \(error.localizedDescription, privacy: .public)")
                state = .failed(error)
                loadTask = nil
                throw error
            }
        }

        loadTask = task

        return task
    }
}

// MARK: - Previews

extension ScoringService {
    static let preview = ScoringService { PreviewEssayScorer() }
}
