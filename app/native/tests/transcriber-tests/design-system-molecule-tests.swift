// ───────────────────────────────────────────────────────────────
// MODULE: Design System Molecule Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

/// The molecule layer contract: one shared pane header, notice, row, section header, search bar,
/// scope chip, menu label and empty state, each in the molecules folder with a page.
@Suite("Design system molecules")
struct DesignSystemMoleculeTests {
    static var repoApp: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static var sourcesURL: URL { repoApp.appendingPathComponent("native/sources/native-app") }

    static func source(_ path: String) throws -> String {
        try String(contentsOf: repoApp.appendingPathComponent(path), encoding: .utf8)
    }

    /// The size of a view drawn under a chat theme scaled by `factor`, and how much of it carries
    /// the theme's muted ink, which here is the glyphs alone. The text keeps one tiny size, so
    /// every other length is a glyph, a frame or a gap.
    @MainActor
    private static func drawn(_ view: some View, factor: CGFloat) throws -> (size: CGSize, ink: Int) {
        let theme = TranscriberChatTheme(surface: .clear, border: .clear, muted: .red,
                                         textFont: { _, _ in .system(size: 1) }, metric: { $0 * factor })
        let renderer = ImageRenderer(content: view.chatTheme(theme).fixedSize())
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let bitmap = NSBitmapImageRep(cgImage: image)
        var ink = 0
        for x in 0..<bitmap.pixelsWide {
            for y in 0..<bitmap.pixelsHigh {
                guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                if color.redComponent > 0.5 && color.greenComponent < 0.4 && color.alphaComponent > 0.5 { ink += 1 }
            }
        }
        return (CGSize(width: CGFloat(image.width) / 2, height: CGFloat(image.height) / 2), ink)
    }

    @Test("an attachment's glyphs, targets and preview grow with the chat theme's scale")
    @MainActor
    func attachmentsFollowTheScale() throws {
        let cases: [(String, AnyView)] = [
            ("chip", AnyView(TranscriberAttachment(title: " ") {})),
            ("preview", AnyView(TranscriberAttachmentPreview(title: " ", detail: " ", onRemove: {}))),
            ("compact preview", AnyView(TranscriberAttachmentPreview(title: " ", detail: " ", showsPreview: false,
                                                                    onRemove: {}))),
        ]
        for (name, view) in cases {
            let actual = try Self.drawn(view, factor: 1)
            let zoomed = try Self.drawn(view, factor: 1.5)
            #expect(abs(zoomed.size.width - actual.size.width * 1.5) <= 1.5, "\(name) \(actual.size) \(zoomed.size)")
            #expect(abs(zoomed.size.height - actual.size.height * 1.5) <= 1.5, "\(name) \(actual.size) \(zoomed.size)")
            // Glyphs half again as large carry 2.25 times the ink.
            let growth = Double(zoomed.ink) / Double(max(actual.ink, 1))
            #expect(growth > 1.8 && growth < 2.7, "\(name) ink \(actual.ink) to \(zoomed.ink)")
        }
    }

    @Test("the molecules live in the molecules folder")
    func moleculeFiles() throws {
        let folder = Self.sourcesURL.appendingPathComponent("design-system/molecules")
        for name in [
            "list-row.swift", "section-header.swift", "pane-header.swift",
            "search-bar.swift", "scope-chip.swift", "menu-label.swift",
            "notice.swift", "empty-state.swift", "sheet-footer.swift", "model-picker-header.swift",
        ] {
            #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path), "\(name)")
        }
        for old in ["empty-state.swift", "search-bar.swift", "settings-row-layout.swift", "setting-control.swift"] {
            #expect(!FileManager.default.fileExists(atPath: Self.sourcesURL.appendingPathComponent(old).path), "\(old) stays at the root")
        }
        let list = try Self.source("native/sources/native-app/list-components.swift")
        #expect(!list.contains("struct TranscriberListRow"))
        #expect(!list.contains("struct TranscriberListSectionHeader"))
        #expect(!list.contains("struct TranscriberScopeChipLabel"))
    }

    @Test("the old pane headers and notice views are gone")
    func oldViewsAreGone() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourcesURL.path)
            .filter { $0.hasSuffix(".swift") && !$0.hasPrefix("design-system/") }
        var all = ""
        for path in paths {
            all += try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8) + "\n"
        }
        for banned in [
            "struct ModelsPaneHeader", "struct PeoplePaneHeader", "struct ModelsUpdateNotice",
            "struct ActivityNoticeView", "struct PeopleErrorNotice", "struct MeetingPreparationBanner",
        ] {
            #expect(!all.contains(banned), "\(banned) remains")
        }
        #expect(all.contains("TranscriberPaneHeader("))
        #expect(all.contains("TranscriberNotice("))
    }

    @Test("the action bar notice and toast run through the notice model")
    func noticeModelFeedsTheActionBar() throws {
        let notice = try Self.source("native/sources/native-app/design-system/molecules/notice.swift")
        for style in ["case info", "case success", "case failure", "case warning", "case progress", "case panel", "case bar", "case banner", "case toast"] {
            #expect(notice.contains(style), "missing \(style)")
        }
        let bar = try Self.source("native/sources/native-app/design-system/organisms/action-bar.swift")
        #expect(bar.contains("TranscriberNotice(style: .info, presentation: .toast"))
        let layout = try Self.source("native/sources/native-app/activity-list-layout.swift")
        #expect(layout.contains("TranscriberNotice("))
        #expect(layout.contains("func noticeView(appState:"))
    }

    @Test("the pane header reads the pane title role")
    func paneHeaderRole() throws {
        let pane = try Self.source("native/sources/native-app/design-system/molecules/pane-header.swift")
        #expect(pane.contains("TranscriberTheme.paneTitle()"))
        #expect(pane.contains("struct TranscriberPaneHeader"))
    }

    @Test("the menu button uses the shared menu label")
    func menuLabel() throws {
        let menu = try Self.source("native/sources/native-app/design-system/organisms/item-context-menu.swift")
        #expect(menu.contains(".transcriberMenuLabel(variant: .chip)"))
        let label = try Self.source("native/sources/native-app/design-system/molecules/menu-label.swift")
        #expect(label.contains("func transcriberMenuLabel("))
        #expect(label.contains("struct TranscriberMenuLabel"))
    }

    @Test("the row page accounts for every custom row")
    func rowPageAccountsForCustomRows() throws {
        let page = try Self.source("design-system/components/list-row/README.md")
        for name in [
            "ActivityRowView", "ModelsListRow", "SettingsSectionRow", "SearchMeetingRow", "SearchDictationRow",
            "DictionaryWordRow", "DictionaryEditRow", "DictionarySuggestionRow",
            "ICloudLinkedDeviceRow", "PermissionGuideAppRow", "AccessibilityPermissionDragRowView",
            "SidebarRowFeedback",
        ] {
            #expect(page.contains(name), "\(name) is not accounted for in the row page")
        }
    }

    @Test("a disabled row changes its inks and the row draws no focus state of its own")
    func rowStates() throws {
        let row = try Self.source("native/sources/native-app/design-system/molecules/list-row.swift")
        // The whole row is no longer dimmed, which dimmed a tertiary text a second time.
        #expect(!row.contains(".opacity(forced == .disabled"))
        #expect(row.contains("transcriberLooksEnabled"))
        // A list moves a selection, so a focus ring on a row would name a second current row.
        #expect(!row.contains("forced == .focused"))
        // Every row with a second line takes the taller height, not only the title-first form.
        #expect(row.contains("lines.belowForm == nil) ? TranscriberListMetrics.rowHeight"))
    }

    @Test("a row's text follows the zoom once, also the title column, the count and the share")
    func rowTextScalesOnce() throws {
        let row = try Self.source("native/sources/native-app/design-system/molecules/list-row.swift")
        // A size that already held the zoom went into a font that applies it again, so at 150
        // percent a 13 point title of an Insights row was drawn at about 29 points.
        #expect(!row.contains("static var statSize"))
        #expect(!row.contains("static var percentSize"))
        #expect(!row.contains("static var titleColumnSize"))
        #expect(row.range(of: #"font\(size: *[^,)]*Metrics\.(stat|percent)"#, options: .regularExpression) == nil)
    }

    @Test("a time and a length take a column wide enough for every value the locale shows")
    @MainActor
    func rowColumns() {
        let locale = Locale(identifier: "en_US")
        let samples = TranscriberListColumn.timeSamples(locale: locale)
        // Every weekday with a two-digit day, so no weekday widens the column when it comes up.
        #expect(samples.filter { $0.contains("2") }.count >= 7)
        // Values come from the formatter, which puts a narrow space before the day period.
        let time = TranscriberListColumn.time.width(locale: locale)
        var clock = Date.FormatStyle(date: .omitted, time: .shortened)
        clock.locale = locale
        clock.timeZone = TimeZone(identifier: "UTC") ?? .current
        for hour in 0..<24 {
            let value = Date(timeIntervalSince1970: Double(hour) * 3_600 + 2_280).formatted(clock)
            #expect(TranscriberListColumn.tabularWidth(value) <= time, "\(value) is wider than the time column")
        }
        let length = TranscriberListColumn.length.width(locale: locale)
        for value in ["5m", "1h 05m", "10h 59m", "10:59:00"] {
            #expect(TranscriberListColumn.tabularWidth(value) <= length, "\(value) is wider than the length column")
        }
        let date = TranscriberListColumn.date.width(locale: locale)
        for value in ["28 Jan", "30 Sep", "1 Dec"] {
            #expect(TranscriberListColumn.tabularWidth(value) <= date, "\(value) is wider than the date column")
        }
        #expect(TranscriberListMetrics.rowInset == 10)
        // A status glyph is part of the icon's identity, so a row redraws when the state changes.
        #expect(TranscriberListIcon.status("waveform", .destructive) != .status("waveform", .warning))
    }

    @Test("the match count takes a fixed column wide enough for its longest value")
    @MainActor
    func matchCountColumn() {
        let locale = Locale(identifier: "en_US")
        let width = TranscriberListColumn.matchCount.width(locale: locale)
        // The widest count the column can show sets its width, so a count that gains a digit
        // never moves the edge every row's excerpt truncates at.
        for value in ["1 match", "9 matches", "99 matches"] {
            #expect(TranscriberListColumn.tabularWidth(value) <= width, "\(value) is wider than the match count column")
        }
        #expect(TranscriberListColumn.matchCount.usesFixedWidth)
        #expect(TranscriberMatchCount.accessory(99) == .column("99 matches", .matchCount))
    }

    @Test("the older second-line inputs forward to one place, and the row detail wins over them")
    func rowDetailForwarding() {
        func lines(detail: TranscriberRowDetail? = nil, subtitle: String? = nil, below: Bool = false, stacks: Bool = false,
                   subtitleLine: String? = nil, metaLine: String? = nil, excerpt: String? = nil) -> TranscriberRowLines {
            TranscriberRowLines.resolve(
                detail: detail, subtitle: subtitle, subtitleHighlights: ["beta"],
                subtitleBelowTitle: below, stacksSubtitle: stacks,
                subtitleLine: subtitleLine, subtitleLineHighlights: ["folder"],
                metaLine: metaLine, metaLineHighlights: ["2"],
                excerpt: excerpt, excerptHighlights: [])
        }
        // A plain subtitle stays beside the title.
        #expect(lines(subtitle: "Ship it").inline?.text == "Ship it")
        #expect(lines(subtitle: "Ship it").belowForm == nil)
        // Each older flag names its own form, and the meta line comes before the others.
        #expect(lines(subtitle: "Ship it", below: true).belowForm == .under)
        #expect(lines(subtitle: "Ship it", stacks: true).belowForm == .stacked)
        #expect(lines(subtitleLine: "Unfiled").belowForm == .titleFirst)
        #expect(lines(subtitleLine: "Unfiled").below?.highlights == ["folder"])
        #expect(lines(subtitle: "x", subtitleLine: "Unfiled", metaLine: "2 messages").belowForm == .meta)
        // An older line under the title never draws the subtitle a second time beside it.
        #expect(lines(subtitle: "Ship it", below: true).inline == nil)
        // The detail wins, and keeps an inline text beside it.
        let both = lines(detail: TranscriberRowDetail(inline: .init(text: "A"), below: .init(text: "B")),
                         subtitle: "Ship it", subtitleLine: "Unfiled")
        #expect(both.inline?.text == "A")
        #expect(both.below?.text == "B")
        #expect(both.belowForm == .titleFirst)
        #expect(lines(detail: .excerpt("found it"), excerpt: "older").excerpt?.text == "found it")
        #expect(lines(excerpt: "").excerpt == nil)
    }

    @Test("every molecule page keeps the five headings")
    func moleculePages() throws {
        for slug in ["pane-header", "notice", "list-row", "section-header", "search-bar", "scope-chip", "menu-label", "empty-state", "setup-steps", "sheet-footer", "model-picker-header"] {
            let page = try Self.source("design-system/components/\(slug)/README.md")
            for heading in ["**Anatomy.**", "**Variants and sizes.**", "**States.**", "**Keyboard and accessibility.**", "**Usage.**"] {
                #expect(page.contains(heading), "\(slug) lacks \(heading)")
            }
        }
    }

    @Test("the setup row and its trailing status and action accessories match the onboarding metrics")
    func setupRowAndPaneHeader() throws {
        #expect(TranscriberListMetrics.setupRowHeight == 64)
        #expect(TranscriberListMetrics.setupControlRowHeight == 68)
        #expect(TranscriberListMetrics.setupHorizontalPadding == 16)
        #expect(TranscriberListMetrics.setupSpacing == 12)
        #expect(TranscriberListMetrics.setupTitleSize == 13)
        #expect(TranscriberListMetrics.setupSubtitleSize == 12)
        #expect(TranscriberPaneHeaderSetupMetrics.titleSize == 24)
        #expect(TranscriberPaneHeaderSetupMetrics.titleLineHeight == 30)
        #expect(TranscriberPaneHeaderSetupMetrics.subtitleSize == 14)
        #expect(TranscriberPaneHeaderSetupMetrics.subtitleSpacing == 8)
        let row = try Self.source("native/sources/native-app/design-system/molecules/list-row.swift")
        // The row's button is the shared button label, so its type and sides are the settled ones.
        #expect(row.contains("TranscriberButtonLabel(title, size: .regular)"))
        for needle in ["case status(", "case action(", "case hint(", "case keyCap(", "case list, setup", "var trailing: AnyView?", "var onAccessoryAction"] {
            #expect(row.contains(needle), "list row lacks \(needle)")
        }
        let rowPage = try Self.source("design-system/components/list-row/README.md")
        #expect(rowPage.contains("layout"))
        #expect(rowPage.contains("setup"))
        let pane = try Self.source("native/sources/native-app/design-system/molecules/pane-header.swift")
        #expect(pane.contains("case pane, setup"))
        #expect(pane.contains("SetupMetrics"))
        let setupPage = try Self.source("design-system/components/setup-steps/README.md")
        #expect(setupPage.contains("Untitled UI"))
        #expect(setupPage.contains("195"))
    }

    @Test("the progress clock reads an unusable duration as zero instead of trapping")
    func progressClockGuardsUnusableInput() {
        #expect(ProgressStatusRow.clock(0) == "00:00")
        #expect(ProgressStatusRow.clock(252) == "04:12")
        #expect(ProgressStatusRow.clock(1_920) == "32:00")
        #expect(ProgressStatusRow.clock(3_725) == "1:02:05")
        #expect(ProgressStatusRow.clock(-4) == "00:00")
        #expect(ProgressStatusRow.clock(.nan) == "00:00")
        #expect(ProgressStatusRow.clock(.infinity) == "00:00")
        #expect(ProgressStatusRow.clock(-.infinity) == "00:00")
        #expect(ProgressStatusRow.clock(Double.greatestFiniteMagnitude) == "00:00")
        let infinite = ProgressStatusRow.transcription(processedSeconds: 5, totalSeconds: .infinity)
        #expect(infinite.kind == .indeterminate)
        #expect(infinite.fraction == nil)
        let saved = ProgressStatusRow.recordingSaved(audioSeconds: .nan)
        #expect(saved.detail == "0s of audio")
    }

    @Test("the processing card states a recording's length as the date line does")
    func savedRecordingLength() {
        for (seconds, length) in [(5.0, "5s"), (1_500, "25m"), (3_900, "1h 05m")] {
            #expect(ProgressStatusRow.recordingSaved(audioSeconds: seconds).detail == "\(length) of audio")
            #expect(MeetingsListFormatting.recordingLength(seconds) == length)
        }
    }

    @Test("a folding section head starts its title where a plain head does")
    @MainActor
    func sectionHeadTitlesShareOneLine() throws {
        let margin: CGFloat = 20
        // The first and last pixel columns the head inks, at two pixels a point.
        func inked(_ header: TranscriberListSectionHeader) throws -> (first: Int, last: Int) {
            let renderer = ImageRenderer(content: header.frame(width: 200).padding(.leading, margin))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            let pixels = try #require(Self.rgba(image))
            let columns = (0..<image.width).filter { column in
                (0..<image.height).contains { pixels[($0 * image.width + column) * 4 + 3] > 96 }
            }
            return (try #require(columns.first), try #require(columns.last))
        }
        let plain = try inked(TranscriberListSectionHeader(title: "Finished"))
        let folding = try inked(TranscriberListSectionHeader(title: "Finished", isCollapsed: true, onToggle: {}))
        #expect(abs(plain.last - folding.last) <= 1, "the titles end at \(plain.last) and \(folding.last)")
        // The title stays on the text line, and the chevron hangs into the margin before it.
        let textLine = Int((margin + TranscriberTheme.spacing10) * 2)
        #expect(abs(plain.first - textLine) <= 3, "a plain title starts at \(plain.first), not \(textLine)")
        #expect(folding.first < plain.first)
    }

    @Test("a prominent section head draws a bright title and a rule above it")
    @MainActor
    func prominentSectionHead() throws {
        func rendered(_ header: TranscriberListSectionHeader) throws -> (CGImage, [UInt8]) {
            let renderer = ImageRenderer(content: header.frame(width: 200))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            return (image, try #require(Self.rgba(image)))
        }
        func brightInk(_ pixels: [UInt8]) -> Int {
            pixels.indices.filter { index in
                index % 4 != 3 && pixels[index] > 180
            }.count
        }
        func alpha(_ pixels: [UInt8], image: CGImage, row: Int) -> [UInt8] {
            (0..<image.width).map { column in
                pixels[(row * image.width + column) * 4 + 3]
            }
        }

        let quiet = try rendered(TranscriberListSectionHeader(title: "Live meetings"))
        let prominent = try rendered(TranscriberListSectionHeader(title: "Live meetings", style: .prominent))
        #expect(brightInk(prominent.1) > brightInk(quiet.1))
        #expect(prominent.0.height > quiet.0.height)
        #expect(TranscriberListSectionHeader.prominentTopInset > TranscriberListSectionHeader.prominentBottomInset)

        let divided = try rendered(TranscriberListSectionHeader(
            title: "Live meetings", style: .prominent, showsDivider: true))
        let undivided = try rendered(TranscriberListSectionHeader(
            title: "Live meetings", style: .prominent, showsDivider: false))
        #expect(alpha(divided.1, image: divided.0, row: 0).allSatisfy { $0 > 0 })
        #expect(alpha(undivided.1, image: undivided.0, row: 0).allSatisfy { $0 == 0 })

        let source = try Self.source("native/sources/native-app/design-system/molecules/section-header.swift")
        #expect(source.contains("TranscriberTheme.headline()"))
        #expect(source.contains("TranscriberTheme.textPrimary"))
    }

    @Test("the text area well draws every field edge at once")
    func textAreaWellDrawsAllFieldEdges() throws {
        let form = try Self.source("native/sources/native-app/design-system/molecules/form-parts.swift")
        let well = try #require(form.components(separatedBy: "struct TranscriberTextAreaChrome").last)
        #expect(well.contains("TranscriberFieldStyle.edge(chrome: .boxed, isFocused: false, isInvalid: isInvalid)"))
        #expect(well.contains(".transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)"))
        #expect(well.contains("isFocused: isFocused, placement: .outside"))
        #expect(!well.contains("TranscriberFieldStyle.edges("), "the text area draws a ring of its own")
    }

    @Test("a disabled segmented control keeps the selected shape")
    func disabledSegmentedControlKeepsSelectedShape() throws {
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: true) == false)
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: false))
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .tinted, isEnabled: true))
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .tinted, isEnabled: false))
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: false, selectedKind: .primary, isEnabled: false) == false)
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: true,
                                                                  forcedInteraction: .disabled))
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: true,
                                                                  forcedInteraction: .rest) == false)
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .tinted, isEnabled: true,
                                                                  forcedInteraction: .disabled))
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: false, selectedKind: .primary, isEnabled: true,
                                                                  forcedInteraction: .disabled) == false)
        let source = try Self.source("native/sources/native-app/design-system/molecules/segmented-control.swift")
        #expect(source.contains("TranscriberSegmentedControlLogic.showsSelectionOutline"))
        #expect(source.contains("forcedInteraction: forcedInteraction"))
        #expect(source.contains("guard isControlEnabled else { return TranscriberTheme.textTertiary }"))
        #expect(!source.contains("guard isEnabled else { return TranscriberTheme.textTertiary }"))
    }

    /// Guards the white label on a near-white plate: an unset choice that took the selected
    /// kind drew "Provider default" in light text on the primary fill.
    @Test("an unset segment wears the secondary face and keeps the selection outline")
    func unsetSegmentStaysReadable() throws {
        #expect(TranscriberSegmentedControlLogic.segmentKind(isSelected: true, isUnset: true, selectedKind: .primary) == .secondary)
        #expect(TranscriberSegmentedControlLogic.segmentKind(isSelected: true, isUnset: false, selectedKind: .primary) == .primary)
        #expect(TranscriberSegmentedControlLogic.segmentKind(isSelected: true, isUnset: false, selectedKind: .tinted) == .tinted)
        #expect(TranscriberSegmentedControlLogic.segmentKind(isSelected: false, isUnset: false, selectedKind: .primary) == .quiet)
        #expect(TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary,
                                                                  isEnabled: true, isUnset: true))
        #expect(!TranscriberSegmentedControlLogic.showsSelectionOutline(isSelected: false, selectedKind: .primary,
                                                                   isEnabled: true, isUnset: true))
        let source = try Self.source("native/sources/native-app/design-system/molecules/segmented-control.swift")
        #expect(source.contains(".buttonStyle(.transcriber(kind, shape: .rounded(segmentRadius), disabledPlate: false,"))
        #expect(source.contains("usesDefaultHeight: false,"))
        // The calendar button stands inside a boxed field too, so it draws no plate of its own either.
        let dateField = try Self.source("native/sources/native-app/design-system/organisms/date-field.swift")
        #expect(dateField.contains(".buttonStyle(.transcriber(.quiet, disabledPlate: false))"))
    }

    /// Guards the narrow preview, where the two fixed columns left the text one letter wide.
    @Test("a stacked action item keeps no empty column and no Done word")
    func stackedActionItem() throws {
        #expect(TranscriberActionItemRowLogic.stackedOwner(nil) == nil)
        #expect(TranscriberActionItemRowLogic.stackedOwner("  ") == nil)
        #expect(TranscriberActionItemRowLogic.stackedOwner(" Avery Quinn ") == "Avery Quinn")
        #expect(TranscriberActionItemRowLogic.stackedDue(isDone: false, due: "Today") == "Today")
        #expect(TranscriberActionItemRowLogic.stackedDue(isDone: false, due: " ") == nil)
        #expect(TranscriberActionItemRowLogic.stackedDue(isDone: true, due: "Today") == nil)
        #expect(TranscriberActionItemRowLogic.stackedTextLabel(text: "Send notes", isDone: true) == "Send notes, Done")
        #expect(TranscriberActionItemRowLogic.stackedTextLabel(text: "Send notes", isDone: false) == "Send notes")
        #expect(TranscriberActionItemRow(text: "Send notes").layout == .columns)
    }

    /// Guards sheets that each shaped their own buttons, some with no side padding at all.
    @Test("the sheet action label gives every sheet button one shape")
    func sheetActionLabelShape() throws {
        let source = try Self.source("native/sources/native-app/design-system/molecules/sheet-footer.swift")
        #expect(source.contains("struct TranscriberSheetActionLabel: View"))
        #expect(source.contains(".font(TranscriberTheme.captionMedium())"))
        #expect(source.contains(".padding(.horizontal, TranscriberTheme.spacing10)"))
        #expect(source.contains(".frame(minHeight: TranscriberTheme.controlHeight)"))
    }

    /// Guards a menu that rose above its label once the description wrapped, with the status
    /// under the menu landing between the two lines of text.
    @Test("a settings control is centred on a short label and keeps the first line of a tall one")
    func settingsControlPlacement() {
        // One or two lines: the whole column is centred, also where it is taller than the words.
        #expect(SettingsRowPlacement.controlTop(labelHeight: 36, controlHeight: 62, tallHeight: 46,
                                                firstLineCentre: 8.5, firstControlHeight: 28) == -13)
        // Three lines: the menu's middle stands on the first line, whatever hangs under it.
        #expect(SettingsRowPlacement.controlTop(labelHeight: 52, controlHeight: 62, tallHeight: 46,
                                                firstLineCentre: 8.5, firstControlHeight: 28) == -5.5)
        #expect(SettingsRowPlacement.controlTop(labelHeight: 52, controlHeight: 28, tallHeight: 46,
                                                firstLineCentre: 8.5, firstControlHeight: 28) == -5.5)
    }

    /// Guards Remove line and Review access standing under the words at the left of their notice.
    @Test("a notice panel with one action keeps it at the right of the first line until the words run out of room")
    @MainActor
    func noticeActionTrails() {
        func height(width: CGFloat, action: Bool) -> CGFloat {
            let notice = TranscriberNotice(style: .warning, message: "Microphone access is off.",
                                           actionTitle: action ? "Review access" : nil, action: action ? {} : nil)
            return NSHostingView(rootView: notice.frame(width: width)).fittingSize.height
        }
        let words = height(width: 600, action: false)
        // Beside the words the button adds at most its own extra height, under them a whole row.
        #expect(height(width: 600, action: true) - words < TranscriberTheme.controlHeight)
        #expect(height(width: 260, action: true) - words >= TranscriberTheme.controlHeight)
    }

    /// Guards a switch that added its inset on top of the control height and stood taller than
    /// the controls beside it.
    @Test("the capture switch stands at a settled control height, its inset included")
    @MainActor
    func captureSwitchHeights() {
        let inset = 2 * MeetingCaptureModeSwitchMetrics.inset
        let dense = TranscriberControlSize.compact.height
        #expect(MeetingCaptureModeSwitchMetrics.iconMiniSegment.height + inset == dense)
        #expect(MeetingCaptureModeSwitchMetrics.iconCompactSegment.height + inset == dense)
        #expect(MeetingCaptureModeControl.namedSegmentHeight + inset == TranscriberControlSize.regular.height)
        #expect(MeetingCaptureModeControl.namedAloneSegmentHeight + inset == 30)
        func height(_ style: MeetingCaptureModeSwitch.Style, standsAlone: Bool = true) -> CGFloat {
            NSHostingView(rootView: MeetingCaptureModeSwitch(mode: .call, style: style, standsAlone: standsAlone,
                                                             onSelect: { _ in })).fittingSize.height
        }
        #expect(height(.icon) == dense)
        #expect(height(.named, standsAlone: false) == TranscriberControlSize.regular.height)
        #expect(height(.named) == 30)
    }

    /// Guards a label whose glyph grew with its size while the title stayed at the page's type.
    @Test("an icon label sets the type of its title by its size")
    @MainActor
    func iconLabelTitleTakesItsSize() {
        func width(containerFont: CGFloat) -> CGFloat {
            let label = Label("Summarize", systemImage: "sparkles")
                .labelStyle(.transcriberIconLabel(size: .regular))
                .font(.system(size: containerFont))
            return NSHostingView(rootView: label.fixedSize()).fittingSize.width
        }
        #expect(width(containerFont: 12) == width(containerFont: 40))
    }

    /// Guards a finished transcription that still drew as running beside a queued summary.
    @Test("a finished transcription row reports Done with the complete glyph")
    func transcriptionRowReportsDone() {
        let done = ProgressStatusRow.transcription(processedSeconds: 12, totalSeconds: 60, isDone: true)
        #expect(done.kind == .complete)
        #expect(done.label == "Transcription")
        #expect(done.detail == "Done")
        #expect(done.fraction == nil)
        let running = ProgressStatusRow.transcription(processedSeconds: 12, totalSeconds: 60)
        #expect(running.kind == .progress)
    }

    /// Guards a spinner that doubled at 150 percent and outweighed its title.
    @Test("notice spinners grow with the zoom factor, not by native control size steps")
    func noticeSpinnersScaleOnce() throws {
        let notice = try Self.source("native/sources/native-app/design-system/molecules/notice.swift")
        #expect(notice.components(separatedBy: ".transcriberSpinner()").count == 4)
        #expect(!notice.contains("TranscriberTheme.controlSize(.small)"))
        #expect(TranscriberSpinnerMetrics.side == 16)
    }

    /// Guards five panel shapes that drifted apart: an amber edge heavier than a red one, an
    /// info line with no glyph and a card with its own type sizes.
    @Test("every notice panel takes one layout and differs only by its tone")
    func noticePanelsShareOneLayout() throws {
        #expect(TranscriberNotice.panelTone(.info) == .info)
        #expect(TranscriberNotice.panelTone(.success) == .success)
        #expect(TranscriberNotice.panelTone(.warning) == .warning)
        #expect(TranscriberNotice.panelTone(.failure) == .destructive)
        #expect(TranscriberNotice.panelTone(.progress) == nil)
        #expect(TranscriberNotice.panelGlyph(.info) == .info)
        #expect(TranscriberNotice.panelGlyph(.warning) == .warning)
        #expect(TranscriberNotice.panelGlyph(.success) == .checkCircle)
        let notice = try Self.source("native/sources/native-app/design-system/molecules/notice.swift")
        #expect(!notice.contains("infoCard"))
        #expect(!notice.contains("actionPanel("))
        #expect(notice.contains("HStack(alignment: .firstTextBaseline, spacing: m.spacing8)"))
        // A second way on and Dismiss stay reachable in the one layout.
        #expect(notice.contains("button(secondaryActionTitle, action: secondaryAction)"))
        // The shared regular button at the 28 point height and 6 point corner.
        #expect(notice.contains("TranscriberButtonLabel(title, size: .regular)"))
        #expect(notice.contains(".transcriber(.secondary, shape: .rounded(m.cornerSmall))"))
        // A layout error names the fault in the tone's ink and says the way out in the primary one.
        #expect(notice.contains("titleTakesInk ? TranscriberTheme.textPrimary : tone?.ink"))
        #expect(notice.contains("ActivityNoticeCloseButton(help: dismissHelp ?? \"Dismiss\", action: onDismiss)"))
    }

    /// Guards chips that never said which of them owned the open panel.
    @Test("an open trigger reads as pressed and a bare face shows its edge only when used")
    func triggerChromeStates() {
        let open = TranscriberTriggerChromeLogic.interaction(isHovered: false, isOpen: true, isPressed: false,
                                                             isEnabled: true, forced: nil)
        #expect(open.overlayOpacity == TranscriberTheme.stateOverlayPressed)
        let hover = TranscriberTriggerChromeLogic.interaction(isHovered: true, isOpen: false, isPressed: false,
                                                              isEnabled: true, forced: nil)
        #expect(hover.overlayOpacity == TranscriberTheme.stateOverlayHover)
        let rest = TranscriberTriggerChromeLogic.interaction(isHovered: false, isOpen: false, isPressed: false,
                                                             isEnabled: true, forced: nil)
        #expect(rest.overlayOpacity == 0)
        // Open and pressed share a fill, so the edge of an open face is the stronger one.
        #expect(TranscriberTriggerChromeLogic.edge(isOpen: true, looksEnabled: true) == TranscriberTheme.borderStrong)
        #expect(TranscriberTriggerChromeLogic.edge(isOpen: false, looksEnabled: true) == TranscriberTheme.surfaceBorder)
        #expect(TranscriberTriggerChromeLogic.edge(isOpen: true, looksEnabled: false) == TranscriberTheme.listBorder)
        #expect(TranscriberTriggerFace.field.minimumHeight == 28)
        #expect(TranscriberTriggerFace.chip.minimumHeight == 28)
        #expect(TranscriberTriggerFace.bare.minimumHeight == nil)
        #expect(!TranscriberTriggerFace.bare.showsBorder(isHovered: false, isOpen: false, isFocused: false))
        #expect(TranscriberTriggerFace.bare.showsBorder(isHovered: true, isOpen: false, isFocused: false))
        #expect(TranscriberTriggerFace.chip.showsBorder(isHovered: false, isOpen: false, isFocused: false))
    }

    /// Guards a chip inside a plain button, which never learned that the pointer was down.
    @Test("the trigger press style hands the pointer press to the chrome on its label")
    func triggerPressReachesTheChrome() throws {
        let source = try Self.source("native/sources/native-app/design-system/atoms/trigger-chrome.swift")
        #expect(source.contains(".environment(\\.transcriberTriggerIsPressed, configuration.isPressed)"))
        #expect(source.contains("isPressed: isPressed || environmentPressed"))
    }

    /// Guards three hand-drawn chips that drifted to two heights and two fills.
    @Test("the scope, sort and menu chips wear the shared chip face")
    func chipsWearTheTriggerChrome() throws {
        for path in ["molecules/scope-chip.swift", "molecules/menu-label.swift", "organisms/sort-chip.swift"] {
            let source = try Self.source("native/sources/native-app/design-system/" + path)
            #expect(source.contains(".transcriberTriggerChrome(.chip"), "\(path)")
            #expect(!source.contains("strokeBorder("), "\(path) still draws its own edge")
        }
    }

    /// Guards a notice panel that fell back to the field corner.
    @Test("a notice panel draws the panel corner")
    func noticePanelCorner() throws {
        let notice = try Self.source("native/sources/native-app/design-system/molecules/notice.swift")
        #expect(notice.contains("let shape = RoundedRectangle(cornerRadius: m.cornerPanel)"))
    }

    /// Guards a failed move drawn with an amber triangle over a grey reason while a failure panel
    /// is coral for both.
    @Test("the outcome card takes the tone of its style and the panel corner")
    func outcomeCardTone() throws {
        #expect(TranscriberNotice.outcomeTone(.failure) == .destructive)
        #expect(TranscriberNotice.outcomeTone(.warning) == .warning)
        #expect(TranscriberNotice.outcomeTone(.success) == .success)
        for plain in [TranscriberNotice.Style.info, .neutral, .progress] {
            #expect(TranscriberNotice.outcomeTone(plain) == nil)
        }
        let notice = try Self.source("native/sources/native-app/design-system/molecules/notice.swift")
        let outcome = try #require(notice.components(separatedBy: "private var outcome: some View").last?
            .components(separatedBy: "// MARK: - Progress banner style").first)
        #expect(outcome.contains("Self.panelGlyph(style)"))
        #expect(outcome.components(separatedBy: "tone?.ink").count == 3, "the glyph and the reason both take the tone")
        #expect(outcome.contains("TranscriberTheme.cornerPanel") && !outcome.contains("cornerLarge"))
        let banner = try #require(notice.components(separatedBy: "// MARK: - Progress banner style").last?
            .components(separatedBy: "private func progressStatusRow").first)
        #expect(banner.contains("TranscriberTheme.cornerPanel") && !banner.contains("cornerLarge"))
    }

    /// Guards a Dismiss that stood above the first line and made the card deeper above its words.
    @Test("a panel's Dismiss stands on the first line and leaves the card its height")
    @MainActor
    func noticeDismissKeepsTheHeight() {
        func height(dismisses: Bool) -> CGFloat {
            let notice = TranscriberNotice(style: .warning, title: "Recording did not start",
                                           message: "The microphone did not start in time.",
                                           onDismiss: dismisses ? {} : nil)
            return NSHostingView(rootView: notice.frame(width: rem(600))).fittingSize.height
        }
        #expect(abs(height(dismisses: true) - height(dismisses: false)) < 0.5)
    }

    /// Guards key caps and initials that grew with the window zoom on a floating card.
    @Test("key caps, avatars and notice panels read the fixed lengths on a floating surface")
    func floatingPartsKeepActualSize() throws {
        for path in ["atoms/key-cap.swift", "atoms/avatar.swift", "molecules/notice.swift"] {
            let source = try Self.source("native/sources/native-app/design-system/" + path)
            #expect(source.contains("\\.transcriberZoomExempt"), "\(path)")
            #expect(source.contains("exempt ? .fixed : .live"), "\(path)")
        }
        // A file that reads the flag can still hold a live length: the action and the Dismiss of a
        // panel once grew with the zoom beside their fixed text.
        let notice = try Self.source("native/sources/native-app/design-system/molecules/notice.swift")
        let activity = try Self.source("native/sources/native-app/activity-list-layout.swift")
        let live = #"TranscriberTheme\.(spacing[0-9]|glyph|corner|font\(|metadata|caption)|(?<![A-Za-z0-9_.])rem\("#
        for (source, start, end) in [
            (notice, "private func button(", "// MARK: - Panel styles"),
            (notice, "private var panel: some View", "// MARK: - Bar styles"),
            (activity, "struct ActivityNoticeCloseButton", "// MARK: - 8."),
        ] {
            let from = try #require(source.range(of: start), "\(start)")
            let to = try #require(source.range(of: end, range: from.upperBound..<source.endIndex), "\(end)")
            let part = String(source[from.lowerBound..<to.lowerBound])
            #expect(part.range(of: live, options: .regularExpression) == nil, "\(start) holds a live length")
        }
    }

    /// Guards a reason that never showed: the panel drew its detail only beside a second action.
    @Test("a warning panel shows its detail without an action")
    @MainActor
    func panelShowsItsDetail() {
        func height(_ detail: String?) -> CGFloat {
            NSHostingView(rootView: TranscriberNotice(style: .warning, message: "The event wasn't added.", detail: detail)
                .frame(width: 360)
                .fixedSize(horizontal: false, vertical: true)).fittingSize.height
        }
        let withReason = height("The calendar is read only.")
        let without = height(nil)
        #expect(withReason > without + 10)
    }

    /// Guards a tick that hung below the first line of a stacked row: the tap frame is taller than
    /// the line, and the row aligned the tops.
    @Test("the checkbox of a stacked row stands on the first text line")
    @MainActor
    func stackedCheckboxStandsOnTheFirstLine() throws {
        let renderer = ImageRenderer(content: TranscriberActionItemRow(text: "HHHH", layout: .stacked).frame(width: 243))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        // The checkbox has the first 16 points and the text starts at 28. The last pixel rows
        // hold the hairline.
        let rows = 0..<(image.height - 4)
        let box = try #require(Self.inkMiddle(image, columns: 0..<32, rows: rows))
        let text = try #require(Self.inkMiddle(image, columns: 56..<image.width, rows: rows))
        #expect(abs(box - text) <= 4, "checkbox \(box) and text \(text) in pixel rows")
    }

    /// Guards a wrapped two-line stacked task whose tick stayed on the first line because the
    /// halfway baseline guide stood inside the text frame, where the stack never received it.
    @Test("the checkbox of a wrapped two-line stacked row stands between the lines")
    @MainActor
    func stackedCheckboxCentresOnWrappedLines() throws {
        let row = TranscriberActionItemRow(text: "Check the dictionary import on a clean install", layout: .stacked)
        let renderer = ImageRenderer(content: row.frame(width: rem(243)))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let pixels = try #require(Self.rgba(image))
        let rows = 0..<(image.height - 4)
        let wordColumns = Int(rem(28) * 2)..<image.width
        let words = try #require(Self.inkMiddle(image, columns: wordColumns, rows: rows))
        let inked = rows.filter { row in wordColumns.contains { pixels[(row * image.width + $0) * 4 + 3] > 96 } }
        // The words really take two lines, so their middle lies between the lines.
        let firstInked = try #require(inked.first)
        let lastInked = try #require(inked.last)
        #expect(CGFloat(lastInked - firstInked) > rem(20) * 2)
        let box = try #require(Self.inkMiddle(image, columns: 0..<Int(rem(16) * 2), rows: rows))
        #expect(abs(box - words) <= rem(2) * 2, "checkbox \(box) and words \(words) in pixel rows")
    }

    @Test("the words of a task row and of a decision row start one task column in")
    @MainActor
    func taskAndDecisionWordsShareOneColumn() throws {
        for row in [AnyView(TranscriberActionItemRow(text: "HHHH")), AnyView(TranscriberDecisionRow(index: "01", text: "HHHH"))] {
            let renderer = ImageRenderer(content: row.frame(width: 400))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            let pixels = try #require(Self.rgba(image))
            // Past the box or the number, and without the hairline at the foot.
            let words = try #require((48..<image.width).first { column in
                (0..<(image.height - 4)).contains { pixels[($0 * image.width + column) * 4 + 3] > 96 }
            })
            #expect(abs(words - 56) <= 4, "the words start at pixel \(words)")
        }
    }

    @Test("a finished task row ticks green, as the editor does")
    @MainActor
    func finishedRowTicksGreen() throws {
        let renderer = ImageRenderer(content: TranscriberActionItemRow(text: "HHHH", isDone: true).frame(width: 400))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let pixels = try #require(Self.rgba(image))
        let green = (0..<image.height).contains { row in
            (0..<32).contains { column in
                let at = (row * image.width + column) * 4
                return Int(pixels[at + 1]) > Int(pixels[at]) + 40 && Int(pixels[at + 1]) > Int(pixels[at + 2]) + 40
            }
        }
        #expect(green)
    }

    /// Guards the rule that dropped below the actions while the underline stayed by the tabs.
    @Test("the rule of wrapped tabs lies at the foot of the tab line, not under the actions")
    @MainActor
    func wrappedTabsKeepTheRuleOnTheTabLine() throws {
        let block = TranscriberUnderlineTabsBlock(options: ["Notes", "Transcript"], selection: .constant("Notes"),
                                                  accessibilityLabel: "Tabs", title: { $0 }) { _ in
            Color.clear.frame(width: 260, height: 20)
        }
        let renderer = ImageRenderer(content: block.frame(width: 300))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let pixels = try #require(Self.rgba(image))
        // Near the trailing edge neither a tab nor an action draws, so only the rule is left there.
        let inked = (0..<image.height).filter { pixels[($0 * image.width + 580) * 4 + 3] > 8 }
        let foot = Int(TranscriberUnderlineTabMetrics.height) * 2
        #expect(!inked.isEmpty)
        #expect(inked.allSatisfy { $0 >= foot - 4 && $0 < foot }, "the rule stands in pixel rows \(inked)")
    }

    @Test("a tab row too narrow for equal tabs gives each name its own width before it scrolls")
    func crowdedTabRow() {
        typealias Logic = TranscriberToolbarTabsLogic
        let labels: [CGFloat] = [49, 56, 56, 69, 78, 45, 61, 39]
        // Seven tabs of the least width and the one wider name need 597.
        #expect(Logic.crowdedForm(place: 600, labels: labels, minimum: 68, spacing: 6) == nil)
        // 101 points are left over the names and their gaps, twelve whole points for each tab.
        #expect(Logic.crowdedForm(place: 596, labels: labels, minimum: 68, spacing: 6)
                == .ownWidths(labels.map { $0 + 12 }))
        // The names alone need 495, so a narrower place rests on whole tabs and scrolls.
        #expect(Logic.crowdedForm(place: 400, labels: labels, minimum: 68, spacing: 6) == .wholeTabs(95.5))
        #expect(Logic.crowdedForm(place: 0, labels: labels, minimum: 68, spacing: 6) == nil)
    }

    @Test("a page action is spoken by the word on it, with its help as the hint")
    @MainActor
    func pageActionSpokenName() async {
        let row = TranscriberPageActions(actions: [
            TranscriberPageAction(id: "new-folder", title: "New folder", help: "Create a folder"),
        ])
        let probe = RenderedViewProbe(row, width: 300, height: 60)
        await probe.settle()
        defer { probe.close() }
        #expect(probe.node(label: "New folder")?.help == "Create a folder")
    }

    @Test("a folder chip stands whole beside a cut title, and leaves a row too narrow for both, still spoken")
    @MainActor
    func folderChipLeavesWhole() async throws {
        func row(_ accessories: [TranscriberListAccessory]) -> TranscriberListRow {
            TranscriberListRow(
                icon: .symbol("waveform"), title: "Quillet onboarding review with the northern region pilot group",
                accessories: accessories, isSelected: false, onSelect: {}, onActivate: {})
        }
        func drawn(_ accessories: [TranscriberListAccessory], width: CGFloat) throws -> [UInt8] {
            let renderer = ImageRenderer(content: row(accessories).frame(width: width))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            return try #require(Self.rgba(image))
        }
        let time = TranscriberListAccessory.column("09:34", .time)
        let filed: [TranscriberListAccessory] = [.folder("Client projects"), time]
        // Narrow, the row draws as one that never had a folder, wide it does not.
        #expect(try drawn(filed, width: 243) == drawn([time], width: 243))
        #expect(try drawn(filed, width: 520) != drawn([time], width: 520))
        for width in [CGFloat(520), 243] {
            let probe = RenderedViewProbe(row(filed), width: width, height: 60)
            await probe.settle()
            #expect(probe.strings.contains { $0.contains("Folder Client projects") }, "no folder spoken at \(width) in \(probe.strings)")
            probe.close()
        }
    }

    /// Guards a disabled card whose words were drawn twice and read as outlined.
    @Test("a disabled card draws its words in the tertiary ink")
    @MainActor
    func disabledCardDimsItsWords() throws {
        func brightest(disabled: Bool) throws -> UInt8 {
            let card = Button {} label: {
                Text("HHHH").transcriberCardInk(TranscriberTheme.textPrimary).padding(16)
            }
            .buttonStyle(TranscriberSelectableCardStyle())
            .disabled(disabled)
            let renderer = ImageRenderer(content: card)
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            let pixels = try #require(Self.rgba(image))
            return stride(from: 1, to: pixels.count, by: 4).map { pixels[$0] }.max() ?? 0
        }
        #expect(try brightest(disabled: false) > 200)
        // The tertiary ink is a middle gray, well under the primary one.
        #expect(try brightest(disabled: true) < 170)
    }

    @Test("the reason on a disabled card keeps its red")
    @MainActor
    func disabledCardKeepsItsReason() throws {
        func reddest(disabled: Bool, keeps: Bool) throws -> UInt8 {
            let card = Button {} label: {
                let reason = Text("HHHH").transcriberCardInk(TranscriberTheme.destructiveText)
                Group {
                    if keeps { reason.transcriberKeepsInkOnDisabledCard() } else { reason }
                }
                .padding(16)
            }
            .buttonStyle(TranscriberSelectableCardStyle())
            .disabled(disabled)
            let renderer = ImageRenderer(content: card)
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            let pixels = try #require(Self.rgba(image))
            return stride(from: 0, to: pixels.count, by: 4).map { pixels[$0] }.max() ?? 0
        }
        let enabled = try reddest(disabled: false, keeps: true)
        #expect(abs(Int(try reddest(disabled: true, keeps: true)) - Int(enabled)) <= 3)
        // Without the mark the line turns tertiary with the rest of the label.
        #expect(Int(try reddest(disabled: true, keeps: false)) < Int(enabled) - 30)
    }

    @Test("a row with nothing at its end gives that room to its title")
    @MainActor
    func bareRowKeepsNoEndRoom() throws {
        // The last pixel column the title inks, in a row too narrow for it.
        func titleEnd(_ accessories: [TranscriberListAccessory]) throws -> Int {
            let row = TranscriberListRow(icon: nil, title: String(repeating: "H", count: 80),
                                         accessories: accessories, isSelected: false, onSelect: {}, onActivate: {})
            let renderer = ImageRenderer(content: row.frame(width: 300))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            let pixels = try #require(Self.rgba(image))
            return try #require((0..<image.width).last { column in
                (0..<image.height).contains { pixels[($0 * image.width + column) * 4 + 3] > 96 }
            })
        }
        // The row's side inset is 10 points, and a cut title may stop a glyph short of it. A spacer
        // and an empty stack would hold 28 points more.
        #expect(try titleEnd([]) >= 600 - 2 * (10 + 16))
    }

    @Test("an owner with no date beside it gets a chip as wide as the name")
    @MainActor
    func ownerChipHugsItsName() {
        func width(hugs: Bool) -> CGFloat {
            NSHostingView(rootView: TranscriberTaskChips(owner: "Bo", reservesTime: false, keepsEmptyColumns: false,
                                                         ownerTakesFullName: true, ownerHugsName: hugs)).fittingSize.width
        }
        #expect(width(hugs: false) >= rem(NotesEditorMetrics.taskOwnerChipWidth))
        #expect(width(hugs: true) < rem(NotesEditorMetrics.taskOwnerChipWidth))
    }

    @Test("a switch is 30 or 22 points high by its size")
    @MainActor
    func segmentedHeights() {
        func height(_ size: TranscriberSegmentedControl<String>.Size) -> CGFloat {
            NSHostingView(rootView: TranscriberSegmentedControl(
                options: ["Ask me", "Manual"], selection: .constant("Ask me"),
                accessibilityLabel: "When a call starts", size: size, title: { $0 })).fittingSize.height
        }
        #expect(height(.regular) == 30)
        #expect(height(.compact) == 22)
    }

    @Test("a chat disclosure's row keeps a least height")
    @MainActor
    func chatDisclosureHeight() {
        let disclosure = TranscriberDisclosure(title: "Sources") { Text("Hidden until opened") }
        #expect(NSHostingView(rootView: disclosure).fittingSize.height == 24)
    }

    @Test("the times of the transcript gutter end on one line, whatever their length")
    @MainActor
    func gutterTimesEndOnOneLine() async throws {
        let probe = RenderedViewProbe(VStack(spacing: 0) {
            TranscriberTranscriptTurn(time: "00:05", speaker: "Avery Quinn", text: "First.", timeAction: {})
            TranscriberTranscriptTurn(time: "1:02:03", speaker: "Jordan Vale", text: "Second.", timeAction: {})
            TranscriberTranscriptTurn(time: "12:40", speaker: "Sam Ortega", text: "Third.")
        }, width: 760, height: 220)
        defer { probe.close() }
        await probe.settle()
        let short = try #require(probe.node(label: "Play from 00:05")).frame
        let long = try #require(probe.node(label: "Play from 1:02:03")).frame
        let plain = try #require(probe.nodes.first { $0.text.contains("12:40") }).frame
        #expect(abs(short.maxX - long.maxX) < 1, "pills end at \(short.maxX) and \(long.maxX)")
        // A time without a button has no pill, so it ends where the digits of a pill end. The
        // frame of the button counts its click area, which reaches past the pill.
        let inset = rem(MeetingPageMetrics.timeLinkPaddingX + TranscriberButtonStyle.hitOutset(size: nil, extendsHitArea: true))
        #expect(abs(plain.maxX - (long.maxX - inset)) < 1, "plain time ends at \(plain.maxX)")
    }

    /// The image's pixels as red, green, blue and alpha, row by row from the top.
    fileprivate static func rgba(_ image: CGImage) -> [UInt8]? {
        let width = image.width
        var pixels = [UInt8](repeating: 0, count: width * image.height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: image.height,
                                          bitsPerComponent: 8, bytesPerRow: width * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: image.height))
            return true
        }
        return drawn ? pixels : nil
    }

    /// The middle, in pixel rows from the top, of everything drawn inside one part of an image.
    fileprivate static func inkMiddle(_ image: CGImage, columns: Range<Int>, rows: Range<Int>) -> CGFloat? {
        guard let pixels = rgba(image) else { return nil }
        let width = image.width
        let inked = rows.filter { row in columns.contains { pixels[(row * width + $0) * 4 + 3] > 96 } }
        guard let first = inked.first, let last = inked.last else { return nil }
        return CGFloat(first + last) / 2
    }
}

/// Runs with the process-wide zoom suite, in its own process.
extension TranscriberZoomGlobalTests {
    /// Guards a tick that hung on the first of two lines in a stacked row, where the notes page
    /// centres it, and one that drifts down with a third line.
    @Test("a stacked task centres its tick on two lines and keeps the first line otherwise")
    @MainActor
    func stackedTickByLineCount() throws {
        defer { setGlobalZoom(.actualSize) }
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(step)
            // How far the middle of the box and of the words lie under the first ink of the words.
            func offsets(lines: Int) throws -> (box: CGFloat, words: CGFloat) {
                let text = Array(repeating: "HHHH", count: lines).joined(separator: "\n")
                let renderer = ImageRenderer(content: TranscriberActionItemRow(text: text, layout: .stacked)
                    .frame(width: rem(243)))
                renderer.scale = 2
                let image = try #require(renderer.cgImage)
                let pixels = try #require(DesignSystemMoleculeTests.rgba(image))
                // The box has the first 16 points and the words start 28 in. The last rows hold
                // the hairline.
                let rows = 0..<(image.height - 4)
                let boxEnd = Int(rem(16) * 2)
                let wordsStart = Int(rem(28) * 2)
                let box = try #require(DesignSystemMoleculeTests.inkMiddle(image, columns: 0..<boxEnd, rows: rows))
                let words = try #require(DesignSystemMoleculeTests.inkMiddle(image, columns: wordsStart..<image.width, rows: rows))
                let top = try #require(rows.first { row in
                    (wordsStart..<image.width).contains { pixels[(row * image.width + $0) * 4 + 3] > 96 }
                })
                return (box - CGFloat(top), words - CGFloat(top))
            }
            let one = try offsets(lines: 1)
            let two = try offsets(lines: 2)
            let three = try offsets(lines: 3)
            let slack = rem(2) * 2
            #expect(abs(two.box - two.words) <= slack, "two lines: box \(two.box), words \(two.words)")
            #expect(abs(three.box - one.box) <= slack, "three lines: box \(three.box), one line \(one.box)")
            #expect(abs(one.box - one.words) <= slack, "one line: box \(one.box), words \(one.words)")
        }
    }

    /// Guards a mark that stood between the two lines of a decision, where a task's box stands on
    /// the first.
    @Test("the number or bullet of a decision stands on the first line of its words", arguments: ["01", "\u{2022}"])
    @MainActor
    func decisionMarkStandsOnTheFirstLine(index: String) throws {
        defer { setGlobalZoom(.actualSize) }
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(step)
            for lines in 1...3 {
                let text = Array(repeating: "HHHH", count: lines).joined(separator: "\n")
                let row = TranscriberDecisionRow(index: index, text: text).frame(width: rem(243))
                let renderer = ImageRenderer(content: row)
                renderer.scale = 2
                let image = try #require(renderer.cgImage)
                // The mark has the first 22 points and the words start 28 in. The last rows hold
                // the hairline, and the first line lies in the top share of the row.
                let markEnd = Int(rem(22) * 2)
                let firstLine = 0..<((image.height - 4) / lines)
                let mark = try #require(DesignSystemMoleculeTests.inkMiddle(image, columns: 0..<markEnd, rows: 0..<(image.height - 4)))
                let words = try #require(DesignSystemMoleculeTests.inkMiddle(
                    image, columns: Int(rem(28) * 2)..<image.width, rows: firstLine))
                #expect(abs(mark - words) <= rem(6), "\(lines) lines at \(step.rawValue)%: mark \(mark) and first line \(words)")
            }
        }
    }

    /// Guards a button and a glyph that stood between the two lines of a notice, under its title.
    @Test("a two line notice stands its glyph and button on the title line",
          arguments: [TranscriberNotice.Presentation.outcome, .blocker, .progressBanner])
    func noticeStandsOnTheTitleLine(presentation: TranscriberNotice.Presentation) throws {
        defer { setGlobalZoom(.actualSize) }
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(step)
            let notice = TranscriberNotice(style: .info, presentation: presentation, title: "HHHH", message: "HHHH",
                                           actionTitle: "Undo", action: {})
                .frame(width: rem(472))
            let renderer = ImageRenderer(content: notice)
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            let pixels = try #require(DesignSystemMoleculeTests.rgba(image))
            // The middle of the first run of bright rows in a band of columns, given in points.
            // The words, the glyph and the button are bright, the card and its edge are not.
            func firstMiddle(_ columns: Range<CGFloat>) throws -> CGFloat {
                let band = Int(columns.lowerBound * 2)..<Int(columns.upperBound * 2)
                func isBright(_ row: Int) -> Bool {
                    band.contains { pixels[(row * image.width + $0) * 4] > 128 }
                }
                let top = try #require((0..<image.height).first(where: isBright))
                let end = (top..<image.height).first { !isBright($0) } ?? image.height
                return CGFloat(top + end - 1) / 2
            }
            let leading: CGFloat
            let glyph: CGFloat
            switch presentation {
            case .outcome: (leading, glyph) = (TranscriberTheme.spacing16, TranscriberNoticeMetrics.glyphSize)
            case .blocker: (leading, glyph) = (TranscriberTheme.spacing16, TranscriberTheme.glyphMedium)
            default: (leading, glyph) = (rem(MeetingPageMetrics.processingBannerPaddingX),
                                         rem(MeetingPageMetrics.processingSpinnerSize))
            }
            let words = leading + glyph + TranscriberTheme.spacing12
            let title = try firstMiddle(words..<(words + rem(40)))
            let width = CGFloat(image.width) / 2
            let button = try firstMiddle((width - rem(80))..<(width - rem(18)))
            #expect(abs(button - title) <= rem(3) * 2, "button \(button), title \(title) at \(step.rawValue)%")
            // The progress banner leads with a spinner, which a still picture cannot draw.
            guard presentation != .progressBanner else { continue }
            let mark = try firstMiddle(leading..<(leading + glyph))
            #expect(abs(mark - title) <= rem(3) * 2, "glyph \(mark), title \(title) at \(step.rawValue)%")
        }
    }

    /// Guards a narrow strip that hid half of its tabs with nothing at either edge to say so, and a
    /// caret that lay over the first letter of a tab.
    @Test("a scrolled tab strip marks the edge where more tabs follow and draws no tab under a caret at 150 percent", arguments: [false, true])
    func tabStripKeepsTabsClearOfItsCarets(sharesWidth: Bool) async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }

        // At each edge the brightest red of the inset, where only a caret may draw, and the red
        // just inside it, where a white tab shows.
        struct Edges {
            var leadingInset: CGFloat
            var trailingInset: CGFloat
            var leadingTab: CGFloat
            var trailingTab: CGFloat
        }
        func edges(open: Int) async throws -> Edges {
            let place = rem(160)
            let strip = TranscriberTabScroller(selection: open, sharedMinimum: sharesWidth ? rem(480) : nil) {
                HStack(spacing: 0) {
                    ForEach(0..<6, id: \.self) { tab in
                        Color.white.frame(width: rem(80), height: rem(40)).id(tab)
                    }
                }
            }
            .frame(width: place, height: rem(40))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(TranscriberTheme.backgroundBase)
            let (window, view) = host(strip)
            defer { window.contentView = nil }
            await settle(view)
            let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: bitmap)
            let scale = CGFloat(bitmap.pixelsWide) / view.bounds.width
            func red(_ x: CGFloat, _ y: CGFloat) throws -> CGFloat {
                try #require(bitmap.colorAt(x: Int(x * scale), y: Int(y * scale))?
                    .usingColorSpace(.sRGB)).redComponent
            }
            let room = TranscriberTabStripLogic.caretRoom
            func brightest(from edge: CGFloat) throws -> CGFloat {
                var most: CGFloat = 0
                for x in stride(from: edge + 1, to: edge + room - 1, by: 1) {
                    for y in stride(from: 1, to: rem(40) - 1, by: 1) {
                        most = max(most, try red(x, y))
                    }
                }
                return most
            }
            return Edges(leadingInset: try brightest(from: 0), trailingInset: try brightest(from: place - room),
                         leadingTab: try red(room + 2, rem(4)), trailingTab: try red(place - room - 2, rem(4)))
        }

        // The caret's grey reads above a quarter and well under a white tab.
        let first = try await edges(open: 0)
        #expect(first.trailingInset > 0.25, "no caret where tabs follow: \(first)")
        #expect(first.leadingInset < 0.25, "a caret or a tab before the first tab: \(first)")
        #expect(first.trailingInset < 0.75, "a tab under the caret: \(first)")
        #expect(first.leadingTab > 0.5 && first.trailingTab > 0.5, "the tabs stop short of the inset: \(first)")
        let last = try await edges(open: 5)
        #expect(last.leadingInset > 0.25, "no caret where tabs precede: \(last)")
        #expect(last.trailingInset < 0.25, "a caret or a tab after the last tab: \(last)")
        #expect(last.leadingInset < 0.75, "a tab under the caret: \(last)")
        #expect(last.leadingTab > 0.5 && last.trailingTab > 0.5, "the tabs stop short of the inset: \(last)")
    }

    /// The inset keeps a tab from resting under a caret: both edges take it once the row is wider
    /// than its place, and a row that fits does not move.
    @Test("a scrolling tab strip insets its edges by the caret and its gap, and a fitting one not at all",
          arguments: [TranscriberZoomStep.percent100, .percent150])
    func tabStripInset(step: TranscriberZoomStep) throws {
        setGlobalZoom(step)
        defer { setGlobalZoom(.actualSize) }
        let room = TranscriberTabStripLogic.caretRoom
        #expect(room == TranscriberTheme.glyphSmall + TranscriberTheme.spacing8)
        #expect(TranscriberTabStripLogic.edgeInset(rowWidth: 400, place: 600) == 0)
        #expect(TranscriberTabStripLogic.edgeInset(rowWidth: 600, place: 600) == 0)
        #expect(TranscriberTabStripLogic.edgeInset(rowWidth: 601, place: 600) == room)
        // Nothing is inset before the place is measured.
        #expect(TranscriberTabStripLogic.edgeInset(rowWidth: 400, place: 0) == 0)

        // Whole tabs sized for the resting place fill it, so none reaches into a caret's room.
        let resting = TranscriberTabStripLogic.restingPlace(370)
        #expect(resting == 370 - 2 * room)
        let tab = try #require(TranscriberToolbarTabsLogic.wholeTabWidth(
            place: resting, natural: [117, 117, 117, 117], spacing: 9))
        #expect(abs(2 * tab + 9 - resting) < 0.001)
    }

    /// Guards a Retry drawn 33 points high beside 12 point text on the floating transcript window.
    @Test("a notice with an action and a Dismiss keeps its size on a zoom exempt surface")
    func exemptNoticeKeepsItsSize() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        let (window, view) = host(TranscriberNotice(style: .warning, message: "Microphone off", actionTitle: "Retry",
                                                    action: {}, onDismiss: {})
            .fixedSize()
            .environment(\.transcriberZoomExempt, true))
        defer { window.contentView = nil }
        await settle(view)
        let actualSize = view.fittingSize

        setGlobalZoom(.percent200)
        await settle(view)
        #expect(view.fittingSize == actualSize)
    }
}
