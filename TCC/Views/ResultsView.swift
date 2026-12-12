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
    var isFirstPresentation: Bool = false
    
    @State private var selectedCompetencyIndex = 0
    
    @Environment(Router.self) private var router
    
    var body: some View {
        Group {
            VStack {
                ScoreBadgeView(type: .totalLarge, score: iteration.totalScore ?? -1)
                
                HStack {
                    ForEach((iteration.scores ?? [-1, -1, -1, -1, -1]).enumerated(), id: \.offset) { index, cls in
                        Button {
                            withAnimation {
                                selectedCompetencyIndex = index
                            }
                        } label: {
                            ScoreBadgeView(label: "C\(index + 1)", score: cls)
                                .background {
                                    let shouldHighlight = index == selectedCompetencyIndex
                                    
                                    Circle()
                                        .stroke(.enemBlue1, lineWidth: shouldHighlight ? 8 : 0)
                                        .stroke(.background, lineWidth: shouldHighlight ? 3 : 0)
                                        .shadow(radius: shouldHighlight ? 5 : 0)
                                }
                        }
                    }
                }
                
                // FIXME: swiping / changing tabs via buttons
                // FIXME: alignment
                TabView(selection: $selectedCompetencyIndex) {
                    ForEach(Competency.competencies.enumerated(), id: \.offset) { index, competency in
                        Tab(value: index) {
                            ScrollView {
                                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                                    GridRow {
                                        Text("Nível")
                                        Text("Descrição")
                                    }
                                    .fontWeight(.semibold)
                                    
                                    Divider().gridCellColumns(2)
                                    
                                    ForEach(competency.levels, id: \.0) { level in
                                        GridRow {
                                            Text("\(level.0)")
                                            Text(level.1)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                }
                            }
                            .padding()
                        }
                    }
                }
                .ignoresSafeArea(.all)
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxHeight: .infinity)
            }
        }
        .navigationTitle("Resultados")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isFirstPresentation)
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
            
            if isFirstPresentation {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Concluir", systemImage: "checkmark") {
                        router.popToEssay()
                    }
                }
            }
        }
    }
}

#Preview(traits: .sampleData) {
    let iteration = EssayIteration(essay: Essay(topic: Topic.all.first!), date: .now, paragraphs: SampleData.shared.iteration.paragraphs)
    iteration.submissionDate = .now
    iteration.competencyScores = [5, 4, 3, 4, 2].map { CompetencyScore(label: $0, probabilities: []) }

    return NavigationStack {
        ResultsView(iteration: iteration)
    }
}
