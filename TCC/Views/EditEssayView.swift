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
    
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    @State private var width: CGFloat = 0
    
    @FocusState private var focusedParagraph: EditEssayViewModel.Paragraph.ID?
    @State private var paragraphToRemove: EditEssayViewModel.Paragraph?
    
    /// Whether to ignore the keyboard's inset, which can stay after a rotation and a visit to the review.
    @State private var ignoresKeyboard = false
    
    init(iteration: EssayIteration) {
        self.iteration = iteration
        self._viewModel = State(initialValue: EditEssayViewModel(iteration: iteration))
    }
    
    private var stimulusTexts: [StimulusText] {
        iteration.essay?.topic?.stimulusTexts ?? []
    }
    
    private var canShowTextsBesideEditor: Bool {
        !stimulusTexts.isEmpty && !dynamicTypeSize.isAccessibilitySize
    }
    
    private var showsTextsBesideEditor: Bool {
        canShowTextsBesideEditor && width >= 700
    }
    
    var body: some View {
        Group {
            if canShowTextsBesideEditor {
                ArrangementView {
                    StimulusTextList(stimulusTexts: stimulusTexts)
                        .scrollContentBackground(.hidden)
                        .overlay(alignment: .trailing) {
                            Color.hairline
                                .frame(width: 1)
                        }
                } secondary: {
                    // The view that stays when only one fits.
                    editor
                        .layoutPriority(1)
                        .splitArrangementLayoutRatio(showsTextsBesideEditor ? 0.6 : 1)
                }
                .arrangementViewStyle(.split.axes(.horizontal))
            } else {
                editor
            }
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
        .ignoresSafeArea(.keyboard, edges: ignoresKeyboard ? .bottom : [])
        .background(.paper)
        .navigationTitle("Versão \(iteration.number)")
        .navigationSubtitle(iteration.paragraphs.isEmpty ? "" : iteration.lengthText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if debugEnabled {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        IterationDebugView(iteration: iteration)
                    } label: {
                        Label("Debug", systemImage: "ant")
                    }
                    // TODO: conditionally disable
                }
            }
            
            if !showsTextsBesideEditor {
                ToolbarItem {
                    Button {
                        isShowingStimulusTextsSheet = true
                    } label: {
                        Label("Textos Motivadores", systemImage: "info.circle")
                    }
                }
            }
            
            ToolbarSpacer()
            
            ToolbarItem {
                Button("Revisar", systemImage: "arrow.forward") {
                    if viewModel.canReview() {
                        focusedParagraph = nil
                        router.show(.review(iteration))
                    }
                }
                .buttonStyle(.glassProminent)
                .tint(.panel)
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
            StimulusTextsView(stimulusTexts: stimulusTexts)
        }
        .onChange(of: showsTextsBesideEditor) {
            if showsTextsBesideEditor {
                isShowingStimulusTextsSheet = false
            }
        }
        .onChange(of: iteration.paragraphs) { oldParagraphs, _ in
            viewModel.syncRows(from: oldParagraphs)
        }
        .onAppear {
            PendingScoreTip.hasSeenIteration.sendDonation()
        }
    }
    
    private var editor: some View {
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
                        .tint(.panel)
                    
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
                            Label("Importar versão anterior", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(.glassProminent)
                        .disabled(iteration.previousIteration == nil)
                    }
                    .buttonStyle(.glass)
                }
            } else {
                sheet
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    /// The topic and the paragraphs as one continuous sheet.
    private var sheet: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(iteration.essay?.topic?.title ?? "")
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                
                ForEach($viewModel.paragraphs) { $paragraph in
                    ParagraphEditor(
                        paragraph: $paragraph,
                        isFocused: focusedParagraph == paragraph.id
                    ) {
                        confirmRemoval(of: paragraph)
                    }
                    .focused($focusedParagraph, equals: paragraph.id)
                    .submitLabel(.done)
                    .onChange(of: paragraph.text) { oldText, newText in
                        guard focusedParagraph == paragraph.id, newText.contains(where: \.isNewline) else { return }

                        // The Return key replaces the selection with a line break and nothing else.
                        let start = newText.commonPrefix(with: oldText).count
                        let change = newText.dropFirst(start)

                        if change.first?.isNewline == true, oldText.dropFirst(start).hasSuffix(change.dropFirst()) {
                            paragraph.text = oldText
                            focusedParagraph = nil
                        } else {
                            paragraph.text = newText.split(whereSeparator: \.isNewline).joined(separator: " ")
                        }
                    }
                    .swipeActions(allowsFullSwipe: false) {
                        Button("Apagar", systemImage: "trash", role: .destructive) {
                            confirmRemoval(of: paragraph)
                        }
                    }
                    .confirmationDialog(
                        "Apagar este parágrafo?",
                        item: paragraphToRemove?.id == paragraph.id ? $paragraphToRemove : .constant(nil),
                        titleVisibility: .visible
                    ) { paragraph in
                        Button("Apagar parágrafo", role: .destructive) {
                            removeParagraph(paragraph.id)
                        }
                    }
                }

                Button(action: addParagraph) {
                    Label("Novo parágrafo", systemImage: "plus")
                        .fontDesign(.serif)
                        .foregroundStyle(.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .readableWidth(padding: 26)
            .padding(.vertical, 12)
        }
        .swipeActionsContainer()
        // Keeps the last line's dots above the keyboard.
        .safeAreaPadding(.bottom, 20)
        .scrollDismissesKeyboard(.interactively)
        .onDisappear { ignoresKeyboard = true }
        .onChange(of: focusedParagraph) {
            if focusedParagraph != nil {
                ignoresKeyboard = false
            }
        }
    }
    
    /// Adds a paragraph after the one being edited, or at the end, and moves the cursor to it.
    private func addParagraph() {
        let paragraphs = viewModel.paragraphs
        let index = paragraphs.firstIndex { $0.id == focusedParagraph }.map { $0 + 1 } ?? paragraphs.count
        
        viewModel.addParagraphs(at: index)
        focusedParagraph = viewModel.paragraphs[index].id
    }
    
    private func confirmRemoval(of paragraph: EditEssayViewModel.Paragraph) {
        if paragraph.text.allSatisfy(\.isWhitespace) {
            removeParagraph(paragraph.id)
        } else {
            paragraphToRemove = paragraph
        }
    }
    
    private func removeParagraph(_ id: EditEssayViewModel.Paragraph.ID) {
        if focusedParagraph == id {
            focusedParagraph = nil
        }
        
        viewModel.removeParagraph(id)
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

/// A paragraph's text with one dot per word under it.
private struct ParagraphEditor: View {
    @Binding var paragraph: EditEssayViewModel.Paragraph
    let isFocused: Bool
    let remove: () -> Void
    
    var body: some View {
        let wordCount = paragraph.wordCount
        
        VStack(alignment: .leading, spacing: 10) {
            // The keyboard can cover the cursor in a vertical text field.
            TextEditor(text: $paragraph.text)
                .scrollDisabled(true)
                .scrollContentBackground(.hidden)
                // Without the space that it adds around the text.
                .padding(.horizontal, -5)
                .padding(.vertical, -8)
                .background(alignment: .topLeading) {
                    if paragraph.text.isEmpty {
                        Text("Parágrafo \(paragraph.number)")
                            .foregroundStyle(Color(.placeholderText))
                            .accessibilityHidden(true)
                    }
                }
                .fontDesign(.serif)
                .lineSpacing(4)
                .accessibilityLabel(Text("Parágrafo \(paragraph.number)"))
                .accessibilityHint(Text("\(wordCount) \(wordCount != 1 ? "palavras" : "palavra")"))
                .accessibilityAction(named: Text("Apagar parágrafo"), remove)
            
            WordDots(count: wordCount)
                .fill(isFocused ? Color.ink : .unlitDot)
                .accessibilityHidden(true)
        }
        .contextMenu {
            Button("Apagar parágrafo", systemImage: "trash", role: .destructive, action: remove)
        }
    }
}

// MARK: - Previews

#Preview(traits: .sampleData, arguments: PreviewContent.allCases) { content in
    @Previewable @State var isPresented = true
    
    let iteration = switch content {
    case .populated: SampleData.shared.iteration
    case .empty: EssayIteration(essay: Essay(topic: Topic.all.first!), date: .now, paragraphs: [])
    }
    
    NavigationStack {
        Button(isPresented.description) { isPresented.toggle() }
            .navigationDestination(isPresented: $isPresented) {
                EditEssayView(iteration: iteration)
            }
    }
}
