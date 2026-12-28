//
//  ReadableWidth.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/12/26.
//

import SwiftUI

/// The width that keeps lines of text and rows readable in a wide window.
///
/// In a narrower one, these modifiers only add the padding.
enum ReadableWidth {
    static let maximum: CGFloat = 680

    /// The margin that centers the content in `width`.
    static func margin(in width: CGFloat, minimum: CGFloat) -> CGFloat {
        max((width - maximum) / 2, minimum)
    }
}

extension View {
    /// Limits the content to a readable width and centers that column, with at least `padding` on each side.
    ///
    /// Backgrounds added after it still span the whole width.
    func readableWidth(padding: CGFloat, alignment: Alignment = .leading) -> some View {
        frame(maxWidth: ReadableWidth.maximum, alignment: alignment)
            .padding(.horizontal, padding)
            .frame(maxWidth: .infinity)
    }

    /// Centers the content of a scroll view at a readable width. The whole width still scrolls.
    ///
    /// - Parameter minimum: The margin when the content already fits.
    func readableContentMargins(minimum: CGFloat) -> some View {
        modifier(ReadableContentMargins(minimum: minimum))
    }

    /// Centers a list row and its separator at a readable width.
    ///
    /// The margins are the row's insets because a list's content margins don't add up with iPhone Duo's side column.
    ///
    /// - Parameters:
    ///   - listWidth: The list's width, without its safe area.
    ///   - minimum: The margin when the row already fits.
    func readableListRow(in listWidth: CGFloat, minimum: CGFloat, top: CGFloat, bottom: CGFloat) -> some View {
        let margin = ReadableWidth.margin(in: listWidth, minimum: minimum)

        return modifier(ReadableListRow(margin: margin, isNarrowed: margin > minimum, top: top, bottom: bottom))
    }
}

private struct ReadableListRow: ViewModifier {
    let margin: CGFloat
    let isNarrowed: Bool
    let top: CGFloat
    let bottom: CGFloat

    func body(content: Content) -> some View {
        let row = content
            .listRowInsets(EdgeInsets(top: top, leading: margin, bottom: bottom, trailing: margin))
            .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }

        // Branches because setting the trailing guide at all replaces the system's default, which has no equivalent value.
        if isNarrowed {
            row
                .alignmentGuide(.listRowSeparatorTrailing) { $0.width }
                // The line above the first row ignores the trailing guide, so it would be wider than the others.
                .listRowSeparator(.hidden, edges: .top)
        } else {
            row
        }
    }
}

private struct ReadableContentMargins: ViewModifier {
    let minimum: CGFloat

    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, ReadableWidth.margin(in: width, minimum: minimum), for: .scrollContent)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
    }
}
