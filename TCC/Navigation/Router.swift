//
//  Router.swift
//  TCC
//
//  Created by Felipe Ribeiro on 04/12/26.
//

import SwiftUI

/// A screen pushed over an essay's list of iterations.
enum Route: Hashable {
    /// An iteration: its editor while in progress, or its results once scored.
    case iteration(EssayIteration)

    /// The review of an iteration before it's submitted.
    case review(EssayIteration)

    /// The levels of one competency of a scored iteration. `index` goes from 0 to 4.
    case competency(EssayIteration, index: Int)
}

/// The app's selected tab and the essays tab's split view state.
///
/// The essays tab has two columns: the essays, and the selected essay's iterations. The screens that follow are pushed over
/// the iterations and take the whole width. Compact widths collapse everything into one stack.
@Observable
final class Router {
    var selectedTab: NavigationOption = .essays

    /// The essay whose iterations are on screen.
    var selectedEssay: Essay? {
        didSet {
            guard selectedEssay != oldValue else { return }

            isEssaySelectedAutomatically = false
            path.removeAll()
        }
    }

    /// The screens over the selected essay's iterations.
    var path: [Route] = [] {
        didSet {
            guard path.isEmpty != oldValue.isEmpty else { return }

            if !path.isEmpty {
                isEssaySelectedAutomatically = false
            }

            updateColumnVisibility()
        }
    }

    var columnVisibility: NavigationSplitViewVisibility = .all

    /// Whether the app selected the essay to fill the second column, and the user hasn't opened anything in it.
    private var isEssaySelectedAutomatically = false

    /// Shows the essays only beside the iterations.
    ///
    /// The split view shows every column again when it collapses, like when an iPhone Duo closes, so this also undoes changes
    /// that the app didn't make.
    func updateColumnVisibility() {
        let visibility: NavigationSplitViewVisibility = path.isEmpty ? .all : .detailOnly

        if columnVisibility != visibility {
            columnVisibility = visibility
        }
    }

    func show(_ route: Route) {
        path.append(route)
    }

    /// Goes back to the list of iterations of the selected essay.
    func popToEssay() {
        path.removeAll()
    }

    /// Keeps the selection valid when the essays or the number of columns change.
    ///
    /// With two columns, the latest essay is selected so the second one isn't empty. With one, that would skip the list of
    /// essays, so a selection that the user didn't make is undone.
    ///
    /// - Parameter essays: Every essay, from newest to oldest.
    func updateSelection(essays: [Essay], hasColumns: Bool) {
        if let selectedEssay, !essays.contains(selectedEssay) {
            self.selectedEssay = nil
        }

        if hasColumns, selectedEssay == nil, let latest = essays.first {
            selectedEssay = latest
            isEssaySelectedAutomatically = true
        } else if !hasColumns, isEssaySelectedAutomatically, path.isEmpty {
            selectedEssay = nil
        }
    }
}

extension Route {
    @ViewBuilder
    var destination: some View {
        switch self {
        case .iteration(let iteration):
            if iteration.isCompleted {
                ResultsView(iteration: iteration)
            } else {
                EditEssayView(iteration: iteration)
            }
        case .review(let iteration):
            IterationReviewView(iteration: iteration)
        case .competency(let iteration, let index):
            CompetencyLevelsView(iteration: iteration, index: index)
        }
    }
}
