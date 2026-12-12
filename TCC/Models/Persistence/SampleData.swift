//
//  SampleData.swift
//  TCC
//
//  Created by Felipe Ribeiro on 10/08/25.
//

import Foundation
import SwiftData

class SampleData {
    static let shared = SampleData()
    
    let modelContainer: ModelContainer
    
    var context: ModelContext {
        modelContainer.mainContext
    }
    
    /// The first sample essay, as stored in the container.
    let essay: Essay
    
    /// The first sample essay's iteration, as stored in the container.
    let iteration: EssayIteration
    
    private init() {
        let schema = Schema(versionedSchema: SchemaV4.self)
        
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        
        let container: ModelContainer
        
        do {
            container = try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
        
        let essays = Essay.sampleData
        let paragraphs = EssayIteration.sampleData.first!.paragraphs
        
        // Gives each essay its own iteration in progress.
        let iterations = essays.map { essay in
            container.mainContext.insert(essay)
            
            let iteration = EssayIteration(essay: essay, date: .now, paragraphs: paragraphs)
            container.mainContext.insert(iteration)
            
            return iteration
        }
        
        do {
            try container.mainContext.save()
        } catch {
            fatalError("Could not save the sample data: \(error)")
        }
        
        modelContainer = container
        essay = essays.first!
        iteration = iterations.first!
    }
}

/// The two kinds of content a preview shows, for previews that take `arguments:`.
enum PreviewContent: CaseIterable {
    case populated
    case empty
}
