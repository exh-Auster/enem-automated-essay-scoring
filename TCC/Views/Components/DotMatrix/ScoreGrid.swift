//
//  ScoreGrid.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// The score panel's dots, with a total spelled out in the middle.
///
/// The standard grid has 25×16 dots. Wider panels get more columns and not larger dots, so the panel's height stays
/// about the same.
struct ScoreGrid: View {
    /// The total, or `nil` to show no number.
    let total: Int?
    /// Whether the total's dots are lit. The scoring transition lights them when the word dots land on them.
    var isLit = true
    /// Whether the grid gets more rows to fill the height, for a panel that takes a whole column.
    var fillsHeight = false

    var body: some View {
        ScoreGridLayout(fillsHeight: fillsHeight) {
            canvas
        }
        .accessibilityElement()
        .accessibilityLabel(total.map { Text("Nota estimada: \($0) de 1000") } ?? Text("Sem nota"))
    }

    private var canvas: some View {
        Canvas { context, size in
            let metrics = Metrics(size: size)
            var unlit = Path()
            var lit = Path()

            for row in 0..<metrics.rows {
                for column in 0..<metrics.columns {
                    unlit.addDot(at: metrics.center(column: column, row: row), diameter: metrics.unlitDiameter)
                }
            }

            context.fill(unlit, with: .color(.onPanel.opacity(0.28)))

            if isLit, let total {
                for center in metrics.litCenters(for: total) {
                    lit.addDot(at: center, diameter: metrics.diameter)
                }

                context.fill(lit, with: .color(.onPanel))
            }
        }
    }
}

/// Takes the available width and the height that the grid needs for it.
private struct ScoreGridLayout: Layout {
    let fillsHeight: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // A container can also propose an infinite width to find out how far the grid stretches.
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 390

        if fillsHeight, let height = proposal.height, height.isFinite {
            return CGSize(width: width, height: height)
        }

        return CGSize(width: width, height: ScoreGrid.Metrics(width: width).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
        }
    }
}

extension ScoreGrid {
    /// Where the grid's dots go for a given width. The scoring transition uses it to aim the word dots.
    nonisolated struct Metrics {
        private static let standardRows = 16
        private static let minimumColumns = 25
        /// About the pitch of the fewest columns across 440 points.
        private static let maximumPitch: CGFloat = 17

        /// Always odd, like the width of every total in `DotFont`, so the total is exactly in the middle.
        let columns: Int
        let rows: Int
        let pitch: CGFloat
        /// The space above the rows, when they don't fill the height exactly.
        private let top: CGFloat

        var height: CGFloat { CGFloat(rows) * pitch + 2 * top }

        var diameter: CGFloat { pitch * 0.76 }
        var unlitDiameter: CGFloat { diameter * 0.36 }

        /// A grid with the standard number of rows.
        init(width: CGFloat) {
            self.init(width: width, height: nil)
        }

        /// A grid with as many rows as fit.
        init(size: CGSize) {
            self.init(width: size.width, height: size.height)
        }

        private init(width: CGFloat, height: CGFloat?) {
            let pairs = (width / (2 * Self.maximumPitch)).rounded(.up)

            columns = max(Int(pairs) * 2 - 1, Self.minimumColumns)
            let pitch = width / CGFloat(columns + 1)
            self.pitch = pitch

            // The height of a grid with the standard rows can be a rounding error below them. The width can be zero while the
            // window changes size.
            let fitting = if let height, pitch > 0 {
                Int((height / pitch + 0.01).rounded(.down))
            } else {
                Self.standardRows
            }

            let rows = if fitting <= Self.standardRows {
                max(fitting, DotFont.glyphHeight)
            } else {
                // Odd, like the height of the digits, so the total is exactly in the middle.
                fitting.isMultiple(of: 2) ? fitting - 1 : fitting
            }

            self.rows = rows
            top = height.map { max(($0 - CGFloat(rows) * pitch) / 2, 0) } ?? 0
        }

        func center(column: Int, row: Int) -> CGPoint {
            CGPoint(x: CGFloat(column + 1) * pitch, y: top + (CGFloat(row) + 0.5) * pitch)
        }

        /// The centers of the dots that spell `total`.
        func litCenters(for total: Int) -> [CGPoint] {
            let text = String(total)
            let firstColumn = (columns - DotFont.columns(for: text)) / 2
            let firstRow = (rows - DotFont.glyphHeight) / 2

            return DotFont.cells(for: text).map {
                center(column: firstColumn + $0.column, row: firstRow + $0.row)
            }
        }
    }
}

extension Path {
    mutating func addDot(at center: CGPoint, diameter: CGFloat) {
        addEllipse(in: CGRect(
            x: center.x - diameter / 2,
            y: center.y - diameter / 2,
            width: diameter,
            height: diameter
        ))
    }
}

#Preview(arguments: [0, 80, 720, 1000]) { total in
    ScoreGrid(total: total)
        .background(.panel)
}

#Preview("Widths", traits: .fixedLayout(width: 1_210, height: 300), arguments: [382, 834, 1_210] as [CGFloat]) { width in
    ScoreGrid(total: 720)
        .frame(width: width)
        .background(.panel)
}
