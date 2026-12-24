// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Page Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

/// Page heading used by every dashboard page, so titles stay identical across tabs.
struct PageTitle: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(TranscriberTheme.title1())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The page column every dashboard page shares: the shared top and side insets around a capped
/// width that stays centered in the window with its content leading, so the page title and the
/// left content edge sit in the same place from page to page, however wide the window is.
extension View {
    func transcriberPage() -> some View {
        frame(maxWidth: TranscriberTheme.pageMaxWidth, alignment: .leading)
            .padding(.horizontal, TranscriberTheme.pageInset)
            .padding(.top, TranscriberTheme.pageTop)
            .frame(maxWidth: .infinity, alignment: .top)
    }

    /// The widest list, table, chart or widget page: content under the page bar stops growing at
    /// `pageWideMaxWidth` and stays centred, while the bar and its rule keep the full width. It
    /// adds no inset, because each page brings its own.
    func transcriberPageColumn() -> some View {
        frame(maxWidth: TranscriberTheme.pageWideMaxWidth, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
    }
}

// MARK: - ROOM FOR THE SCROLL BAR
/// The room an always visible scroll bar takes inside a page, zero while the bars float over the
/// content. It follows System Settings while the app runs, so a page never waits for a relaunch.
@MainActor
@Observable
final class TranscriberScrollBarRoom {
    static let shared = TranscriberScrollBarRoom()

    private(set) var width: CGFloat

    private init() {
        width = TranscriberInlineTableLayout.scrollerRoom()
        NotificationCenter.default.addObserver(
            forName: NSScroller.preferredScrollerStyleDidChangeNotification, object: nil, queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    private func refresh() {
        let room = TranscriberInlineTableLayout.scrollerRoom()
        if width != room { width = room }
    }

    /// The least height of a page's content. An always visible bar only takes its room while
    /// there is something to scroll, so a short page is one point higher than its viewport then
    /// and its column stands where a long page has it.
    static func leastHeight(viewport: CGFloat, room: CGFloat) -> CGFloat {
        room > 0 ? viewport + 1 : viewport
    }
}

extension View {
    /// The column of a page that scrolls, for what stands in a `TranscriberPageScroll`.
    fileprivate func pageScrollColumn(maxWidth: CGFloat, gutter: CGFloat) -> some View {
        frame(maxWidth: rem(maxWidth), alignment: .topLeading)
            .padding(.horizontal, rem(gutter))
            .frame(maxWidth: .infinity, alignment: .top)
    }

    /// The same column for a header, a search row or a notice that stays put above the scroll
    /// view. It leaves the room of an always visible scroll bar, so both share their two edges.
    func transcriberPinnedPageColumn(maxWidth: CGFloat = TranscriberPageGrid.formColumn,
                                     gutter: CGFloat = TranscriberPageGrid.gutter) -> some View {
        modifier(PinnedPageColumn(maxWidth: maxWidth, gutter: gutter))
    }
}

private struct PinnedPageColumn: ViewModifier {
    let maxWidth: CGFloat
    let gutter: CGFloat

    func body(content: Content) -> some View {
        content
            .pageScrollColumn(maxWidth: maxWidth, gutter: gutter)
            .padding(.trailing, TranscriberScrollBarRoom.shared.width)
    }
}

/// A page that scrolls: its content in one capped, centered column that keeps its place whether
/// the page is short or long and whether the scroll bar floats or always shows. The form, its
/// loading placeholder and its search results use it with the same two numbers, and what is
/// pinned above them takes `transcriberPinnedPageColumn` with those numbers. The numbers are in
/// unzoomed points.
struct TranscriberPageScroll<Content: View>: View {
    var maxWidth: CGFloat = TranscriberPageGrid.formColumn
    var gutter: CGFloat = TranscriberPageGrid.gutter
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { viewport in
            ScrollView {
                content()
                    .pageScrollColumn(maxWidth: maxWidth, gutter: gutter)
                    .frame(minHeight: TranscriberScrollBarRoom.leastHeight(
                        viewport: viewport.size.height, room: TranscriberScrollBarRoom.shared.width), alignment: .top)
            }
        }
    }
}

/// Page title with an optional subtitle and trailing actions aligned to the title's first baseline.
struct PageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String?
    let trailing: Trailing

    init(_ title: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                PageTitle(title)
                if let subtitle {
                    Text(subtitle)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            trailing
        }
    }
}

extension PageHeader where Trailing == EmptyView {
    init(_ title: String, subtitle: String? = nil) {
        self.init(title, subtitle: subtitle) { EmptyView() }
    }
}
