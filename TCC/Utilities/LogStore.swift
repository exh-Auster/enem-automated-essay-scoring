//
//  LogStore.swift
//  TCC
//
//  Created by Felipe Ribeiro on 03/01/26.
//

import Foundation
import OSLog

@Observable
class LogStore {
    private(set) var entries: [String]
    
    /// Whether `fetchEntries()` reads the app's log. Previews keep the entries they pass in.
    private let readsLog: Bool
    
    init() {
        self.entries = []
        self.readsLog = true
    }
    
    /// Creates a store that keeps the given entries and never reads the log, for previews.
    init(entries: [String]) {
        self.entries = entries
        self.readsLog = false
    }
    
    func fetchEntries() async {
        guard readsLog else { return }
        
        do {
            let store = try OSLogStore(scope: .currentProcessIdentifier)
            let predicate = NSPredicate(format: "subsystem == %@", Bundle.main.bundleIdentifier!)
            
            entries = try await Task.detached {
                try store.getEntries(with: .reverse, matching: predicate)
                    .compactMap { $0 as? OSLogEntryLog }
                    .map { "[\($0.date.ISO8601Format())] [\($0.category)] \($0.composedMessage)" }
            }.value
        } catch {
            print(error.localizedDescription)
        }
    }
    
    func exportEntries() -> String {
        entries.joined(separator: "\n")
    }
}
