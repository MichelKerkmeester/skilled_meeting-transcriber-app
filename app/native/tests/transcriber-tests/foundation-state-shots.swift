// ───────────────────────────────────────────────────────────────
// MODULE: Foundation State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of what every control shares, for the screenshot reference: the focus ring, the
// control sizes, each state of a button, a field, a trigger and a menu row, the empty and loading
// parts, long words, and the main pages at the smallest and the largest usual window.
import AppKit
import SwiftUI
@testable import TranscriberApp

@MainActor
enum FoundationStateShots {
    private typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [ScreenshotReferenceRenderTests.Shot] {
        [
            page("04ze-meeting-notes-1120", "A finished meeting at the size the app opens in", size: opening) { $0.open(meeting: $0.openMeetingID) },
            page("04zf-meeting-notes-1920", "A finished meeting in a large window: the text keeps its column and the rest is margin", size: large) { $0.open(meeting: $0.openMeetingID) },
            page("21w-insights-1120", "Insights at the size the app opens in", size: opening) { $0.showInsights(InsightsBoardFixture.wide) },
        ]
    }

    /// The size the app opens at, and a large display.
    private static let opening = NSSize(width: 1120, height: 790)
    private static let large = NSSize(width: 1920, height: 1080)

    private static func page(_ name: String, _ state: String, size: NSSize, prepare: @escaping (Fixture) -> Void) -> Shot {
        .init(name: name, state: state, size: size, prepare: prepare, view: { $0.dashboard })
    }

    static func components() -> [ScreenshotReferenceRenderTests.Shot] {
        [
            gallery("focus-ring", "The shared focus ring on every focusable control: outside a dark gap, and inside for a tag and a tab", width: 560) {
                AnyView(focusRing.environment(\.transcriberForcedInteractionState, .focused))
            },
            gallery("control-size", "Compact, regular and large: a segmented control, a pop-up, a field, a button, an icon button and a menu label of one size on one line", width: 1040) {
                AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    ForEach(TranscriberControlSize.allCases, id: \.self) { size in sizeRow(size) }
                })
            },
            gallery("trigger-states", "The face of a pop-up at rest, under the pointer, pressed, open, focused and disabled, each with its title", width: 560) {
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    row("rest") { trigger("English") }
                    row("hover") { trigger("English", hovering: true) }
                    row("pressed") { trigger("English").environment(\.transcriberForcedInteractionState, .pressed) }
                    row("open") { trigger("English", open: true) }
                    row("focused") { trigger("English", focused: true).environment(\.transcriberForcedInteractionState, .focused) }
                    row("disabled") { trigger("English", enabled: false) }
                })
            },
            gallery("button-states", "Every kind of button at rest, under the pointer, pressed, focused and disabled, in the compact and the regular size. The width of a column shows whether a state moves the words", width: 960) {
                AnyView(buttonStates)
            },
            gallery("field-states", "A field, an editor and a table cell at rest, under the pointer, focused, filled, invalid, invalid while it is corrected, disabled and with the reason under it", width: 1040) {
                AnyView(fieldStates)
            },
            gallery("form-row-states", "One line of everything a form holds, field, field trigger, pop-up, date, chip, segments and button, at rest and disabled: one height, one center and one family of edges", width: 1140) {
                AnyView(formRows)
            },
            increasedContrast(gallery("form-row-states-contrast", "The same line of form parts with Increase Contrast: every edge draws at its stronger step", width: 1140) {
                AnyView(formRows)
            }),
            greyed(ComponentCatalog.badgeGallery, named: "badge-grey",
                   "The badge gallery without its colours: A-07's grey check reads it, and every tone can still be named"),
            greyed(ComponentCatalog.noticeGallery, named: "notice-grey",
                   "The notice gallery without its colours: A-07's grey check reads it, and every state can still be named"),
            gallery("menu-rows", "Menu rows at rest with a plain, described, checked, badged, disabled and destructive row, the same menu while a filter is typed, and a list of thirty rows with its cut edge", width: 1240) {
                AnyView(menuRows)
            },
            gallery("empty-placements", "The shared empty state in panes of 520, 800 and 1100 points with no, one and two actions, and beside a side list", width: 1160) {
                AnyView(emptyPlacements)
            },
            gallery("loading-parts", "Everything that says wait, spinner, text shimmer, blocks and skeleton rows of 36 and 44 points, in motion and with Reduce Motion", width: 900) {
                AnyView(loadingParts)
            },
            gallery("long-text", "Long words in a button, chip, list row, menu row, notice, badge and page bar at 243, 520 and 620 points. The lines mark both edges, and nothing may pass them. The badge keeps its whole word where the column holds it and ends in dots in the narrow column, with the whole word in its help", width: 1500) {
                AnyView(longText)
            },
        ]
    }

    // MARK: - BUTTON STATES
    private static let buttonKinds: [(name: String, kind: TranscriberButtonStyle.Kind)] = [
        ("primary", .primary), ("secondary", .secondary), ("tinted", .tinted),
        ("recording", .recording), ("destructive", .destructive), ("quiet", .quiet),
    ]

    private static let controlStates: [(name: String, state: TranscriberForcedInteractionState)] = [
        ("rest", .rest), ("hover", .hover), ("pressed", .pressed), ("focused", .focused), ("disabled", .disabled),
    ]

    private static var buttonStates: some View {
        Grid(alignment: .leading, horizontalSpacing: rem(24), verticalSpacing: rem(12)) {
            GridRow {
                caption("").frame(width: rem(captionWidth), alignment: .leading)
                ForEach(controlStates, id: \.name) { caption($0.name) }
            }
            ForEach([TranscriberControlSize.regular, .compact], id: \.self) { size in
                ForEach(buttonKinds, id: \.name) { entry in
                    GridRow {
                        caption(size == .compact ? entry.name + ", compact" : entry.name)
                        ForEach(controlStates, id: \.name) { control in
                            Button {} label: { TranscriberButtonLabel("Save changes", size: size) }
                                .buttonStyle(.transcriber(entry.kind, size: size))
                                .disabled(control.state == .disabled)
                                .environment(\.transcriberForcedInteractionState, control.state)
                                .fixedSize()
                        }
                    }
                }
            }
        }
    }

    // MARK: - FIELD STATES
    private struct FieldState {
        let name: String
        var value = ""
        var isFocused = false
        var isInvalid = false
        var isEnabled = true
        var message: String? = nil
        var forced: TranscriberForcedInteractionState = .rest

        var cell: TranscriberInlineCellState { isFocused ? .focus : (forced == .hover ? .hover : .rest) }
    }

    private static let fieldStateList: [FieldState] = [
        FieldState(name: "rest"),
        FieldState(name: "hover", forced: .hover),
        FieldState(name: "focused", isFocused: true, forced: .focused),
        FieldState(name: "filled", value: "1.25"),
        FieldState(name: "invalid", value: "1.25x", isInvalid: true),
        FieldState(name: "focused and invalid", value: "1.25x", isFocused: true, isInvalid: true, forced: .focused),
        FieldState(name: "disabled", value: "1.25", isEnabled: false, forced: .disabled),
        FieldState(name: "with its reason", value: "1.25x", isInvalid: true, message: TranscriberFieldValidation.playbackSpeedInvalid),
    ]

    private static var fieldStates: some View {
        Grid(alignment: .topLeading, horizontalSpacing: rem(16), verticalSpacing: rem(14)) {
            GridRow {
                caption("").frame(width: rem(captionWidth), alignment: .leading)
                caption("field")
                caption("editor")
                caption("cell")
            }
            ForEach(fieldStateList, id: \.name) { state in
                GridRow {
                    caption(state.name)
                    withReason(state.message) {
                        TextField("", text: .constant(state.value)).textFieldStyle(.plain)
                            .transcriberField("Playback speed", value: state.value, isFocused: state.isFocused, isInvalid: state.isInvalid)
                    }
                    .frame(width: rem(220), alignment: .leading)
                    withReason(state.message) {
                        TextEditor(text: .constant(state.value))
                            .transcriberEditor(isFocused: state.isFocused, isInvalid: state.isInvalid)
                            .frame(height: rem(44))
                    }
                    .frame(width: rem(220), alignment: .leading)
                    withReason(state.message) {
                        Text(state.value.isEmpty ? "Quillet" : state.value)
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(state.isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .transcriberInlineCell(state.cell, isInvalid: state.isInvalid)
                    }
                    // The frame wraps the whole column, reason included, so the reason wraps
                    // inside the cell's width instead of running past its box.
                    .frame(width: rem(180), alignment: .leading)
                }
                .disabled(!state.isEnabled)
                .environment(\.transcriberForcedInteractionState, state.forced)
            }
        }
    }

    /// The reason of a wrong value under its field, with the warning glyph beside the words.
    private static func withReason(_ message: String?, @ViewBuilder _ field: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            field()
            if let message {
                HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing4) {
                    TranscriberIcon(.warningCircle, size: TranscriberTheme.glyphSmall)
                    Text(message).font(TranscriberTheme.caption()).fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(TranscriberTheme.destructiveText)
            }
        }
    }

    // MARK: - FORM ROW
    private static var formRows: some View {
        VStack(alignment: .leading, spacing: rem(16)) {
            caption("rest")
            formRow(isEnabled: true)
            caption("disabled")
            formRow(isEnabled: false)
        }
    }

    private static func formRow(isEnabled: Bool) -> some View {
        let day = Date(timeIntervalSince1970: 1_760_000_000)
        return HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
            TextField("", text: .constant("Quillet")).textFieldStyle(.plain)
                .transcriberField("Word", value: "Quillet", isFocused: false).frame(width: rem(140))
            TranscriberMenuFieldLabel(glyph: "folder", text: "Client projects").frame(width: rem(170))
            // Both lengths are in unzoomed points, the control scales them.
            TranscriberPopUpButton(itemID: "form-row-\(isEnabled)", label: "Language",
                                   choices: [TranscriberAction(id: "en", title: "English", symbol: "")],
                                   selectedIndex: 0, width: 130, isEnabled: isEnabled, onSelect: { _ in })
            TranscriberDateField(itemID: "form-row-date-\(isEnabled)", label: "Start date", selection: .constant(day), width: 140,
                                 locale: Locale(identifier: "en_150"), now: { day })
            TranscriberScopeChipLabel(title: "All meetings").transcriberScopeChip()
            TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"),
                                        accessibilityLabel: "View", size: .control(.regular), title: { $0 })
            Button {} label: { TranscriberButtonLabel("Save changes") }.buttonStyle(.transcriber(.secondary, size: .regular))
        }
        .disabled(!isEnabled)
    }

    // MARK: - MENU ROWS
    private static var menuActions: [TranscriberActionSection] {
        [
            TranscriberActionSection(id: "meeting", title: "Meeting", actions: [
                TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square", shortcut: .returnKey, highlightsQuery: true),
                TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil",
                                  subtitle: "Changes the name in every list", highlightsQuery: true),
                TranscriberAction(id: "model", title: "Recommended model", symbol: "sparkles",
                                  badges: [TranscriberActionBadge(text: "On this Mac")], highlightsQuery: true),
                TranscriberAction(id: "person", title: MeetingCaptureModeControl.inPersonLabel, symbol: "person.2", isChosen: true, mark: .on, highlightsQuery: true),
            ]),
            TranscriberActionSection(id: "library", title: "Library", actions: [
                TranscriberAction(id: "import", title: "Import a recording…", symbol: "square.and.arrow.down", isEnabled: false,
                                  subtitle: "Stop the recording first", highlightsQuery: true),
                TranscriberAction(id: "split", title: "Split recording…", symbol: "scissors", isEnabled: false, highlightsQuery: true),
                TranscriberAction(id: "delete", title: "Remove meeting…", symbol: "trash", shortcut: MeetingsBottomEdge.deleteShortcut,
                                  role: .destructive, highlightsQuery: true),
            ]),
        ]
    }

    private static var menuRows: some View {
        HStack(alignment: .top, spacing: rem(24)) {
            VStack(alignment: .leading, spacing: rem(8)) {
                caption("at rest")
                TranscriberActionPanel(sections: menuActions, selectedID: "open", query: .constant(""), onRun: { _ in })
            }
            VStack(alignment: .leading, spacing: rem(8)) {
                caption("while re is typed")
                TranscriberActionPanel(sections: menuActions, selectedID: "rename", query: .constant("re"), onRun: { _ in })
            }
            VStack(alignment: .leading, spacing: rem(8)) {
                caption("thirty rows")
                TranscriberActionPanel(
                    sections: [TranscriberActionSection(id: "folders", title: "Folders", actions: (1...30).map { number in
                        TranscriberAction(id: "folder-\(number)", title: "Folder \(number)", symbol: "folder", mark: number == 3 ? .on : .none)
                    })],
                    selectedID: "folder-3", query: .constant(""), maximumHeight: 420, onRun: { _ in })
            }
        }
    }

    // MARK: - EMPTY PLACEMENTS
    private static var emptyPlacements: some View {
        VStack(alignment: .leading, spacing: rem(24)) {
            HStack(alignment: .top, spacing: rem(20)) {
                emptyPane(height: 520, actions: 0)
                emptyPane(height: 800, actions: 1)
                emptyPane(height: 1100, actions: 2)
            }
            caption("beside a side list, 520")
            HStack(alignment: .top, spacing: 0) {
                VStack(spacing: 0) {
                    ForEach(["Client projects", "Hiring", "Workshops"], id: \.self) { folder in
                        TranscriberListRow(icon: .symbol("folder"), title: folder, isSelected: folder == "Hiring", onSelect: {}, onActivate: {})
                    }
                }
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(width: rem(268))
                TranscriberDivider(orientation: .vertical, tone: .list)
                emptyGroup(actions: 1).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(height: rem(520))
            .overlay { Rectangle().strokeBorder(TranscriberTheme.listHairline, lineWidth: 1) }
        }
    }

    private static func emptyPane(height: CGFloat, actions: Int) -> some View {
        VStack(alignment: .leading, spacing: rem(8)) {
            caption("\(Int(height)) high, \(actions == 0 ? "no action" : actions == 1 ? "one action" : "two actions")")
            emptyGroup(actions: actions)
                .frame(width: rem(360), height: rem(height))
                .overlay { Rectangle().strokeBorder(TranscriberTheme.listHairline, lineWidth: 1) }
        }
    }

    /// The pane places the group itself today. The shared placement takes this one spot over.
    private static func emptyGroup(actions: Int) -> some View {
        TranscriberEmptyState(symbol: "waveform", title: "No meetings yet", detail: "Start a recording, or bring in audio you already have.") {
            if actions > 0 {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Button {} label: { TranscriberButtonLabel("Import audio") }.buttonStyle(.transcriber(.secondary, size: .regular))
                    if actions > 1 {
                        Button {} label: { TranscriberButtonLabel("New folder") }.buttonStyle(.transcriber(.secondary, size: .regular))
                    }
                }
            }
        }
    }

    // MARK: - LOADING PARTS
    private static var loadingParts: some View {
        VStack(alignment: .leading, spacing: rem(16)) {
            loadingRows
            TranscriberDivider(tone: .list)
            caption("with Reduce Motion")
            // Answered for this half alone, so the rows above keep their motion.
            loadingRows.environment(\.transcriberReducedMotion, true)
        }
    }

    private static var loadingRows: some View {
        VStack(alignment: .leading, spacing: rem(14)) {
            row("spinner") {
                HStack(spacing: TranscriberTheme.spacing8) {
                    ProgressView().transcriberSpinner()
                    Text("Checking the folder").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            row("text shimmer") {
                TranscriberShimmer("Searching").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textSecondary)
            }
            row("block") { TranscriberShimmerBlock().frame(width: rem(320), height: rem(72)) }
            row("rows of 36") { skeletonRows(height: 36) }
            row("rows of 44") { skeletonRows(height: 44) }
        }
    }

    /// Rows that hold the place of a list: a glyph, a title and a time on the edges of the row.
    private static func skeletonRows(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach([220, 160, 260], id: \.self) { (title: CGFloat) in
                HStack(spacing: TranscriberTheme.spacing8) {
                    TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerSmall).frame(width: rem(16), height: rem(16))
                    TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerSmall).frame(width: rem(title), height: rem(12))
                    Spacer(minLength: TranscriberTheme.spacing8)
                    TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerSmall).frame(width: rem(40), height: rem(12))
                }
                .padding(.horizontal, rem(TranscriberListMetrics.rowInset))
                .frame(height: rem(height))
            }
        }
        .frame(width: rem(480))
    }

    // MARK: - LONG TEXT
    private static let longTitle = "Quillet onboarding review with the northern region pilot group"
    private static let longWord = "Rindfleischetikettierungsüberwachungsaufgabenübertragungsgesetz"
    private static let longAction = "Copy the summary and every open question"

    private static var longText: some View {
        HStack(alignment: .top, spacing: rem(32)) {
            ForEach([243, 520, 620], id: \.self) { (width: CGFloat) in
                VStack(alignment: .leading, spacing: rem(16)) {
                    caption("\(Int(width)) points")
                    longParts(width: width)
                }
                .frame(width: rem(width), alignment: .leading)
                .overlay {
                    HStack(spacing: 0) {
                        Rectangle().fill(TranscriberTheme.listHairline).frame(width: 1)
                        Spacer(minLength: 0)
                        Rectangle().fill(TranscriberTheme.listHairline).frame(width: 1)
                    }
                    .allowsHitTesting(false)
                }
            }
        }
    }

    @ViewBuilder
    private static func longParts(width: CGFloat) -> some View {
        Button {} label: { TranscriberButtonLabel(longAction) }.buttonStyle(.transcriber(.secondary, size: .regular))
        Text(longTitle).transcriberMenuLabel(variant: .chip, size: .regular)
        TranscriberListRow(icon: .symbol("waveform"), title: longTitle, accessories: [.folder("Client projects"), .column("09:34", .time)],
                           isSelected: false, onSelect: {}, onActivate: {})
        TranscriberListRow(icon: .symbol("folder"), title: longWord, isSelected: false, onSelect: {}, onActivate: {})
        TranscriberActionPanel(
            sections: [TranscriberActionSection(id: "long", actions: [
                TranscriberAction(id: "title", title: longTitle, symbol: "waveform", badges: [TranscriberActionBadge(text: "On this Mac")]),
                TranscriberAction(id: "word", title: longWord, symbol: "folder", subtitle: longTitle),
            ])],
            selectedID: "title", query: .constant(""), width: min(width, TranscriberListMetrics.actionPanelWidth),
            showsFilterField: false, onRun: { _ in })
        TranscriberNotice(style: .warning, title: longTitle, message: longWord, actionTitle: "Try again", action: {})
        // A status badge keeps its whole word where the column holds it. In the narrow column
        // the word ends in dots and the whole word stands in the badge's help, as every long
        // label shortens there, so the badge draws at 243 too instead of leaving the room empty.
        if width >= 520 {
            TranscriberBadge(text: longWord, tone: .warning)
        } else {
            TranscriberBadge(text: String(longWord.prefix(30)) + "…", tone: .warning).help(longWord)
        }
        TranscriberActionBar(title: "Meetings", context: longTitle, primaryLabel: "Open meeting", onAsk: {}, onActions: {})
    }

    // MARK: - FOCUS RING
    /// A skip button of the player row, held at rest so only the play circle carries the ring.
    private static func playerSkipButton(icon: TranscriberPhosphorName, help: String) -> some View {
        Button(action: {}) {
            TranscriberIcon(icon, size: rem(TranscriberPlayerMetrics.skipGlyph))
                .overlay {
                    Text("15")
                        .font(TranscriberTheme.font(size: TranscriberPlayerMetrics.skipLabelSize, weight: .bold))
                        .monospacedDigit()
                        .accessibilityHidden(true)
                }
                .frame(width: rem(TranscriberPlayerMetrics.skipTarget), height: rem(TranscriberPlayerMetrics.skipTarget))
        }
        .buttonStyle(.transcriber(.quiet))
        .help(help)
        .accessibilityLabel(help)
        .environment(\.transcriberForcedInteractionState, .rest)
    }

    private static var focusRing: some View {
        VStack(alignment: .leading, spacing: rem(14)) {
            row("primary") { Button {} label: { TranscriberButtonLabel("Save changes") }.buttonStyle(.transcriber(.primary, size: .regular)) }
            row("secondary") { Button {} label: { TranscriberButtonLabel("Cancel") }.buttonStyle(.transcriber(.secondary, size: .regular)) }
            row("quiet") { Button {} label: { TranscriberButtonLabel("Reset") }.buttonStyle(.transcriber(.quiet, size: .regular)) }
            row("icon button") {
                Button {} label: { TranscriberIcon(.plus, size: TranscriberTheme.glyphMedium) }.buttonStyle(.transcriberIcon(tone: .secondary))
            }
            row("player") {
                // The transport row composed from the player's own parts, so the forced focus
                // can stand on the play circle alone: one ring on one control, as a real
                // keyboard focus draws, where forcing the whole row would ring all three.
                HStack(spacing: TranscriberTheme.spacing4) {
                    playerSkipButton(icon: .arrowCounterClockwise, help: "Back 15 seconds")
                    Button(action: {}) {
                        TranscriberIcon(.play, size: TranscriberTheme.glyphMedium, weight: .state)
                            // The play triangle sits optically centred a point to the right.
                            .offset(x: rem(1))
                            .frame(width: rem(TranscriberPlayerMetrics.playSize), height: rem(TranscriberPlayerMetrics.playSize))
                    }
                    .buttonStyle(TranscriberPlayerButtonStyle())
                    .help("Play recording (Space)")
                    .accessibilityLabel("Play recording")
                    .environment(\.transcriberForcedInteractionState, .focused)
                    playerSkipButton(icon: .arrowClockwise, help: "Forward 15 seconds")
                }
            }
            row("glass") {
                Button {} label: { TranscriberButtonLabel("Sidebar") }.buttonStyle(TranscriberFloatingGlassButtonStyle())
            }
            row("switch") {
                Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch)
            }
            row("time link") { TranscriberTimeLink(time: "12:34") {} }
            row("pop-up") { trigger("English", focused: true) }
            row("slider") {
                TranscriberSliderTrack(count: 4, index: 1, isFocused: true) { _ in }.frame(width: rem(180), height: rem(28))
            }
            row("tag, inside") {
                TranscriberRemovableTag(tag: TranscriberTagGroup.Tag(id: "alpha", label: "Alpha"), isFocused: true)
            }
            row("tab, inside") {
                Button {} label: { Text("Notes").font(TranscriberTheme.bodyMedium()).padding(.bottom, TranscriberTheme.spacing8) }
                    .buttonStyle(TranscriberUnderlineTabButtonStyle(showsFocus: true))
            }
            row("field") {
                TextField("", text: .constant("Quillet")).textFieldStyle(.plain)
                    .transcriberField("Word", value: "Quillet", isFocused: true).frame(width: rem(220))
            }
        }
    }

    // MARK: - CONTROL SIZE
    private static func sizeRow(_ size: TranscriberControlSize) -> some View {
        HStack(alignment: .center, spacing: rem(12)) {
            TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"),
                                        accessibilityLabel: "View", size: .control(size), title: { $0 })
            trigger("English", size: size)
            TextField("", text: .constant("Quillet")).textFieldStyle(.plain)
                .transcriberField("Word", value: "Quillet", isFocused: false, size: size).frame(width: rem(140))
            Button {} label: { TranscriberButtonLabel("Save changes", size: size) }.buttonStyle(.transcriber(.secondary, size: size))
            Button {} label: { TranscriberIcon(.plus, size: rem(size.glyph)) }.buttonStyle(.transcriberIcon(size: size, tone: .secondary))
            Text("All meetings").transcriberMenuLabel(variant: .chip, size: size)
        }
    }

    // MARK: - PARTS
    private static func trigger(_ title: String, open: Bool = false, focused: Bool = false, hovering: Bool = false,
                                enabled: Bool = true, size: TranscriberControlSize = .regular) -> some View {
        Button {} label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                Text(title)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(enabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                // The up-down chevron of the real pop-up button, at its own token and ink.
                TranscriberIcon(.caretUpDown, size: rem(TranscriberMenuTriggerLayout.popUpIndicatorSize))
                    .foregroundStyle(enabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
            }
            .padding(.horizontal, rem(size.sidePadding))
        }
        .buttonStyle(TranscriberTriggerButtonStyle(isOpen: open, isFocused: focused, isHovering: hovering,
                                                   isEnabled: enabled, size: size))
        .disabled(!enabled)
    }

    private static func row(_ label: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .center, spacing: rem(16)) {
            Text(label)
                .font(.system(size: rem(11), design: .monospaced))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(captionWidth), alignment: .leading)
            content()
        }
    }

    /// The caption column of every gallery row, in unzoomed points.
    private static let captionWidth: CGFloat = 150

    private static func caption(_ words: String) -> some View {
        Text(words)
            .font(.system(size: rem(11), design: .monospaced))
            .foregroundStyle(TranscriberTheme.textTertiary)
    }

    /// The shot drawn with Increase Contrast, whatever this Mac is set to.
    private static func increasedContrast(_ shot: Shot) -> Shot {
        var shot = shot
        shot.terms.increasesContrast = true
        return shot
    }

    /// The same shot without its colours, named for the turned-to-grey check that reads whether
    /// every state can still be named without its colour.
    private static func greyed(_ source: Shot, named name: String, _ state: String) -> Shot {
        var shot = source
        shot.name = name
        shot.state = state
        shot.terms.isGrey = true
        return shot
    }

    /// A gallery that grows with the zoom, margins and captions too.
    private static func gallery(_ name: String, _ state: String, width: CGFloat, _ view: @escaping () -> AnyView) -> Shot {
        .init(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(view().padding(rem(20)).frame(maxWidth: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet, clearMargin: 20)
    }
}
