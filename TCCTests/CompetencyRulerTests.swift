//
//  CompetencyRulerTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 28/12/26.
//

import Testing
@testable import TCC

@MainActor
struct CompetencyRulerTests {
    @Test(arguments: [
        (nil, 5),
        ([4, 0, 3, 2, 5], 3),
    ] as [([Int]?, Int)])
    func rulerStartsAtTheNextLevel(levels: [Int]?, expected: Int) {
        #expect(CompetencyRulerView.startingLevel(for: 3, in: levels) == expected)
    }
}
