// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Browser Metrics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The merged browser's sizes in unzoomed points, shared by the browser rows, the avatar stack
// and the static avatar reading variant.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. BROWSER METRICS
/// The merged browser's sizes in unzoomed points; callers pass them through `rem()`. The column
/// minimum also drives the default view: below two columns' width the browser falls back to List.
enum MuesliBrowserMetrics {
    static let column: CGFloat = 220
    static let preview: CGFloat = 344
    static let compactPreview: CGFloat = 284
    static let header: CGFloat = 40
    static let place: CGFloat = 36
    static let meeting: CGFloat = 44
    static let next: CGFloat = 56
    static let avatar: CGFloat = 24
    static let chip: CGFloat = 20
    static let overlap: CGFloat = 4
    static let card: CGFloat = 300
    /// Three faces read at a glance; more turn into a +N count.
    static let avatarLimit = 3
    /// Long enough that a pointer crossing a row does not open a card, short enough to feel
    /// direct. Radix HoverCard opens at 700 ms, which is slow for a dense list.
    static let hoverDelay: Duration = .milliseconds(500)
}
