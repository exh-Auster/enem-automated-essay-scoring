//
//  SampleEnvironment.swift
//  TCC
//
//  Created by Felipe Ribeiro on 12/12/26.
//

import SwiftData
import SwiftUI

/// Gives a preview everything the app's views read from the environment: the sample data, a scoring service and
/// model store that don't load the Core ML models, a router and an empty log.
///
/// A preview that needs another state sets its own `.environment` inside, which takes precedence.
struct SampleEnvironment: PreviewModifier {
    /// Made once and shared by every preview that uses the trait.
    struct Context {
        let modelContainer: ModelContainer
        let logStore: LogStore
    }

    static func makeSharedContext() throws -> Context {
        Context(modelContainer: SampleData.shared.modelContainer, logStore: LogStore(entries: []))
    }

    func body(content: Content, context: Context) -> some View {
        SampleEnvironmentView(context: context) {
            content
        }
    }
}

/// Gives each preview a router of its own, which keeps its navigation path while the canvas updates.
private struct SampleEnvironmentView<Content: View>: View {
    let context: SampleEnvironment.Context
    @ViewBuilder let content: Content

    @State private var router = Router()

    var body: some View {
        content
            .modelContainer(context.modelContainer)
            .environment(ScoringService.preview)
            .environment(CompetencyModelStore.preview)
            .environment(router)
            .environment(context.logStore)
    }
}

extension PreviewTrait where T == Preview.ViewTraits {
    /// The sample data and the services the app's views expect, for previews.
    static var sampleData: Self {
        .modifier(SampleEnvironment())
    }
}
