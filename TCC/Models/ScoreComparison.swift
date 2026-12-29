//
//  ScoreComparison.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import Foundation

/// How a version's levels changed since the version before it.
struct ScoreComparison {
    /// The levels (0...5) of competencies 1 to 5.
    let levels: [Int]
    let previousLevels: [Int]
    let previousNumber: Int

    /// The difference in points.
    var totalText: String {
        let points = (levels.reduce(0, +) - previousLevels.reduce(0, +)) * 40

        return switch points {
        case 0: "Mesma nota da versão \(previousNumber)"
        case ..<0: "−\(-points) desde a versão \(previousNumber)"
        default: "+\(points) desde a versão \(previousNumber)"
        }
    }

    /// Which competencies changed.
    func changesText(inVersion number: Int) -> String {
        let changes = zip(levels, previousLevels).map { $0 - $1 }
        let gains = changes.indices.filter { changes[$0] > 0 }
        let drops = changes.indices.filter { changes[$0] < 0 }

        switch (gains.isEmpty, drops.isEmpty) {
        case (true, true):
            return "Nenhuma competência mudou de nível na versão \(number)."
        case (false, true):
            let amount = gains.allSatisfy { changes[$0] == 1 } ? "um nível" : "de nível"
            return "\(names(gains)) \(gains.count == 1 ? "subiu" : "subiram") \(amount) na versão \(number)."
        case (true, false):
            let amount = drops.allSatisfy { changes[$0] == -1 } ? "um nível" : "de nível"
            return "\(names(drops)) \(drops.count == 1 ? "caiu" : "caíram") \(amount) na versão \(number)."
        case (false, false):
            return "Subiu na versão \(number): \(names(gains)). Caiu: \(names(drops))."
        }
    }

    private func names(_ indices: [Int]) -> String {
        indices
            .map { "C\($0 + 1)" }
            .formatted(.list(type: .and).locale(Locale(identifier: "pt_BR")))
    }
}

extension EssayIteration {
    /// The levels (0...5) of competencies 1 to 5, or `nil` until the iteration is scored.
    var levels: [Int]? {
        scores == nil ? nil : competencyScores.map(\.label)
    }

    /// The change since the previous iteration, or `nil` if either has no score.
    var comparison: ScoreComparison? {
        guard let levels, let previousIteration, let previousLevels = previousIteration.levels else { return nil }

        return ScoreComparison(levels: levels, previousLevels: previousLevels, previousNumber: previousIteration.number)
    }

    /// The position (0...4) of the competency with the lowest level, the first one on a tie, or `nil` without a score
    /// or when every level is the highest.
    var weakestCompetency: Int? {
        guard let levels, let lowest = levels.min(), lowest < 5 else { return nil }

        return levels.firstIndex(of: lowest)
    }
}

extension Essay {
    /// The newest iteration with a score.
    var latestScoredIteration: EssayIteration? {
        sortedIterations.last { $0.levels != nil }
    }
}
