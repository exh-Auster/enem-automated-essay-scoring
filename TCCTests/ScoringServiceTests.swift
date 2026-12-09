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
        service.unload()
        #expect(service.isReady == false)

        _ = try await service.score(makeIteration())

        #expect(service.isReady)
        #expect(attempts == 2)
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

    /// An iteration whose essay has a topic, stored in this test's in-memory container.
    private func makeIteration() -> EssayIteration {
        let iteration = EssayIteration(essay: Essay(topic: Topic.all[0]), date: .now, paragraphs: ["Primeiro parágrafo."])

        container.mainContext.insert(iteration)

        return iteration
    }
}

private extension ScoringService.State {
    /// The error loading failed with, or `nil` in any other state.
    var error: (any Error)? {
        if case .failed(let error) = self { error } else { nil }
    }
}
