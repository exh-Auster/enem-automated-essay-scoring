//
//  DotFont.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

/// The 5×7 dot patterns for the digits a score uses.
nonisolated enum DotFont {
    private static let glyphWidth = 5
    static let glyphHeight = 7
    /// Glyph width plus the empty column between two digits.
    static let advance = glyphWidth + 1

    private static let glyphs: [Character: [String]] = [
        "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
        "3": ["11111", "00010", "00100", "00010", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
    ]

    /// A position in a dot grid.
    struct Cell: Hashable {
        var column: Int
        var row: Int
    }

    static func columns(for text: String) -> Int {
        max(text.count * advance - 1, 0)
    }

    /// The lit cells of `text`, with the top leading corner at (0, 0).
    static func cells(for text: String) -> [Cell] {
        text.enumerated().flatMap { index, character in
            (glyphs[character] ?? []).enumerated().flatMap { row, line in
                line.enumerated().compactMap { column, dot in
                    dot == "1" ? Cell(column: index * advance + column, row: row) : nil
                }
            }
        }
    }
}
