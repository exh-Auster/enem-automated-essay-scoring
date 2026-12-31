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
    
    @Query(sort: \Essay.creationDate, order: .reverse) private var essays: [Essay]
    
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    private var isWindowWide: Bool {
        horizontalSizeClass == .regular
    }
    
    var body: some View {
        TabView(selection: $router.selectedTab) {
            Tab("Redações", systemImage: "book.pages", value: .essays) {
                NavigationSplitView(columnVisibility: $router.columnVisibility) {
                    EssayListView()
                        .toolbar(removing: .sidebarToggle)
                        .navigationSplitViewColumnWidth(min: 360, ideal: 400, max: 480)
                } detail: {
                    NavigationStack(path: $router.path) {
                        Group {
                            if let essay = router.selectedEssay {
                                IterationListView(essay: essay)
                                    .id(essay)
                            } else {
                                Color.paper
                                    .ignoresSafeArea()
                            }
                        }
                        // Without this, the bar disappears when an iPhone Duo closes and opens again.
                        .toolbarVisibility(.visible, for: .navigationBar)
                        .navigationDestination(for: Route.self) { $0.destination }
                    }
                }
                .navigationSplitViewStyle(.balanced)
                .background(.paper)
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
        .onChange(of: isWindowWide, initial: true) {
            router.updateSelection(essays: essays, hasColumns: isWindowWide)
            router.updateColumnVisibility()
        }
        .onChange(of: router.columnVisibility) {
            router.updateColumnVisibility()
        }
        .onChange(of: essays) {
            router.updateSelection(essays: essays, hasColumns: isWindowWide)
        }
        .environment(router)
        .environment(\.isWindowWide, isWindowWide)
    }
}

extension EnvironmentValues {
    /// Whether the window has room for two columns. Each column of a split view has its own size class.
    @Entry var isWindowWide = false
}

#Preview(traits: .sampleData) {
    ContentView()
}
