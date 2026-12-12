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

    private let c1Classifier: CompetencyClassifier
    private let c2Classifier: CompetencyClassifier
    private let c3Classifier: CompetencyClassifier
    private let c4Classifier: CompetencyClassifier
    private let c5Classifier: CompetencyClassifier

    private init(tokenizer: any Tokenizer, classifiers: [CompetencyClassifier]) {
        precondition(classifiers.count == 5, "Expected one classifier per competency")

        self.tokenizer = tokenizer
        self.c1Classifier = classifiers[0]
        self.c2Classifier = classifiers[1]
        self.c3Classifier = classifiers[2]
        self.c4Classifier = classifiers[3]
        self.c5Classifier = classifiers[4]
    }

    // MARK: Loading

    /// Loads the tokenizer from the app bundle and the models from `modelStore`, downloading and compiling them first
    /// if needed.
    static func load(from modelStore: CompetencyModelStore) async throws -> CoreMLEssayScorer {
        let tokenizer = try await loadTokenizer()
        try Task.checkCancellation()

        let modelURLs = try await modelStore.compiledModelURLs()
        try Task.checkCancellation()

        Logger.mlPipeline.notice("Started loading models...")
        let start = ContinuousClock.now

        var classifiers: [CompetencyClassifier] = []

        for (index, url) in modelURLs.enumerated() {
            // Stops between models when `ScoringService.unload()` cancels the load.
            try Task.checkCancellation()
            classifiers.append(try await timed("C\(index + 1)") { try await CompetencyClassifier.load(contentsOf: url) })
        }

        Logger.mlPipeline.notice("Finished loading models in \(seconds(since: start), privacy: .public) seconds")

        return CoreMLEssayScorer(tokenizer: tokenizer, classifiers: classifiers)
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

    private func predict(
        using classifier: CompetencyClassifier,
        stimulus: EncodedText,
        essay: EncodedText
    ) async throws -> CompetencyScore {
        try await classifier.prediction(
            stimulusTextsInputIDs: stimulus.inputIDs,
            stimulusTextsAttentionMask: stimulus.attentionMask,
            essayTextInputIDs: essay.inputIDs,
            essayTextAttentionMask: essay.attentionMask
        )
    }
}
