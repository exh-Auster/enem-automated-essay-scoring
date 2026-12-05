//
//  ScoringError.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import Foundation

enum ScoringError: LocalizedError, Equatable {
    case missingResource(String)

    var errorDescription: String? {
        switch self {
        case .missingResource(let name):
            "Arquivo \(name) não encontrado no app."
        }
    }
}
