//
//  EssayScores.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

/// Results for all five competencies.
nonisolated struct EssayScores: Equatable, Sendable {
    let c1: CompetencyScore
    let c2: CompetencyScore
    let c3: CompetencyScore
    let c4: CompetencyScore
    let c5: CompetencyScore
}
