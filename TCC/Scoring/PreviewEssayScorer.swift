//
//  PreviewEssayScorer.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

/// Returns fixed scores after a short delay, so previews don't load the Core ML models.
final class PreviewEssayScorer: EssayScorer {
    func score(paragraphs: [String], stimulusTexts: [[String: String]]) async throws -> EssayScores {
        try await Task.sleep(for: .seconds(1))

        func score(_ label: Int) -> CompetencyScore {
            CompetencyScore(label: label, probabilities: (0...5).map { $0 == label ? 1 : 0 })
        }

        return EssayScores(c1: score(4), c2: score(3), c3: score(4), c4: score(3), c5: score(2))
    }

    func tokenDebugInfo(paragraphs: [String], stimulusTexts: [[String: String]]) -> TokenDebugInfo {
        TokenDebugInfo(tokens: [], tokenIDs: [], decoded: ScoringInput.essayText(from: paragraphs), stimulusTokenCount: 0)
    }
}
