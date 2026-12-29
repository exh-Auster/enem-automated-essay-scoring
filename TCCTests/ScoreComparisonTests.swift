//
//  ScoreComparisonTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 28/12/26.
//

import Testing
@testable import TCC

@MainActor
struct ScoreComparisonTests {
    @Test(arguments: [
        ([4, 3, 4, 5, 2], [4, 3, 3, 4, 1], "+120 desde a versão 2", "C3, C4 e C5 subiram um nível na versão 3."),
        ([4, 3, 3, 4, 1], [4, 3, 3, 4, 0], "+40 desde a versão 2", "C5 subiu um nível na versão 3."),
        ([5, 3, 3, 3, 3], [2, 3, 3, 3, 3], "+120 desde a versão 2", "C1 subiu de nível na versão 3."),
        ([3, 3, 3, 3, 3], [4, 3, 3, 3, 3], "−40 desde a versão 2", "C1 caiu um nível na versão 3."),
        ([3, 3, 3, 3, 3], [3, 3, 3, 3, 3], "Mesma nota da versão 2", "Nenhuma competência mudou de nível na versão 3."),
        ([4, 2, 3, 3, 3], [3, 3, 3, 3, 3], "Mesma nota da versão 2", "Subiu na versão 3: C1. Caiu: C2."),
    ])
    func describesChanges(levels: [Int], previous: [Int], total: String, changes: String) {
        let comparison = ScoreComparison(levels: levels, previousLevels: previous, previousNumber: 2)

        #expect(comparison.totalText == total)
        #expect(comparison.changesText(inVersion: 3) == changes)
    }
}
