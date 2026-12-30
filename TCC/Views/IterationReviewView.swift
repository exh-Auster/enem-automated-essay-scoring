//
//  IterationReviewView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 13/08/25.
//

import OSLog
import SwiftData
import SwiftUI

struct IterationReviewView: View {
    /// What the screen shows. It goes from the text to the results in place, so the transition has no push.
    private enum Stage {
        case reviewing
        /// The scorer is running and the word dots light up.
        case reading
        /// The score is recorded and the word dots fly into the panel.
        case landing
        case finished
    }

    @AppStorage("debugEnabled") var debugEnabled = false

    @Environment(ScoringService.self) private var scoringService
    @Environment(CompetencyModelStore.self) private var modelStore
    @Environment(Router.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isWindowWide) private var isWindowWide
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge

    @Bindable var iteration: EssayIteration

    @State private var stage: Stage
    @State private var progress = ReadingProgress(start: .now)
    @State private var flight: ReadingFlight?
    /// Where the score grid is, or zero while it's not on screen.
    @State private var gridFrame = CGRect.zero
    @State private var reveal = ResultsContent.Reveal.hidden
    @State private var isTitleOnPanel = false
    @State private var scoreLandings = 0
    @State private var scoringErrorMessage: String?

    /// The scoring or the transition in progress. Leaving the screen cancels it.
    @State private var task: Task<Void, Never>?

    /// - Parameter isReading: Whether the view starts out reading. Only previews pass `true`.
    init(iteration: EssayIteration, isReading: Bool = false) {
        self.iteration = iteration
        _stage = State(initialValue: isReading ? .reading : .reviewing)
    }

    var body: some View {
        ZStack {
            Color.paper
                .ignoresSafeArea()

            // The fades have their own animations: the toolbar changes in the same update, which would cut short a
            // transition.
            if stage == .reviewing || stage == .reading {
                reviewText
                    .opacity(stage == .reviewing ? 1 : 0)
                    .animation(.easeInOut(duration: 0.25), value: stage)
            }

            if stage == .landing || stage == .finished || (stage == .reading && isWindowWide) {
                ResultsContent(iteration: iteration, reveal: reveal, onGridFrameChange: aimFlight)
                    .transition(.opacity)
            }

            if stage == .reading || stage == .landing {
                ReadingView(
                    wordCounts: iteration.paragraphs.map(EssayIteration.wordCount),
                    progress: progress,
                    flight: flight,
                    phase: modelStore.phase
                )
                .allowsHitTesting(false)
            }
        }
        .navigationTitle(stage == .reviewing ? "Revisão" : "Versão \(iteration.number)")
        .navigationSubtitle(stage == .reading ? iteration.lengthText : "")
        .navigationBarTitleDisplayMode(.inline)
        .panelNavigationBar(isTitleOnPanel && !isWindowWide, isBarVertical: toolbarVerticalEdge != nil)
        .columnTitle(
            "Versão \(iteration.number)",
            isOnPanel: isWindowWide ? stage != .reviewing : isTitleOnPanel && toolbarVerticalEdge != nil
        )
        .onChange(of: isWindowWide) {
            if !isWindowWide, stage == .reading {
                gridFrame = .zero
            }
        }
        // The navigation stack can keep the editor's keyboard inset after an iPad rotates with the keyboard up. Nothing here
        // takes text, so the bottom bars never need it.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .navigationBarBackButtonHidden(stage != .reviewing)
        .toolbar {
            if debugEnabled, stage == .reviewing {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        IterationDebugView(iteration: iteration)
                    } label: {
                        Label("Debug", systemImage: "ant")
                    }
                    // TODO: conditionally disable
                }
            }

            if stage == .reading, !scoringService.isReady {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar", action: cancelReading)
                }
            }

            if stage == .finished {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Concluir", systemImage: "checkmark") {
                        router.popToEssay()
                    }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: scoreLandings)
        .alert("Não foi possível avaliar a redação", item: $scoringErrorMessage) { _ in
            Button("Tentar novamente", action: submit)
            Button("Cancelar", role: .cancel) {}
        } message: { message in
            Text(message)
        }
        .onDisappear(perform: stop)
    }

    private var reviewText: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(iteration.paragraphs.enumerated(), id: \.offset) { _, paragraph in
                    Text(paragraph)
                }
            }
            .fontDesign(.serif)
            .lineSpacing(4)
            .textSelection(.enabled)
            .readableWidth(padding: 26)
            .padding(.vertical, 12)
        }
        .safeAreaBar(edge: .bottom) {
            Button("Avaliar", action: submit)
                .fontWeight(.semibold)
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(.panel)
                .controlSize(.extraLarge)
                .buttonSizing(.flexible)
                .frame(maxWidth: 400)
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: Scoring

    private func submit() {
        guard stage == .reviewing else { return }

        progress = ReadingProgress(start: .now)
        flight = nil
        gridFrame = .zero
        reveal = .hidden

        stage = .reading

        task = Task { await score() }
    }

    private func score() async {
        let scores: EssayScores

        do {
            scores = try await scoringService.score(iteration)
        } catch {
            // The user cancelled or left the screen.
            guard !Task.isCancelled else { return }

            Logger.mlPipeline.error("Failed to score iteration: \(error.localizedDescription, privacy: .public)")
            stage = .reviewing
            scoringErrorMessage = error.localizedDescription
            return
        }

        guard !Task.isCancelled else { return }

        // Lets the dots finish lighting if the score is ready sooner.
        try? await Task.sleep(for: .seconds(max(progress.end.timeIntervalSinceNow, 0)))

        guard !Task.isCancelled else { return }

        iteration.record(scores)
        iteration.submissionDate = .now
        try? modelContext.save()

        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.4)) {
                finish()
            }
        } else {
            // The transition continues in `startFlight()`, once the panel's layout is known.
            stage = .landing
            startFlight()
        }
    }

    /// Follows the score grid, which moves if the display folds or the window changes size during the flight.
    private func aimFlight(at frame: CGRect) {
        gridFrame = frame

        if stage == .landing, let start = flight?.start {
            flight = makeFlight(start: start)
        } else {
            startFlight()
        }
    }

    private func makeFlight(start: Date) -> ReadingFlight {
        let metrics = ScoreGrid.Metrics(size: gridFrame.size)

        return ReadingFlight(
            start: start,
            targets: (iteration.totalScore.map(metrics.litCenters) ?? []).map {
                CGPoint(x: $0.x + gridFrame.minX, y: $0.y + gridFrame.minY)
            },
            targetDiameter: metrics.diameter
        )
    }

    /// Sends the word dots to the total's dots in the score grid. With one column, the panel drops in too.
    private func startFlight() {
        guard stage == .landing, flight == nil, gridFrame.width > 0 else { return }

        flight = makeFlight(start: .now)

        withAnimation(.easeInOut(duration: ReadingFlight.panelDuration)) {
            reveal.isPanelShown = true
        }

        task = Task {
            // By then the panel is behind the navigation bar.
            try? await Task.sleep(for: .seconds(ReadingFlight.panelDuration / 3))
            guard !Task.isCancelled else { return }

            withAnimation(.linear(duration: 0.2)) {
                isTitleOnPanel = true
            }

            try? await Task.sleep(for: .seconds(ReadingFlight.delay + ReadingFlight.duration - ReadingFlight.panelDuration / 3))
            guard !Task.isCancelled else { return }

            finish()
        }
    }

    /// Shows the results in their final state.
    private func finish() {
        reveal = ResultsContent.Reveal()

        isTitleOnPanel = true
        stage = .finished
        scoreLandings += 1
        // The results replace the text without a push, so VoiceOver wouldn't notice them.
        AccessibilityNotification.ScreenChanged().post()
    }

    private func cancelReading() {
        task?.cancel()
        stage = .reviewing
    }

    /// Cancels scoring when the screen goes away, or skips to the end if the score is already recorded.
    ///
    /// The screen also disappears when the app shows another tab, but then the scoring goes on.
    private func stop() {
        guard router.path.last != .review(iteration) else { return }

        task?.cancel()

        switch stage {
        case .reading: stage = .reviewing
        case .landing: finish()
        case .reviewing, .finished: break
        }
    }
}

// MARK: - Previews

#Preview(traits: .sampleData, arguments: [
    CompetencyModelStore.Phase.ready,
    .downloading(fractionCompleted: 0.42),
    .compiling,
]) { phase in
    NavigationStack {
        // The models' progress only shows while reading, so the phases that prepare them start out reading.
        IterationReviewView(iteration: SampleData.shared.iteration, isReading: phase != .ready)
    }
    .environment(CompetencyModelStore(phase: phase))
}
