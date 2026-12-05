//
//  SchemaV2.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import SwiftData

/// The models with the optional relationships and default values that CloudKit requires.
enum SchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Topic.self, Essay.self, EssayIteration.self]
    }

    @Model
    final class Topic {
        var title: String = ""
        var source: String?
        var essays: [Essay]? = []
        var stimulusTexts: [[String: String]] = []

        init() {}
    }

    @Model
    final class Essay {
        var topic: Topic?
        var iterations: [EssayIteration]? = []
        var creationDate: Date? = Date.now
        var maxIterations = 0

        init() {}
    }

    @Model
    final class EssayIteration {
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

        init() {}
    }
}
