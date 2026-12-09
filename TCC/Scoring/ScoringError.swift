//
//  ScoringError.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation

enum ScoringError: LocalizedError, Equatable {
    case missingResource(String)

    /// The iteration's topic isn't available, because CloudKit synced the iteration before its essay
    /// or the essay's topic is from a newer version of the app.
    case missingTopic

    /// The models' asset pack isn't on the device and couldn't be downloaded, for example offline.
    case modelsUnavailable

    /// A model's output didn't have the expected features.
    case unexpectedModelOutput

    var errorDescription: String? {
        switch self {
        case .missingResource(let name):
            "Arquivo \(name) não encontrado no app."
        case .missingTopic:
            "O tema desta redação não foi encontrado. Aguarde a sincronização com o iCloud ou atualize o app e tente novamente."
        case .modelsUnavailable:
            "Não foi possível baixar os modelos de avaliação. Verifique sua conexão com a internet e tente novamente."
        case .unexpectedModelOutput:
            "Os modelos de avaliação retornaram um resultado inesperado."
        }
    }
}
