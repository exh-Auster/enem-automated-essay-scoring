//
//  SchemaV3.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import SwiftData

/// `SchemaV2` plus each essay's topic ID and each iteration's scores as one value, which the migration to
/// `SchemaV4` copies from the properties they replace.
///
/// It exists only for the migration, which can't read the old values and write the new ones in a single version.
enum SchemaV3: VersionedSchema {
    static let versionIdentifier = Schema.Version(3, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Topic.self, Essay.self, EssayIteration.self]
    }

    @Model
    nonisolated final class Topic {
        var title: String = ""
        var source: String?
        var essays: [Essay]? = []
        var stimulusTexts: [[String: String]] = []

        init() {}
    }

    @Model
    nonisolated final class Essay {
        var topic: Topic?
        var topicID: String = ""
        var iterations: [EssayIteration]? = []
        var creationDate: Date? = Date.now
        var maxIterations = 0

        init() {}
    }

    @Model
    nonisolated final class EssayIteration {
        var essay: Essay?
        var creationDate: Date = Date.now
        var submissionDate: Date?
        var paragraphs: [String] = []
        var numericID: Int = 0
        var c1Class: Int?
        var c1Probs: [Double]?
        var c2Class: Int?
        var c2Probs: [Double]?
        var c3Class: Int?
        var c3Probs: [Double]?
        var c4Class: Int?
        var c4Probs: [Double]?
        var c5Class: Int?
        var c5Probs: [Double]?
        var competencyScores: [CompetencyScore] = []

        init() {}
    }
}
