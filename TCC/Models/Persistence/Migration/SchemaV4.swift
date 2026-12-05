//
//  SchemaV4.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import SwiftData

enum SchemaV4: VersionedSchema {
    static let versionIdentifier = Schema.Version(4, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Essay.self, EssayIteration.self]
    }
}
