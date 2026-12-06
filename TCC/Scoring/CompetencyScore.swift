//
//  CompetencyScore.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

/// The predicted class and class probabilities for one competency.
///
/// `EssayIteration` stores these, so renaming or removing a property needs a migration.
nonisolated struct CompetencyScore: Codable, Equatable, Sendable {
    /// The predicted class, from 0 to 5.
    let label: Int
    let probabilities: [Double]

    /// The points for the predicted class, from 0 to 200.
    var points: Int {
        label * 40
    }
}
