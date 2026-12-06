//
//  EditEssayView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import SwiftData
import SwiftUI
import TipKit
import UniformTypeIdentifiers

struct EditEssayView: View {
    @AppStorage("debugEnabled") var debugEnabled = false
    
    @Bindable var iteration: EssayIteration
    @Environment(\.modelContext) var modelContext
    
    @State private var viewModel: EditEssayViewModel
    
    @State private var isShowingStimulusTextsSheet = false
    
    @Binding var path: NavigationPath
    
    init(iteration: EssayIteration, path: Binding<NavigationPath>) {
        self.iteration = iteration
        self._viewModel = State(initialValue: EditEssayViewModel(iteration: iteration))
        self._path = path
    }
    
    var body: some View {
        Group {
            if iteration.paragraphs.isEmpty {
                ContentUnavailableView {
                    Label("Adicione seu primeiro parágrafo", systemImage: "text.page")
                } description: {
                    Text("A estrutura sugerida para a redação do ENEM é de quatro parágrafos: um de introdução, dois de desenvolvimento e um de conclusão. Você pode adicionar ou remover parágrafos a qualquer momento.")
                } actions: {
                    Button("Adicionar um parágrafo", systemImage: "1.circle") { viewModel.addParagraphs(at: 0) }
                        .buttonStyle(.glass)
                    
                    Button("Adicionar quatro parágrafos", systemImage: "4.circle") { viewModel.addParagraphs(count: 4, at: 0) }
                        .buttonStyle(.glassProminent)
                    
                    Menu("Importar...", systemImage: "plus") {
                        Button {
                            viewModel.isShowingFileImporter = true
                        } label: {
                            Label("Importar de Arquivos", systemImage: "folder")
                        }
                        
                        PasteButton(payloadType: String.self) { strings in
                            viewModel.importPastedText(strings)
                        }
                        
                        Button {
                            viewModel.importPreviousIteration()
                        } label: {
                            Label("Importar iteração anterior", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(.glassProminent)
                        .disabled(iteration.previousIteration == nil)
                    }
                    .buttonStyle(.glass)
                }
//                .buttonSizing(.flexible)
            } else {
                Form {
                    ForEach($viewModel.paragraphs) { $paragraph in
                        Section(isExpanded: $paragraph.isExpanded) {
                            TextField("", text: $paragraph.text, axis: .vertical)
                                .lineLimit(7...)
                                .contextMenu {
                                    Button("Apagar parágrafo", systemImage: "trash", role: .destructive) {
                                        viewModel.removeParagraph(paragraph.id)
                                    }
                                }
                            
                            Button("Adicionar parágrafo", systemImage: "plus") {
                                viewModel.addParagraph(after: paragraph.id)
                            }
                        } header: {
                            let wordCount = paragraph.wordCount
                            
                            // TODO: use string catalogs for pluralization
                            SectionHeader(title: "Parágrafo \(paragraph.number) (\(wordCount) \(wordCount != 1 ? "palavras" : "palavra"))",
                                isExpanded: $paragraph.isExpanded
                            )
                        }
                    }
                    .onDelete(perform: viewModel.removeParagraphs)
                }
            }
        }
        .listRowSpacing(10)
        .scrollDismissesKeyboard(.interactively)
        //        .listSectionSeparator(.visible, edges: .all)
        .navigationTitle("Iteração \(iteration.number)")
        .toolbarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $viewModel.isShowingReview) {
            IterationReviewView(iteration: iteration, path: $path)
        }
        .safeAreaInset(edge: .top) {
            EssayHeader(
                title: iteration.essay?.topic?.title ?? "",
                wordCount: iteration.wordCount,
                paragraphCount: iteration.paragraphCount
            )
        }
        .toolbar {
            if debugEnabled {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        IterationDebugView(iteration: iteration)
                    } label: {
                        Label("Debug", systemImage: "ant")
                    }
                    // TODO: conditionally disable
                }
            }
            
            ToolbarItem {
                Button {
                    isShowingStimulusTextsSheet = true
                } label: {
                    Label("Textos Motivadores", systemImage: "info.circle")
                }
            }
            
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    viewModel.review()
                } label: {
                    Label("Revisar", systemImage: "arrow.right")
                }
                // TODO: revisit approach
                .disabled(iteration.paragraphs.isEmpty)
            }
        }
        .alert(
            reviewProblemTitle,
            isPresented: $viewModel.isShowingReviewProblem,
            presenting: viewModel.reviewProblem
        ) { _ in
            
        } message: { problem in
            switch problem {
            case .shortParagraphs:
                Text("Os parágrafos da redação devem ter, no mínimo, \(EssayIteration.minimumWordsPerParagraph) palavras cada. Verifique o texto e tente novamente.")
            case .notPortuguese:
                Text("A redação deve ser escrita em Português. Verifique o texto e tente novamente.")
            }
        }
        .sensoryFeedback(.error, trigger: viewModel.isShowingReviewProblem) { $1 }
        .fileImporter(isPresented: $viewModel.isShowingFileImporter, allowedContentTypes: [.plainText]) { result in
            viewModel.importFile(result)
        }
        .sheet(isPresented: $viewModel.isShowingImportConfirmation) {
            viewModel.applyImportedText()
        } content: {
            ImportConfirmationView(iteration: iteration, importedText: $viewModel.importedText)
        }
        .sheet(isPresented: $isShowingStimulusTextsSheet) {
            StimulusTextsView(stimulusTexts: iteration.essay?.topic?.stimulusTexts ?? [])
        }
        .onChange(of: iteration.paragraphs.count) {
            viewModel.syncRows()
        }
        .onAppear {
            PendingScoreTip.hasSeenIteration.sendDonation()
        }
    }
    
    private var reviewProblemTitle: Text {
        switch viewModel.reviewProblem {
        case .shortParagraphs: Text("Texto Muito Curto")
        case .notPortuguese: Text("Idioma Não Reconhecido")
        case nil: Text(verbatim: "")
        }
    }
}

// MARK: - Subviews

struct ExpandButton: View {
    @Binding var isExpanded: Bool

    var body: some View {
        Button(
            isExpanded ? "Collapse" : "Expand",
            systemImage: "chevron.down"
        ) {
            withAnimation {
                isExpanded.toggle()
            }
        }
        .labelStyle(.iconOnly)
        .rotationEffect(isExpanded ? Angle(degrees: 0) : Angle(degrees: -90))
//        .frame(width: 20, height: 20)
    }
}

struct SectionHeader: View {
    let title: String
    @Binding var isExpanded: Bool
    
    var body: some View {
        HStack {
            Text(title)
            
            Spacer()
            
            ExpandButton(isExpanded: $isExpanded)
        }
    }
}

// MARK: - Previews

#Preview("Populated") {
    @Previewable @State var isPresented = true
    @Previewable @State var path = NavigationPath()
    
    let iteration = SampleData.shared.iteration
    
    NavigationStack {
        Button(isPresented.description) { isPresented.toggle() }
            .navigationDestination(isPresented: $isPresented) {
                EditEssayView(iteration: iteration, path: $path)
            }
    }
    .modelContainer(SampleData.shared.modelContainer)
    .environment(ScoringService.preview)
}

#Preview("Empty") {
    @Previewable @State var isPresented = true
    @Previewable @State var path = NavigationPath()
    
    let iteration = EssayIteration(
        essay: Essay(topic: Topic.all.first!),
        date: .now,
        paragraphs: []
    )
    
    NavigationStack {
        Button(isPresented.description) { isPresented.toggle() }
            .navigationDestination(isPresented: $isPresented) {
                EditEssayView(iteration: iteration, path: $path)
            }
    }
    .modelContainer(SampleData.shared.modelContainer)
    .environment(ScoringService.preview)
}
