//
//  TCCApp.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import OSLog
import SwiftData
import SwiftUI
import TipKit

@main
struct TCCApp: App {
    @State private var logStore = LogStore()
    @State private var modelStore: CompetencyModelStore
    @State private var scoringService: ScoringService
    
    let container: ModelContainer
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    await scoringService.load()
                }
        }
        .modelContainer(container)
        .environment(logStore)
        .environment(scoringService)
        .environment(modelStore)
    }
    
    init() {
        let modelStore = CompetencyModelStore()
        _modelStore = State(initialValue: modelStore)
        _scoringService = State(initialValue: ScoringService { try await CoreMLEssayScorer.load(from: modelStore) })

        do {
            #if DEBUG
            container = SampleData.shared.modelContainer
            #else
            container = try ModelContainer(
                for: Schema(versionedSchema: SchemaV4.self),
                migrationPlan: MigrationPlan.self
            )
            #endif
        } catch {
            fatalError("Error creating ModelContainer: \(error.localizedDescription).")
        }
        
        do {
            try setupTips()
        } catch {
            Logger.tips.error("Error initializing TipKit: \(error.localizedDescription)")
        }
    }
    
    private func setupTips() throws {
//        Tips.showAllTipsForTesting()
//        Tips.showTipsForTesting([])
//        Tips.hideAllTipsForTesting()
//        
//        try Tips.resetDatastore()

        try Tips.configure()
    }
}
