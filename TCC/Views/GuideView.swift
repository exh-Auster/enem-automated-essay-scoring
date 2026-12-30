//
//  GuideView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 21/10/25.
//

import SwiftData
import SwiftUI
import WebKit

struct GuideView: View {
    @Query(sort: \EssayIteration.submissionDate, order: .reverse) private var iterations: [EssayIteration]

    @State private var selectedDocument: GuideDocument?

    var body: some View {
        let latest = iterations.first { $0.levels != nil }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    GuideCard(iteration: latest)
                        .readableWidth(padding: 20)

                    competencies(levels: latest?.levels)
                        .readableWidth(padding: 20)

                    essays

                    handbook
                        .readableWidth(padding: 20)
                }
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(.paper)
            .navigationTitle("Guia")
        }
        .sheet(item: $selectedDocument) { document in
            GuideDocumentView(url: document.url)
        }
    }

    private func competencies(levels: [Int]?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GuideSectionTitle("As cinco competências")

            ForEach(Competency.names.enumerated(), id: \.offset) { index, name in
                NavigationLink {
                    CompetencyRulerView(index: index, levels: levels)
                } label: {
                    GuideCompetencyRow(name: name, level: levels?[index])
                }
                .buttonStyle(.plain)

                if index < Competency.names.count - 1 {
                    Divider()
                        .overlay(.hairline)
                }
            }
        }
    }

    private var essays: some View {
        VStack(alignment: .leading, spacing: 14) {
            GuideSectionTitle("Redações comentadas")
                .readableWidth(padding: 20)

            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(GuideContent.essayExamplePages.enumerated(), id: \.offset) { index, page in
                        Button {
                            selectedDocument = GuideContent.url(forPage: page).map(GuideDocument.init)
                        } label: {
                            DotNumber(number: index + 1)
                                .padding(11)
                                .frame(width: 84, height: 84)
                                .background(.tile, in: .rect(cornerRadius: 20))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 20)
                                        .strokeBorder(.hairline)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Redação \(index + 1)"))
                    }
                }
            }
            .readableContentMargins(minimum: 20)
            .scrollIndicators(.hidden)
        }
    }

    private var handbook: some View {
        Button {
            selectedDocument = GuideContent.url.map(GuideDocument.init)
        } label: {
            VStack(spacing: 16) {
                Divider()
                    .overlay(.hairline)

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cartilha do Participante")
                            .fontWeight(.semibold)

                        Text("As regras e orientações oficiais da redação do Enem, em PDF.")
                            .font(.subheadline)
                            .foregroundStyle(.textSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "chevron.forward")
                        .font(.footnote.bold())
                        .foregroundStyle(.textSecondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.bottom, 16)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Documents

/// A page of the Cartilha, or all of it.
private struct GuideDocument: Identifiable {
    let url: URL

    var id: URL { url }
}

private struct GuideDocumentView: View {
    let url: URL

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            WebView(url: url)
                .toolbar {
                    Button(role: .close) { dismiss() }
                }
        }
    }
}

// MARK: - Subviews

private struct GuideSectionTitle: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
    }
}

/// Where to start: the weakest competency of the last scored version, or how the score works while there is none.
private struct GuideCard: View {
    let iteration: EssayIteration?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if let iteration, let index = iteration.weakestCompetency, let level = iteration.levels?[index] {
            NavigationLink {
                CompetencyRulerView(index: index, levels: iteration.levels)
            } label: {
                card {
                    weakest(name: Competency.names[index], level: level)
                }
            }
            .buttonStyle(.plain)
        } else {
            card {
                if iteration?.totalScore == 1000 {
                    matrix(
                        title: "Nota 1000!",
                        text: "Sua última redação chegou ao nível máximo nas cinco competências. Parabéns!"
                    )
                } else {
                    matrix(
                        title: "Nota máxima: 1000",
                        text: "São cinco competências, de 0 a 200 pontos cada."
                    )
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func card(@ViewBuilder content: () -> some View) -> some View {
        content()
            .foregroundStyle(.white)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(22)
            .background(.panel, in: .rect(cornerRadius: 26))
            .contentShape(.rect(cornerRadius: 26))
    }

    private func weakest(name: String, level: Int) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Comece por aqui")
                    .font(.subheadline)

                Text(name)
                    .font(.title2.bold())
            }

            LevelDots(
                level: level,
                diameter: 20,
                spacing: 12,
                litColor: .onPanel,
                unlitColor: .onPanel.opacity(0.6)
            )

            Text("Foi sua competência mais baixa na última redação. Veja o que muda de \(level * 40) para \((level + 1) * 40).")
                .font(.subheadline)
        }
    }

    private func matrix(title: LocalizedStringKey, text: LocalizedStringKey) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(spacing: 20))

        return layout {
            ScoreMatrix(levels: [5, 5, 5, 5, 5], pitch: 22, diameter: 16, litColor: .onPanel)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.title2.bold())

                Text(text)
                    .font(.subheadline)
            }
        }
    }
}

private struct GuideCompetencyRow: View {
    let name: String
    /// The level in the last scored version, or `nil` without a score.
    let level: Int?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Only the dots go under the name. The chevron stays beside it.
        let layout = dynamicTypeSize.isAccessibilitySize && level != nil
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            Text(name)
                .fontWeight(.medium)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let level {
                LevelDots(level: level)
            } else {
                Image(systemName: "chevron.forward")
                    .font(.footnote.bold())
                    .foregroundStyle(.textSecondary)
            }
        }
        .padding(.vertical, 15)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(level.map { Text("\(name): \($0 * 40) de 200") } ?? Text(name))
    }
}

// MARK: - Previews

#Preview(traits: .sampleData) {
    GuideView()
}

#Preview("Card", arguments: [[4, 3, 4, 5, 2], [5, 5, 5, 5, 5], []]) { levels in
    let iteration = EssayIteration(date: .now)
    iteration.competencyScores = levels.map { CompetencyScore(label: $0, probabilities: []) }

    return NavigationStack {
        GuideCard(iteration: levels.isEmpty ? nil : iteration)
            .padding()
    }
}
