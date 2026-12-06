//
//  Topic.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import Foundation

/// An essay prompt from a past ENEM, with its stimulus texts.
///
/// Topics are app content from `topics.json`, not stored data: essays refer to them by `id`.
nonisolated struct Topic: Identifiable, Hashable, Codable, Sendable {
    /// A stable identifier that essays store, like `enem-2024`.
    let id: String
    let title: String
    let source: String
    let stimulusTexts: [StimulusText]
}

nonisolated extension Topic {
    /// Every topic, newest first.
    static let all: [Topic] = {
        guard let url = Bundle.main.url(forResource: "topics", withExtension: "json") else {
            fatalError("topics.json is missing from the app bundle")
        }

        do {
            return try JSONDecoder().decode([Topic].self, from: Data(contentsOf: url))
        } catch {
            fatalError("Couldn't decode topics.json: \(error)")
        }
    }()

    /// The topic with the given ID, or `nil` if this version of the app doesn't have it.
    static func withID(_ id: String) -> Topic? {
        all.first { $0.id == id }
    }
}
