//
//  CompetencyLevelsView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// The six levels of a competency, with the iteration's level marked.
struct CompetencyLevelsView: View {
    let iteration: EssayIteration
    /// The competency's position, from 0 to 4.
    let index: Int

    /// The iteration's level, or `nil` without a score.
    private var level: Int? {
        iteration.levels?[index]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(Competency.names[index])
                        .font(.title.bold())
                        .accessibilityAddTraits(.isHeader)

                    Text(Competency.competencies[index].description)
                        .font(.subheadline)
                        .foregroundStyle(.textSecondary)

                    if let level {
                        Text("Você atingiu o nível \(level) de 5. Cada nível vale 40 na nota.")
                            .foregroundStyle(.textSecondary)
                    }
                }
                .readableWidth(padding: 24)
                .padding(.top, 8)
                .padding(.bottom, 20)

                ForEach((0...5).reversed(), id: \.self) { step in
                    CompetencyLevelRow(
                        level: step,
                        description: Competency.competencies[index].levelDescription(step),
                        status: status(of: step)
                    )
                }
            }
            .padding(.bottom, 24)
        }
        .background(.paper)
        .navigationTitle("Competência \(index + 1)")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func status(of step: Int) -> CompetencyLevelRow.Status {
        guard let level else { return .other }

        return switch step {
        case level: .current
        case level + 1: .next
        default: .other
        }
    }
}

// MARK: - Subviews

struct CompetencyLevelRow: View {
    enum Status {
        case current
        case next
        case other
    }

    let level: Int
    let description: String
    let status: Status

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var scoreWidth: CGFloat = 92

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))

        layout {
            VStack(alignment: .leading, spacing: 8) {
                Text(level * 40, format: .number)
                    .font(.body.monospaced().bold())

                LevelDots(
                    level: level,
                    diameter: 10,
                    spacing: 5.5,
                    litColor: dotColor,
                    unlitColor: status == .current ? .onPanel : .unlitDot
                )
                .accessibilityHidden(true)
            }
            .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : scoreWidth, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                switch status {
                case .current: Text("Você está aqui").fontWeight(.semibold)
                case .next: Text("Próximo nível").fontWeight(.semibold)
                case .other: EmptyView()
                }

                Text(description)
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(textColor)
        .readableWidth(padding: 24)
        .padding(.vertical, 14)
        .background(status == .current ? Color.panel : .clear)
        .accessibilityElement(children: .combine)
    }

    private var textColor: Color {
        switch status {
        case .current: .onPanel
        case .next: .primary
        case .other: .textSecondary
        }
    }

    private var dotColor: Color {
        switch status {
        case .current: .onPanel
        case .next: .ink
        case .other: .unlitDot
        }
    }
}

// MARK: - Previews

#Preview(traits: .sampleData, arguments: [0, 2, 5]) { level in
    let iteration = EssayIteration(essay: Essay(topic: Topic.all.first!), date: .now)
    iteration.competencyScores = (0..<5).map { _ in CompetencyScore(label: level, probabilities: []) }

    return NavigationStack {
        CompetencyLevelsView(iteration: iteration, index: 4)
    }
}
