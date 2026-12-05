//
//  SchemaV2.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import SwiftData

enum SchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Topic.self, Essay.self, EssayIteration.self]
    }
}
