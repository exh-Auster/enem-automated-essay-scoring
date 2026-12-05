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
            .custom(
                fromVersion: SchemaV1.self,
                toVersion: SchemaV2.self,
                willMigrate: { context in
                    try deleteLeftoverIterations(in: context)
                    try context.save()
                },
                didMigrate: nil
            ),
            .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self),
            .custom(
                fromVersion: SchemaV3.self,
                toVersion: SchemaV4.self,
                willMigrate: { context in
                    try copyTopicIDs(in: context)
                    try copyCompetencyScores(in: context)
                    try context.save()
                },
                didMigrate: nil
            ),
        ]
    }

    /// Deletes the iterations that 1.0 and 1.1 kept after deleting their essay.
    /// Those versions didn't sync, so an iteration without an essay can't be waiting for one from iCloud.
    private nonisolated static func deleteLeftoverIterations(in context: ModelContext) throws {
        for iteration in try context.fetch(FetchDescriptor<SchemaV1.EssayIteration>()) where iteration.essay == nil {
            context.delete(iteration)
        }
    }

    /// Sets each essay's topic ID from its stored topic, which `SchemaV4` removes.
    private nonisolated static func copyTopicIDs(in context: ModelContext) throws {
        for essay in try context.fetch(FetchDescriptor<SchemaV3.Essay>()) {
            if let title = essay.topic?.title, let topic = Topic.all.first(where: { $0.title == title }) {
                essay.topicID = topic.id
            }
        }
    }

    /// Combines each scored iteration's class and probabilities properties, which `SchemaV4` removes.
    private nonisolated static func copyCompetencyScores(in context: ModelContext) throws {
        for iteration in try context.fetch(FetchDescriptor<SchemaV3.EssayIteration>()) {
            let labels = [iteration.c1Class, iteration.c2Class, iteration.c3Class, iteration.c4Class, iteration.c5Class]
                .compactMap { $0 }
            let probabilities = [iteration.c1Probs, iteration.c2Probs, iteration.c3Probs, iteration.c4Probs, iteration.c5Probs]

            guard labels.count == 5 else { continue }

            iteration.competencyScores = zip(labels, probabilities).map { label, probabilities in
                CompetencyScore(label: label, probabilities: probabilities ?? [])
            }
        }
    }
}
