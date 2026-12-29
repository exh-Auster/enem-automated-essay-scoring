//
//  EssayListView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 29/07/25.
//

import SwiftData
import SwiftUI

struct EssayListView: View {
    @Environment(\.modelContext) var modelContext
    @Environment(\.isWindowWide) private var isWindowWide
    @Environment(Router.self) private var router
    @Query(sort: \Essay.creationDate, order: .reverse, animation: .bouncy) var essays: [Essay] // FIXME: sorting criteria
    
    @State private var showingCreateEssaySheet = false
    @State private var isShowingSettings = false
    @State private var listWidth: CGFloat = 0
    
    var body: some View {
        @Bindable var router = router
        
        Group {
            if essays.isEmpty {
                EmptyEssayList {
                    showingCreateEssaySheet = true
                }
            } else {
                List(selection: $router.selectedEssay) {
                    ForEach(essays) { essay in
                        NavigationLink(value: essay) {
                            EssayRow(essay: essay)
                                // A focused selection would turn the text white, but its background is a light tint.
                                .foregroundStyle(Color.primary)
                        }
                        .navigationLinkIndicatorVisibility(.hidden)
                        .listRowBackground(isWindowWide && essay == router.selectedEssay ? Color.ink.opacity(0.1) : .clear)
                        .listRowSeparatorTint(.hairline)
                        .readableListRow(in: listWidth, minimum: 20, top: 18, bottom: 18)
                    }
                    .onDelete(perform: deleteEssays)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { listWidth = $0 }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.paper)
        .overlay(alignment: .trailing) {
            if isWindowWide {
                Rectangle()
                    .fill(.hairline)
                    .frame(width: 1)
                    .ignoresSafeArea()
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Configurações", systemImage: "gear") {
                    isShowingSettings = true
                }
            }
            
            ToolbarSpacer(placement: .topBarTrailing)
            
            ToolbarItem(placement: .topBarTrailing) {
                Button("Nova redação", systemImage: "plus") {
                    showingCreateEssaySheet = true
                }
                .buttonStyle(.glassProminent)
                .tint(.panel)
            }
        }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack {
                SettingsView()
            }
        }
        .navigationTitle("Redações")
        .sheet(isPresented: $showingCreateEssaySheet) {
            NavigationStack {
                CreateEssayView()
            }
        }
    }
    
    private func deleteEssays(at indexSet: IndexSet) {
        for index in indexSet {
            let essay = essays[index]
            modelContext.delete(essay)
        }
        
        try? modelContext.save()
    }
}

// MARK: - Subviews

struct EssayRow: View {
    let essay: Essay

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let latest = essay.latestScoredIteration

        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 18))

        layout {
            ScoreMatrix(levels: latest?.levels)

            VStack(alignment: .leading, spacing: 5) {
                if let topic = essay.topic {
                    Text(topic.title)
                        .fontWeight(.medium)

                    Text("\(topic.source), \(versionsText)")
                        .font(.subheadline)
                        .foregroundStyle(.textSecondary)
                } else {
                    Text("Tema indisponível nesta versão do app")
                        .foregroundStyle(.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let total = latest?.totalScore {
                Text(total, format: .number.grouping(.never))
                    .font(.title3.monospaced().bold())
                    .foregroundStyle(.ink)
                    .accessibilityLabel(Text("Nota estimada: \(total) de 1000"))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var versionsText: String {
        let count = essay.iterations?.count ?? 0

        // TODO: use string catalogs for pluralization
        return if count == 0 {
            "sem versões"
        } else if essay.latestScoredIteration == nil {
            "rascunho"
        } else {
            "\(count) \(count != 1 ? "versões" : "versão")"
        }
    }
}

/// A sheet of unlit dots with a blinking cursor, for the list without essays.
private struct EmptyEssayList: View {
    let chooseTopic: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let rows = 14
    private let pitch: CGFloat = 20

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                dotSheet
                    .padding(.top, 12)
                    .padding(.bottom, 36)

                Text("Nenhuma redação ainda")
                    .font(.title2.bold())

                Text("Escolha um tema do Enem e comece a escrever.")
                    .foregroundStyle(.textSecondary)
                    .padding(.top, 8)

                Button("Escolher tema", action: chooseTopic)
                    .fontWeight(.semibold)
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.panel)
                    .controlSize(.extraLarge)
                    .padding(.top, 22)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var dotSheet: some View {
        Canvas { context, size in
            let columns = max(Int((size.width - 14) / pitch) + 1, 1)
            // Spreads the columns over the whole width.
            let columnPitch = (size.width - 14) / CGFloat(max(columns - 1, 1))
            var unlit = Path()

            for index in 1..<(columns * rows) {
                unlit.addDot(
                    at: CGPoint(
                        x: 7 + CGFloat(index % columns) * columnPitch,
                        y: 7 + CGFloat(index / columns) * pitch
                    ),
                    diameter: 4.5
                )
            }

            context.fill(unlit, with: .color(.unlitDot))
        }
        .overlay(alignment: .topLeading) {
            Circle()
                .fill(.ink)
                .frame(width: 14, height: 14)
                .phaseAnimator(reduceMotion ? [1] : [1, 0.15]) { cursor, opacity in
                    cursor.opacity(opacity)
                } animation: { _ in
                    .easeInOut(duration: 1)
                }
        }
        .frame(height: CGFloat(rows - 1) * pitch + 14)
        .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview(traits: .sampleData) {
    NavigationStack {
        EssayListView()
    }
}
