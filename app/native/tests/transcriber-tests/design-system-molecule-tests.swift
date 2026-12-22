// ───────────────────────────────────────────────────────────────
// MODULE: Design System Molecule Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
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
        #expect(saved.detail == "00:00 of audio")
    }

    @Test("the text area well draws every field edge at once")
    func textAreaWellDrawsAllFieldEdges() throws {
        let simultaneous = TranscriberFieldStyle.edges(chrome: .boxed, isFocused: true, isInvalid: true)
        #expect(simultaneous.count == 2)
        let form = try Self.source("native/sources/native-app/design-system/molecules/form-parts.swift")
        #expect(form.contains("TranscriberFieldStyle.edges(chrome: .boxed, isFocused: isFocused, isInvalid: isInvalid)"))
        #expect(!form.contains("TranscriberFieldStyle.edge(chrome: .boxed"))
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
        #expect(source.contains("guard isControlEnabled else { return TranscriberTheme.textSecondary }"))
        #expect(!source.contains("guard isEnabled else { return TranscriberTheme.textTertiary }"))
    }
}
