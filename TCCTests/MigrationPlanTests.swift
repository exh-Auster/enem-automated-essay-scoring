//
//  MigrationPlanTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import TCC

/// Creates stores with old schema versions and checks what the current models read after migrating them.
@MainActor
final class MigrationPlanTests {
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)

    private var storeURL: URL {
        directory.appending(path: "default.store")
    }

    private let topic = Topic.all[1]
    private let start = Date(timeIntervalSince1970: 1_760_000_000)

    init() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func migratesVersion1Stores() throws {
        try seed(SchemaV1.self) { context in
            let storedTopic = SchemaV1.Topic(title: topic.title, source: topic.source, stimulusTexts: [])
            let essay = SchemaV1.Essay(topic: storedTopic)
            context.insert(storedTopic)
            context.insert(essay)

            let scored = SchemaV1.EssayIteration(creationDate: start, numericID: 0)
            context.insert(scored)
            scored.essay = essay
            scored.paragraphs = ["Primeiro parágrafo."]
            scored.submissionDate = start.addingTimeInterval(60)
            (scored.c1Class, scored.c2Class, scored.c3Class, scored.c4Class, scored.c5Class) = (1, 2, 3, 4, 5)
            (scored.c1Probs, scored.c2Probs, scored.c3Probs, scored.c4Probs, scored.c5Probs) = ([1], [2], [3], [4], [5])

            let draft = SchemaV1.EssayIteration(creationDate: start.addingTimeInterval(120), numericID: 1)
            context.insert(draft)
            draft.essay = essay
        }

        try expectMigratedEssay()
    }

    @Test func migratesVersion2Stores() throws {
        try seed(SchemaV2.self) { context in
            let storedTopic = SchemaV2.Topic()
            storedTopic.title = topic.title

            let essay = SchemaV2.Essay()
            context.insert(storedTopic)
            context.insert(essay)
            essay.topic = storedTopic

            let scored = SchemaV2.EssayIteration()
            context.insert(scored)
            scored.essay = essay
            scored.creationDate = start
            scored.paragraphs = ["Primeiro parágrafo."]
            scored.submissionDate = start.addingTimeInterval(60)
            (scored.c1Class, scored.c2Class, scored.c3Class, scored.c4Class, scored.c5Class) = (1, 2, 3, 4, 5)
            (scored.c1Probs, scored.c2Probs, scored.c3Probs, scored.c4Probs, scored.c5Probs) = ([1], [2], [3], [4], [5])

            let draft = SchemaV2.EssayIteration()
            context.insert(draft)
            draft.essay = essay
            draft.creationDate = start.addingTimeInterval(120)
        }

        try expectMigratedEssay()
    }

    @Test func deletesLeftoverIterationsFromVersion1Stores() throws {
        try seed(SchemaV1.self) { context in
            let storedTopic = SchemaV1.Topic(title: topic.title, source: topic.source, stimulusTexts: [])
            let essay = SchemaV1.Essay(topic: storedTopic)
            context.insert(storedTopic)
            context.insert(essay)

            let iteration = SchemaV1.EssayIteration(creationDate: start, numericID: 0)
            context.insert(iteration)
            iteration.essay = essay

            // What 1.0 and 1.1 kept when deleting an essay with iterations.
            context.insert(SchemaV1.EssayIteration(creationDate: start, numericID: 0))
        }

        let container = try openMigratedStore()
        let iterations = try container.mainContext.fetch(FetchDescriptor<EssayIteration>())

        #expect(iterations.count == 1)
        #expect(iterations.first?.essay != nil)
    }

    @Test func keepsIterationsWithoutAnEssayInVersion2Stores() throws {
        // In a store that syncs, the iteration's essay may not have arrived from iCloud yet.
        try seed(SchemaV2.self) { context in
            context.insert(SchemaV2.EssayIteration())
        }

        let container = try openMigratedStore()
        let iterationCount = try container.mainContext.fetchCount(FetchDescriptor<EssayIteration>())

        #expect(iterationCount == 1)
    }

    /// Saves what `insert` adds to a new store with the given schema version.
    private func seed(_ version: any VersionedSchema.Type, insert: (ModelContext) -> Void) throws {
        let schema = Schema(versionedSchema: version)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)]
        )

        insert(container.mainContext)
        try container.mainContext.save()
    }

    /// Opens the seeded store with the migration plan.
    private func openMigratedStore() throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV4.self)

        return try ModelContainer(
            for: schema,
            migrationPlan: MigrationPlan.self,
            configurations: [ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)]
        )
    }

    /// Checks the essay that `migratesVersion1Stores()` and `migratesVersion2Stores()` seed.
    private func expectMigratedEssay() throws {
        let container = try openMigratedStore()
        let essays = try container.mainContext.fetch(FetchDescriptor<Essay>())
        let essay = try #require(essays.first)
        #expect(essays.count == 1)
        #expect(essay.topic == topic)

        let iterations = essay.sortedIterations
        try #require(iterations.count == 2)
        #expect(iterations.map(\.number) == [1, 2])
        #expect(iterations[0].paragraphs == ["Primeiro parágrafo."])
        #expect(iterations[0].scores == [40, 80, 120, 160, 200])
        #expect(iterations[0].competencyScores.map(\.probabilities) == [[1], [2], [3], [4], [5]])
        #expect(iterations[1].competencyScores.isEmpty)
        #expect(iterations[1].isCompleted == false)
    }
}
