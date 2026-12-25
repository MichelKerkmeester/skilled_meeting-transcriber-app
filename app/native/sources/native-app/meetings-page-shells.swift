// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Page Shells
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The equatable shells and width readers of the Meetings page. A shell compares only the values
// that decide what its part draws, so a width step inside one layout class does not describe the
// part again. Where a value follows every width step, a small child reads it from the environment
// or from its own layout, and the part around it can stand still.
import Foundation
import SwiftUI
import TranscriberCore

// MARK: - 1. PAGE PART INPUTS

/// Everything the Today band draws that belongs to the page value. Recording state,
/// availability and the menus come from observable objects inside the closure.
struct MeetingsTodayBandInputs: Equatable {
    /// How often the library let its pages draw again with equal rows, because something beside the
    /// rows changed that no page can observe.
    let announcements: Int
    let overview: TodayOverview
    let now: Date
    let selection: TodayCardID?
    let columns: Int
    let isCompact: Bool
    let holdsSecondRow: Bool
    let isFolded: Bool
    let isFinishedExpanded: Bool
    let isFinishedDisclosureSelected: Bool
    let calendarAccess: CalendarAccessSnapshot?
    let accessNotice: CalendarAccessNotice?
    let maximumHeight: CGFloat?
    let isNarrow: Bool
    let showsPane: Bool
    let zoomFactor: CGFloat
}

/// Everything the path bar draws that belongs to the page value. Menu contents read the live
/// app state inside the closure.
struct MeetingsHeaderInputs: Equatable {
    let announcements: Int
    let crumbs: [FolderBrowserCrumb]
    let meta: String
    let isNarrow: Bool
    let tight: Bool
    let view: FolderBrowserViewMode
    let iconSize: FolderIconSize
    let location: MeetingsFolderLocation
    let zoomFactor: CGFloat
    /// The folder summaries decide the counts and choices of the crumb menus.
    let summaries: MeetingsSharedArray<FolderSummary>
    let rowsCount: Int
}

/// Everything the trailing controls of the path bar draw. The model menu reads live state
/// inside the closure, so an arrow key that moves the selected row leaves the controls alone.
struct MeetingsHeaderControlInputs: Equatable {
    let announcements: Int
    let isNarrow: Bool
    let tight: Bool
    let view: FolderBrowserViewMode
    let iconSize: FolderIconSize
    let location: MeetingsFolderLocation
    let zoomFactor: CGFloat
}

/// Everything the search row draws that belongs to the page value. The filters, scope sections
/// and sort sections are built inside the closure from live state.
struct MeetingsSearchInputs: Equatable {
    let announcements: Int
    let form: MeetingsSearchRowForm
    let sort: FolderSort
    let placeholder: String
    let query: String
    let matchTotal: String?
    /// The field takes the keyboard from the page's own focus state, which no observable carries.
    let isFocused: Bool
    let personFilter: MeetingParticipantDraft?
    let selectedFilter: MeetingBrowserFilter
    let effectiveLocation: MeetingsFolderLocation
    let zoomFactor: CGFloat
}

/// Everything the browser panes draw that belongs to the page value. Widths that follow every
/// step of a resize stay out: small children read them from the environment during layout.
struct MeetingsPanesInputs: Equatable {
    let announcements: Int
    /// The loaded meetings as a whole. The rows of a place carry neither the state, the notes nor the
    /// template of a meeting, and the page draws all three.
    let records: MeetingsSharedArray<MeetingRecord>
    let settings: FolderBrowserSettings
    let isNarrow: Bool
    let location: MeetingsFolderLocation
    let showsPane: Bool
    let showsRootPlaces: Bool
    let places: CGFloat
    /// How many times the place memory has built a new place. A new value means the rows,
    /// summaries or columns changed.
    let placeRevision: Int
    let folderExpanded: Set<Int64>
    let folderEdit: TranscriberInlineEdit<Int64>?
    let titleQuery: String
    let matchCounts: [Int64: Int]
    let personFilter: MeetingParticipantDraft?
    let selectedFilter: MeetingBrowserFilter
    let chosen: FolderBrowserItem?
    let selection: FolderBrowserItem?
    let gridColumns: Int
    let foldersAsRows: Bool
    let now: Date
    let fixedNow: Date?
    let zoomFactor: CGFloat
}

/// Everything the preview pane draws that belongs to the page value. People links, folders and
/// the recording state of the meeting read live from observable state inside the closure.
struct MeetingsPreviewInputs: Equatable {
    let announcements: Int
    /// The loaded meetings as a whole. The rows of a place carry neither the state, the notes nor the
    /// template of a meeting, and the page draws all three.
    let records: MeetingsSharedArray<MeetingRecord>
    let selection: FolderBrowserItem?
    let selectedMeetingID: Int64?
    let selectedEvent: UnifiedCalendarEvent?
    let titleQuery: String
    let placeRevision: Int
    let now: Date
    let fixedNow: Date?
    let zoomFactor: CGFloat
}

/// Everything one column of the columns view draws that belongs to the page value. The column
/// width follows every step and reaches the column through the environment.
struct MeetingsColumnInputs: Equatable {
    let panes: MeetingsPanesInputs
    let columnID: String
    let isLast: Bool
}

/// The inputs of the page's model control, which reads model state from observable state.
struct MeetingsModelControlInputs: Equatable {
    let announcements: Int
    let zoomFactor: CGFloat
}

/// An array compared by its shared storage first. The page hands many of the same array values
/// back on a width step, so the pointer check skips a walk over every element. Arrays built
/// apart still compare by value.
struct MeetingsSharedArray<Element: Equatable>: Equatable {
    let values: [Element]

    init(_ values: [Element]) {
        self.values = values
    }

    static func == (left: Self, right: Self) -> Bool {
        if left.values.count != right.values.count { return false }
        if left.values.isEmpty { return true }
        let leftAddress = left.values.withUnsafeBufferPointer { $0.baseAddress }
        let rightAddress = right.values.withUnsafeBufferPointer { $0.baseAddress }
        if leftAddress == rightAddress { return true }
        return left.values == right.values
    }
}

// MARK: - 2. ENVIRONMENT WIDTHS

private struct MeetingsBrowserMainWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

private struct MeetingsBrowserColumnWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

private struct MeetingsBrowserGridFitKey: EnvironmentKey {
    static let defaultValue = FolderGridFit(columns: 1, cellWidth: 0, inset: 0)
}

extension EnvironmentValues {
    /// The width a pane has between the folder column and the preview.
    var meetingsBrowserMainWidth: CGFloat {
        get { self[MeetingsBrowserMainWidthKey.self] }
        set { self[MeetingsBrowserMainWidthKey.self] = newValue }
    }

    /// The width of one column of the columns view.
    var meetingsBrowserColumnWidth: CGFloat {
        get { self[MeetingsBrowserColumnWidthKey.self] }
        set { self[MeetingsBrowserColumnWidthKey.self] = newValue }
    }

    /// The tile fit of the icon view at the current width.
    var meetingsBrowserGridFit: FolderGridFit {
        get { self[MeetingsBrowserGridFitKey.self] }
        set { self[MeetingsBrowserGridFitKey.self] = newValue }
    }
}

/// Keeps the table column layout of one list while its width and rows stand. The header and
/// every folder row ask it at the same width during one layout pass.
final class MeetingsListLayoutCache {
    private var width: CGFloat?
    private var cached: TranscriberTableColumnLayout<FolderListColumn>?

    func layout(width: CGFloat, make: () -> TranscriberTableColumnLayout<FolderListColumn>) -> TranscriberTableColumnLayout<FolderListColumn> {
        if let cached, self.width == width { return cached }
        let made = make()
        self.width = width
        cached = made
        return made
    }
}

/// Calls its content with the current main pane width whenever that width changes, while the
/// part around it stays as it was.
struct MeetingsMainWidthContent<Content: View>: View {
    @Environment(\.meetingsBrowserMainWidth) private var width
    @ViewBuilder let content: (CGFloat) -> Content

    init(@ViewBuilder content: @escaping (CGFloat) -> Content) {
        self.content = content
    }

    var body: some View {
        content(width)
    }
}

/// Calls its content with the current column width whenever that width changes.
struct MeetingsColumnWidthContent<Content: View>: View {
    @Environment(\.meetingsBrowserColumnWidth) private var width
    @ViewBuilder let content: (CGFloat) -> Content

    init(@ViewBuilder content: @escaping (CGFloat) -> Content) {
        self.content = content
    }

    var body: some View {
        content(width)
    }
}

/// Calls its content with the current tile fit whenever that fit changes.
struct MeetingsGridFitContent<Content: View>: View {
    @Environment(\.meetingsBrowserGridFit) private var fit
    @ViewBuilder let content: (FolderGridFit) -> Content

    init(@ViewBuilder content: @escaping (FolderGridFit) -> Content) {
        self.content = content
    }

    var body: some View {
        content(fit)
    }
}

// MARK: - 3. SHELLS

/// The Today band, described again only when its inputs change. A width step inside one layout
/// class changes none of them, and the band's own layout still follows the width.
struct MeetingsTodayBandShell<Content: View>: View, Equatable {
    let inputs: MeetingsTodayBandInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsTodayBandInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsTodayBandRuns, scope: counterScope)
        content(inputs)
    }
}

/// The path bar, described again only when its crumbs, meta or controls change.
struct MeetingsHeaderShell<Content: View>: View, Equatable {
    let inputs: MeetingsHeaderInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsHeaderInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsHeaderRuns, scope: counterScope)
        content(inputs)
    }
}

/// The trailing controls of the path bar, described again only when their own inputs change.
/// An arrow key changes the crumbs and not these controls.
struct MeetingsHeaderControlShell<Content: View>: View, Equatable {
    let inputs: MeetingsHeaderControlInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsHeaderControlInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsHeaderControlRuns, scope: counterScope)
        content(inputs)
    }
}

/// The search row, described again only when its form, text or filters change.
struct MeetingsSearchShell<Content: View>: View, Equatable {
    let inputs: MeetingsSearchInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsSearchInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsSearchRuns, scope: counterScope)
        content(inputs)
    }
}

/// The browser panes, described again only when their inputs change.
struct MeetingsPanesShell<Content: View>: View, Equatable {
    let inputs: MeetingsPanesInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsPanesInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsPanesRuns, scope: counterScope)
        content(inputs)
    }
}

/// The preview pane, described again only when the selected item or its page data changes.
struct MeetingsPreviewShell<Content: View>: View, Equatable {
    let inputs: MeetingsPreviewInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsPreviewInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsPreviewRuns, scope: counterScope)
        content(inputs)
    }
}

/// The page's model control, described again only when the zoom changes. Its menus read model
/// state from observable state inside the closure.
struct MeetingsModelControlShell<Content: View>: View, Equatable {
    let inputs: MeetingsModelControlInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsModelControlInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsModelControlRuns, scope: counterScope)
        content(inputs)
    }
}

/// One column of the columns view, described again only when its own column data changes.
struct MeetingsColumnShell<Content: View>: View, Equatable {
    let inputs: MeetingsColumnInputs
    let counterScope: String
    @ViewBuilder let content: (MeetingsColumnInputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingsColumnRuns, scope: counterScope)
        content(inputs)
    }
}

/// Content that keeps its drawn tree while its inputs stand, for the inside of a width reader.
struct MeetingsStill<Inputs: Equatable, Content: View>: View, Equatable {
    let inputs: Inputs
    @ViewBuilder let content: (Inputs) -> Content

    static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        content(inputs)
    }
}

// MARK: - 4. COUNTERS

extension PerformanceCounters.Name {
    /// The Today band shell described its band again.
    static let meetingsTodayBandRuns = PerformanceCounters.Name(rawValue: "meetingsTodayBandRuns")
    /// The path bar shell described its bar again.
    static let meetingsHeaderRuns = PerformanceCounters.Name(rawValue: "meetingsHeaderRuns")
    /// The trailing controls of the path bar were described again.
    static let meetingsHeaderControlRuns = PerformanceCounters.Name(rawValue: "meetingsHeaderControlRuns")
    /// The search row shell described its row again.
    static let meetingsSearchRuns = PerformanceCounters.Name(rawValue: "meetingsSearchRuns")
    /// The browser panes shell described its panes again.
    static let meetingsPanesRuns = PerformanceCounters.Name(rawValue: "meetingsPanesRuns")
    /// The preview pane shell described its pane again.
    static let meetingsPreviewRuns = PerformanceCounters.Name(rawValue: "meetingsPreviewRuns")
    /// The page's model control was described again.
    static let meetingsModelControlRuns = PerformanceCounters.Name(rawValue: "meetingsModelControlRuns")
    /// One column of the columns view was described again.
    static let meetingsColumnRuns = PerformanceCounters.Name(rawValue: "meetingsColumnRuns")
    /// The Today overview was computed rather than read from its memory.
    static let meetingsTodayOverviewsMade = PerformanceCounters.Name(rawValue: "meetingsTodayOverviewsMade")
}
