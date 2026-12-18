// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Folder Browser
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
// The Finder-like browser Folder mode draws on the Meetings page: the timeline folder tile,
// the meeting thumbnail, the folder summary in the preview pane, the location row, the foot path
// bar whose parts open the shared Menu panel, the folded Today line, the list rows and the
// Miller columns. The rules behind them live in meetings-list-layout.swift.
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. FOLDER TILE
/// The round-four timeline tile: a flat raised plate with a hairline edge whose lower half is an
/// eight-week timeline of the folder's meetings, one thin bar per meeting at its date, its height
/// the meeting's length, the newest bar in Mist. The semantic zoom picks the tier from the
/// unzoomed width: small under 64, medium 64 to 119, large 120 and up. Empty is an unfilled plate
/// with a dashed edge and "Empty" from medium up; Unfiled keeps the filled plate with a dashed
/// edge.
struct FolderTile: View {
    let summary: FolderSummary
    /// The tile's width at 100 percent zoom: 48, 96 or 144. The tier is read from this.
    let width: CGFloat
    var state: MuesliTileState = .rest

    private var tier: FolderTileTier { FolderTileTier(unzoomedWidth: width) }
    private var isEmpty: Bool { summary.isEmpty }
    private var radius: CGFloat {
        switch tier {
        case .small: return MuesliTheme.cornerSmall
        case .medium: return MuesliTheme.cornerMedium
        case .large: return MuesliTheme.cornerLarge
        }
    }
    private var pad: CGFloat {
        switch tier {
        case .small: return rem(5)
        case .medium: return rem(9)
        case .large: return rem(12)
        }
    }
    private var barWidth: CGFloat {
        switch tier {
        case .small: return rem(1.2)
        case .medium: return rem(1.6)
        case .large: return rem(2)
        }
    }
    private var baseY: CGFloat { drawnHeight - pad - (tier == .large ? rem(12) : 0) }
    private var topY: CGFloat { drawnHeight * (tier == .small ? 0.30 : 0.42) }
    private var drawnWidth: CGFloat { rem(width) }
    private var drawnHeight: CGFloat { drawnWidth * 0.78 }

    private var plateFill: Color { isEmpty ? .clear : state.plateFill }

    private var plateEdge: Color {
        if isEmpty {
            return state == .selected ? MuesliTheme.borderStrong : MuesliTheme.surfaceBorder
        }
        return state.plateEdge
    }

    var body: some View {
        let w = drawnWidth
        let h = drawnHeight
        ZStack {
            plate(w: w, h: h)
            if !isEmpty {
                timeline(w: w, h: h)
                topLabels(w: w, h: h)
                if tier == .large { monthLabels(w: w, h: h) }
            } else if tier != .small {
                Text("Empty")
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textTertiary)
            }
        }
        .frame(width: w, height: h)
        .accessibilityHidden(true)
    }

    private func plate(w: CGFloat, h: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return ZStack {
            if !isEmpty {
                shape.fill(plateFill)
            }
            if isEmpty || summary.isUnfiled {
                shape.strokeBorder(plateEdge, style: StrokeStyle(lineWidth: 1, dash: [rem(4), rem(3)]))
            } else {
                shape.strokeBorder(plateEdge, lineWidth: 1)
            }
        }
        .frame(width: w, height: h)
    }

    private func timeline(w: CGFloat, h: CGFloat) -> some View {
        let axisBase = baseY
        let top = topY
        let padding = pad
        let bar = barWidth
        let spans = summary.recentMeetings
        let windowStart = summary.timelineWindow.start
        let windowDuration = max(summary.timelineWindow.duration, 1)
        return Canvas { context, _ in
            var axis = Path()
            axis.move(to: CGPoint(x: padding, y: axisBase))
            axis.addLine(to: CGPoint(x: w - padding, y: axisBase))
            context.stroke(axis, with: .color(.white.opacity(MuesliTheme.opacitySubtle)), lineWidth: 1)
            let span = max(w - 2 * padding, 1)
            let maxHeight = max(axisBase - top, 0)
            let newest = FolderSummaryLogic.newestSpanIndex(spans)
            for (index, meeting) in spans.enumerated() {
                let fraction = min(max(meeting.start.timeIntervalSince(windowStart) / windowDuration, 0), 1)
                let x = padding + span * fraction
                let height = max(rem(2), maxHeight * min(1, meeting.duration / 3_600))
                let rect = CGRect(x: x - bar / 2, y: axisBase - height, width: bar, height: height)
                let color = index == newest
                    ? MuesliTheme.accent
                    : Color.white.opacity(MuesliTheme.opacityMedium)
                context.fill(Path(roundedRect: rect, cornerRadius: bar / 2), with: .color(color))
            }
        }
        .frame(width: w, height: h)
        .allowsHitTesting(false)
    }

    private func topLabels(w: CGFloat, h: CGFloat) -> some View {
        let newest = summary.newestMeetings.first
        let now = summary.timelineWindow.end
        return HStack(alignment: .top, spacing: 0) {
            if tier != .small, let newest {
                Text(tier == .large
                     ? FolderBrowserLogic.shortDate(newest.date, now: now)
                     : FolderBrowserLogic.tileDateLabel(newest.date, now: now))
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if tier == .large, let newest, let length = MeetingsListFormatting.shortDuration(newest.duration) {
                Text(length)
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, pad)
        .padding(.top, pad)
        .frame(width: w, height: h, alignment: .top)
        .allowsHitTesting(false)
    }

    private func monthLabels(w: CGFloat, h: CGFloat) -> some View {
        let span = max(w - 2 * pad, 1)
        // Each name sits under the middle of its month, held a short name's half width inside
        // the padding so the current month never runs into the plate's rounded edge.
        let inset = pad + rem(11)
        let marks = FolderSummaryLogic.monthMarks(window: summary.timelineWindow)
        return ZStack(alignment: .topLeading) {
            ForEach(Array(marks.enumerated()), id: \.offset) { pair in
                Text(pair.element.label)
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .position(x: min(max(pad + span * pair.element.fraction, inset), w - inset), y: baseY + rem(7))
            }
        }
        .frame(width: w, height: h)
        .allowsHitTesting(false)
    }
}

/// The name under a tile, in primary ink with the selected pill behind it.
struct FolderTileLabel: View {
    let text: String
    let state: MuesliTileState

    var body: some View {
        Text(text)
            .font(MuesliTheme.font(size: 12, weight: .medium))
            .foregroundStyle(MuesliTheme.textPrimary)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, rem(6))
            .padding(.vertical, rem(1))
            .background {
                if state == .selected {
                    RoundedRectangle(cornerRadius: rem(5)).fill(MuesliTheme.listIron)
                }
            }
    }
}

/// The quiet info line under a tile's name.
struct FolderTileMeta: View {
    let text: String

    var body: some View {
        Text(text)
            .font(MuesliTheme.metadata())
            .foregroundStyle(MuesliTheme.textTertiary)
            .lineLimit(1)
    }
}

// MARK: - 3. MEETING THUMBNAIL
/// A meeting inside a folder in icon view: a page with a title bar, summary lines, a waveform
/// and its length, never a second kind of folder card.
struct MeetingThumbnail: View {
    let duration: TimeInterval
    let width: CGFloat
    var state: MuesliTileState = .rest

    private var pageWidth: CGFloat { rem(width) }
    private var pageHeight: CGFloat { pageWidth * 1.26 }
    private var radius: CGFloat { width < 56 ? MuesliTheme.cornerSmall : MuesliTheme.cornerMedium }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: radius).fill(state.plateFill)
            RoundedRectangle(cornerRadius: radius).strokeBorder(state.plateEdge, lineWidth: 1)
            VStack(alignment: .leading, spacing: rem(4)) {
                Capsule().fill(Color.white.opacity(MuesliTheme.opacityStrong))
                    .frame(width: pageWidth * 0.42, height: rem(3))
                Capsule().fill(MuesliTheme.textTertiary)
                    .frame(width: pageWidth * 0.28, height: rem(2))
                Spacer(minLength: 0)
                HStack(spacing: rem(4)) {
                    MuesliIcon(.waveform, size: MuesliTheme.glyphSmall)
                        .foregroundStyle(MuesliTheme.textSecondary)
                    if width >= 52, let length = MeetingsListFormatting.shortDuration(duration) {
                        Text(length)
                            .font(MuesliTheme.metadata())
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(rem(6))
        }
        .frame(width: pageWidth, height: pageHeight)
        .accessibilityHidden(true)
    }
}

// MARK: - 4. FOLDER SUMMARY PANE
/// The folder variant of the preview pane: the folder's large tile above its name, its facts and
/// its newest three meetings.
struct FolderSummaryDetail: View {
    let summary: FolderSummary
    let now: Date
    var onOpenMeeting: ((Int64) -> Void)? = nil

    private var subtitle: String {
        let kind = summary.isUnfiled ? "Unfiled" : "Folder"
        return "\(kind), \(summary.isEmpty ? "Empty" : FolderBrowserLogic.countLabel(summary.count))"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                FolderTile(summary: summary, width: 144, state: .rest)
                    .padding(.bottom, rem(12))
                Text(summary.name)
                    .font(MuesliTheme.font(size: 15, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .padding(.top, rem(3))
                facts
                    .padding(.top, rem(14))
                Text("Newest in this folder")
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .padding(.top, rem(14))
                    .padding(.bottom, rem(4))
                if summary.newestMeetings.isEmpty {
                    Text("No meetings yet.")
                        .font(MuesliTheme.callout())
                        .foregroundStyle(MuesliTheme.textTertiary)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(summary.newestMeetings, id: \.id) { latest in
                            newestRow(latest)
                        }
                    }
                }
            }
            .padding(.horizontal, rem(18))
            .padding(.top, rem(16))
            .padding(.bottom, rem(16))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(MuesliTheme.backgroundBase)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Details")
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: rem(6)) {
            factRow("Last meeting") {
                Text(summary.newestDate.map { FolderBrowserLogic.shortDate($0, now: now) } ?? "None")
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            factRow("Recorded") {
                Text(FolderBrowserLogic.recordedLabel(summary.totalDuration) ?? "None")
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .monospacedDigit()
            }
            factRow("People") {
                peopleView
            }
        }
        .padding(.vertical, rem(12))
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(MuesliTheme.listHairline).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(MuesliTheme.listHairline).frame(height: 1) }
    }

    private func factRow<Value: View>(_ label: String, @ViewBuilder value: () -> Value) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: rem(10)) {
            Text(label)
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(80), alignment: .leading)
            value()
        }
        .padding(.vertical, rem(1.75))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var peopleView: some View {
        if summary.people.isEmpty {
            Text("None")
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textSecondary)
        } else {
            let shown = Array(summary.people.prefix(4))
            let extra = summary.people.count - shown.count
            HStack(spacing: rem(4)) {
                ForEach(shown, id: \.self) { person in
                    MuesliListAvatar(name: person, size: 22, fontSize: 9)
                }
                if extra > 0 {
                    Text("+\(extra)")
                        .font(MuesliTheme.font(size: 12))
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .padding(.leading, rem(4))
                }
            }
            .help(summary.people.joined(separator: "\n"))
            .accessibilityLabel(summary.people.joined(separator: ", "))
        }
    }

    @ViewBuilder
    private func newestRow(_ latest: FolderLatestMeeting) -> some View {
        let content = HStack(spacing: rem(8)) {
            MuesliIcon(.waveform, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(14))
                .accessibilityHidden(true)
            Text(latest.title)
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: rem(8))
            Text(FolderBrowserLogic.shortDate(latest.date, now: now))
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.listAsh)
                .lineLimit(1)
        }
        .frame(height: rem(28))
        if let onOpenMeeting {
            Button { onOpenMeeting(latest.id) } label: { content }
                .buttonStyle(.plain)
                .accessibilityLabel("\(latest.title), \(FolderBrowserLogic.shortDate(latest.date, now: now))")
                .accessibilityHint("Open meeting")
        } else {
            content
        }
    }
}

// MARK: - 5. LOCATION ROW
/// The row over the browser: back and forward, the current place's symbol and name, and a quiet
/// figure on the right.
struct FolderBrowserLocationRow: View {
    let title: String
    let symbol: String
    let meta: String
    let canGoBack: Bool
    let canGoForward: Bool
    let onBack: () -> Void
    let onForward: () -> Void

    var body: some View {
        HStack(spacing: rem(4)) {
            chevron("chevron.left", label: "Back", shortcut: FolderBrowserLogic.backShortcut,
                    enabled: canGoBack, action: onBack)
            chevron("chevron.right", label: "Forward", shortcut: FolderBrowserLogic.forwardShortcut,
                    enabled: canGoForward, action: onForward)
            HStack(spacing: rem(8)) {
                MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphMedium)
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .frame(width: rem(16))
                    .accessibilityHidden(true)
                Text(title)
                    .font(MuesliTheme.font(size: 15, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
            }
            .padding(.leading, rem(4))
            Spacer(minLength: rem(8))
            Text(meta)
                .font(MuesliTheme.font(size: 12, weight: .medium))
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
        }
        .padding(.horizontal, rem(12))
        .frame(height: rem(40))
        .background(MuesliTheme.backgroundBase)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private func chevron(_ name: String, label: String, shortcut: MuesliShortcut, enabled: Bool,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MuesliStoredIcon(symbol: name, size: MuesliTheme.glyphSmall)
                .foregroundStyle(enabled ? MuesliTheme.textPrimary : MuesliTheme.textTertiary)
                .frame(width: rem(24), height: rem(24))
                .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .disabled(!enabled)
        .help("\(label) (\(shortcut.label))")
        .accessibilityLabel(label)
        .accessibilityHint(shortcut.label)
    }
}

// MARK: - 6. PATH BAR
/// The foot of the browser: the shared path bar over the browsed path, each folder part opening
/// the folders at its level, with the quiet figure and, in icon view, the icon-size slider as
/// its trailing accessory.
struct FolderBrowserPathBar: View {
    let crumbs: [FolderBrowserCrumb]
    let meta: String
    let menuSections: (FolderBrowserCrumb) -> [MuesliActionSection]
    var showsSizeSlider = false
    @Binding var iconSize: FolderIconSize
    var onSliderFocusChange: ((Bool) -> Void)? = nil

    private var items: [MuesliPathBarItem] {
        crumbs.enumerated().map { offset, crumb in
            MuesliPathBarItem(id: crumb.id, title: crumb.title, symbol: crumb.symbol,
                              isCurrent: offset == crumbs.count - 1, hasMenu: crumb.hasMenu,
                              help: crumb.hasMenu ? "\(crumb.title), opens the folders at this level" : nil)
        }
    }

    var body: some View {
        MuesliPathBar(
            items: items,
            menuSections: { item in crumbs.first { $0.id == item.id }.map(menuSections) ?? [] },
            menuIDPrefix: "folder-path"
        ) {
            Text(meta)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
            if showsSizeSlider {
                MuesliSlider(values: FolderIconSize.allCases, selection: $iconSize,
                             label: "Icon size", valueLabel: { $0.label }, trackWidth: 96,
                             onFocusChange: onSliderFocusChange)
                    .padding(.leading, rem(6))
            }
        }
    }
}

// MARK: - 7. TODAY LINE
/// Folder mode's one-line Today band: the day, its counts and the next meeting, with Command-T to
/// join the next meeting and Option-Command-T to show the full Today band in Date mode.
struct FolderBrowserTodayLine: View {
    let overview: TodayOverview
    let onJoinNext: () -> Void
    let onShowToday: () -> Void

    static let showTodayShortcut = MuesliShortcut("t", [.command, .option])

    private var nextCard: TodayCard? {
        overview.cards.first { $0.kind == .live }
            ?? overview.cards.first { $0.kind == .upcoming }
            ?? overview.cards.last
    }

    private var dayLabel: String {
        overview.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    var body: some View {
        HStack(spacing: rem(8)) {
            Text("Today")
                .font(MuesliTheme.font(size: 12, weight: .semibold))
                .foregroundStyle(MuesliTheme.textPrimary)
            Text(dayLabel)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
            dot
            Text(overview.isEmpty ? overview.emptyLine : overview.countLine)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
            if let nextCard {
                dot
                Text(nextLabel(nextCard))
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: rem(8))
            if nextCard != nil {
                quietAction("join next", shortcut: MeetingsBottomEdge.todayShortcut, action: onJoinNext)
            }
            quietAction("show today", shortcut: Self.showTodayShortcut, action: onShowToday)
        }
        .padding(.horizontal, rem(16))
        .frame(height: rem(34))
        .background(MuesliTheme.backgroundBase)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var dot: some View {
        Circle()
            .fill(MuesliTheme.textTertiary)
            .frame(width: rem(3), height: rem(3))
            .accessibilityHidden(true)
    }

    private func nextLabel(_ card: TodayCard) -> String {
        let time = card.start.formatted(date: .omitted, time: .shortened)
        return "Next \(time) \(card.title)"
    }

    private func quietAction(_ title: String, shortcut: MuesliShortcut, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: rem(4)) {
                Text(title)
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textSecondary)
                MuesliShortcutHint(shortcut: shortcut)
            }
            .padding(.horizontal, rem(4))
            .frame(minHeight: rem(24))
            .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .fixedSize()
        .accessibilityLabel("\(title), \(shortcut.label)")
    }
}

// MARK: - 8. LIST ROW
/// One row of the list view: the folder or meeting with the columns the header lays out, the
/// disclosure triangle for a folder that holds subfolders, and the selection plate.
struct FolderBrowserListRowView: View {
    let row: FolderBrowserLogic.ListRow
    let layout: MuesliTableColumnLayout<FolderListColumn>
    let now: Date
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void
    let onToggleDisclosure: () -> Void
    @State private var isHovered = false

    static let rowHeight: CGFloat = 30

    var body: some View {
        HStack(spacing: rem(MuesliInlineTableMetrics.columnGap)) {
            ForEach(layout.columns) { column in
                cell(column.key)
                    .frame(width: layout.width(column.key), alignment: .leading)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, rem(MuesliInlineTableMetrics.horizontalInset))
        .frame(height: rem(Self.rowHeight))
        .background(MuesliSelectionPlate(isSelected: isSelected, isHovering: isHovered,
                                         radius: rem(MuesliInlineTableMetrics.rowRadius)))
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onOpen)
        .simultaneousGesture(TapGesture().onEnded { onSelect() })
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func cell(_ column: FolderListColumn) -> some View {
        switch column {
        case .name: nameCell
        case .latest: secondaryText(latestText).help(latestText)
        case .lastMeeting: secondaryText(dateText)
        case .meetings: numberText(folder.map { "\($0.count)" } ?? "")
        case .recorded: numberText(durationText)
        case .people: numberText(folder.map { $0.people.isEmpty ? "" : "\($0.people.count)" } ?? "")
        }
    }

    private var folder: FolderSummary? { row.summary }
    private var meeting: FolderMeetingRow? { row.meeting }

    private var displayName: String {
        if let folder { return folder.name }
        if let meeting { return meeting.title }
        return ""
    }

    private var latestText: String {
        guard let folder else { return "" }
        return FolderBrowserLogic.latestLabel(folder, now: now)
    }

    private var dateText: String {
        if let folder {
            return folder.newestDate.map { FolderBrowserLogic.shortDate($0, now: now) } ?? "None"
        }
        guard let meeting, let date = MeetingBrowserLogic.parseDate(meeting.startTime) else { return "" }
        return FolderBrowserLogic.shortDate(date, now: now)
    }

    private var durationText: String {
        if let folder { return FolderBrowserLogic.recordedLabel(folder.totalDuration) ?? "" }
        return MeetingsListFormatting.shortDuration(meeting?.durationSeconds ?? 0) ?? ""
    }

    private var nameCell: some View {
        HStack(spacing: rem(4)) {
            if row.meeting == nil {
                if row.hasChildren {
                    MuesliTableDisclosure(isExpanded: row.isExpanded, label: displayName, onToggle: onToggleDisclosure)
                } else {
                    Color.clear.frame(width: MuesliTableDisclosure.width, height: 1)
                }
                MuesliIcon((row.item == .unfiled) ? .tray : .folderSimple, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .frame(width: rem(16))
                    .accessibilityHidden(true)
            } else {
                MuesliIcon(.waveform, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .frame(width: rem(16))
                    .padding(.leading, MuesliTableDisclosure.width)
                    .accessibilityHidden(true)
            }
            Text(displayName)
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        // A subfolder folded out under its parent steps in by one disclosure width per level,
        // as Finder's list view does, so the outline reads without the triangles.
        .padding(.leading, CGFloat(row.depth) * MuesliTableDisclosure.width)
        .padding(.horizontal, rem(MuesliInlineTableMetrics.cellInset))
        .frame(minHeight: rem(MuesliInlineTableMetrics.cellHeight), alignment: .leading)
        .help(displayName)
    }

    private func secondaryText(_ text: String) -> some View {
        Text(text)
            .font(MuesliTheme.font(size: 12))
            .foregroundStyle(MuesliTheme.textSecondary)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, rem(MuesliInlineTableMetrics.cellInset))
    }

    private func numberText(_ text: String) -> some View {
        Text(text)
            .font(MuesliTheme.font(size: 12))
            .foregroundStyle(MuesliTheme.textTertiary)
            .monospacedDigit()
            .lineLimit(1)
            .padding(.horizontal, rem(MuesliInlineTableMetrics.cellInset))
    }
}

// MARK: - 9. COLUMNS
/// One row of a Miller column: a folder, Unfiled or a meeting, on the selection plate when it is
/// the row the column highlights.
struct FolderBrowserColumnRow: View {
    let symbol: String
    let title: String
    let trailing: String
    /// The newest meeting under a folder, as the list view's Latest column shows it.
    var latest: String? = nil
    var showsChevron = false
    var isSelected = false
    var accessibilityLabel: String? = nil
    let onSelect: () -> Void
    let onOpen: () -> Void
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: rem(8)) {
            MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(14))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: rem(1)) {
                Text(title)
                    .font(MuesliTheme.font(size: 13))
                    .foregroundStyle(MuesliTheme.textPrimary)
                if let latest {
                    Text(latest)
                        .font(MuesliTheme.metadata())
                        .foregroundStyle(MuesliTheme.textTertiary)
                }
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .help([title, latest].compactMap { $0 }.joined(separator: "\n"))
            Spacer(minLength: rem(6))
            if !trailing.isEmpty {
                Text(trailing)
                    .font(MuesliTheme.font(size: 12, weight: .medium))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            if showsChevron {
                MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, rem(8))
        .frame(height: rem(latest == nil ? 26 : 38))
        .background(MuesliSelectionPlate(isSelected: isSelected, isHovering: isHovered, radius: MuesliTheme.cornerSmall))
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onOpen)
        .simultaneousGesture(TapGesture().onEnded { onSelect() })
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel ?? title)
        .accessibilityValue(latest.map { "Latest, \($0)" } ?? "")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onOpen)
    }
}

/// The Finder column view: one column per folder level from the top level down to the browsed
/// folder, whose own contents close the row, with the selected row on each column's plate.
struct FolderBrowserColumnView: View {
    let columns: [FolderBrowserColumn]
    let selection: FolderBrowserItem?
    let now: Date
    let onNavigate: (MeetingsFolderLocation) -> Void
    let onSelect: (FolderBrowserItem) -> Void
    let onOpenMeeting: (Int64) -> Void
    /// The width the browser gives the columns, so a short path fills it.
    var availableWidth: CGFloat = 0

    /// The narrowest and widest a column draws, in unzoomed points. The widest is the preview
    /// pane's width, so a column never outgrows the pane beside it.
    static let columnWidth: CGFloat = 220
    static let maximumColumnWidth: CGFloat = MeetingsListLogic.detailPaneWidth

    var body: some View {
        let width = FolderBrowserLogic.columnWidth(available: availableWidth, count: columns.count,
                                                   minimum: rem(Self.columnWidth), maximum: rem(Self.maximumColumnWidth))
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(Array(columns.enumerated()), id: \.element.id) { pair in
                        columnView(pair.element, index: pair.offset)
                            .frame(width: width)
                            .id(pair.element.id)
                        if pair.offset < columns.count - 1 {
                            Rectangle()
                                .fill(MuesliTheme.listHairline)
                                .frame(width: 1)
                                .frame(maxHeight: .infinity)
                                .allowsHitTesting(false)
                        }
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
            // A deep path opens on its newest column, as Finder scrolls to the browsed level.
            .onChange(of: columns.last?.id, initial: true) { _, id in
                if let id { proxy.scrollTo(id, anchor: .trailing) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func rowID(_ item: FolderBrowserItem) -> String {
        switch item {
        case .folder(let id): return "folder-\(id)"
        case .unfiled: return "unfiled"
        case .meeting(let id): return "meeting-\(id)"
        }
    }

    private func highlightedItem(in column: FolderBrowserColumn, index: Int) -> FolderBrowserItem? {
        if let selection, column.entries.items.contains(selection) { return selection }
        guard index + 1 < columns.count else { return nil }
        let next = columns[index + 1].id
        if next == "unfiled" { return .unfiled }
        if next.hasPrefix("folder-"), let id = Int64(next.dropFirst("folder-".count)) { return .folder(id) }
        return nil
    }

    private func columnView(_ column: FolderBrowserColumn, index: Int) -> some View {
        let highlighted = highlightedItem(in: column, index: index)
        return VStack(alignment: .leading, spacing: rem(2)) {
            Text(column.title)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
                .padding(.horizontal, rem(8))
                .padding(.top, rem(8))
                .padding(.bottom, rem(2))
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: rem(1)) {
                        ForEach(column.entries.folders) { folder in
                            if let id = folder.id {
                                FolderBrowserColumnRow(
                                    symbol: "folder",
                                    title: folder.name,
                                    trailing: "\(folder.count)",
                                    latest: FolderBrowserLogic.latestLabel(folder, now: now),
                                    showsChevron: true,
                                    isSelected: highlighted == .folder(id),
                                    accessibilityLabel: FolderBrowserLogic.tileAccessibilityLabel(folder, now: now),
                                    onSelect: { onNavigate(.folder(id)) },
                                    onOpen: { onNavigate(.folder(id)) }
                                )
                                .id(rowID(.folder(id)))
                            }
                        }
                        if let unfiled = column.entries.unfiled {
                            FolderBrowserColumnRow(
                                symbol: "tray",
                                title: "Unfiled",
                                trailing: "\(unfiled.count)",
                                latest: FolderBrowserLogic.latestLabel(unfiled, now: now),
                                showsChevron: true,
                                isSelected: highlighted == .unfiled,
                                accessibilityLabel: FolderBrowserLogic.tileAccessibilityLabel(unfiled, now: now),
                                onSelect: { onNavigate(.unfiled) },
                                onOpen: { onNavigate(.unfiled) }
                            )
                            .id(rowID(.unfiled))
                        }
                        if column.entries.folders.isEmpty && column.entries.unfiled == nil && column.entries.meetings.isEmpty {
                            Text("No subfolders or meetings")
                                .font(MuesliTheme.metadata())
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .padding(.horizontal, rem(8))
                                .padding(.vertical, rem(6))
                        }
                        ForEach(column.entries.meetings) { meeting in
                            let date = MeetingBrowserLogic.parseDate(meeting.startTime)
                            let facts = [date.map { FolderBrowserLogic.tileDateLabel($0, now: now) },
                                         MeetingsListFormatting.shortDuration(meeting.durationSeconds)]
                                .compactMap { $0 }
                            FolderBrowserColumnRow(
                                symbol: "waveform",
                                title: meeting.title,
                                trailing: facts.joined(separator: " · "),
                                isSelected: highlighted == .meeting(meeting.id),
                                accessibilityLabel: ([meeting.title] + facts).joined(separator: ", "),
                                onSelect: { onSelect(.meeting(meeting.id)) },
                                onOpen: { onOpenMeeting(meeting.id) }
                            )
                            .id(rowID(.meeting(meeting.id)))
                        }
                    }
                    .padding(.horizontal, rem(4))
                    .padding(.bottom, rem(8))
                }
                .onChange(of: highlighted) { _, item in
                    if let item { proxy.scrollTo(rowID(item)) }
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
    }
}
