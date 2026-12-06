//
//  Essay.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import Foundation
import SwiftData

@Model
class Essay {
    /// The `id` of the essay's topic.
    var topicID: String = ""
    @Relationship(deleteRule: .cascade, inverse: \EssayIteration.essay)
    var iterations: [EssayIteration]? = []
    var creationDate: Date? = Date.now
    
    init(topic: Topic, iterations: [EssayIteration] = []) {
        self.topicID = topic.id
        self.iterations = iterations
    }
}

extension Essay {
    /// The essay's topic, or `nil` if this version of the app doesn't have it.
    var topic: Topic? {
        Topic.withID(topicID)
    }
    
    /// The iterations from oldest to newest.
    var sortedIterations: [EssayIteration] {
        (iterations ?? []).sorted { $0.creationDate < $1.creationDate }
    }
    
    /// Whether a new iteration can be added: an essay can have only one iteration in progress.
    var canAddIteration: Bool {
        (iterations ?? []).allSatisfy(\.isCompleted)
    }
    
    /// Adds an empty iteration, or returns `nil` while another iteration is in progress.
    func addIteration() -> EssayIteration? {
        guard canAddIteration else { return nil }
        
        let iteration = EssayIteration(essay: self, date: .now)
        modelContext?.insert(iteration)
        
        return iteration
    }
}

extension Essay {
//    static let sampleData = Topic.topics.map { topic in
//        Essay(topic: topic)
//    }
    
    static var sampleData: [Essay] {
        (1..<5).map { Essay(topic: Topic.all[$0]) }
    }
}
