//
//  RouterTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftData
import SwiftUI
import Testing
@testable import TCC

@MainActor
struct RouterTests {
    /// An in-memory store, which SwiftData needs to keep both sides of a relationship in sync.
    private let container: ModelContainer
    private let router = Router()

    init() throws {
        let schema = Schema(versionedSchema: SchemaV4.self)

        container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)]
        )
    }

    @Test func twoColumnsStartWithTheLatestEssay() {
        let essays = [makeIteration(), makeIteration()].compactMap(\.essay)

        router.updateSelection(essays: essays, hasColumns: true)

        #expect(router.selectedEssay == essays[0])
        #expect(router.columnVisibility == .all)
    }

    @Test func oneColumnStartsWithTheListOfEssays() {
        router.updateSelection(essays: [makeIteration()].compactMap(\.essay), hasColumns: false)

        #expect(router.selectedEssay == nil)
    }

    @Test func goingToOneColumnUndoesOnlyAnAutomaticSelection() throws {
        let iteration = makeIteration()
        let essay = try #require(iteration.essay)

        router.updateSelection(essays: [essay], hasColumns: true)
        router.updateSelection(essays: [essay], hasColumns: false)
        #expect(router.selectedEssay == nil)

        router.selectedEssay = essay
        router.updateSelection(essays: [essay], hasColumns: true)
        router.updateSelection(essays: [essay], hasColumns: false)
        #expect(router.selectedEssay == essay)
    }

    @Test func goingToOneColumnKeepsTheScreenThatIsOpen() throws {
        let iteration = makeIteration()
        let essay = try #require(iteration.essay)

        router.updateSelection(essays: [essay], hasColumns: true)
        router.show(.iteration(iteration))
        router.updateSelection(essays: [essay], hasColumns: false)

        #expect(router.selectedEssay == essay)
        #expect(router.path == [.iteration(iteration)])
    }

    @Test func goingToOneColumnKeepsAnEssayThatWasUsed() throws {
        let iteration = makeIteration()
        let essay = try #require(iteration.essay)

        router.updateSelection(essays: [essay], hasColumns: true)
        router.show(.iteration(iteration))
        router.popToEssay()
        router.updateSelection(essays: [essay], hasColumns: false)

        #expect(router.selectedEssay == essay)
    }

    @Test func iterationsTakeTheWholeWidth() {
        let iteration = makeIteration()

        router.selectedEssay = iteration.essay
        router.show(.iteration(iteration))
        #expect(router.columnVisibility == .detailOnly)

        router.show(.review(iteration))
        router.popToEssay()
        #expect(router.path.isEmpty)
        #expect(router.columnVisibility == .all)
        #expect(router.selectedEssay == iteration.essay)
    }

    @Test func selectingAnotherEssayClosesTheIteration() {
        let iteration = makeIteration()

        router.selectedEssay = iteration.essay
        router.show(.iteration(iteration))
        router.selectedEssay = makeIteration().essay

        #expect(router.path.isEmpty)
        #expect(router.columnVisibility == .all)
    }

    @Test func deletingTheSelectedEssaySelectsTheLatest() throws {
        let deleted = makeIteration()
        let remaining = try #require(makeIteration().essay)

        router.selectedEssay = deleted.essay
        router.show(.iteration(deleted))
        router.updateSelection(essays: [remaining], hasColumns: true)

        #expect(router.selectedEssay == remaining)
        #expect(router.path.isEmpty)
    }

    private func makeIteration() -> EssayIteration {
        let essay = Essay(topic: Topic.all[0])
        container.mainContext.insert(essay)

        let iteration = EssayIteration(essay: essay, date: .now)
        container.mainContext.insert(iteration)

        return iteration
    }
}
