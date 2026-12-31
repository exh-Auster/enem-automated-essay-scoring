//
//  EditEssayViewModelTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 06/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import TCC

@MainActor
struct EditEssayViewModelTests {
    struct ImportFailure: Error {}

    /// An in-memory store, which SwiftData needs to keep both sides of a relationship in sync.
    let container: ModelContainer

    init() throws {
        let schema = Schema(versionedSchema: SchemaV4.self)

        container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)]
        )
    }

    // MARK: Paragraphs

    @Test func paragraphsMatchTheIteration() {
        let viewModel = EditEssayViewModel(iteration: makeIteration(paragraphs: ["Um.", "Dois."]))

        #expect(viewModel.paragraphs.map(\.text) == ["Um.", "Dois."])
        #expect(viewModel.paragraphs.map(\.number) == [1, 2])
        #expect(Set(viewModel.paragraphs.map(\.id)).count == 2)
    }

    @Test func addingParagraphsInsertsEmptyOnes() {
        let iteration = makeIteration(paragraphs: ["Um."])
        let viewModel = EditEssayViewModel(iteration: iteration)

        viewModel.addParagraphs(count: 2, at: 0)

        #expect(iteration.paragraphs == ["", "", "Um."])
        #expect(viewModel.paragraphs.map(\.number) == [1, 2, 3])
        #expect(Set(viewModel.paragraphs.map(\.id)).count == 3)
    }

    @Test func addingAParagraphAfterAnotherKeepsTheOthersIdentity() throws {
        let iteration = makeIteration(paragraphs: ["Um.", "Dois."])
        let viewModel = EditEssayViewModel(iteration: iteration)
        let ids = viewModel.paragraphs.map(\.id)

        viewModel.addParagraphs(at: 1)

        #expect(iteration.paragraphs == ["Um.", "", "Dois."])
        try #require(viewModel.paragraphs.count == 3)
        #expect(viewModel.paragraphs[0].id == ids[0])
        #expect(viewModel.paragraphs[2].id == ids[1])
    }

    @Test func removingAParagraphKeepsTheOthersIdentity() {
        let iteration = makeIteration(paragraphs: ["Um.", "Dois.", "Três."])
        let viewModel = EditEssayViewModel(iteration: iteration)
        let ids = viewModel.paragraphs.map(\.id)

        viewModel.removeParagraph(ids[1])

        #expect(iteration.paragraphs == ["Um.", "Três."])
        #expect(viewModel.paragraphs.map(\.id) == [ids[0], ids[2]])
        #expect(viewModel.paragraphs.map(\.number) == [1, 2])
    }

    @Test func editingAParagraphUpdatesTheIteration() throws {
        let iteration = makeIteration(paragraphs: ["Um.", "Dois."])
        let viewModel = EditEssayViewModel(iteration: iteration)
        try #require(viewModel.paragraphs.count == 2)

        viewModel.paragraphs[1].text = "Dois, editado."

        #expect(iteration.paragraphs == ["Um.", "Dois, editado."])
    }

    @Test func paragraphsCountTheirWords() {
        let viewModel = EditEssayViewModel(iteration: makeIteration(paragraphs: ["uma duas três"]))

        #expect(viewModel.paragraphs.first?.wordCount == 3)
    }

    @Test func rowsFollowParagraphsChangedElsewhere() throws {
        let iteration = makeIteration(paragraphs: ["Um.", "Dois."])
        let viewModel = EditEssayViewModel(iteration: iteration)
        let firstID = try #require(viewModel.paragraphs.first).id

        iteration.paragraphs.append("Três.")
        viewModel.syncRows(from: ["Um.", "Dois."])
        #expect(viewModel.paragraphs.map(\.text) == ["Um.", "Dois.", "Três."])
        #expect(viewModel.paragraphs.first?.id == firstID)

        iteration.paragraphs = ["Um."]
        viewModel.syncRows(from: ["Um.", "Dois.", "Três."])
        #expect(viewModel.paragraphs.map(\.text) == ["Um."])
        #expect(viewModel.paragraphs.first?.id == firstID)
    }

    /// The cursor follows a row's identity.
    @Test func rowsKeepTheirTextWhenAnotherWindowChangesTheParagraphs() {
        let old = ["Um.", "Dois.", "Três."]
        let iteration = makeIteration(paragraphs: old)
        let viewModel = EditEssayViewModel(iteration: iteration)
        let ids = viewModel.paragraphs.map(\.id)

        iteration.paragraphs = ["Dois.", "Três."]
        viewModel.syncRows(from: old)
        #expect(viewModel.paragraphs.map(\.id) == [ids[1], ids[2]])

        iteration.paragraphs = ["Dois.", "Novo.", "Três."]
        viewModel.syncRows(from: ["Dois.", "Três."])
        #expect(viewModel.paragraphs.map(\.text) == ["Dois.", "Novo.", "Três."])
        #expect(viewModel.paragraphs.first?.id == ids[1])
        #expect(viewModel.paragraphs.last?.id == ids[2])
    }

    @Test func importingSkipsBlankLines() {
        let iteration = makeIteration(paragraphs: [])

        iteration.fullText = "Um.\n \n\t\n\u{A0}\nDois."

        #expect(iteration.paragraphs == ["Um.", "Dois."])
    }

    // MARK: Review

    @Test(arguments: [
        ([Self.portugueseParagraph, "Curto demais."], .shortParagraphs),
        ([Self.englishParagraph], .notPortuguese),
        ([Self.portugueseParagraph, Self.portugueseParagraph], nil),
    ] as [([String], EditEssayViewModel.ReviewProblem?)])
    func reviewChecksLengthAndLanguage(paragraphs: [String], problem: EditEssayViewModel.ReviewProblem?) {
        let viewModel = EditEssayViewModel(iteration: makeIteration(paragraphs: paragraphs))

        #expect(viewModel.canReview() == (problem == nil))
        #expect(viewModel.reviewProblem == problem)
        #expect(viewModel.isShowingReviewProblem == (problem != nil))
    }

    // MARK: Importing

    @Test func pastedTextIsConfirmedBeforeImporting() {
        let iteration = makeIteration(paragraphs: [])
        let viewModel = EditEssayViewModel(iteration: iteration)

        viewModel.importPastedText(["Um.\nDois."])

        #expect(viewModel.importedText == "Um.\nDois.")
        #expect(viewModel.isShowingImportConfirmation)
        #expect(iteration.paragraphs.isEmpty)
    }

    @Test func pastingNothingDoesNothing() {
        let viewModel = EditEssayViewModel(iteration: makeIteration(paragraphs: []))

        viewModel.importPastedText([])

        #expect(viewModel.importedText.isEmpty)
        #expect(viewModel.isShowingImportConfirmation == false)
    }

    @Test func confirmedImportReplacesTheParagraphs() {
        let iteration = makeIteration(paragraphs: ["Antigo."])
        let viewModel = EditEssayViewModel(iteration: iteration)

        viewModel.importedText = "Um.\n\nDois."
        viewModel.applyImportedText()

        #expect(iteration.paragraphs == ["Um.", "Dois."])
        #expect(viewModel.paragraphs.map(\.text) == ["Um.", "Dois."])
        #expect(viewModel.importedText.isEmpty)
    }

    @Test func cancelledImportKeepsTheParagraphs() {
        let iteration = makeIteration(paragraphs: ["Antigo."])
        let viewModel = EditEssayViewModel(iteration: iteration)

        viewModel.applyImportedText()

        #expect(iteration.paragraphs == ["Antigo."])
    }

    @Test func previousIterationIsImported() {
        let essay = Essay(topic: Topic.all[0])
        container.mainContext.insert(essay)

        let previous = EssayIteration(essay: essay, date: .distantPast, paragraphs: ["Um.", "Dois."])
        let current = EssayIteration(essay: essay, date: .now)
        container.mainContext.insert(previous)
        container.mainContext.insert(current)

        let viewModel = EditEssayViewModel(iteration: current)
        viewModel.importPreviousIteration()

        #expect(current.paragraphs == ["Um.", "Dois."])
        #expect(viewModel.paragraphs.map(\.text) == ["Um.", "Dois."])
    }

    @Test func importedFileIsConfirmedBeforeImporting() throws {
        let fileURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).txt")
        try "Um.\nDois.".write(to: fileURL, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let viewModel = EditEssayViewModel(iteration: makeIteration(paragraphs: []))
        viewModel.importFile(.success(fileURL))

        #expect(viewModel.importedText == "Um.\nDois.")
        #expect(viewModel.isShowingImportConfirmation)
    }

    @Test func failedFileImportShowsNothing() {
        let viewModel = EditEssayViewModel(iteration: makeIteration(paragraphs: []))

        viewModel.importFile(.failure(ImportFailure()))

        #expect(viewModel.importedText.isEmpty)
        #expect(viewModel.isShowingImportConfirmation == false)
    }

    // MARK: Helpers

    /// A Portuguese paragraph over the minimum word count.
    private nonisolated static let portugueseParagraph = Array(
        repeating: "A educação é um direito de todos e dever do Estado e da família.",
        count: 5
    ).joined(separator: " ")

    /// An English paragraph over the minimum word count.
    private nonisolated static let englishParagraph = Array(
        repeating: "Education is a right of everyone and a duty of the State.",
        count: 6
    ).joined(separator: " ")

    private func makeIteration(paragraphs: [String]) -> EssayIteration {
        let iteration = EssayIteration(date: .now, paragraphs: paragraphs)
        container.mainContext.insert(iteration)

        return iteration
    }
}
