// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Folder Browser
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The Finder-like meetings browser on the Meetings page: the timeline folder tile, the meeting
// thumbnail, the folder summary in the preview pane, the one-row header path bar whose parts
// open the shared Menu panel, the folded Today line, the list rows and the Miller columns.
// The rules behind them live in meetings-list-layout.swift.
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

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
    var state: TranscriberTileState = .rest

    private var tier: FolderTileTier { FolderTileTier(unzoomedWidth: width) }
    private var isEmpty: Bool { summary.isEmpty }
    private var radius: CGFloat {
        switch tier {
        case .small: return TranscriberTheme.cornerSmall
        case .medium: return TranscriberTheme.cornerMedium
        case .large: return TranscriberTheme.cornerLarge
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
            return state == .selected ? TranscriberTheme.borderStrong : TranscriberTheme.surfaceBorder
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
            context.stroke(axis, with: .color(.white.opacity(TranscriberTheme.opacitySubtle)), lineWidth: 1)
            let span = max(w - 2 * padding, 1)
            let maxHeight = max(axisBase - top, 0)
            let newest = FolderSummaryLogic.newestSpanIndex(spans)
            for (index, meeting) in spans.enumerated() {
                let fraction = min(max(meeting.start.timeIntervalSince(windowStart) / windowDuration, 0), 1)
                let x = padding + span * fraction
                let height = max(rem(2), maxHeight * min(1, meeting.duration / 3_600))
                let rect = CGRect(x: x - bar / 2, y: axisBase - height, width: bar, height: height)
                let color = index == newest
                    ? TranscriberTheme.accent
                    : TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacityMedium)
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
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if tier == .large, let newest, let length = MeetingsListFormatting.shortDuration(newest.duration) {
                Text(length)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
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
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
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
    let state: TranscriberTileState

    var body: some View {
        Text(text)
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, TranscriberTheme.spacing6)
            .padding(.vertical, FolderBrowserViewMetrics.tileLabelVerticalInset)
            .background {
                if state == .selected {
                    RoundedRectangle(cornerRadius: FolderBrowserViewMetrics.tileLabelCorner).fill(TranscriberTheme.listIron)
                }
            }
    }
}

/// The quiet info line under a tile's name.
struct FolderTileMeta: View {
    let text: String

    var body: some View {
        Text(text)
            .font(TranscriberTheme.metadata())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .lineLimit(1)
    }
}

// MARK: - 4. FOLDER SUMMARY PANE
/// The folder variant of the preview pane: the folder's large tile above its name, its facts and
/// its newest three meetings.
struct FolderSummaryDetail: View {
    let summary: FolderSummary
    let now: Date
    /// Names a place that is not a folder, such as All meetings, in place of Folder or Unfiled.
    var kindLabel: String? = nil
    var onOpenMeeting: ((Int64) -> Void)? = nil

    private var subtitle: String {
        let kind = kindLabel ?? (summary.isUnfiled ? "Unfiled" : "Folder")
        return "\(kind), \(summary.isEmpty ? "Empty" : FolderBrowserLogic.countLabel(summary.count))"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                FolderTile(summary: summary, width: 144, state: .rest)
                    .padding(.bottom, TranscriberTheme.spacing12)
                Text(summary.name)
                    .font(TranscriberTheme.paneTitle())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.top, FolderBrowserViewMetrics.subtitleTopInset)
                facts
                    .padding(.top, FolderBrowserViewMetrics.sectionSpacing)
                Text(kindLabel == nil ? "Newest in this folder" : "Newest meetings")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .padding(.top, FolderBrowserViewMetrics.sectionSpacing)
                    .padding(.bottom, TranscriberTheme.spacing4)
                if summary.newestMeetings.isEmpty {
                    Text("No meetings yet.")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(summary.newestMeetings, id: \.id) { latest in
                            newestRow(latest)
                        }
                    }
                }
            }
            .padding(.horizontal, FolderBrowserViewMetrics.paneHorizontalInset)
            .padding(.top, TranscriberTheme.spacing16)
            .padding(.bottom, TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(TranscriberTheme.backgroundBase)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Details")
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            factRow("Last meeting") {
                Text(summary.newestDate.map { FolderBrowserLogic.shortDate($0, now: now) } ?? "None")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            factRow("Recorded") {
                Text(FolderBrowserLogic.recordedLabel(summary.totalDuration) ?? "None")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .monospacedDigit()
            }
            factRow("People") {
                peopleView
            }
        }
        .padding(.vertical, TranscriberTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1) }
    }

    private func factRow<Value: View>(_ label: String, @ViewBuilder value: () -> Value) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: FolderBrowserViewMetrics.factLabelSpacing) {
            Text(label)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(80), alignment: .leading)
            value()
        }
        .padding(.vertical, FolderBrowserViewMetrics.factRowVerticalInset)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var peopleView: some View {
        if summary.people.isEmpty {
            Text("None")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
        } else {
            let shown = Array(summary.people.prefix(4))
            let extra = summary.people.count - shown.count
            HStack(spacing: TranscriberTheme.spacing4) {
                ForEach(shown, id: \.self) { person in
                    TranscriberAvatar(name: person, size: 22, fontSize: 9)
                }
                if extra > 0 {
                    Text("+\(extra)")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .padding(.leading, TranscriberTheme.spacing4)
                }
            }
            .help(summary.people.joined(separator: "\n"))
            .accessibilityLabel(summary.people.joined(separator: ", "))
        }
    }

    @ViewBuilder
    private func newestRow(_ latest: FolderLatestMeeting) -> some View {
        let content = HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(14))
                .accessibilityHidden(true)
            Text(latest.title)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: rem(8))
            Text(FolderBrowserLogic.shortDate(latest.date, now: now))
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.listAsh)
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

// MARK: - 5. HEADER
struct FolderBrowserCrumbLabel: View {
    let crumb: FolderBrowserCrumb
    let isCurrent: Bool
    let isMenuTrigger: Bool
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: FolderBrowserViewMetrics.crumbSpacing) {
            TranscriberStoredIcon(symbol: crumb.symbol, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(isCurrent ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
            Text(crumb.title)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(isCurrent ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .lineLimit(1)
            if isMenuTrigger, isHovered {
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, FolderBrowserViewMetrics.crumbHorizontalInset)
        .frame(height: rem(20))
        .background {
            if isHovered {
                RoundedRectangle(cornerRadius: FolderBrowserViewMetrics.crumbCorner).fill(TranscriberTheme.surfaceSelected)
            }
        }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }
}

/// The browser's one header row: back and forward, the full path from Meetings down to the
/// selection with each folder part opening the folders at its level in the Menu panel, the quiet
/// count and length figure, then the caller's controls such as the slider and the view switch.
/// A path too long for the row folds its middle parts into an ellipsis, as Untitled UI's
/// breadcrumbs collapse, so the place and the selection always read whole.
struct TranscriberPathBar<Controls: View>: View {
    let crumbs: [FolderBrowserCrumb]
    let meta: String
    let history: FolderBrowserHistory
    let onBack: () -> Void
    let onForward: () -> Void
    let menuSections: (FolderBrowserCrumb) -> [TranscriberActionSection]
    @ViewBuilder let controls: () -> Controls

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            chevron("chevron.left", label: "Back", shortcut: FolderBrowserLogic.backShortcut,
                    enabled: history.canGoBack, action: onBack)
            chevron("chevron.right", label: "Forward", shortcut: FolderBrowserLogic.forwardShortcut,
                    enabled: history.canGoForward, action: onForward)
            // The first trail that fits is drawn, so a deep place on a narrow row folds its middle
            // into an ellipsis and still shows the place and the selection whole.
            ViewThatFits(in: .horizontal) {
                ForEach(Array(FolderBrowserLogic.trails(crumbs).enumerated()), id: \.offset) { _, trail in
                    trailView(trail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(meta).font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1).fixedSize()
            controls().fixedSize()
        }
        .padding(.horizontal, TranscriberTheme.spacing12)
        .frame(height: rem(TranscriberBrowserMetrics.header))
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
        }
    }

    private func trailView(_ trail: [FolderBrowserTrailPart]) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(trail.enumerated()), id: \.element.id) { index, part in
                if index > 0 {
                    TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textTertiary).accessibilityHidden(true)
                }
                switch part {
                case .crumb(let crumb):
                    crumbView(crumb, isCurrent: crumb.id == crumbs.last?.id)
                case .collapsed(let hidden):
                    let names = hidden.map(\.title).joined(separator: " / ")
                    Text("…")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .padding(.horizontal, FolderBrowserViewMetrics.crumbHorizontalInset)
                        .frame(height: rem(20))
                        .help(names)
                        .accessibilityLabel("Hidden path parts: \(names)")
                }
            }
        }
    }

    private func chevron(_ name: String, label: String, shortcut: TranscriberShortcut, enabled: Bool,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(enabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                .frame(width: rem(24), height: rem(24))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .disabled(!enabled)
        .help("\(label) (\(shortcut.label))")
        .accessibilityLabel(label)
        .accessibilityHint(shortcut.label)
    }
    @ViewBuilder
    private func crumbView(_ crumb: FolderBrowserCrumb, isCurrent: Bool) -> some View {
        if crumb.hasMenu {
            TranscriberMenuTrigger(
                itemID: "folder-path-\(crumb.id)",
                title: crumb.title,
                sections: menuSections(crumb),
                keepsSectionTitles: true,
                width: 280,
                help: "\(crumb.title), opens the folders at this level",
                label: { FolderBrowserCrumbLabel(crumb: crumb, isCurrent: isCurrent, isMenuTrigger: true) }
            )
        } else {
            FolderBrowserCrumbLabel(crumb: crumb, isCurrent: isCurrent, isMenuTrigger: false)
        }
    }
}

// MARK: - 7. NEXT MEETING
/// The Up next card of the browser: the full time range above the event title, the capture
/// mode trigger for the next event, the Join only action and, when another meeting is
/// recording, why joining opens the call without transcribing.
struct FolderBrowserTodayLine: View {
    let card: TodayCard
    let more: Int
    let action: String
    let onJoinNext: () -> Void
    /// The sentence shown under the Join action when joining will not transcribe.
    var explanation: String? = nil
    /// The next event's capture mode, when the card offers its choices.
    var captureMode: MeetingCaptureMode? = nil
    var onSelectCaptureMode: ((MeetingCaptureMode) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.calendarBlank, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                Text("Up next · \(card.start.formatted(date: .omitted, time: .shortened)) to \(card.end.formatted(date: .omitted, time: .shortened))")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: TranscriberTheme.spacing8)
                if more > 0 {
                    ViewThatFits {
                        Text("\(more) more today").font(TranscriberTheme.metadata()).fixedSize()
                        Color.clear.frame(width: 0)
                    }
                }
                if let captureMode, let onSelectCaptureMode {
                    captureTrigger(captureMode, select: onSelectCaptureMode)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                Text(card.title)
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .layoutPriority(1)
                Spacer(minLength: TranscriberTheme.spacing8)
                Button(action: onJoinNext) {
                    HStack(spacing: TranscriberTheme.spacing4) {
                        Text(action).font(TranscriberTheme.callout())
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.todayShortcut)
                    }
                    .padding(TranscriberTheme.spacing4)
                }
                .buttonStyle(.transcriber(.secondary))
                .fixedSize()
            }
            if let explanation, !explanation.isEmpty {
                Text(explanation)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(TranscriberTheme.textPrimary)
        .padding(.horizontal, TranscriberTheme.spacing12)
        .padding(.vertical, TranscriberTheme.spacing8)
        .frame(minHeight: rem(TranscriberBrowserMetrics.next))
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }

    /// The Capture mode choices in the shared action panel, both modes listed with the current
    /// one checked so the next event's recording mode is inspectable before it starts.
    static func captureSections(current: MeetingCaptureMode,
                                select: @escaping (MeetingCaptureMode) -> Void) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "capture-mode", title: "Capture mode", actions: MeetingCaptureMode.allCases.map { mode in
            TranscriberAction(id: "capture-mode-\(mode.rawValue)", title: mode.label,
                         symbol: MeetingCaptureModeControl.symbol(for: mode), subtitle: mode.detail,
                         mark: mode == current ? .on : .off) {
                select(mode)
            }
        }, kind: .radio)]
    }

    /// The labeled Capture mode trigger: the panel lists both modes with the current one checked,
    /// so the next event's recording mode is inspectable before the meeting starts.
    private func captureTrigger(_ current: MeetingCaptureMode,
                                select: @escaping (MeetingCaptureMode) -> Void) -> some View {
        let sections = Self.captureSections(current: current, select: select)
        return TranscriberMenuTrigger(itemID: "folder-today-capture-mode", title: "Capture mode",
                                 sections: sections, keepsSectionTitles: true,
                                 help: "Choose how the next meeting is captured") {
            HStack(spacing: TranscriberTheme.spacing4) {
                Text("Capture mode")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(minHeight: rem(TranscriberBrowserMetrics.control))
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - 8. LIST ROW
/// One row of the list view: the folder or meeting with the columns the header lays out, the
/// disclosure triangle for a folder that holds subfolders, and the selection plate.
struct FolderBrowserListRowView: View {
    let row: FolderBrowserLogic.ListRow
    let layout: TranscriberTableColumnLayout<FolderListColumn>
    let now: Date
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void
    let onToggleDisclosure: () -> Void
    @State private var isHovered = false

    static let rowHeight: CGFloat = 30

    var body: some View {
        HStack(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            ForEach(layout.columns) { column in
                cell(column.key)
                    .frame(width: layout.width(column.key), alignment: .leading)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.horizontalInset))
        .frame(height: rem(Self.rowHeight))
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovered,
                                         radius: rem(TranscriberInlineTableMetrics.rowRadius)))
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
        FolderBrowserLogic.listDisplayName(row)
    }

    private var latestText: String {
        FolderBrowserLogic.listLatestText(row, now: now)
    }

    private var dateText: String {
        FolderBrowserLogic.listDateText(row, now: now)
    }

    private var durationText: String {
        FolderBrowserLogic.listDurationText(row)
    }

    private var nameCell: some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            if row.meeting == nil {
                if row.hasChildren {
                    TranscriberTableDisclosure(isExpanded: row.isExpanded, label: displayName, onToggle: onToggleDisclosure)
                } else {
                    Color.clear.frame(width: TranscriberTableDisclosure.width, height: 1)
                }
                TranscriberIcon(row.item == .all ? .calendarBlank : (row.item == .unfiled ? .tray : .folderSimple), size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: rem(16))
                    .accessibilityHidden(true)
            } else {
                TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: rem(16))
                    .padding(.leading, TranscriberTableDisclosure.width)
                    .accessibilityHidden(true)
            }
            Text(displayName)
                .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        // A subfolder folded out under its parent steps in by one disclosure width per level,
        // as Finder's list view does, so the outline reads without the triangles.
        .padding(.leading, CGFloat(row.depth) * TranscriberTableDisclosure.width)
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
        .frame(minHeight: rem(TranscriberInlineTableMetrics.cellHeight), alignment: .leading)
        .help(displayName)
    }

    private func secondaryText(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
    }

    private func numberText(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .monospacedDigit()
            .lineLimit(1)
            .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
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
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(14))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: FolderBrowserViewMetrics.rowTitleDetailSpacing) {
                Text(title)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                if let latest {
                    Text(latest)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .help([title, latest].compactMap { $0 }.joined(separator: "\n"))
            Spacer(minLength: rem(6))
            if !trailing.isEmpty {
                Text(trailing)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            if showsChevron {
                TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing8)
        .frame(height: rem(latest == nil ? 26 : 38))
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovered, radius: TranscriberTheme.cornerSmall))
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

// MARK: - 10. COLUMNS BROWSER
/// Miller columns for the meetings browser with role-aware widths: the root places column takes
/// 268 points and every ancestor column caps at 220 points, so the active level takes the rest
/// instead of every level splitting the room evenly. The row scrolls to keep the newest level in
/// view when a column opens or the window narrows.
struct TranscriberBrowserColumns<Content: View>: View {
    let columns: [FolderBrowserColumn]
    let width: CGFloat
    @ViewBuilder let content: (FolderBrowserColumn, Bool) -> Content

    var body: some View {
        let widths = FolderBrowserLogic.columnWidths(available: width, count: columns.count,
                                                     places: rem(TranscriberBrowserMetrics.places),
                                                     ancestor: rem(TranscriberBrowserMetrics.ancestor))
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(Array(columns.enumerated()), id: \.element.id) { index, column in
                        let last = column.id == columns.last?.id
                        content(column, last)
                            .frame(width: index < widths.count ? widths[index] : widths.last)
                            .overlay(alignment: .trailing) {
                                if !last {
                                    Rectangle().fill(TranscriberTheme.listHairline)
                                        .frame(width: TranscriberListMetrics.actionPanelHairline)
                                }
                            }
                            .id(column.id)
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
            // A deep path opens on its newest column, as Finder scrolls to the browsed level.
            .onChange(of: columns.last?.id, initial: true) { _, id in
                if let id { reader.scrollTo(id, anchor: .trailing) }
            }
            .onChange(of: width) { _, _ in
                if let id = columns.last?.id { reader.scrollTo(id, anchor: .trailing) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
// MARK: - FOLDER BROWSER VIEW METRICS
/// Unzoomed point lengths for the folder tiles, the preview pane, its fact rows and the crumb
/// labels. The theme applies the window zoom when it reads a length.
private enum FolderBrowserViewMetrics {
    static var tileLabelVerticalInset: CGFloat { rem(1) }
    static var tileLabelCorner: CGFloat { rem(5) }
    static var subtitleTopInset: CGFloat { rem(3) }
    static var sectionSpacing: CGFloat { rem(14) }
    static var paneHorizontalInset: CGFloat { rem(18) }
    static var factLabelSpacing: CGFloat { rem(10) }
    static var factRowVerticalInset: CGFloat { rem(1.75) }
    static var crumbSpacing: CGFloat { rem(5) }
    static var crumbHorizontalInset: CGFloat { rem(5) }
    static var crumbCorner: CGFloat { rem(5) }
    static var rowTitleDetailSpacing: CGFloat { rem(1) }
}
