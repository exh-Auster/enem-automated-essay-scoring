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
    
    @Bindable var iteration: EssayIteration
    
    @State private var isLoading = false
    @State private var isSubmitted = false
    @State private var scoringErrorMessage: String?
    
    @Binding var path: NavigationPath
    
    let modelLoadingTip = ModelLoadingTip()
    
    var body: some View {
        ScrollView {
            Text(iteration.fullText)
                .navigationTitle("Revisão")
                .navigationBarTitleDisplayMode(.inline)
                .fontDesign(.serif)
                .padding()
        }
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
            }
        }
        .navigationDestination(isPresented: $isSubmitted) {
            ResultsView(iteration: iteration, isFirstPresentation: true, path: $path)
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
        isSubmitted = true
    }
}

// MARK: - Previews

#Preview {
    @Previewable @State var path = NavigationPath()
    
    NavigationStack {
        IterationReviewView(iteration: SampleData.shared.iteration, path: $path)
    }
    .environment(ScoringService.preview)
}
