//
//  WordDots.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// One dot per word, in rows that wrap to the available width.
nonisolated struct WordDots: Shape {
    let count: Int
    var pitch: CGFloat = 9
    var diameter: CGFloat = 5

    func path(in rect: CGRect) -> Path {
        let columns = columns(in: rect.width)

        return Path { path in
            for index in 0..<count {
                path.addEllipse(in: CGRect(
                    x: rect.minX + CGFloat(index % columns) * pitch,
                    y: rect.minY + CGFloat(index / columns) * pitch,
                    width: diameter,
                    height: diameter
                ))
            }
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width

        guard width.isFinite else {
            return CGSize(width: CGFloat(count) * pitch, height: diameter)
        }

        // An empty paragraph keeps the height of one row, so typing the first word doesn't move the text.
        let rows = max((count + columns(in: width) - 1) / columns(in: width), 1)

        return CGSize(width: width, height: CGFloat(rows - 1) * pitch + diameter)
    }

    private func columns(in width: CGFloat) -> Int {
        max(Int((width - diameter) / pitch) + 1, 1)
    }
}

#Preview(arguments: [0, 12, 68, 88]) { count in
    WordDots(count: count)
        .fill(.ink)
        .padding()
}
