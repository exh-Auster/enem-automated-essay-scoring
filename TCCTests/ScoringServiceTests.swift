//
//  ScoringServiceTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import TCC

@MainActor
struct ScoringServiceTests {
    struct LoadFailure: Error {}

    /// An in-memory store, which SwiftData needs before a test can create model objects.
    let container: ModelContainer

    init() throws {
        let schema = Schema(versionedSchema: SchemaV4.self)

        container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)]
        )
    }

    @Test func loadingSucceeds() async {
        let service = ScoringService { StubEssayScorer() }

        await service.load()

        #expect(service.isReady)
    }

    @Test func loadingFailureIsReported() async throws {
        let service = ScoringService { throw LoadFailure() }

        await service.load()

        let error = try #require(service.state.error)
        #expect(error is LoadFailure)
    }

    @Test func scoringRetriesLoadingAfterFailure() async throws {
        var attempts = 0

        let service = ScoringService {
            attempts += 1

            if attempts == 1 {
                throw LoadFailure()
            }

            return StubEssayScorer()
        }

        await service.load()
        #expect(service.isReady == false)

        let scores = try await service.score(makeIteration())

        #expect(service.isReady)
        #expect(attempts == 2)
        #expect(scores == StubEssayScorer.scores)
    }

    @Test func scoringWithUnknownTopicFails() async {
        let service = ScoringService { StubEssayScorer() }
        let iteration = makeIteration()
        iteration.essay?.topicID = "enem-2099"

        await #expect(throws: ScoringError.missingTopic) {
            try await service.score(iteration)
        }
    }

    @Test func concurrentCallersShareOneLoad() async throws {
        var attempts = 0

        let service = ScoringService {
            attempts += 1

            // Pauses the load, so the second caller arrives while it's in progress.
            await Task.yield()

            return StubEssayScorer()
        }

        async let first: Void = service.load()
        async let second: Void = service.load()
        _ = await (first, second)

        #expect(attempts == 1)
        #expect(service.isReady)
    }

    @Test func scoringAfterUnloadLoadsAgain() async throws {
        var attempts = 0

        let service = ScoringService {
            attempts += 1

            return StubEssayScorer()
        }

        await service.load()
        await service.unload()
        #expect(service.isReady == false)

        _ = try await service.score(makeIteration())

        #expect(service.isReady)
        #expect(attempts == 2)
    }

    @Test(.timeLimit(.minutes(1))) func unloadStopsLoadInProgress() async throws {
        let service = ScoringService {
            try await Task.sleep(for: .seconds(60))

            return StubEssayScorer()
        }

        let load = Task { await service.load() }
        try await waitUntilLoading(service)

        await service.unload()
        await load.value

        #expect(service.state.isNotLoaded)
        #expect(service.isReady == false)
    }

    @Test(.timeLimit(.minutes(1))) func scoringWaitingOnCancelledLoadFails() async throws {
        let service = ScoringService {
            try await Task.sleep(for: .seconds(60))

            return StubEssayScorer()
        }

        let iteration = makeIteration()
        let scoring = Task { try await service.score(iteration) }
        try await waitUntilLoading(service)

        await service.unload()

        await #expect(throws: ScoringError.modelsUnavailable) {
            try await scoring.value
        }
    }

    @Test func scoringDuringModelRemovalFails() async throws {
        let service = ScoringService { StubEssayScorer() }
        let iteration = makeIteration()

        try await service.removeModels {
            #expect(service.isRemovingModels)

            await #expect(throws: ScoringError.modelsUnavailable) {
                try await service.score(iteration)
            }
        }

        #expect(service.isRemovingModels == false)
    }

    @Test(.timeLimit(.minutes(1))) func unloadStopsScoringInProgress() async throws {
        let (started, startedContinuation) = AsyncStream.makeStream(of: Void.self)
        let service = ScoringService { SleepingEssayScorer(onStart: { startedContinuation.yield() }) }

        let iteration = makeIteration()
        let scoring = Task { try await service.score(iteration) }

        // Waits until the scorer is running.
        for await _ in started { break }

        await service.unload()

        await #expect(throws: ScoringError.modelsUnavailable) {
            try await scoring.value
        }
    }

    /// The user can cancel while the models download, and then delete the essay.
    @Test(.timeLimit(.minutes(1))) func scoringCancelledDuringLoadIgnoresTheIteration() async throws {
        let (loading, continuation) = AsyncStream.makeStream(of: Void.self)
        let service = ScoringService {
            for await _ in loading {}
            return StubEssayScorer()
        }
        let iteration = makeIteration()
        container.mainContext.insert(iteration)
        try container.mainContext.save()

        let scoring = Task { try await service.score(iteration) }
        await Task.yield()
        scoring.cancel()

        container.mainContext.delete(iteration)
        try container.mainContext.save()
        continuation.finish()

        await #expect(throws: CancellationError.self) {
            try await scoring.value
        }
    }

    @Test func recordStoresAllCompetencies() {
        let iteration = EssayIteration(date: .now)

        func score(_ label: Int) -> CompetencyScore {
            CompetencyScore(label: label, probabilities: [Double(label)])
        }

        iteration.record(EssayScores(c1: score(1), c2: score(2), c3: score(3), c4: score(4), c5: score(5)))

        #expect(iteration.scores == [40, 80, 120, 160, 200])
        #expect(iteration.competencyScores.map(\.probabilities) == [[1], [2], [3], [4], [5]])
    }

    /// Waits until the service starts loading, which a task started just before does on its first turn.
    private func waitUntilLoading(_ service: ScoringService) async throws {
        while !service.isLoading {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    /// An iteration whose essay has a topic, stored in this test's in-memory container.
    private func makeIteration() -> EssayIteration {
        let iteration = EssayIteration(essay: Essay(topic: Topic.all[0]), date: .now, paragraphs: ["Primeiro parágrafo."])

        container.mainContext.insert(iteration)

        return iteration
    }
}

/// Waits until cancelled, so a test can stop a scoring in progress.
private struct SleepingEssayScorer: EssayScorer {
    let onStart: () -> Void

    func score(paragraphs: [String], stimulusTexts: [StimulusText]) async throws -> EssayScores {
        onStart()
        try await Task.sleep(for: .seconds(60))

        return StubEssayScorer.scores
    }

    func tokenDebugInfo(paragraphs: [String], stimulusTexts: [StimulusText]) -> TokenDebugInfo {
        TokenDebugInfo(tokens: [], tokenIDs: [], decoded: "", stimulusTokenCount: 0)
    }
}

private extension ScoringService.State {
    /// The error loading failed with, or `nil` in any other state.
    var error: (any Error)? {
        if case .failed(let error) = self { error } else { nil }
    }

    var isNotLoaded: Bool {
        if case .notLoaded = self { true } else { false }
    }
}
