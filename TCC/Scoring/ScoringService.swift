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

    @ObservationIgnored private let makeScorer: () async throws -> any EssayScorer
    @ObservationIgnored private var scorer: (any EssayScorer)?
    @ObservationIgnored private var loadTask: Task<Void, any Error>?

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

        return try await scorer.score(paragraphs: iteration.paragraphs, stimulusTexts: stimulusTexts)
    }

    /// Drops the loaded scorer, so the next score loads the models again. Call this before removing the models.
    func unload() {
        scorer = nil
        loadTask = nil
        state = .notLoaded
    }

    /// Tokenizer details for the debug screen, or `nil` while the scorer isn't loaded.
    func tokenDebugInfo(for iteration: EssayIteration) -> TokenDebugInfo? {
        scorer?.tokenDebugInfo(
            paragraphs: iteration.paragraphs,
            stimulusTexts: iteration.essay?.topic?.stimulusTexts ?? []
        )
    }

    private func loadedScorer() async throws -> any EssayScorer {
        if let scorer {
            return scorer
        }

        try await (loadTask ?? startLoading()).value

        guard let scorer else {
            preconditionFailure("The load task finished without setting the scorer")
        }

        return scorer
    }

    private func startLoading() -> Task<Void, any Error> {
        state = .loading

        let task = Task {
            do {
                scorer = try await makeScorer()
                state = .ready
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
