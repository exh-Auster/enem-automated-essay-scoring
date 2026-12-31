//
//  ResultsView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 20/08/25.
//

import SwiftUI

struct ResultsView: View {
    @AppStorage("debugEnabled") var debugEnabled = false

    let iteration: EssayIteration

    @Environment(\.isWindowWide) private var isWindowWide
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge

    var body: some View {
        ResultsContent(iteration: iteration)
            .background(.paper)
            .navigationTitle("Versão \(iteration.number)")
            .navigationBarTitleDisplayMode(.inline)
            .panelNavigationBar(!isWindowWide, isBarVertical: toolbarVerticalEdge != nil)
            .columnTitle("Versão \(iteration.number)", isOnPanel: isWindowWide || toolbarVerticalEdge != nil)
            .toolbar {
                if debugEnabled {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink {
                            IterationDebugView(iteration: iteration)
                        } label: {
                            Label("Debug", systemImage: "ant")
                        }
                        // TODO: conditionally disable
                    }
                }
            }
    }
}

/// The score panel and the competencies. The scoring transition builds it up part by part.
struct ResultsContent: View {
    /// The parts on screen.
    struct Reveal: Equatable {
        var isPanelShown = true
        var isTotalLit = true
        var areRowsShown = true

        static let hidden = Reveal(isPanelShown: false, isTotalLit: false, areRowsShown: false)
    }

    static let gridCoordinateSpace = "scorePanel"

    let iteration: EssayIteration
    var reveal = Reveal()
    /// Called with the score grid's frame. In one column, it's measured with the panel in its final position.
    var onGridFrameChange: (CGRect) -> Void = { _ in }

    @Environment(Router.self) private var router
    @Environment(\.isWindowWide) private var isWindowWide

    /// The competency whose levels are beside the panel, or `nil` until the user picks one.
    @State private var selectedCompetency: Int?

    var body: some View {
        Group {
            if isWindowWide {
                twoColumns
            } else {
                singleColumn
            }
        }
    }

    // MARK: One column

    private var singleColumn: some View {
        ScrollView {
            VStack(spacing: 0) {
                panel

                details
                    .modifier(RowsReveal(isShown: reveal.areRowsShown))
            }
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    // MARK: Two columns

    private var twoColumns: some View {
        ArrangementView {
            columnPanel
        } secondary: {
            // Until the score lands, the words are here.
            columnDetails
                .modifier(RowsReveal(isShown: reveal.areRowsShown))
        }
        .coordinateSpace(.named(Self.gridCoordinateSpace))
    }

    /// The panel as tall as the screen, with the total in the middle.
    private var columnPanel: some View {
        VStack(spacing: 10) {
            grid(fillsHeight: true)

            HStack {
                panelLabels
            }
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .opacity(reveal.isTotalLit ? 1 : 0)
        }
        .padding(.bottom, 18)
        .background(.panel)
    }

    private var columnDetails: some View {
        let selected = selectedCompetency ?? iteration.weakestCompetency ?? 0

        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach((iteration.levels ?? []).enumerated(), id: \.offset) { index, level in
                    Button {
                        selectedCompetency = index
                    } label: {
                        CompetencyResultRow(name: Competency.shortNames[index], level: level)
                            .padding(.horizontal, 24)
                            .background(index == selected ? Color.ink.opacity(0.1) : .clear)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(index == selected ? .isSelected : [])

                    Divider()
                        .overlay(.hairline)
                        .padding(.horizontal, 24)
                }

                if let level = iteration.levels?[selected] {
                    CompetencyLevelSummary(index: selected, level: level)
                        .padding(.top, 12)
                }
            }
            .padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    // MARK: Panel

    private var panel: some View {
        VStack(spacing: 10) {
            grid(fillsHeight: false)

            ViewThatFits(in: .horizontal) {
                HStack {
                    panelLabels
                }

                VStack(alignment: .leading, spacing: 4) {
                    panelLabels
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.subheadline)
            .foregroundStyle(.white)
            .readableWidth(padding: 24, alignment: .center)
        }
        .padding(.top, 4)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity)
        .coordinateSpace(.named(Self.gridCoordinateSpace))
        .background(alignment: .bottom) {
            // Reaches past the top of the screen, under the navigation bar, and behind iPhone Duo's side column.
            Color.panel
                .padding(.top, -1_000)
                .ignoresSafeArea(edges: .horizontal)
        }
        .visualEffect { [isShown = reveal.isPanelShown] content, proxy in
            content.offset(y: isShown ? 0 : -proxy.frame(in: .global).maxY)
        }
    }

    private func grid(fillsHeight: Bool) -> some View {
        ScoreGrid(total: iteration.totalScore, isLit: reveal.isTotalLit, fillsHeight: fillsHeight)
            .accessibilityHidden(!reveal.isTotalLit)
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named(Self.gridCoordinateSpace))
            } action: { frame in
                onGridFrameChange(frame)
            }
    }

    @ViewBuilder
    private var panelLabels: some View {
        Text("Nota estimada")
            // The grid's label already says it.
            .accessibilityHidden(true)

        if let comparison = iteration.comparison {
            Spacer(minLength: 12)

            Text(comparison.totalText)
                .fontWeight(.semibold)
        }
    }

    // MARK: Details

    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach((iteration.levels ?? []).enumerated(), id: \.offset) { index, level in
                Button {
                    router.show(.competency(iteration, index: index))
                } label: {
                    CompetencyResultRow(name: Competency.shortNames[index], level: level)
                }
                .buttonStyle(.plain)

                Divider()
                    .overlay(.hairline)
            }

            if let nextStep {
                nextStep
                    .font(.subheadline)
                    .padding(.top, 16)
            }
        }
        .readableWidth(padding: 22)
        .padding(.bottom, 16)
    }

    /// What the next level of the weakest competency asks for, or `nil` for a perfect score.
    private var nextStep: Text? {
        guard let index = iteration.weakestCompetency, let lowest = iteration.levels?[index] else { return nil }

        let title = Text("C\(index + 1), próximo nível: \((lowest + 1) * 40).")
            .fontWeight(.semibold)
            .foregroundStyle(.ink)

        return Text("\(title) \(Competency.competencies[index].levelDescription(lowest + 1))")
    }
}

// MARK: - Subviews

/// A competency's current level and what the next one asks for.
private struct CompetencyLevelSummary: View {
    let index: Int
    let level: Int

    var body: some View {
        VStack(spacing: 0) {
            row(level, status: .current)

            if level < 5 {
                row(level + 1, status: .next)
            }
        }
    }

    private func row(_ level: Int, status: CompetencyLevelRow.Status) -> some View {
        CompetencyLevelRow(
            level: level,
            description: Competency.competencies[index].levelDescription(level),
            status: status
        )
    }
}

/// Fades the parts under the panel in, rising into place.
private struct RowsReveal: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        content
            .opacity(isShown ? 1 : 0)
            .offset(y: isShown ? 0 : 14)
            .animation(.easeOut(duration: 0.45), value: isShown)
    }
}

struct CompetencyResultRow: View {
    let name: String
    let level: Int

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            Text(name)
                .fontWeight(.medium)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 12) {
                LevelDots(level: level)

                Text(level * 40, format: .number)
                    .font(.callout.monospaced().bold())
                    .frame(minWidth: 44, alignment: .trailing)
            }
        }
        .padding(.vertical, 15)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(name): \(level * 40) de 200"))
    }
}

// MARK: - Previews

#Preview(traits: .sampleData, arguments: [[4, 3, 4, 5, 2], [5, 5, 5, 5, 5], [0, 0, 0, 0, 0]]) { levels in
    let iteration = EssayIteration(essay: Essay(topic: Topic.all.first!), date: .now, paragraphs: SampleData.shared.iteration.paragraphs)
    iteration.submissionDate = .now
    iteration.competencyScores = levels.map { CompetencyScore(label: $0, probabilities: []) }

    return NavigationStack {
        ResultsView(iteration: iteration)
    }
}
