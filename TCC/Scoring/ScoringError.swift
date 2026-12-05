//
//  ScoringError.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation

enum ScoringError: LocalizedError, Equatable {
    case missingResource(String)

    /// The essay has no topic, for example because CloudKit synced the essay before its topic.
    case missingTopic

    var errorDescription: String? {
        switch self {
        case .missingResource(let name):
            "Arquivo \(name) não encontrado no app."
        case .missingTopic:
            "O tema desta redação ainda não foi sincronizado. Aguarde alguns instantes e tente novamente."
        }
    }
}
