// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber List Screen
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The shell of a keyboard list screen: a search bar slot, the content slot and an optional
/// footer such as an action bar. The shell stacks the slots with no gap, fills the page and
/// paints the page background, so each screen keeps only its own content.
struct TranscriberListScreen<Search: View, Content: View, Footer: View>: View {
    @ViewBuilder let search: Search
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    init(@ViewBuilder search: () -> Search,
         @ViewBuilder content: () -> Content,
         @ViewBuilder footer: () -> Footer) {
        self.search = search()
        self.content = content()
        self.footer = footer()
    }

    var body: some View {
        VStack(spacing: 0) {
            search
            content
            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TranscriberTheme.backgroundBase)
    }
}

extension TranscriberListScreen where Footer == EmptyView {
    init(@ViewBuilder search: () -> Search,
         @ViewBuilder content: () -> Content) {
        self.init(search: search, content: content, footer: { EmptyView() })
    }
}
