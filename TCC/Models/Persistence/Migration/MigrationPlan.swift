//
//  MigrationPlan.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import SwiftData

enum MigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self]
    }

    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self),
            .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self),
            .custom(
                fromVersion: SchemaV3.self,
                toVersion: SchemaV4.self,
                willMigrate: { context in try copyTopicIDs(in: context) },
                didMigrate: nil
            ),
        ]
    }

    /// Sets each essay's topic ID from its stored topic, which `SchemaV4` removes.
    private nonisolated static func copyTopicIDs(in context: ModelContext) throws {
        for essay in try context.fetch(FetchDescriptor<SchemaV3.Essay>()) {
            if let title = essay.topic?.title, let topic = Topic.all.first(where: { $0.title == title }) {
                essay.topicID = topic.id
            }
        }

        try context.save()
    }
}
