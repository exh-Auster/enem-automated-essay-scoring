//
//  TokenDebugInfo.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

/// Tokenizer output shown in `IterationDebugView`.
struct TokenDebugInfo {
    let tokens: [String]
    let tokenIDs: [Int]
    let decoded: String
    let stimulusTokenCount: Int
}
