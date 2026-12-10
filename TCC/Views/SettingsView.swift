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
                    Text(modelStatus)
                } label: {
                    Label("Modelos de Avaliação", systemImage: "cpu")
                }

                switch modelStore.phase {
                case .ready:
                    Button("Remover Modelos", systemImage: "trash", role: .destructive) {
                        isConfirmingModelRemoval = true
                    }
                    .disabled(scoringService.isLoading)
                case .notDownloaded:
                    Button("Baixar Modelos", systemImage: "arrow.down.circle") {
                        Task { await scoringService.load() }
                    }
                case .unknown, .downloading, .compiling:
                    EmptyView()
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
        case .downloading(let fractionCompleted): "Baixando \(fractionCompleted.formatted(.percent.precision(.fractionLength(0))))"
        case .compiling: "Preparando…"
        case .ready: "Baixados"
        }
    }
    
    private func removeModels() {
        scoringService.unload()
        
        Task {
            do {
                try await modelStore.remove()
            } catch {
                Logger.mlPipeline.error("Failed to remove the models: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(ScoringService.preview)
    .environment(CompetencyModelStore.preview)
}
