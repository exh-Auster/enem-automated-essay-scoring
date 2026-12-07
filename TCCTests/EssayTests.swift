//
//  EssayTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import TCC

@MainActor
struct EssayTests {
    /// An in-memory store, which SwiftData needs to keep both sides of a relationship in sync.
    let container: ModelContainer

    init() throws {
        let schema = Schema(versionedSchema: SchemaV4.self)

        container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)]
        )
    }

    @Test func iterationsAreNumberedByCreationDate() {
        let essay = makeEssay()

        // Created out of order, the way they can arrive from another device.
        let third = makeIteration(of: essay, day: 2)
        let first = makeIteration(of: essay, day: 0)
        let second = makeIteration(of: essay, day: 1)

        let numbers = [first.number, second.number, third.number]

        #expect(essay.sortedIterations.map(\.persistentModelID) == [first, second, third].map(\.persistentModelID))
        #expect(numbers == [1, 2, 3])
    }

    @Test func deletingAnIterationRenumbersLaterOnes() throws {
        let essay = makeEssay()
        let first = makeIteration(of: essay, day: 0)
        let second = makeIteration(of: essay, day: 1)
        let third = makeIteration(of: essay, day: 2)

        container.mainContext.delete(second)
        try container.mainContext.save()

        #expect(third.number == 2)
        #expect(third.previousIteration == first)
    }

    @Test func previousIterationIsTheOneCreatedJustBefore() {
        let essay = makeEssay()
        let first = makeIteration(of: essay, day: 0)
        let third = makeIteration(of: essay, day: 2)
        let second = makeIteration(of: essay, day: 1)

        #expect(first.previousIteration == nil)
        #expect(second.previousIteration == first)
        #expect(third.previousIteration == second)
    }

    @Test func deletingAnEssayDeletesOnlyItsIterations() throws {
        let deletedEssay = makeEssay()
        let keptEssay = makeEssay()
        _ = makeIteration(of: deletedEssay, day: 0)
        _ = makeIteration(of: deletedEssay, day: 1)
        let keptIteration = makeIteration(of: keptEssay, day: 0)
        try container.mainContext.save()

        container.mainContext.delete(deletedEssay)
        try container.mainContext.save()

        let remaining = try container.mainContext.fetch(FetchDescriptor<EssayIteration>())
        #expect(remaining.map(\.persistentModelID) == [keptIteration.persistentModelID])
    }

    @Test func onlyOneIterationCanBeInProgress() throws {
        let essay = makeEssay()
        #expect(essay.canAddIteration)

        let iteration = try #require(essay.addIteration())
        #expect(iteration.essay == essay)
        #expect(essay.canAddIteration == false)
        #expect(essay.addIteration() == nil)

        iteration.submissionDate = .now
        #expect(essay.canAddIteration)
    }

    @Test(arguments: zip([49, 50], [true, false]))
    func paragraphsNeedTheMinimumWordCount(wordCount: Int, isShort: Bool) {
        let paragraph = Array(repeating: "palavra", count: wordCount).joined(separator: " ")
        let longParagraph = Array(repeating: "palavra", count: 60).joined(separator: " ")
        let iteration = EssayIteration(date: .now, paragraphs: [longParagraph, paragraph])

        #expect(iteration.hasShortParagraphs == isShort)
    }

    @Test func wordsAreSeparatedByAnyWhitespace() {
        #expect(EssayIteration.wordCount(of: " uma  duas\ntrês\tquatro ") == 4)
        #expect(EssayIteration.wordCount(of: " \n ") == 0)
    }

    @Test(arguments: [
        ("A educação é um direito de todos e dever do Estado e da família, e deve ser promovida com a colaboração da sociedade.", true),
        ("Education is a right of everyone and a duty of the State and the family, and it must be promoted with the help of society.", false),
    ])
    func essaysMustBeInPortuguese(text: String, isPortuguese: Bool) {
        let iteration = EssayIteration(date: .now, paragraphs: [text])

        #expect(iteration.isInPortuguese == isPortuguese)
    }

    private func makeEssay() -> Essay {
        let essay = Essay(topic: Topic.all[0])
        container.mainContext.insert(essay)

        return essay
    }

    private func makeIteration(of essay: Essay, day: Int) -> EssayIteration {
        let iteration = EssayIteration(essay: essay, date: .distantPast.addingTimeInterval(Double(day) * 86_400))
        container.mainContext.insert(iteration)

        return iteration
    }
}
