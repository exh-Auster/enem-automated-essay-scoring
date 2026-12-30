//
//  CompetencyRulerView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI
import WebKit

/// What each level of a competency asks for, picked on five large dots.
struct CompetencyRulerView: View {
    /// The levels in the last scored version, or `nil` before the first score.
    let levels: [Int]?

    /// The competency's position, from 0 to 4.
    @State private var index: Int
    @State private var level: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var pointsSize: CGFloat = 52

    init(index: Int, levels: [Int]?) {
        self.levels = levels
        _index = State(initialValue: index)
        _level = State(initialValue: Self.startingLevel(for: index, in: levels))
    }

    /// The level after the user's, or the highest one without a score.
    static func startingLevel(for index: Int, in levels: [Int]?) -> Int {
        guard let level = levels?[index] else { return 5 }

        return min(level + 1, 5)
    }

    var body: some View {
        let competency = Competency.competencies[index]

        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Picker("Competência", selection: $index) {
                    ForEach(Competency.names.enumerated(), id: \.offset) { index, name in
                        Text("C\(index + 1)")
                            .accessibilityLabel(Text(name))
                            .tag(index)
                    }
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 8) {
                    Text(Competency.names[index])
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)

                    Text(competency.description)
                        .foregroundStyle(.textSecondary)
                }

                LevelRuler(level: $level)

                VStack(alignment: .leading, spacing: 12) {
                    points

                    if levels?[index] == level {
                        Text("Você está aqui")
                            .fontWeight(.semibold)
                            .foregroundStyle(.ink)
                    }

                    Text(competency.levelDescription(level))
                }

                NavigationLink {
                    WebView(url: competency.url)
                } label: {
                    Text("Ler na Cartilha")
                        .fontWeight(.semibold)
                        .foregroundStyle(.ink)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .readableWidth(padding: 24)
            .padding(.vertical, 12)
            .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: level)
        }
        .background(.paper)
        .navigationTitle("Competências")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: level)
        .onChange(of: index) {
            level = Self.startingLevel(for: index, in: levels)
        }
    }

    private var points: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(level * 40, format: .number)
                .font(.system(size: pointsSize, weight: .bold, design: .monospaced))
                .foregroundStyle(.ink)
                .contentTransition(reduceMotion ? .identity : .numericText(value: Double(level)))

            Text("de 200")
                .foregroundStyle(.textSecondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        // The ruler's value already says it.
        .accessibilityHidden(true)
    }
}

/// Five large dots across the width that set a level from 0 to 5, by tapping or dragging.
private struct LevelRuler: View {
    @Binding var level: Int

    @State private var width: CGFloat = 0

    private static let diameter: CGFloat = 46

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1...5, id: \.self) { step in
                Circle()
                    .fill(step <= level ? Color.ink : .unlitDot)
                    .frame(width: Self.diameter, height: Self.diameter)
                    .scaleEffect(step <= level ? 1 : 0.3)

                if step < 5 {
                    Spacer(minLength: 0)
                }
            }
        }
        .contentShape(.rect)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
        .gesture(
            SpatialTapGesture().onEnded { value in
                let step = max(step(at: value.location.x), 1)
                // The first dot turns off when it's the only one lit.
                level = step == 1 && level == 1 ? 0 : step
            }
        )
        // Simultaneous, so a vertical drag that starts on the dots still scrolls.
        .simultaneousGesture(
            DragGesture(minimumDistance: 15).onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                level = step(at: value.location.x)
            }
        )
        .accessibilityElement()
        .accessibilityLabel(Text("Nível"))
        .accessibilityValue(Text("\(level * 40) de 200"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: level = min(level + 1, 5)
            case .decrement: level = max(level - 1, 0)
            @unknown default: break
            }
        }
    }

    /// The dot at `x`, from 1 to 5, or 0 before the first one.
    private func step(at x: CGFloat) -> Int {
        guard width > 0, x >= 0 else { return 0 }

        return min(Int(x / (width / 5)) + 1, 5)
    }
}

// MARK: - Previews

#Preview(arguments: [[4, 3, 4, 5, 2], nil] as [[Int]?]) { levels in
    NavigationStack {
        CompetencyRulerView(index: 4, levels: levels)
    }
}
