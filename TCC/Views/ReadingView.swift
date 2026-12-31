//
//  ReadingView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// How far the reading animation is.
struct ReadingProgress: Equatable {
    /// How long lighting every dot takes.
    static let readingDuration: TimeInterval = 4

    let start: Date

    /// When the last dot lights.
    var end: Date {
        start.addingTimeInterval(Self.readingDuration)
    }

    /// The fraction of dots lit at `date`.
    func litFraction(at date: Date) -> Double {
        min(max(date.timeIntervalSince(start) / Self.readingDuration, 0), 1)
    }
}

/// The word dots' flight into the score panel.
struct ReadingFlight {
    static let panelDuration: TimeInterval = 0.9
    static let delay: TimeInterval = 0.25
    static let duration: TimeInterval = 1.1
    static let fadeDuration: TimeInterval = 0.35

    let start: Date
    /// Where the total's dots are, in the reading view's coordinates.
    let targets: [CGPoint]
    let targetDiameter: CGFloat
}

/// The screen shown while an essay is scored: one dot per word, lit in reading order.
struct ReadingView: View {
    private static let coordinateSpace = "reading"
    private static let curve = UnitCurve.bezier(
        startControlPoint: UnitPoint(x: 0.6, y: 0),
        endControlPoint: UnitPoint(x: 0.2, y: 1)
    )

    let wordCounts: [Int]
    let progress: ReadingProgress
    let flight: ReadingFlight?
    let phase: CompetencyModelStore.Phase

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isWindowWide) private var isWindowWide

    @State private var dotsFrame = CGRect.zero
    @State private var isVisible = false

    var body: some View {
        Group {
            if isWindowWide {
                ArrangementView {
                    // The score panel is there.
                    Color.clear
                } secondary: {
                    words
                }
            } else {
                words
            }
        }
        .opacity(flight == nil ? 1 : 0)
        .animation(.linear(duration: 0.4), value: flight == nil)
        .animation(.default, value: phase)
        .overlay {
            dots
        }
        .coordinateSpace(.named(Self.coordinateSpace))
        .opacity(isVisible ? 1 : 0)
        .animation(.easeInOut(duration: 0.25), value: isVisible)
        .onAppear {
            isVisible = true
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Lendo")
                .font(.title.bold())
                .padding(.horizontal, 28)
                .accessibilityAddTraits(.isHeader)

            Color.clear
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .named(Self.coordinateSpace))
                } action: { frame in
                    dotsFrame = frame
                }
                .padding(.horizontal, isWindowWide ? 28 : 0)

            ModelPreparationBanner(phase: phase)
                .padding(.bottom, 16)
        }
        .padding(.top, 12)
    }

    /// Draws every dot in one pass.
    private var dots: some View {
        let layout = ReadingDotsLayout(
            wordCounts: wordCounts,
            in: dotsFrame.size,
            maximumWidth: isWindowWide ? .infinity : ReadingDotsLayout.standardWidth
        )
        let centers = layout.centers.map { CGPoint(x: $0.x + dotsFrame.minX, y: $0.y + dotsFrame.minY) }
        let passengers = flight.map { Self.passengers(for: $0.targets, from: centers) } ?? []

        return TimelineView(.animation) { timeline in
            Canvas { context, _ in
                if let flight {
                    drawFlight(flight, passengers: passengers, centers: centers, layout: layout, at: timeline.date, in: context)
                } else {
                    drawReading(centers: centers, layout: layout, at: timeline.date, in: context)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawReading(centers: [CGPoint], layout: ReadingDotsLayout, at date: Date, in context: GraphicsContext) {
        let litFraction = progress.litFraction(at: date)
        let litCount = Int(litFraction * Double(centers.count))
        var lit = Path()
        var unlit = Path()

        for (index, center) in centers.enumerated() {
            if index < litCount {
                lit.addDot(at: center, diameter: layout.diameter)
            } else {
                unlit.addDot(at: center, diameter: layout.unlitDiameter)
            }
        }

        var litOpacity = 1.0

        if litFraction >= 1, !reduceMotion {
            // Pulses gently while the score isn't ready.
            let waited = max(date.timeIntervalSince(progress.start) - ReadingProgress.readingDuration, 0)
            litOpacity = 0.8 + 0.2 * cos(waited * .pi)
        }

        context.fill(unlit, with: .color(.unlitDot))
        context.fill(lit, with: .color(.ink.opacity(litOpacity)))
    }

    private func drawFlight(
        _ flight: ReadingFlight,
        passengers: [(origin: Int, target: CGPoint)],
        centers: [CGPoint],
        layout: ReadingDotsLayout,
        at date: Date,
        in context: GraphicsContext
    ) {
        let elapsed = date.timeIntervalSince(flight.start)
        let fade = min(max(elapsed / ReadingFlight.fadeDuration, 0), 1)

        if fade < 1 {
            let flying = Set(passengers.map(\.origin))
            var staying = Path()

            for (index, center) in centers.enumerated() where !flying.contains(index) {
                staying.addDot(
                    at: center,
                    diameter: layout.diameter + (layout.unlitDiameter - layout.diameter) * fade
                )
            }

            context.fill(staying, with: .color(.ink.opacity(1 - fade)))
        }

        let time = min(max((elapsed - ReadingFlight.delay) / ReadingFlight.duration, 0), 1)
        let travel = Self.curve.value(at: time)
        let diameter = layout.diameter + (flight.targetDiameter - layout.diameter) * travel
        var path = Path()

        for passenger in passengers {
            let origin = centers[passenger.origin]

            path.addDot(
                at: CGPoint(
                    x: origin.x + (passenger.target.x - origin.x) * travel,
                    y: origin.y + (passenger.target.y - origin.y) * travel
                ),
                diameter: diameter
            )
        }

        context.fill(path, with: .color(.ink.mix(with: .onPanel, by: travel)))
    }

    /// Picks words spread across the text, one per target, and pairs them from left to right so few paths cross.
    private static func passengers(for targets: [CGPoint], from centers: [CGPoint]) -> [(origin: Int, target: CGPoint)] {
        guard !centers.isEmpty else { return [] }

        let origins = targets.indices
            .map { $0 * centers.count / targets.count }
            .sorted { (centers[$0].x, $0) < (centers[$1].x, $1) }

        return zip(origins, targets.sorted { ($0.x, $0.y) < ($1.x, $1.y) }).map { (origin: $0, target: $1) }
    }
}

// MARK: - Previews

#Preview(arguments: [
    CompetencyModelStore.Phase.ready,
    .downloading(fractionCompleted: 0.42),
    .compiling,
]) { phase in
    ReadingView(wordCounts: [68, 88, 86, 70], progress: ReadingProgress(start: .now), flight: nil, phase: phase)
        .background(.paper)
}
