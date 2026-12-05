//
//  CompetencyScore.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

/// The predicted class and class probabilities for one competency.
struct CompetencyScore: Equatable {
    let label: Int
    let probabilities: [Double]
}
