//
//  ReadingDotsLayout.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import CoreGraphics

/// Places one dot per word, grouped by paragraph, so that every word fits in the available space.
struct ReadingDotsLayout: Equatable {
    /// The dots' centers, in reading order.
    let centers: [CGPoint]
    let pitch: CGFloat

    var diameter: CGFloat { pitch * 0.68 }
    var unlitDiameter: CGFloat { diameter * 0.36 }

    private static let largestPitch: CGFloat = 20
    private static let smallestPitch: CGFloat = 3

    /// The most the dots take of the whole screen: 17 columns at the largest pitch.
    static let standardWidth: CGFloat = 340

    /// - Parameters:
    ///   - wordCounts: The number of words in each paragraph.
    ///   - maximumWidth: The most width the dots take. They're centered in the rest.
    init(wordCounts: [Int], in size: CGSize, maximumWidth: CGFloat = standardWidth) {
        let width = min(size.width, maximumWidth)

        guard size.width > 0, size.height > 0 else {
            centers = []
            pitch = Self.largestPitch
            return
        }

        var pitch = Self.largestPitch

        while pitch > Self.smallestPitch, Self.height(of: wordCounts, pitch: pitch, width: width) > size.height {
            pitch -= 0.5
        }

        let columns = Self.columns(pitch: pitch, width: width)
        let leading = (size.width - CGFloat(columns - 1) * pitch) / 2

        var centers: [CGPoint] = []
        var y = pitch / 2

        for count in wordCounts where count > 0 {
            for index in 0..<count {
                centers.append(CGPoint(
                    x: leading + CGFloat(index % columns) * pitch,
                    y: y + CGFloat(index / columns) * pitch
                ))
            }

            y += CGFloat((count - 1) / columns + 1) * pitch + Self.paragraphGap(pitch: pitch)
        }

        self.centers = centers
        self.pitch = pitch
    }

    private static func columns(pitch: CGFloat, width: CGFloat) -> Int {
        max(Int(width / pitch), 1)
    }

    private static func paragraphGap(pitch: CGFloat) -> CGFloat {
        pitch * 0.7
    }

    private static func height(of wordCounts: [Int], pitch: CGFloat, width: CGFloat) -> CGFloat {
        let columns = columns(pitch: pitch, width: width)
        let counts = wordCounts.filter { $0 > 0 }
        let rows = counts.reduce(0) { $0 + ($1 - 1) / columns + 1 }

        return CGFloat(rows) * pitch + CGFloat(max(counts.count - 1, 0)) * paragraphGap(pitch: pitch)
    }
}
