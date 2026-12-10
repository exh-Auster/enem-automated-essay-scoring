//
//  CompetencyClassifier.swift
//  TCC
//
//  Created by Felipe Ribeiro on 09/12/26.
//

import CoreML

/// One competency's Core ML model. The five models share the same inputs and outputs, so one type loads any of them.
///
/// The models are downloaded and compiled at runtime, so Xcode doesn't generate a class for each one.
nonisolated struct CompetencyClassifier: @unchecked Sendable {
    // MLModel is safe to use from several threads at once, but isn't marked Sendable.
    private let model: MLModel

    private enum Feature {
        static let stimulusTextsInputIDs = "stimulusTextsInputIds"
        static let stimulusTextsAttentionMask = "stimulusTextsAttentionMask"
        static let essayTextInputIDs = "essayTextInputIds"
        static let essayTextAttentionMask = "essayTextAttentionMask"
        static let classLabel = "classLabel"
        static let classLabelProbs = "classLabel_probs"
    }

    /// Loads a compiled model (`.mlmodelc`).
    static func load(contentsOf url: URL) async throws -> CompetencyClassifier {
        CompetencyClassifier(model: try await MLModel.load(contentsOf: url, configuration: MLModelConfiguration()))
    }

    private init(model: MLModel) {
        self.model = model
    }

    func prediction(
        stimulusTextsInputIDs: MLMultiArray,
        stimulusTextsAttentionMask: MLMultiArray,
        essayTextInputIDs: MLMultiArray,
        essayTextAttentionMask: MLMultiArray
    ) async throws -> CompetencyScore {
        let input = try MLDictionaryFeatureProvider(dictionary: [
            Feature.stimulusTextsInputIDs: MLFeatureValue(multiArray: stimulusTextsInputIDs),
            Feature.stimulusTextsAttentionMask: MLFeatureValue(multiArray: stimulusTextsAttentionMask),
            Feature.essayTextInputIDs: MLFeatureValue(multiArray: essayTextInputIDs),
            Feature.essayTextAttentionMask: MLFeatureValue(multiArray: essayTextAttentionMask),
        ])

        let output = try await model.prediction(from: input)

        guard
            let label = output.featureValue(for: Feature.classLabel)?.int64Value,
            let logitsByLabel = output.featureValue(for: Feature.classLabelProbs)?.dictionaryValue
        else {
            throw ScoringError.unexpectedModelOutput
        }

        // The keys are the class labels (0-5). Sorting by label keeps the probabilities in class order.
        let logits = logitsByLabel
            .compactMap { key, value in (key.base as? NSNumber).map { ($0.int64Value, value.floatValue) } }
            .sorted { $0.0 < $1.0 }
            .map(\.1)

        let probabilities = await MLTensor(logits).softmax().shapedArray(of: Float.self).scalars.map(Double.init)

        return CompetencyScore(label: Int(label), probabilities: probabilities)
    }
}
