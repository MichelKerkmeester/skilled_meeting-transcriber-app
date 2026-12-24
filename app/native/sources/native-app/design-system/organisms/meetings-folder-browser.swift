// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Folder Browser
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The Finder-like meetings browser on the Meetings page: the timeline folder tile, the meeting
// thumbnail, the folder summary in the preview pane, the one-row header path bar whose parts
// open their places, the list rows and the Miller columns.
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
    private var radius: CGFloat { Self.radius(width: width) }
    /// The plate's corner at an unzoomed `width`, for the ring of an open menu around it.
    static func radius(width: CGFloat) -> CGFloat {
        switch FolderTileTier(unzoomedWidth: width) {
        case .small: return TranscriberTheme.cornerSmall
        case .medium: return TranscriberTheme.cornerMedium
        case .large: return TranscriberTheme.cornerLarge
        }
    }
    private var pad: CGFloat {
        switch tier {
        case .small: return FolderBrowserViewMetrics.tilePadSmall
        case .medium: return FolderBrowserViewMetrics.tilePadMedium
        case .large: return FolderBrowserViewMetrics.tilePadLarge
        }
    }
    private var barWidth: CGFloat {
        switch tier {
        case .small: return FolderBrowserViewMetrics.tileBarSmall
        case .medium: return FolderBrowserViewMetrics.tileBarMedium
        case .large: return FolderBrowserViewMetrics.tileBarLarge
        }
    }
    private var baseY: CGFloat { drawnHeight - pad - (tier == .large ? FolderBrowserViewMetrics.tileMonthBand : 0) }
    private var topY: CGFloat { drawnHeight * (tier == .small ? 0.30 : 0.42) }
    private var drawnWidth: CGFloat { rem(width) }
    private var drawnHeight: CGFloat { drawnWidth * Self.heightRatio }
    /// A tile's height over its width.
    nonisolated static let heightRatio: CGFloat = 0.78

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
                shape.strokeBorder(plateEdge, style: StrokeStyle(
                    lineWidth: 1, dash: [FolderBrowserViewMetrics.tileDash, FolderBrowserViewMetrics.tileDashGap]))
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
                let barHeight = max(FolderBrowserViewMetrics.tileShortestBar, maxHeight * min(1, meeting.duration / 3_600))
                let rect = CGRect(x: x - bar / 2, y: axisBase - barHeight, width: bar, height: barHeight)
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
            if tier == .large, let newest, let length = MeetingsListFormatting.recordingLength(newest.duration) {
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
        let inset = pad + FolderBrowserViewMetrics.monthNameHalfWidth
        let marks = FolderSummaryLogic.monthMarks(window: summary.timelineWindow)
        return ZStack(alignment: .topLeading) {
            ForEach(Array(marks.enumerated()), id: \.offset) { pair in
                Text(pair.element.label)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .position(x: min(max(pad + span * pair.element.fraction, inset), w - inset), y: baseY + FolderBrowserViewMetrics.monthNameDrop)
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
                Text(summary.newestDate.map { FolderBrowserLogic.shortDate($0, now: now) } ?? "No meetings")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            factRow("Recorded") {
                Text(FolderBrowserLogic.recordedLabel(summary.totalDuration) ?? "0m")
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
                .frame(width: FolderBrowserViewMetrics.factLabelWidth, alignment: .leading)
            value()
        }
        .padding(.vertical, FolderBrowserViewMetrics.factRowVerticalInset)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var peopleView: some View {
        if summary.people.isEmpty {
            Text("No one added")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
        } else {
            // The narrow preview has room for one face less before the count would wrap.
            ViewThatFits(in: .horizontal) {
                faces(4)
                faces(3)
            }
            .help(summary.people.joined(separator: "\n"))
            .accessibilityLabel(summary.people.joined(separator: ", "))
        }
    }

    private func faces(_ limit: Int) -> some View {
        let extra = summary.people.count - limit
        return HStack(spacing: TranscriberTheme.spacing4) {
            ForEach(summary.people.prefix(limit), id: \.self) { person in
                TranscriberAvatar(name: person)
            }
            if extra > 0 {
                Text("+\(extra)")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize()
                    .padding(.leading, TranscriberTheme.spacing4)
            }
        }
    }

    /// The word of a meeting's state, which the row's glyph alone would not say aloud.
    private func stateWord(_ glyph: TranscriberListIcon) -> String? {
        if case .status(_, _, let label) = glyph, !label.isEmpty { return label }
        return nil
    }

    @ViewBuilder
    private func newestRow(_ latest: FolderLatestMeeting) -> some View {
        let content = HStack(spacing: TranscriberTheme.spacing8) {
            FolderMeetingGlyph(glyph: latest.glyph)
                .frame(width: FolderBrowserViewMetrics.glyphSlot)
            Text(latest.title)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: TranscriberTheme.spacing8)
            Text(FolderBrowserLogic.shortDate(latest.date, now: now))
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.listAsh)
                .lineLimit(1)
        }
        .frame(height: TranscriberTheme.controlHeight)
        if let onOpenMeeting {
            Button { onOpenMeeting(latest.id) } label: { content }
                .buttonStyle(.plain)
                .accessibilityLabel([latest.title, stateWord(latest.glyph),
                                     FolderBrowserLogic.shortDate(latest.date, now: now)]
                    .compactMap { $0 }.joined(separator: ", "))
                .accessibilityHint("Open meeting")
        } else {
            content
        }
    }
}

// MARK: - 7. LIST ROW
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
    /// What a meeting row draws before its name. A folder row has its own glyph.
    var meetingGlyph: TranscriberListIcon = .symbol("waveform")
    @State private var isHovered = false

    static let rowHeight: CGFloat = TranscriberInlineTableMetrics.rowHeight

    var body: some View {
        HStack(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            ForEach(layout.columns) { column in
                cell(column.key)
                    .frame(width: layout.width(column.key), alignment: column.alignment)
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
                    .frame(width: FolderBrowserViewMetrics.listGlyphSlot)
                    .accessibilityHidden(true)
            } else {
                FolderMeetingGlyph(glyph: meetingGlyph)
                    .frame(width: FolderBrowserViewMetrics.listGlyphSlot)
                    .padding(.leading, TranscriberTableDisclosure.width)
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

// MARK: - 8. MEETING GLYPH
/// The glyph before a meeting listed by name: the quiet waveform, or the glyph of its state in the
/// state's hue, which VoiceOver reads by its word.
private struct FolderMeetingGlyph: View {
    let glyph: TranscriberListIcon

    var body: some View {
        if case .status(let symbol, let tone, let label) = glyph {
            TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphSmall,
                                  label: label.isEmpty ? nil : label)
                .foregroundStyle(tone == .neutral ? TranscriberTheme.listAsh : tone.ink)
        } else {
            TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - 9. COLUMNS
/// One row that opens a place in a Miller column: All meetings, Unfiled or a folder, on the
/// selection plate when it is the row the column highlights. Every such row has the same height,
/// so the newest meeting line is required. A meeting draws as a `TranscriberListRow` instead.
struct FolderBrowserColumnRow: View {
    static let height: CGFloat = 38
    /// The name field's height: a table cell's 28 would push the second line out of the row.
    static let nameFieldHeight: CGFloat = 22

    let symbol: String
    let title: String
    let trailing: String
    /// The place's newest meeting, as the list view's Latest column words it.
    let latest: String
    /// The date of that meeting apart from its title, so a narrow row cuts the title and keeps the
    /// date. Nil while `latest` says it all.
    var latestDate: String? = nil
    /// The same date without its weekday, for a row too narrow to leave the title readable beside it.
    var latestShortDate: String? = nil
    var showsChevron = false
    var isSelected = false
    var accessibilityLabel: String? = nil
    let onSelect: () -> Void
    let onOpen: () -> Void
    /// The name field that stands in for the title while the folder is renamed.
    var nameEditor: AnyView? = nil
    @State private var isHovered = false

    private var latestText: String { latestDate.map { "\(latest), \($0)" } ?? latest }

    var body: some View {
        if nameEditor == nil {
            row
                .contentShape(Rectangle())
                .onTapGesture(count: 2, perform: onOpen)
                .simultaneousGesture(TapGesture().onEnded { onSelect() })
                .onHover { isHovered = $0 }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityLabel ?? title)
                .accessibilityValue("Latest, \(latestText)")
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction(.default, onOpen)
        } else {
            // No row gestures while editing, so a click in the field places the caret.
            row
        }
    }

    private var row: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: FolderBrowserViewMetrics.glyphSlot)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: FolderBrowserViewMetrics.rowTitleDetailSpacing) {
                if let nameEditor {
                    nameEditor.frame(height: rem(Self.nameFieldHeight))
                } else {
                    Text(title)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                }
                Group {
                    if let latestDate {
                        // The whole date where the title keeps a readable stretch beside it, else
                        // the date without its weekday.
                        ViewThatFits(in: .horizontal) {
                            latestLine(date: latestDate)
                            latestLine(date: latestShortDate ?? latestDate)
                        }
                    } else {
                        // A blank keeps the line's room while there is nothing to say yet.
                        Text(latest.isEmpty ? " " : latest)
                    }
                }
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .help("\(title)\n\(latestText)")
            // The name takes all the room up to the count, so the current folder's name is not the
            // one that is cut in a narrow column. The count and the caret keep their places at the end.
            .frame(maxWidth: .infinity, alignment: .leading)
            if !trailing.isEmpty {
                Text(trailing)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
            }
            if showsChevron {
                TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        // The inset of a list row, so the glyphs of places and meetings stand on one line.
        .padding(.horizontal, rem(TranscriberListMetrics.rowInset))
        .frame(height: rem(Self.height))
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovered, radius: TranscriberTheme.cornerSmall))
    }

    /// The newest meeting on one line: the title is cut, the date never. Asked for its ideal width,
    /// the title claims about ten characters, which is what decides between the two date forms.
    private func latestLine(date: String) -> some View {
        let readable = min(TranscriberListColumn.tabularWidth(latest), rem(FolderBrowserViewMetrics.readableTitleWidth))
        return HStack(spacing: 0) {
            Text(latest).frame(idealWidth: readable, alignment: .leading)
            Text(", \(date)").fixedSize().layoutPriority(1)
        }
    }
}

/// A place that says what it said before keeps its drawing, so a letter typed in the list search
/// does not measure every place again. The two actions only ever open the place the row names. A
/// row that is being renamed holds a field and always draws anew.
extension FolderBrowserColumnRow: Equatable {
    static func == (left: Self, right: Self) -> Bool {
        left.nameEditor == nil && right.nameEditor == nil
            && left.symbol == right.symbol && left.title == right.title && left.trailing == right.trailing
            && left.latest == right.latest && left.latestDate == right.latestDate
            && left.latestShortDate == right.latestShortDate
            && left.showsChevron == right.showsChevron && left.isSelected == right.isSelected
            && left.accessibilityLabel == right.accessibilityLabel
    }
}

// MARK: - 10. COLUMNS BROWSER
/// Miller columns for the meetings browser with role-aware widths: the places column takes 268
/// points, 220 on a small page and 200 on the tightest wide one, every ancestor column takes 220 or
/// the width of a smaller places column, and the active level takes the rest. A deep path that
/// would leave the active level under 400 points, 320 on the tightest wide page, narrows its
/// ancestors to 200 and then scrolls the oldest ones out whole. The row scrolls to keep the newest
/// level in view when a column opens or the window narrows, and always comes to rest on a column.
struct TranscriberBrowserColumns<Content: View>: View {
    let columns: [FolderBrowserColumn]
    let width: CGFloat
    /// The places column in unzoomed points, narrower on a small page.
    var places: CGFloat = TranscriberBrowserMetrics.places
    @ViewBuilder let content: (FolderBrowserColumn, Bool) -> Content

    var body: some View {
        let widths = FolderBrowserLogic.columnWidths(available: width, count: columns.count, places: places)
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
                .scrollTargetLayout()
                .frame(maxHeight: .infinity, alignment: .top)
            }
            // A swipe lands on a column edge too, so no column rests cut at the start of the row.
            .scrollTargetBehavior(.viewAligned)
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
/// Unzoomed point lengths for the folder tiles, the preview pane and its fact rows.
/// The theme applies the window zoom when it reads a length.
private enum FolderBrowserViewMetrics {
    static var tileLabelVerticalInset: CGFloat { rem(1) }
    static var tileLabelCorner: CGFloat { rem(5) }
    static var subtitleTopInset: CGFloat { TranscriberTheme.spacing3 }
    static var sectionSpacing: CGFloat { TranscriberTheme.spacing14 }
    static var paneHorizontalInset: CGFloat { rem(18) }
    static var factLabelSpacing: CGFloat { TranscriberTheme.spacing10 }
    static var factRowVerticalInset: CGFloat { rem(1.75) }
    static var rowTitleDetailSpacing: CGFloat { rem(1) }
    static let readableTitleWidth: CGFloat = 80
    static var tilePadSmall: CGFloat { rem(5) }
    static var tilePadMedium: CGFloat { rem(9) }
    static var tilePadLarge: CGFloat { rem(12) }
    static var tileBarSmall: CGFloat { rem(1.2) }
    static var tileBarMedium: CGFloat { rem(1.6) }
    static var tileBarLarge: CGFloat { rem(2) }
    static var tileShortestBar: CGFloat { rem(2) }
    /// The band under the timeline of a large tile that holds the month names.
    static var tileMonthBand: CGFloat { rem(12) }
    static var tileDash: CGFloat { rem(4) }
    static var tileDashGap: CGFloat { rem(3) }
    /// Half the width of a short month name, and how far under the axis its middle stands.
    static var monthNameHalfWidth: CGFloat { rem(11) }
    static var monthNameDrop: CGFloat { rem(7) }
    static var factLabelWidth: CGFloat { rem(80) }
    /// The leading glyph slot of a place row and of a newest meeting, and the wider one of the list.
    static var glyphSlot: CGFloat { rem(14) }
    static var listGlyphSlot: CGFloat { rem(16) }
}

// MARK: - BROWSER PANES
/// The fluid widths of the folder column and the preview beside the Columns form, in unzoomed
/// points. The screen passes the widths its pane rule proposes and lays out with what comes back,
/// so the columns and their rows always read the same numbers.
struct TranscriberBrowserPanes: Equatable {
    let places: CGFloat
    /// Zero where the preview gave its room to the list.
    let preview: CGFloat

    /// The narrowest preview worth drawing while it makes room.
    static let leastPreview: CGFloat = 200

    /// `page` is the whole page with the preview. The folder column narrows with the page and is
    /// never dropped. On a narrow page the list keeps its least width and the preview gives way
    /// first. From there to the compact three pane form the list may be narrower, since the folder
    /// column was kept on those pages.
    static func fitting(page: CGFloat, places: CGFloat, preview: CGFloat) -> TranscriberBrowserPanes {
        let column = min(places, TranscriberFluidLength.sideColumn.points(width: page, factor: 1))
        guard preview > 0 else { return TranscriberBrowserPanes(places: column, preview: 0) }
        let spare = page - column - TranscriberPageGrid.mainListMinimum
        if page < TranscriberPageGrid.narrowBreakpoint {
            let room = min(preview, spare)
            return TranscriberBrowserPanes(places: column, preview: room >= leastPreview ? room : 0)
        }
        // A preview narrower than the full one grows with the page while the list keeps its room.
        let fluid = TranscriberFluidLength.sidePanel.points(width: page, factor: 1)
        return TranscriberBrowserPanes(places: column, preview: max(preview, min(fluid, spare)))
    }
}
