// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Row Shell
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The meeting row of the browser list as the page describes it, wrapped in a shell that compares
// what the row draws, so a key that moves the highlight rebuilds only the rows that changed.
import AppKit
import SwiftUI
import TranscriberCore

/// A meeting row of the list, compared on every value it draws. The page runs its whole body when
/// the highlight moves, and without this shell every visible row would draw again, though only
/// the row that lost the highlight and the row that gained it change. While the compared values
/// hold, .equatable() keeps the older drawing and the row's body does not run.
///
/// The actions stay out of the comparison. Each captures only what is compared here or what reads
/// live. The select action reads the meeting, the row's place and the page's place, all compared.
/// The rest reads through the app state, the controller and the page's state boxes, which keep
/// the same instances at the same place in the tree across a render, so an older action does what
/// a newer one does. The person links are compared by their people, and the actions they carry
/// read the same live values, so an older stack of faces acts on the same people. The page's
/// environment values are the exception, they stand as they were when the action was made. The
/// menu reads one of them, a fixed time that only a preview or a test sets.
struct EquatableMeetingRowView: View, Equatable {
    let meeting: MeetingRecord
    let isSelected: Bool
    let icon: TranscriberListIcon?
    /// The second line, which is the date alone in the compact form, and the state badge that stands before it.
    let subtitleLine: String?
    let badge: TranscriberRowBadge?
    /// The words of the search to highlight in the title and the second line.
    let highlights: [String]
    let accessories: [TranscriberListAccessory]
    /// The people of the row, whose faces the trailing stack draws.
    let links: [TranscriberPersonLink]
    /// The form of the face stack: whether it draws at all, whether it has room for one circle
    /// only, and how many faces it draws beside its count.
    let showsFaces: Bool
    let oneFace: Bool
    let faceLimit: Int?
    /// Whether the row draws its compact form. The width it was described for stays out: the page
    /// has already turned it into the words and faces above, so a resize step that changes none of
    /// them leaves the row alone.
    let compact: Bool
    /// The place the row stands in and the place the page shows. The select action compares them
    /// to decide whether it first navigates to the row's place.
    let location: MeetingsFolderLocation
    let contextLocation: MeetingsFolderLocation
    /// The registry id of the row's item menu.
    let menuItemID: String
    let onSelect: () -> Void
    let onActivate: () -> Void
    /// The sections of the row's item menu, built only when the menu opens.
    let menuSections: () -> [TranscriberActionSection]
    let onMenuClose: () -> Void
    let onDragBegin: () -> NSItemProvider

    static func == (left: Self, right: Self) -> Bool {
        left.meeting == right.meeting
            && left.isSelected == right.isSelected
            && left.icon == right.icon
            && left.subtitleLine == right.subtitleLine
            && left.badge == right.badge
            && left.highlights == right.highlights
            && left.accessories == right.accessories
            && left.links.map(\.person) == right.links.map(\.person)
            && left.showsFaces == right.showsFaces
            && left.oneFace == right.oneFace
            && left.faceLimit == right.faceLimit
            && left.compact == right.compact
            && left.location == right.location
            && left.contextLocation == right.contextLocation
            && left.menuItemID == right.menuItemID
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingRowBodyRuns)
        TranscriberListRow(icon: icon, title: meeting.title,
                           subtitleLine: subtitleLine,
                           subtitleBadge: badge,
                           subtitleLineHighlights: highlights,
                           titleHighlights: highlights,
                           accessories: accessories,
                           avatars: faces,
                           // One pitch in every column, also where the row has a title alone.
                           rowHeight: TranscriberListMetrics.avatarRowHeight,
                           isSelected: isSelected,
                           accessibilityHint: "Open meeting",
                           onSelect: onSelect, onActivate: onActivate)
            .transcriberItemContextMenu(itemID: menuItemID, title: meeting.title,
                                        lazySections: menuSections,
                                        onSelect: onSelect, onClose: onMenuClose)
            .onDrag { onDragBegin() } preview: {
                FolderDragChip(title: meeting.title)
            }
    }

    /// The trailing faces, built from the compared form. With room for one circle the stack draws
    /// the face of a lone person or the count of all. A meeting without people gets no stack: an
    /// empty one takes room and splits the row into a button for each of its words.
    private var faces: AnyView? {
        guard !compact, showsFaces, !links.isEmpty else { return nil }
        return AnyView(TranscriberAvatarStack(links: links, meetingID: meeting.id, faces: faceLimit)
            .frame(maxWidth: oneFace ? rem(TranscriberBrowserMetrics.avatar) : nil))
    }
}

extension PerformanceCounters.Name {
    /// A meeting row of the list drew its body again.
    static let meetingRowBodyRuns = PerformanceCounters.Name(rawValue: "meetingRowBodyRuns")
    /// The action tree of the meetings page's action panel was built.
    static let meetingsActionTreeBuilds = PerformanceCounters.Name(rawValue: "meetingsActionTreeBuilds")
}
