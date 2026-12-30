//
//  SchemaV1.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation
import SwiftData

/// The models of versions 1.0 and 1.1, before CloudKit sync.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Topic.self, Essay.self, EssayIteration.self]
    }

    @Model
    nonisolated final class Topic {
        var title: String
        var source: String?
        // SwiftData sometimes fails to infer this inverse while another thread uses SwiftData.
        @Relationship(inverse: \Essay.topic) var essays: [Essay] = []
        var stimulusTexts: [[String: String]]

        init(title: String, source: String?, stimulusTexts: [[String: String]]) {
            self.title = title
            self.source = source
            self.stimulusTexts = stimulusTexts
        }
    }

    @Model
    nonisolated final class Essay {
        var topic: Topic?
        var iterations: [EssayIteration] = []
        var creationDate: Date? = Date.now
        var maxIterations = 0

        init(topic: Topic?) {
            self.topic = topic
        }
    }

    @Model
    nonisolated final class EssayIteration {
        var essay: Essay?
        var creationDate: Date
        var submissionDate: Date?
        var paragraphs: [String] = []
        var numericID: Int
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

        init(creationDate: Date, numericID: Int) {
            self.creationDate = creationDate
            self.numericID = numericID
        }
    }
}
