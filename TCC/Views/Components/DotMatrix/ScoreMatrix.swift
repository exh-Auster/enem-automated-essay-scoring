//
//  ScoreMatrix.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// An essay's five competencies as a 5×5 matrix: one column per competency, filled from the bottom.
struct ScoreMatrix: View {
    /// Five levels (0...5), or `nil` for a draft, which shows every dot unlit.
    let levels: [Int]?
    var pitch: CGFloat = 13
    var diameter: CGFloat = 10
    var litColor: Color = .ink
    var unlitColor: Color = .unlitDot

    var body: some View {
        Canvas { context, _ in
            for column in 0..<5 {
                let level = levels?[column] ?? 0

                for step in 0..<5 {
                    let isLit = step < level
                    var dot = Path()
                    let center = CGPoint(
                        x: diameter / 2 + CGFloat(column) * pitch,
                        y: diameter / 2 + CGFloat(4 - step) * pitch
                    )

                    dot.addDot(at: center, diameter: isLit ? diameter : diameter * 0.36)
                    context.fill(dot, with: .color(isLit ? litColor : unlitColor))
                }
            }
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }

    private var side: CGFloat { pitch * 4 + diameter }
}

#Preview {
    VStack(spacing: 40) {
        ScoreMatrix(levels: nil)
        ScoreMatrix(levels: [4, 3, 4, 5, 2])
    }
}
