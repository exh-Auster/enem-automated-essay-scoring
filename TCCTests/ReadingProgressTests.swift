//
//  ReadingProgressTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 28/12/26.
//

import Foundation
import Testing
@testable import TCC

@MainActor
struct ReadingProgressTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test func lightsEveryDotInFourSeconds() {
        let progress = ReadingProgress(start: start)

        #expect(progress.litFraction(at: start) == 0)
        #expect(progress.litFraction(at: start + 2) == 0.5)
        #expect(progress.litFraction(at: start + 10) == 1)
    }
}
