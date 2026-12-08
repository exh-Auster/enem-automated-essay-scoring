//
//  ScoringInputTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Testing
@testable import TCC

struct ScoringInputTests {
    // Expected values are Python 3's output, like `str(['simple', "it's"])`.
    @Test(arguments: [
        ("simple", "'simple'"),
        ("it's", "\"it's\""),
        ("say \"hi\"", "'say \"hi\"'"),
        ("both ' and \"", "'both \\' and \"'"),
        ("back\\slash", "'back\\\\slash'"),
        ("tab\there", "'tab\\there'"),
        ("acentuação “aspas”", "'acentuação “aspas”'"),
        ("", "''"),
    ])
    func pythonStringLiteral(input: String, expected: String) {
        #expect(ScoringInput.pythonStringLiteral(input) == expected)
    }

    // Expected values are Python 3's `str()` of the paragraph lists, the format of the training essays.
    @Test(arguments: [
        (["Primeiro parágrafo.", "It's the second one."], "['Primeiro parágrafo.', \"It's the second one.\"]"),
        (["  Primeiro.  ", "", " ", "Segundo."], "['Primeiro.', 'Segundo.']"),
        (["Linha A\nLinha B"], "['Linha A', 'Linha B']"),
        ([], "[]"),
    ])
    func essayText(paragraphs: [String], expected: String) {
        #expect(ScoringInput.essayText(from: paragraphs) == expected)
    }

    @Test func stimulusTextUsesBodyParagraphsOnly() {
        let stimulusTexts = [
            StimulusText(title: "TEXTO I", body: "  Primeiro parágrafo.\n\nSegundo 'parágrafo'.\n", source: "FONTE"),
            StimulusText(title: "TEXTO II", body: "Terceiro.", source: "FONTE"),
        ]

        #expect(ScoringInput.stimulusText(from: stimulusTexts) == "Primeiro parágrafo.\nSegundo 'parágrafo'.\nTerceiro.")
    }

    @Test(arguments: [
        // Short sequences are padded.
        ([2, 10, 11, 3], [2, 10, 11, 3, 0, 0], [1, 1, 1, 1, 0, 0]),
        // Long sequences are truncated, keeping the final token.
        ([2] + Array(100..<110) + [3], [2, 100, 101, 102, 103, 3], [1, 1, 1, 1, 1, 1]),
        // Sequences of the exact length are unchanged.
        ([2, 10, 11, 12, 13, 3], [2, 10, 11, 12, 13, 3], [1, 1, 1, 1, 1, 1]),
    ] as [([Int], [Int32], [Int32])])
    func fit(tokenIDs: [Int], expectedInputIDs: [Int32], expectedAttentionMask: [Int32]) {
        let (inputIDs, attentionMask) = ScoringInput.fit(tokenIDs, maxLength: 6)

        #expect(inputIDs == expectedInputIDs)
        #expect(attentionMask == expectedAttentionMask)
    }

    @Test func fitDefaultsToModelLength() {
        let (inputIDs, attentionMask) = ScoringInput.fit(Array(0..<1000))

        #expect(inputIDs.count == ScoringInput.maxLength)
        #expect(attentionMask.count == ScoringInput.maxLength)
        #expect(inputIDs.last == 999)
    }
}
