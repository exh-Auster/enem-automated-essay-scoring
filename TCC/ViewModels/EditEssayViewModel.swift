//
//  EditEssayViewModel.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import OSLog
import SwiftUI

/// The editing state of an iteration's paragraphs, and the import and review
/// flows of `EditEssayView`.
@Observable
final class EditEssayViewModel {
    /// A paragraph as the editor shows it.
    struct Paragraph: Identifiable, Equatable {
        let id: UUID
        let number: Int
        var text: String
        var isExpanded: Bool

        var wordCount: Int {
            EssayIteration.wordCount(of: text)
        }
    }

    /// Why the iteration can't be reviewed yet.
    enum ReviewProblem: Equatable {
        case shortParagraphs
        case notPortuguese
    }

    let iteration: EssayIteration

    /// One row per paragraph in `iteration.paragraphs`, in the same order.
    ///
    /// The model stores paragraphs as plain strings, so the editor keeps each
    /// one's identity and expanded state here.
    private var rows: [Row]

    /// The problem found by the last `review()`, kept while its alert dismisses.
    var reviewProblem: ReviewProblem?
    var isShowingReviewProblem = false

    var importedText = ""
    var isShowingFileImporter = false
    var isShowingImportConfirmation = false

    init(iteration: EssayIteration) {
        self.iteration = iteration
        self.rows = iteration.paragraphs.map { _ in Row() }
    }

    // MARK: Paragraphs

    var paragraphs: [Paragraph] {
        get {
            zip(rows, iteration.paragraphs).enumerated().map { offset, pair in
                Paragraph(id: pair.0.id, number: offset + 1, text: pair.1, isExpanded: pair.0.isExpanded)
            }
        }
        set {
            rows = newValue.map { Row(id: $0.id, isExpanded: $0.isExpanded) }

            let texts = newValue.map(\.text)
            if texts != iteration.paragraphs {
                iteration.paragraphs = texts
            }
        }
    }

    func addParagraphs(count: Int = 1, at index: Int) {
        withAnimation {
            iteration.paragraphs.insert(contentsOf: repeatElement("", count: count), at: index)
            rows.insert(contentsOf: (0..<count).map { _ in Row() }, at: index)
        }
    }

    func addParagraph(after id: Paragraph.ID) {
        guard let index = rows.firstIndex(where: { $0.id == id }) else { return }

        addParagraphs(at: index + 1)
    }

    func removeParagraph(_ id: Paragraph.ID) {
        guard let index = rows.firstIndex(where: { $0.id == id }) else { return }

        removeParagraphs(at: IndexSet(integer: index))
    }

    func removeParagraphs(at offsets: IndexSet) {
        withAnimation {
            iteration.paragraphs.remove(atOffsets: offsets)
            rows.remove(atOffsets: offsets)
        }
    }

    /// Matches the rows to paragraphs that changed outside the editor, such as
    /// in an iCloud sync.
    func syncRows() {
        let difference = iteration.paragraphs.count - rows.count

        if difference > 0 {
            rows.append(contentsOf: (0..<difference).map { _ in Row() })
        } else if difference < 0 {
            rows.removeLast(-difference)
        }
    }

    // MARK: Review

    /// Whether the iteration can be reviewed. If it can't, shows the problem
    /// that keeps it from being reviewed.
    func canReview() -> Bool {
        if iteration.hasShortParagraphs {
            reviewProblem = .shortParagraphs
        } else if !iteration.isInPortuguese {
            reviewProblem = .notPortuguese
        } else {
            return true
        }
        
        isShowingReviewProblem = true
        return false
    }

    // MARK: Importing

    func importFile(_ result: Result<URL, any Error>) {
        do {
            importedText = try Self.decodeTextFile(from: result.get())
            isShowingImportConfirmation = true
        } catch {
            Logger.fileImporter.error("Failed to import file: \(error.localizedDescription, privacy: .private(mask: .hash))")
        }
    }

    func importPastedText(_ strings: [String]) {
        guard let text = strings.first else { return }

        importedText = text
        isShowingImportConfirmation = true
    }

    /// Replaces the paragraphs with the text the import confirmation approved.
    func applyImportedText() {
        guard !importedText.isEmpty else { return }

        replaceParagraphs {
            iteration.fullText = importedText
        }

        importedText = ""
    }

    func importPreviousIteration() {
        guard let previousIteration = iteration.previousIteration else { return }

        replaceParagraphs {
            iteration.paragraphs = previousIteration.paragraphs
        }
    }

    private func replaceParagraphs(_ replace: () -> Void) {
        withAnimation {
            replace()
            rows = iteration.paragraphs.map { _ in Row() }
        }
    }

    private static func decodeTextFile(from fileURL: URL) throws -> String {
        let didStartAccessing = fileURL.startAccessingSecurityScopedResource()

        defer {
            if didStartAccessing {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }

        return try String(contentsOf: fileURL, encoding: .utf8)
    }
}

private extension EditEssayViewModel {
    struct Row {
        var id = UUID()
        var isExpanded = true
    }
}
