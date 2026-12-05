//
//  ScoringInput.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import CoreML
import Foundation

/// Builds model inputs in the same format the classifiers were trained on.
///
/// See the training notebooks in `enem-automated-essay-scoring-models` (`tokenize_function`) and the
/// Essay-BR corpus: the `essay` column of the splits and the `description` column of `prompts.csv`.
nonisolated enum ScoringInput {
    /// The sequence length every classifier input is truncated or padded to.
    static let maxLength = 512

    /// BERTimbau's `[PAD]` token ID.
    static let paddingTokenID: Int32 = 0

    /// The essay as the models saw it during training.
    ///
    /// The corpus stores every essay as Python's printed form of a list of paragraphs,
    /// like `['First paragraph.', 'Second paragraph.']`, almost never with empty paragraphs.
    static func essayText(from paragraphs: [String]) -> String {
        pythonListLiteral(lines(in: paragraphs))
    }

    /// The stimulus texts as the models mostly saw them during training.
    ///
    /// The corpus stores the stimulus texts of most prompts (those of 70% of the training essays)
    /// as plain paragraphs separated by newlines, and the rest as a Python list. Either way, it has
    /// body text only: no "TEXTO I" titles and no sources.
    static func stimulusText(from stimulusTexts: [[String: String]]) -> String {
        lines(in: stimulusTexts.compactMap { $0["body"] }).joined(separator: "\n")
    }

    /// The non-empty lines in `texts`, without leading or trailing whitespace.
    private static func lines(in texts: [String]) -> [String] {
        texts
            .flatMap { $0.components(separatedBy: .newlines) }
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Python 3's `str()` of a list of strings.
    static func pythonListLiteral(_ items: [String]) -> String {
        "[" + items.map(pythonStringLiteral).joined(separator: ", ") + "]"
    }

    /// Python 3's `repr()` of a string containing printable text.
    ///
    /// Python uses single quotes unless the string contains a single quote and no double quotes.
    /// Characters Python would escape as `\x`, `\u` or `\U`, like zero-width spaces, are kept as is:
    /// they appear in only 0.3% of the training essays.
    static func pythonStringLiteral(_ string: String) -> String {
        let quote: Character = string.contains("'") && !string.contains("\"") ? "\"" : "'"

        var result = String(quote)

        for character in string {
            switch character {
            case "\\": result += "\\\\"
            case "\r\n": result += "\\r\\n"
            case "\n": result += "\\n"
            case "\r": result += "\\r"
            case "\t": result += "\\t"
            case quote: result += "\\\(quote)"
            default: result.append(character)
            }
        }

        result.append(quote)

        return result
    }

    /// Truncates and pads token IDs like Hugging Face's `truncation=True, padding='max_length'`.
    ///
    /// A sequence longer than `maxLength` keeps its final token (`[SEP]`), as in training.
    static func fit(_ tokenIDs: [Int], maxLength: Int = maxLength) -> (inputIDs: [Int32], attentionMask: [Int32]) {
        var ids = tokenIDs

        if ids.count > maxLength, let last = ids.last {
            ids = Array(ids.prefix(maxLength - 1)) + [last]
        }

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
