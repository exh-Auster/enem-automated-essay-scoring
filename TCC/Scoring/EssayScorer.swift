//
//  EssayScorer.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

/// Something that can score essays: the Core ML models in the app, or a fake in previews and tests.
protocol EssayScorer {
    func score(paragraphs: [String], stimulusTexts: [[String: String]]) async throws -> EssayScores
    func tokenDebugInfo(paragraphs: [String], stimulusTexts: [[String: String]]) -> TokenDebugInfo
}
