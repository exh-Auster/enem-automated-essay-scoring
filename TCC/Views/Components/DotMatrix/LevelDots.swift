//
//  LevelDots.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// A row of five dots, one per 40-point level. `level` is `CompetencyScore.label` (0...5).
struct LevelDots: View {
    let level: Int
    var diameter: CGFloat = 12
    var spacing: CGFloat = 7
    var litColor: Color = .ink
    var unlitColor: Color = .unlitDot

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .fill(index < level ? litColor : unlitColor)
                    .frame(width: diameter, height: diameter)
                    .scaleEffect(index < level ? 1 : 0.36)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Nível \(level) de 5"))
    }
}

#Preview(arguments: Array(0...5)) { level in
    LevelDots(level: level)
}
