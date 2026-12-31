//
//  IterationListView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 29/07/25.
//

import SwiftUI
import SwiftData

struct IterationListView: View {
    @Environment(\.modelContext) var modelContext
    @Bindable var essay: Essay
    
    @Environment(Router.self) private var router
    
    @State private var isShowingStimulusTextsSheet = false
    @State private var listWidth: CGFloat = 0
    
    var body: some View {
        Group {
            if let iterations = essay.iterations, iterations.isEmpty {
                ContentUnavailableView {
                    Label("Escreva sua primeira versão", systemImage: "text.badge.plus")
                } description: {
                    Text("Você pode ter apenas uma versão em andamento para cada tema de redação. Após o envio e a avaliação, você poderá começar uma nova versão.")
                } actions: {
                    Button("Começar a escrever") {
                        withAnimation {
                            addIteration()
                        }
                    }
                    .fontWeight(.semibold)
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.panel)
                    .controlSize(.extraLarge)
                }
            } else {
                let iterations = Array(essay.sortedIterations.reversed())

                List {
                    EssayProgressHeader(essay: essay)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden, edges: .top)
                        .listRowSeparatorTint(.hairline)
                        .readableListRow(in: listWidth, minimum: 22, top: 12, bottom: 22)

                    ForEach(iterations) { iteration in
                        NavigationLink(value: Route.iteration(iteration)) {
                            IterationRow(iteration: iteration)
                        }
                        .navigationLinkIndicatorVisibility(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(.hairline)
                        .readableListRow(in: listWidth, minimum: 22, top: 14, bottom: 14)
                        .deleteDisabled(!iteration.isCompleted)
                    }
                    .onDelete { offsets in
                        delete(offsets.map { iterations[$0] })
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { listWidth = $0 }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.paper)
        .navigationTitle("Versões")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem {
                Button {
                    isShowingStimulusTextsSheet = true
                } label: {
                    Label("Textos Motivadores", systemImage: "info.circle")
                }
            }
            
            ToolbarSpacer()
            
            ToolbarItem {
                Button("Nova versão", systemImage: "plus") {
                    withAnimation {
                        addIteration()
                    }
                }
                .disabled(!essay.canAddIteration)
            }
        }
        .sheet(isPresented: $isShowingStimulusTextsSheet) {
            StimulusTextsView(stimulusTexts: essay.topic?.stimulusTexts ?? [])
        }
    }
    
    private func addIteration() {
        guard let iteration = essay.addIteration() else { return }
        
        try? modelContext.save()
        
        router.show(.iteration(iteration))
    }
    
    private func delete(_ iterations: [EssayIteration]) {
        for iteration in iterations {
            modelContext.delete(iteration)
        }
        
        try? modelContext.save()
    }
}

// MARK: - Subviews

/// The topic, and the totals of the latest scored versions as rows of dots.
private struct EssayProgressHeader: View {
    let essay: Essay

    var body: some View {
        // The list below has every version.
        let scored = essay.sortedIterations.filter { $0.totalScore != nil }.suffix(3)
        let latest = scored.last

        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 8) {
                Text(essay.topic?.title ?? "")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)

                if let topic = essay.topic {
                    Text(topic.source)
                        .font(.callout)
                        .foregroundStyle(.textSecondary)
                }
            }

            if let latest {
                VStack(alignment: .leading, spacing: 13) {
                    ForEach(scored) { iteration in
                        TotalLine(iteration: iteration, isLatest: iteration == latest)
                    }
                }

                if let comparison = latest.comparison {
                    Text(comparison.changesText(inVersion: latest.number))
                        .font(.callout)
                        .foregroundStyle(.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A version's number, its total as dots and the total itself.
private struct TotalLine: View {
    let iteration: EssayIteration
    let isLatest: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var numberWidth: CGFloat = 26

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 6) {
                    HStack {
                        number
                        Spacer()
                        totalText
                    }

                    dots
                }
            } else {
                HStack(spacing: 8) {
                    number
                        .frame(width: numberWidth, alignment: .leading)

                    dots

                    // Every line reserves the widest total, so the dots line up.
                    Text(verbatim: "1000")
                        .font(totalFont)
                        .hidden()
                        .overlay(alignment: .trailing) { totalText }
                }
            }
        }
        .lineLimit(1)
        .accessibilityElement()
        .accessibilityLabel(Text("Versão \(iteration.number): \(total) de 1000"))
    }

    private var total: Int { iteration.totalScore ?? 0 }

    private var totalFont: Font { .callout.monospaced().bold() }

    private var number: some View {
        Text(verbatim: "v\(iteration.number)")
            .font(.subheadline)
            .foregroundStyle(.textSecondary)
    }

    private var dots: some View {
        TotalDots(total: total, litColor: isLatest ? .ink : .ink.opacity(0.7))
    }

    private var totalText: some View {
        Text(verbatim: "\(total)")
            .font(totalFont)
            .foregroundStyle(isLatest ? Color.ink : .textSecondary)
    }
}

// MARK: - Previews

#Preview(traits: .sampleData, arguments: PreviewContent.allCases) { content in
    let essay = Essay(topic: Topic.all.first!)
    
    // Five scored iterations and one in progress.
    if content == .populated {
        essay.iterations = (0..<6).map { index in
            let iteration = EssayIteration(
                essay: essay,
                date: .now.addingTimeInterval(Double(index - 6) * 86_400),
                paragraphs: ["IterationRow test"]
            )
            
            if index < 5 {
                iteration.submissionDate = iteration.creationDate.addingTimeInterval(3_600)
                iteration.competencyScores = (0..<5).map { competency in
                    CompetencyScore(label: (index + competency) % 6, probabilities: [])
                }
            }
            
            return iteration
        }
    }
    
    return NavigationStack {
        IterationListView(essay: essay)
    }
}
