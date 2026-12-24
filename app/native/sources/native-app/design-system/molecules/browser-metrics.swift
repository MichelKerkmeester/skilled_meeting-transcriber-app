// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Browser Metrics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The merged browser's sizes in unzoomed points, shared by the browser rows, the avatar stack
// and the static avatar reading variant.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. BROWSER METRICS
/// The merged browser's sizes in unzoomed points; callers pass them through `rem()`. The widths of
/// the page's panes come from `MeetingsPaneWidths`.
enum TranscriberBrowserMetrics {
    static let column: CGFloat = 220
    /// The places column when it is the only place column at the root of the browser.
    static let places: CGFloat = 268
    /// The width cap every ancestor column takes beside the active level.
    static let ancestor: CGFloat = 220
    /// The places column and the least list of the tightest wide page, which keeps all three panes.
    static let tightPlaces: CGFloat = 200
    static let tightList: CGFloat = 320
    /// The compact sidebar rail beside the narrow library.
    static let rail: CGFloat = 68
    /// The preview pane, full and beside a small page. `TranscriberPageGrid` reads both.
    static let preview: CGFloat = 344
    static let compactPreview: CGFloat = 284
    /// The least the active level keeps beside the places column before the two columns scroll.
    static let pairedList: CGFloat = 200
    static let header: CGFloat = 40
    static let place: CGFloat = 36
    static let meeting: CGFloat = 44
    static let avatar = TranscriberAvatarSize.face.side
    static let chip: CGFloat = 20
    static let overlap: CGFloat = 4
    static let card: CGFloat = 300
    /// Three faces read at a glance; more turn into a +N count.
    static let avatarLimit = 3
    /// The folder list drops its non-sortable Latest column below this width.
    static let listTightWidth: CGFloat = 720
    /// The height of the Today line's controls beside the list.
    static let control = TranscriberControlSize.regular.height
    /// Long enough that a pointer crossing a row does not open a card, short enough to feel
    /// direct. Radix HoverCard opens at 700 ms, which is slow for a dense list.
    static let hoverDelay: Duration = .milliseconds(500)
}
