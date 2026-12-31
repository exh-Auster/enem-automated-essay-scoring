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

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 20))

        layout {
            if iteration.isCompleted {
                ScoreMatrix(levels: iteration.levels, pitch: 12, diameter: 9.5)
            } else {
                ScoreMatrix(levels: nil, pitch: 12, diameter: 9.5)
                    .popoverTip(pendingScoreTip, arrowEdge: .top)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Versão \(iteration.number)")
                    .fontWeight(.medium)

                Group {
                    if let submissionDate = iteration.submissionDate {
                        Text(submissionDate, format: .dateTime.day().month(.wide))
                    } else {
                        Text("Rascunho")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if iteration.isCompleted, let total = iteration.totalScore {
                Text(total, format: .number.grouping(.never))
                    .font(.title3.monospaced().bold())
                    .foregroundStyle(.ink)
                    .accessibilityLabel(Text("Nota estimada: \(total) de 1000"))
            }
        }
        .accessibilityElement(children: .combine)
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
        .navigationTitle("Versões")
        .navigationSubtitle(Topic.all.first!.title)
    }
}
