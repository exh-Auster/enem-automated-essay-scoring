//
//  IterationRow.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import SwiftUI
import TipKit

struct IterationRow: View {
    let iteration: EssayIteration
    
    let pendingScoreTip = PendingScoreTip()
    
    var creationDate: String {
        iteration.creationDate.formatted(date: .numeric, time: .omitted)
    }
    
    var submissionDate: String? {
        iteration.submissionDate?.formatted(date: .numeric, time: .omitted)
    }
    
    var body: some View {
        HStack {
            // TODO: creation date vs. submission date
            VStack(alignment: .leading) {
                Text(creationDate + ((submissionDate != nil) ? " ~ \(submissionDate ?? "")" : ""))
                    .textScale(.secondary)
                    .textCase(.uppercase)
                    .fontWeight(.light)
                    .foregroundStyle(.secondary)
                
                Text("Iteração \(iteration.number)")
            }
            
            Spacer()
            
            ScoreBadgeView(type: iteration.isCompleted ? .totalSmall : .pending, score: iteration.totalScore ?? -1)
                .popoverTip(pendingScoreTip, arrowEdge: .top)
        }
    }
}

// MARK: - Previews

#Preview {
    let essay = Essay(topic: Topic.all.first!)
    
    let scored = EssayIteration(essay: essay, date: .now.addingTimeInterval(-86_400), paragraphs: ["IterationRow test"])
    scored.submissionDate = .now
    scored.competencyScores = (0..<5).map { CompetencyScore(label: 4 - $0 % 2, probabilities: []) }
    
    let inProgress = EssayIteration(essay: essay, date: .now, paragraphs: ["IterationRow test"])
    
    essay.iterations = [scored, inProgress]
    
    return NavigationStack {
        List([inProgress, scored]) { iteration in
            NavigationLink(value: iteration.number) {
                IterationRow(iteration: iteration)
            }
        }
        .navigationTitle("Iterations")
        .navigationSubtitle(Topic.all.first!.title)
    }
}
