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
    
    var body: some View {
        Group {
            if let iterations = essay.iterations, iterations.isEmpty {
                ContentUnavailableView {
                    Label("Adicione sua primeira iteração", systemImage: "text.badge.plus")
                } description: {
                    Text("Você pode ter apenas uma iteração em andamento para cada tema de redação. Após a submissão e avaliação, você poderá iniciar uma nova iteração.")
                } actions: {
                    Button {
                        withAnimation {
                            addIteration()
                        }
                    } label: {
                        Label("Adicionar iteração", systemImage: "plus")
                    }
                    .buttonStyle(.glassProminent)
                }
            } else {
                List {
                    let iterations = essay.sortedIterations
                    let inProgress = iterations.filter { !$0.isCompleted }
                    let completed = iterations.filter(\.isCompleted)
                    
                    if !inProgress.isEmpty {
                        Section("Em progresso") {
                            ForEach(inProgress) { iteration in
                                NavigationLink(value: Route.iteration(iteration)) {
                                    IterationRow(iteration: iteration)
                                }
                            }
                        }
                    }
                    
                    if !completed.isEmpty {
                        Section("Avaliadas") {
                            ForEach(completed) { iteration in
                                NavigationLink(value: Route.iteration(iteration)) {
                                    IterationRow(iteration: iteration)
                                }
                            }
                            .onDelete { offsets in
                                delete(offsets.map { completed[$0] })
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Iterações")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .top) {
            EssayHeader(title: essay.topic?.title ?? "")
        }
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
                Button("Nova iteração", systemImage: "plus") {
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

#Preview(traits: .sampleData, arguments: PreviewContent.allCases) { content in
    let essay = Essay(topic: Topic.all.first!)
    
    // Five scored iterations and one in progress, so both sections show.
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
