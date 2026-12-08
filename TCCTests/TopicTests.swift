//
//  TopicTests.swift
//  TCCTests
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Testing
@testable import TCC

struct TopicTests {
    @Test func topicsLoadFromTheBundle() {
        #expect(Topic.all.count == 11)
        #expect(Topic.all.allSatisfy { !$0.stimulusTexts.isEmpty })
    }

    @Test func topicIDsAreUnique() {
        #expect(Set(Topic.all.map(\.id)).count == Topic.all.count)
    }

    @Test func topicsAreFoundByID() throws {
        let topic = try #require(Topic.all.first)

        #expect(Topic.withID(topic.id) == topic)
        #expect(Topic.withID("enem-1900") == nil)
    }
}
