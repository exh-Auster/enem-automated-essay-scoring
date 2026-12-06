//
//  Router.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import SwiftUI

/// A screen pushed onto the essays tab's navigation stack.
enum Route: Hashable {
    /// An essay's list of iterations.
    case essay(Essay)

    /// An iteration: its editor while in progress, or its results once scored.
    case iteration(EssayIteration)

    /// The review of an iteration before it's submitted.
    case review(EssayIteration)

    /// The results shown right after an iteration is scored.
    case submittedResults(EssayIteration)
}

/// The app's selected tab and the essays tab's navigation stack.
@Observable
final class Router {
    var selectedTab: NavigationOption = .essays
    var path: [Route] = []

    func show(_ route: Route) {
        path.append(route)
    }

    /// Goes back to the list of iterations of the essay on screen.
    func popToEssay() {
        guard let index = path.lastIndex(where: { if case .essay = $0 { true } else { false } }) else {
            path.removeAll()
            return
        }

        path.removeSubrange((index + 1)...)
    }
}

extension Route {
    @ViewBuilder
    var destination: some View {
        switch self {
        case .essay(let essay):
            IterationListView(essay: essay)
        case .iteration(let iteration):
            if iteration.isCompleted {
                ResultsView(iteration: iteration)
            } else {
                EditEssayView(iteration: iteration)
            }
        case .review(let iteration):
            IterationReviewView(iteration: iteration)
        case .submittedResults(let iteration):
            ResultsView(iteration: iteration, isFirstPresentation: true)
        }
    }
}
