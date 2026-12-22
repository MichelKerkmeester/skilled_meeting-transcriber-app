// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Page Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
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
    func transcriberPage(wide: Bool = false) -> some View {
        frame(maxWidth: wide ? TranscriberTheme.pageWideMaxWidth : TranscriberTheme.pageMaxWidth, alignment: .leading)
            .padding(.horizontal, TranscriberTheme.pageInset)
            .padding(.top, TranscriberTheme.pageTop)
            .frame(maxWidth: .infinity, alignment: .top)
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
