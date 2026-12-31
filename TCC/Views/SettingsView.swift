//
//  SettingsView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 17/09/25.
//

import OSLog
import SwiftUI

struct SettingsView: View {
    @AppStorage("debugEnabled") var debugEnabled = false
    @AppStorage("needsOnboarding") var needsOnboarding = true
    
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(ScoringService.self) private var scoringService
    @Environment(CompetencyModelStore.self) private var modelStore
    
    @State private var debugToggleVisible = false
    @State private var isConfirmingModelRemoval = false
    
    var body: some View {
        List {
            Section {
                NavigationLink {
                    ModelsDetailView()
                } label: {
                    Label("Informações", systemImage: "info.circle")
                }
            } footer: {
                Text("Detalhes e métricas dos modelos de Avaliação Automática de Redação.")
            }
            
            Section {
                LabeledContent {
                    Group {
                        switch modelStore.phase {
                        case .ready:
                            if scoringService.isRemovingModels {
                                ProgressView()
                            } else {
                                Button("Remover Modelos", systemImage: "trash", role: .destructive) {
                                    isConfirmingModelRemoval = true
                                }
                            }
                        case .notDownloaded:
                            Button("Baixar Modelos", systemImage: "arrow.down.circle") {
                                Task { await scoringService.load() }
                            }
                        case .downloading(let fractionCompleted):
                            ProgressView(value: fractionCompleted)
                                .progressViewStyle(RingProgressViewStyle())
                        case .compiling:
                            ProgressView()
                        case .unknown:
                            EmptyView()
                        }
                    }
                    .labelStyle(.iconOnly)
                } label: {
                    Label {
                        Text("Modelos de Avaliação")
                        if !modelStatus.isEmpty {
                            Text(modelStatus)
                        }
                    } icon: {
                        Image(systemName: "gearshape.2")
                    }
                }
            } footer: {
                Text("Os modelos ocupam cerca de 2 GB e são necessários para avaliar redações. Se você removê-los, eles serão baixados novamente na próxima avaliação.")
            }
            .confirmationDialog(
                "Remover os modelos de avaliação?",
                isPresented: $isConfirmingModelRemoval,
                titleVisibility: .visible
            ) {
                Button("Remover Modelos", role: .destructive, action: removeModels)
            } message: {
                Text("Suas redações e notas não serão apagadas.")
            }
            
            Section {
                Button("Refazer Introdução", systemImage: "arrow.counterclockwise") {
                    needsOnboarding = true
                }
                // On the gray cells of dark mode, ink text is under 4.5:1.
                .tint(colorScheme == .dark ? Color.ink.mix(with: .white, by: 0.2) : nil)
            }
            
            if debugToggleVisible || debugEnabled {
                Section {
                    Toggle(isOn: $debugEnabled.animation()) {
                        Label("Habilitar Debug", systemImage: "ant")
                    }
                } footer: {
                    Text("Habilita telas de debug e exibe estatísticas adicionais, como número de tokens.")
                }
                
                Section {
                    NavigationLink {
                        LogView()
                    } label: {
                        Label("Logs", systemImage: "doc.text.magnifyingglass")
                    }

                }
            }
        }
        .navigationTitle("Configurações")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Fechar", systemImage: "xmark") {
                    dismiss()
                }
            }
        }
        .onTapGesture(count: 5) {
            withAnimation {
                debugToggleVisible = true
            }
        }
        .sensoryFeedback(.selection, trigger: debugToggleVisible)
        .task {
            await modelStore.refresh()
        }
    }
    
    private var modelStatus: String {
        switch modelStore.phase {
        case .unknown: ""
        case .notDownloaded: "Não baixados"
        case .downloading(let fractionCompleted): "Baixando · \(fractionCompleted.formatted(.percent.precision(.fractionLength(0))))"
        case .compiling: "Preparando…"
        case .ready:
            if let diskUsage = modelStore.diskUsage {
                "Baixados · \(diskUsage.formatted(.byteCount(style: .file)))"
            } else {
                "Baixados"
            }
        }
    }
    
    private func removeModels() {
        // Not tied to the view, so removal finishes if Settings closes.
        Task {
            do {
                try await scoringService.removeModels(using: modelStore.remove)
            } catch {
                Logger.mlPipeline.error("Failed to remove the models: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}

/// Draws determinate progress as a ring.
private struct RingProgressViewStyle: ProgressViewStyle {
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 20

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            Circle()
                .stroke(.quaternary, lineWidth: 3)

            Circle()
                .trim(from: 0, to: configuration.fractionCompleted ?? 0)
                .stroke(.tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: diameter, height: diameter)
        .animation(.linear, value: configuration.fractionCompleted)
    }
}

#Preview(traits: .sampleData, arguments: [
    CompetencyModelStore.Phase.notDownloaded,
    .downloading(fractionCompleted: 0.12),
    .compiling,
    .ready,
]) { phase in
    NavigationStack {
        SettingsView()
    }
    .environment(CompetencyModelStore(phase: phase, diskUsage: phase == .ready ? 2_150_000_000 : nil))
}
