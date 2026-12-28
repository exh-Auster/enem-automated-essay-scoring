//
//  TotalDots.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// A total from 0 to 1000 as a row of 25 dots, one per 40 points.
struct TotalDots: View {
    let total: Int
    var litColor: Color = .ink

    private static let count = 25
    private static let maximumPitch: CGFloat = 14
    /// A lit dot's width as a fraction of the pitch.
    private static let fill: CGFloat = 0.82

    var body: some View {
        Canvas { context, size in
            let pitch = min(size.width / (CGFloat(Self.count - 1) + Self.fill), Self.maximumPitch)
            let diameter = pitch * Self.fill
            var lit = Path()
            var unlit = Path()

            for index in 0..<Self.count {
                let center = CGPoint(x: diameter / 2 + CGFloat(index) * pitch, y: size.height / 2)

                if index < total / 40 {
                    lit.addDot(at: center, diameter: diameter)
                } else {
                    unlit.addDot(at: center, diameter: diameter * 0.38)
                }
            }

            context.fill(unlit, with: .color(.unlitDot))
            context.fill(lit, with: .color(litColor))
        }
        .frame(height: Self.maximumPitch * Self.fill)
        .accessibilityHidden(true)
    }
}

#Preview(arguments: [0, 480, 720, 1000]) { total in
    TotalDots(total: total)
        .padding()
}
