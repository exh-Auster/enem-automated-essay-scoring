//
//  DotNumber.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// A one- or two-digit number in dots, centered on a faint grid.
struct DotNumber: View {
    let number: Int

    /// Two digits wide, so every number has the same dots.
    private static let columns = DotFont.columns(for: "10")

    var body: some View {
        Canvas { context, size in
            let pitch = min(size.width / CGFloat(Self.columns), size.height / CGFloat(DotFont.glyphHeight))
            let origin = CGPoint(
                x: (size.width - pitch * CGFloat(Self.columns - 1)) / 2,
                y: (size.height - pitch * CGFloat(DotFont.glyphHeight - 1)) / 2
            )
            let text = String(number)
            let firstColumn = (Self.columns - DotFont.columns(for: text)) / 2
            let litCells = Set(DotFont.cells(for: text).map {
                DotFont.Cell(column: $0.column + firstColumn, row: $0.row)
            })
            var lit = Path()
            var unlit = Path()

            for row in 0..<DotFont.glyphHeight {
                for column in 0..<Self.columns {
                    let center = CGPoint(x: origin.x + CGFloat(column) * pitch, y: origin.y + CGFloat(row) * pitch)

                    if litCells.contains(DotFont.Cell(column: column, row: row)) {
                        lit.addDot(at: center, diameter: pitch * 0.8)
                    } else {
                        unlit.addDot(at: center, diameter: pitch * 0.26)
                    }
                }
            }

            context.fill(unlit, with: .color(.unlitDot))
            context.fill(lit, with: .color(.ink))
        }
        .accessibilityHidden(true)
    }
}

#Preview(arguments: [1, 8, 10]) { number in
    DotNumber(number: number)
        .frame(width: 64, height: 42)
}
