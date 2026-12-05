//
//  ScoringInput.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import CoreML
import Foundation

/// Builds the classifiers' inputs from an essay and its topic's stimulus texts.
nonisolated enum ScoringInput {
    /// The sequence length every classifier input is truncated or padded to.
    static let maxLength = 512

    /// BERTimbau's `[PAD]` token ID.
    static let paddingTokenID: Int32 = 0

    /// The essay's paragraphs, separated by blank lines.
    static func essayText(from paragraphs: [String]) -> String {
        paragraphs.joined(separator: "\n\n")
    }

    /// The printed values of each stimulus text.
    static func stimulusText(from stimulusTexts: [[String: String]]) -> String {
        stimulusTexts.map(\.values).description
    }

    /// Keeps the first `maxLength` token IDs and pads shorter sequences with `[PAD]`.
    static func fit(_ tokenIDs: [Int], maxLength: Int = maxLength) -> (inputIDs: [Int32], attentionMask: [Int32]) {
        let ids = tokenIDs.prefix(maxLength)
        let paddingCount = maxLength - ids.count

        let inputIDs = ids.map { Int32($0) } + Array(repeating: paddingTokenID, count: paddingCount)
        let attentionMask = Array(repeating: Int32(1), count: ids.count) + Array(repeating: Int32(0), count: paddingCount)

        return (inputIDs, attentionMask)
    }

    /// A `[1, count]` Int32 array, the shape the classifiers expect.
    static func multiArray(_ values: [Int32]) throws -> MLMultiArray {
        let array = try MLMultiArray(shape: [1, NSNumber(value: values.count)], dataType: .int32)

        for (index, value) in values.enumerated() {
            array[index] = NSNumber(value: value)
        }

        return array
    }
}
