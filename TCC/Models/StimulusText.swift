//
//  StimulusText.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

/// One of the texts given with a topic to support the essay.
nonisolated struct StimulusText: Hashable, Codable, Sendable {
    let title: String
    let body: String
    let source: String
}
