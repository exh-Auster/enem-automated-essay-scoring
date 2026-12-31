//
//  CompetencyLevelsTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 28/12/26.
//

import Foundation
import Testing
@testable import TCC

@MainActor
struct CompetencyLevelsTests {
    @Test(arguments: [
        ([4, 3, 4, 5, 2], 4),
        // The first one wins a tie, like in the results.
        ([4, 3, 3, 4, 5], 1),
        ([0, 0, 0, 0, 0], 0),
        ([5, 5, 5, 5, 5], nil),
        ([], nil),
    ] as [([Int], Int?)])
    func picksTheWeakestCompetency(levels: [Int], expected: Int?) {
        #expect(makeIteration(levels: levels).weakestCompetency == expected)
    }

    @Test func incompleteScoresCountAsUnscored() {
        let iteration = makeIteration(levels: [4, 0, 3, 5])

        #expect(iteration.levels == nil)
        #expect(iteration.totalScore == nil)
        #expect(iteration.weakestCompetency == nil)
    }

    private func makeIteration(levels: [Int]) -> EssayIteration {
        let iteration = EssayIteration(date: .now)
        iteration.competencyScores = levels.map { CompetencyScore(label: $0, probabilities: []) }

        return iteration
    }
}
