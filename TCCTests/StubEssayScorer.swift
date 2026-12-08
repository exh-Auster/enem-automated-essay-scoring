//
//  StubEssayScorer.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 04/12/26.
//

@testable import TCC

/// Returns fixed scores right away, so tests neither wait nor load the Core ML models.
final class StubEssayScorer: EssayScorer {
    static let scores = EssayScores(
        c1: competencyScore(1),
        c2: competencyScore(2),
        c3: competencyScore(3),
        c4: competencyScore(4),
        c5: competencyScore(5)
    )

    func score(paragraphs: [String], stimulusTexts: [StimulusText]) async throws -> EssayScores {
        Self.scores
    }

    func tokenDebugInfo(paragraphs: [String], stimulusTexts: [StimulusText]) -> TokenDebugInfo {
        TokenDebugInfo(tokens: [], tokenIDs: [], decoded: "", stimulusTokenCount: 0)
    }

    private static func competencyScore(_ label: Int) -> CompetencyScore {
        CompetencyScore(label: label, probabilities: (0...5).map { $0 == label ? 1 : 0 })
    }
}
