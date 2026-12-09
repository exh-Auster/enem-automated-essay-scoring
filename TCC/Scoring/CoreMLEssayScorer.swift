//
//  CoreMLEssayScorer.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import CoreML
import Foundation
import OSLog
import Tokenizers

/// Scores essays with the BERTimbau tokenizer and the five Core ML competency classifiers.
nonisolated final class CoreMLEssayScorer: EssayScorer, @unchecked Sendable {
    /// The arrays are never mutated after encoding, so they can be shared with the concurrent predictions.
    private struct EncodedText: @unchecked Sendable {
        let inputIDs: MLMultiArray
        let attentionMask: MLMultiArray
    }

    private let tokenizer: any Tokenizer

    private let c1Classifier: EnemEssayC1Classifier
    private let c2Classifier: EnemEssayC2Classifier
    private let c3Classifier: EnemEssayC3Classifier
    private let c4Classifier: EnemEssayC4Classifier
    private let c5Classifier: EnemEssayC5Classifier

    private init(
        tokenizer: any Tokenizer,
        c1Classifier: EnemEssayC1Classifier,
        c2Classifier: EnemEssayC2Classifier,
        c3Classifier: EnemEssayC3Classifier,
        c4Classifier: EnemEssayC4Classifier,
        c5Classifier: EnemEssayC5Classifier
    ) {
        self.tokenizer = tokenizer
        self.c1Classifier = c1Classifier
        self.c2Classifier = c2Classifier
        self.c3Classifier = c3Classifier
        self.c4Classifier = c4Classifier
        self.c5Classifier = c5Classifier
    }

    // MARK: Loading

    static func load() async throws -> CoreMLEssayScorer {
        let tokenizer = try await loadTokenizer()

        Logger.mlPipeline.notice("Started loading models...")
        let start = ContinuousClock.now

        let c1 = try await timed("C1") { try await EnemEssayC1Classifier.load() }
        let c2 = try await timed("C2") { try await EnemEssayC2Classifier.load() }
        let c3 = try await timed("C3") { try await EnemEssayC3Classifier.load() }
        let c4 = try await timed("C4") { try await EnemEssayC4Classifier.load() }
        let c5 = try await timed("C5") { try await EnemEssayC5Classifier.load() }

        Logger.mlPipeline.notice("Finished loading models in \(seconds(since: start), privacy: .public) seconds")

        return CoreMLEssayScorer(
            tokenizer: tokenizer,
            c1Classifier: c1,
            c2Classifier: c2,
            c3Classifier: c3,
            c4Classifier: c4,
            c5Classifier: c5
        )
    }

    private static func loadTokenizer() async throws -> any Tokenizer {
        guard let tokenizerFileURL = Bundle.main.url(forResource: "tokenizer", withExtension: "json") else {
            throw ScoringError.missingResource("tokenizer.json")
        }

        return try await AutoTokenizer.from(modelFolder: tokenizerFileURL.deletingLastPathComponent())
    }

    private static func timed<Model>(_ name: String, _ load: () async throws -> Model) async throws -> Model {
        let start = ContinuousClock.now
        let model = try await load()

        Logger.mlPipeline.notice("\(name, privacy: .public) model loaded in \(seconds(since: start), privacy: .public) seconds")

        return model
    }

    private static func seconds(since start: ContinuousClock.Instant) -> String {
        let duration = ContinuousClock.now - start
        let seconds = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18

        return String(format: "%.2f", seconds)
    }

    // MARK: Scoring

    @concurrent
    func score(paragraphs: [String], stimulusTexts: [StimulusText]) async throws -> EssayScores {
        let stimulus = try encode(ScoringInput.stimulusText(from: stimulusTexts))
        let essay = try encode(ScoringInput.essayText(from: paragraphs))

        return try await predictScores(stimulus: stimulus, essay: essay)
    }

    // The generated Core ML input and output classes are main actor-isolated, so predictions start from the main
    // actor. The model runs off it while the predictions are awaited.
    @MainActor
    private func predictScores(stimulus: EncodedText, essay: EncodedText) async throws -> EssayScores {
        async let c1 = predict(using: c1Classifier, stimulus: stimulus, essay: essay)
        async let c2 = predict(using: c2Classifier, stimulus: stimulus, essay: essay)
        async let c3 = predict(using: c3Classifier, stimulus: stimulus, essay: essay)
        async let c4 = predict(using: c4Classifier, stimulus: stimulus, essay: essay)
        async let c5 = predict(using: c5Classifier, stimulus: stimulus, essay: essay)

        return try await EssayScores(c1: c1, c2: c2, c3: c3, c4: c4, c5: c5)
    }

    func tokenDebugInfo(paragraphs: [String], stimulusTexts: [StimulusText]) -> TokenDebugInfo {
        let essayText = ScoringInput.essayText(from: paragraphs)
        let stimulusText = ScoringInput.stimulusText(from: stimulusTexts)
        let tokenIDs = tokenizer.encode(text: essayText)

        return TokenDebugInfo(
            tokens: tokenizer.tokenize(text: essayText),
            tokenIDs: tokenIDs,
            decoded: tokenizer.decode(tokens: tokenIDs),
            stimulusTokenCount: tokenizer.encode(text: stimulusText).count
        )
    }

    private func encode(_ text: String) throws -> EncodedText {
        let tokenIDs = tokenizer.encode(text: text)

        if tokenIDs.count > ScoringInput.maxLength {
            Logger.mlPipeline.info("Truncated \(tokenIDs.count - ScoringInput.maxLength, privacy: .public) tokens")
        }

        let (inputIDs, attentionMask) = ScoringInput.fit(tokenIDs)

        return EncodedText(
            inputIDs: try ScoringInput.multiArray(inputIDs),
            attentionMask: try ScoringInput.multiArray(attentionMask)
        )
    }

    @MainActor
    private func predict<Model: EnemEssayCompetencyClassifier>(
        using model: Model,
        stimulus: EncodedText,
        essay: EncodedText
    ) async throws -> CompetencyScore {
        let input = Model.makeInput(
            stimulusTextsInputIds: stimulus.inputIDs,
            stimulusTextsAttentionMask: stimulus.attentionMask,
            essayTextInputIds: essay.inputIDs,
            essayTextAttentionMask: essay.attentionMask
        )

        let output = try await model.prediction(input: input)

        return await CompetencyScore(
            label: Model.extractLabel(from: output),
            probabilities: Model.extractProbs(from: output)
        )
    }
}
