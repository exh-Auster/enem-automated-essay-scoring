//
//  PanelNavigationBar.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

extension View {
    /// Fills the space behind the navigation bar with the panel's color and turns the title white.
    ///
    /// The color is part of the page. As the bar's own background, it would also color the page it's pushed from.
    /// A vertical bar also holds the tab bar, which is over the page, so there only the title changes color, with
    /// `columnTitle(_:isOnPanel:)`.
    func panelNavigationBar(_ isOnPanel: Bool, isBarVertical: Bool) -> some View {
        overlay(alignment: .top) {
            if isOnPanel {
                Color.clear
                    .frame(height: 0)
                    .background(.panel)
            }
        }
        .toolbarColorScheme(isOnPanel && !isBarVertical ? .dark : nil, for: .navigationBar)
    }

    /// With two columns or a vertical bar, puts the title over the panel, in white.
    ///
    /// Only the title changes color. The buttons can be over the other column.
    func columnTitle(_ title: String, isOnPanel: Bool) -> some View {
        toolbarTitleAlignment(isOnPanel ? .leading : .automatic)
            .toolbar {
                if isOnPanel {
                    ToolbarItem(placement: .title) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                }
            }
    }
}
