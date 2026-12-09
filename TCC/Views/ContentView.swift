//
//  ContentView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import AppIntents
import SwiftUI
import SwiftData

struct ContentView: View {
    @AppStorage("needsOnboarding") var needsOnboarding = true
    
    @State private var router = Router()
    
    var body: some View {
        TabView(selection: $router.selectedTab) {
            Tab("Redações", systemImage: "book.pages", value: .essays) {
                NavigationStack(path: $router.path) {
                    EssayListView()
                        .navigationDestination(for: Route.self) { $0.destination }
                }
            }
            
            Tab("Guia", systemImage: "text.book.closed", value: .guide) {
                GuideView()
            }
        }
        .fullScreenCover(isPresented: $needsOnboarding) {
            OnboardingView()
        }
        .onAppIntentExecution(NavigateIntent.self) { intent in
            router.selectedTab = intent.navigationOption
        }
        .environment(router)
    }
}

#Preview {
    ContentView()
        .modelContainer(SampleData.shared.modelContainer)
        .environment(ScoringService.preview)
        .environment(CompetencyModelStore.preview)
}
