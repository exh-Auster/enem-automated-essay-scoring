//
//  DotLayoutTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 28/12/26.
//

import CoreGraphics
import Testing
@testable import TCC

@MainActor
struct DotLayoutTests {
    @Test func readingDotsUse17ColumnsByDefault() {
        let layout = ReadingDotsLayout(wordCounts: [68, 88, 86, 70], in: CGSize(width: 390, height: 560))

        #expect(layout.pitch == 20)
        #expect(layout.centers.count == 312)
        #expect(layout.centers[16].y == layout.centers[0].y)
        #expect(layout.centers[17].y > layout.centers[0].y)
    }

    @Test(arguments: [312, 900, 3_000])
    func everyWordFits(wordCount: Int) throws {
        let size = CGSize(width: 390, height: 500)
        let layout = ReadingDotsLayout(wordCounts: [wordCount / 2, wordCount - wordCount / 2], in: size)
        let lastDot = try #require(layout.centers.last)

        #expect(layout.centers.count == wordCount)
        #expect(lastDot.y + layout.diameter / 2 <= size.height)
        #expect(layout.centers.allSatisfy { $0.x > 0 && $0.x < size.width })
    }

    /// The widths are an iPhone's, both of iPhone Duo's displays', and an iPad's in portrait and landscape.
    @Test(arguments: [0, 40, 720, 1000], [390, 382, 867, 834, 1_210] as [CGFloat])
    func totalIsCenteredInTheScoreGrid(total: Int, width: CGFloat) throws {
        let metrics = ScoreGrid.Metrics(width: width)
        let centers = metrics.litCenters(for: total)
        let left = try #require(centers.map(\.x).min())
        let right = try #require(centers.map(\.x).max())

        #expect(left >= metrics.pitch)
        // Digits don't fill their five columns equally, so the lit dots can be up to half a pitch off.
        #expect(abs((left + right) / 2 - width / 2) <= metrics.pitch / 2 + 0.001)
        #expect(centers.allSatisfy { $0.y > 0 && $0.y < metrics.height })
    }

    @Test(arguments: [
        (375, 25),
        (440, 25),
        (867, 51),
        (1_210, 71),
    ] as [(CGFloat, Int)])
    func widerScoreGridsGetMoreColumns(width: CGFloat, columns: Int) {
        let metrics = ScoreGrid.Metrics(width: width)

        #expect(metrics.columns == columns)
        #expect((14...17).contains(metrics.pitch))
        #expect(abs(CGFloat(metrics.columns + 1) * metrics.pitch - width) < 0.001)
    }

    /// The sizes are half of an unfolded iPhone Duo and of an iPad in portrait and landscape.
    @Test(arguments: [
        CGSize(width: 475, height: 520),
        CGSize(width: 417, height: 1_050),
        CGSize(width: 605, height: 680),
    ])
    func totalIsInTheMiddleOfAColumn(size: CGSize) throws {
        let metrics = ScoreGrid.Metrics(size: size)
        let centers = metrics.litCenters(for: 1000)
        let top = try #require(centers.map(\.y).min())
        let bottom = try #require(centers.map(\.y).max())

        #expect(metrics.rows > 16)
        #expect(metrics.pitch <= 17)
        #expect(abs(metrics.height - size.height) < 0.001)
        #expect(abs((top + bottom) / 2 - size.height / 2) < 0.001)
    }

    @Test(arguments: [390, 834] as [CGFloat])
    func aStandardGridIsTheSameFromItsWidthOrItsSize(width: CGFloat) {
        let metrics = ScoreGrid.Metrics(width: width)
        let measured = ScoreGrid.Metrics(size: CGSize(width: width, height: metrics.height))

        #expect(measured.rows == 16)
        #expect(measured.litCenters(for: 720) == metrics.litCenters(for: 720))
    }

    /// The grid can have no width while the window changes size.
    @Test func aGridWithoutWidthKeepsTheStandardRows() {
        let metrics = ScoreGrid.Metrics(size: CGSize(width: 0, height: 600))

        #expect(metrics.rows == 16)
        #expect(metrics.pitch == 0)
    }

    @Test func readingDotsFillAWiderColumn() {
        let size = CGSize(width: 549, height: 600)
        let layout = ReadingDotsLayout(wordCounts: [68, 88, 86, 70], in: size, maximumWidth: .infinity)

        #expect(layout.pitch == 20)
        #expect(layout.centers[26].y == layout.centers[0].y)
        #expect(layout.centers[27].y > layout.centers[0].y)
        #expect(layout.centers.allSatisfy { $0.x > 0 && $0.x < size.width })
    }

    @Test(arguments: [
        (390, 20),
        (720, 20),
        (867, 93.5),
        (1_210, 265),
    ] as [(CGFloat, CGFloat)])
    func readableWidthCentersWideContent(width: CGFloat, margin: CGFloat) {
        #expect(ReadableWidth.margin(in: width, minimum: 20) == margin)
    }
}
