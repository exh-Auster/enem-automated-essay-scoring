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
    var iterations: [EssayIteration]? = []
    var creationDate: Date? = Date.now
    
    var maxIterations = 0
    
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
}

extension Essay {
//    static let sampleData = Topic.topics.map { topic in
//        Essay(topic: topic)
//    }
    
    static var sampleData: [Essay] {
        (1..<5).map { Essay(topic: Topic.all[$0]) }
    }
}
