//
//  IterationReviewView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 13/08/25.
//

import OSLog
import SwiftUI
import TipKit

struct IterationReviewView: View {
    @AppStorage("debugEnabled") var debugEnabled = false
    
    @Environment(ScoringService.self) private var scoringService
    @Environment(CompetencyModelStore.self) private var modelStore
    
    @Bindable var iteration: EssayIteration
    
    @State private var isLoading = false
    @State private var scoringErrorMessage: String?
    
    @Environment(Router.self) private var router
    
    let modelLoadingTip = ModelLoadingTip()
    
    /// - Parameter isLoading: Whether the view starts out scoring. Only previews pass `true`, to show the banner.
    init(iteration: EssayIteration, isLoading: Bool = false) {
        self.iteration = iteration
        _isLoading = State(initialValue: isLoading)
    }
    
    var body: some View {
        ScrollView {
            Text(iteration.fullText)
                .navigationTitle("Revisão")
                .navigationBarTitleDisplayMode(.inline)
                .fontDesign(.serif)
                .padding()
        }
        .safeAreaInset(edge: .bottom) {
            if isLoading {
                ModelPreparationBanner(phase: modelStore.phase)
            }
        }
        .animation(.default, value: modelStore.phase)
        .toolbar {
            if debugEnabled {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        IterationDebugView(iteration: iteration)
                    } label: {
                        Label("Debug", systemImage: "ant")
                    }
                    // TODO: conditionally disable
                }
            }
            
            ToolbarItem(placement: .confirmationAction) {
                Button(action: submit) {
                    if isLoading {
                        ProgressView()
                            .popoverTip(modelLoadingTip, arrowEdge: .top)
                    } else {
                        Label("Enviar", systemImage: "arrow.up")
                    }
                }
                .disabled(isLoading)
            }
        }
        .alert("Não foi possível avaliar a redação", item: $scoringErrorMessage) { _ in
            Button("Tentar novamente", action: submit)
            Button("Cancelar", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }
    
    private func submit() {
        Task {
            await rateEssay()
        }
    }
    
    private func rateEssay() async {
        guard !isLoading else { return }
        
        ModelLoadingTip.modelsLoading = !scoringService.isReady
        isLoading = true
        
        defer { isLoading = false }
        
        do {
            iteration.record(try await scoringService.score(iteration))
        } catch {
            Logger.mlPipeline.error("Failed to score iteration: \(error.localizedDescription, privacy: .public)")
            ModelLoadingTip.modelsLoading = false
            scoringErrorMessage = error.localizedDescription
            return
        }
        
        if ModelLoadingTip.modelsLoading {
            ModelLoadingTip.modelsLoading = false
            
            try? await Task.sleep(for: .milliseconds(300))
        }
        
        iteration.submissionDate = .now
        router.show(.submittedResults(iteration))
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        IterationReviewView(iteration: SampleData.shared.iteration)
    }
    .environment(ScoringService.preview)
    .environment(CompetencyModelStore.preview)
    .environment(Router())
}

#Preview("Downloading Models") {
    NavigationStack {
        IterationReviewView(iteration: SampleData.shared.iteration, isLoading: true)
    }
    .environment(ScoringService.preview)
    .environment(CompetencyModelStore(phase: .downloading(fractionCompleted: 0.42)))
    .environment(Router())
}

#Preview("Compiling Models") {
    NavigationStack {
        IterationReviewView(iteration: SampleData.shared.iteration, isLoading: true)
    }
    .environment(ScoringService.preview)
    .environment(CompetencyModelStore(phase: .compiling))
    .environment(Router())
}
