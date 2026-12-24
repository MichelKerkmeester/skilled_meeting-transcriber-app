// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Size Ladder
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The closed ladder of the sizes that have a role, so one kind of element has one size on every
// page. Values are in unzoomed points. A caller scales them once, through `rem(_:)` or its
// `TranscriberMetrics`. Control heights are `TranscriberControlSize`, glyph sizes the `glyph`
// roles of the theme, type the text roles, and gaps and corners the `spacing` and `corner` roles.
import SwiftUI

/// The height of one row of a list, by what the row holds. The rows of settings, notes, the
/// Places column and onboarding keep heights of their own, which their surfaces name.
enum TranscriberRowHeight: CaseIterable {
    /// A row of the sidebar.
    case sidebar
    /// A one line row of a menu or a picker.
    case menu
    /// A one line row of a list or a table.
    case list
    /// A row with a second line or a stack of faces.
    case twoLine

    var height: CGFloat {
        switch self {
        case .sidebar: return 28
        case .menu: return 32
        case .list: return 36
        case .twoLine: return 44
        }
    }
}

/// The side of a person's face, by where it stands.
enum TranscriberAvatarSize: CaseIterable {
    /// Inside a chip.
    case chip
    /// Beside a name in a row.
    case row
    /// In a stack with its ring, a page header, a rail or a transcript.
    case face
    /// On the card of one person.
    case card

    var side: CGFloat {
        switch self {
        case .chip: return 18
        case .row: return 22
        case .face: return 24
        case .card: return 36
        }
    }

    var initialsSize: CGFloat {
        switch self {
        case .chip: return 8
        case .row, .face: return 9
        case .card: return 12
        }
    }
}
