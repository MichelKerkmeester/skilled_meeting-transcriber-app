// ───────────────────────────────────────────────────────────────
// MODULE: Design System Molecule Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

/// The molecule layer contract: one shared pane header, notice, row, section header, search bar,
/// scope chip, menu label and empty state, each in the molecules folder with a page.
@Suite("Design system molecules")
struct DesignSystemMoleculeTests {
    static var repoApp: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static var sourcesURL: URL { repoApp.appendingPathComponent("muesli-native/sources/muesli-native-app") }

    static func source(_ path: String) throws -> String {
        try String(contentsOf: repoApp.appendingPathComponent(path), encoding: .utf8)
    }

    @Test("the molecules live in the molecules folder")
    func moleculeFiles() throws {
        let folder = Self.sourcesURL.appendingPathComponent("design-system/molecules")
        for name in [
            "muesli-list-row.swift", "muesli-section-header.swift", "muesli-pane-header.swift",
            "muesli-search-bar.swift", "muesli-scope-chip.swift", "muesli-menu-label.swift",
            "muesli-notice.swift", "muesli-empty-state.swift", "muesli-sheet-footer.swift", "muesli-model-picker-header.swift",
        ] {
            #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path), "\(name)")
        }
        for old in ["muesli-empty-state.swift", "muesli-search-bar.swift", "settings-row-layout.swift", "muesli-setting-control.swift"] {
            #expect(!FileManager.default.fileExists(atPath: Self.sourcesURL.appendingPathComponent(old).path), "\(old) stays at the root")
        }
        let list = try Self.source("muesli-native/sources/muesli-native-app/muesli-list-components.swift")
        #expect(!list.contains("struct MuesliListRow"))
        #expect(!list.contains("struct MuesliListSectionHeader"))
        #expect(!list.contains("struct MuesliScopeChipLabel"))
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
        #expect(all.contains("MuesliPaneHeader("))
        #expect(all.contains("MuesliNotice("))
    }

    @Test("the action bar notice and toast run through the notice model")
    func noticeModelFeedsTheActionBar() throws {
        let notice = try Self.source("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift")
        for style in ["case info", "case success", "case failure", "case warning", "case progress", "case panel", "case bar", "case banner", "case toast"] {
            #expect(notice.contains(style), "missing \(style)")
        }
        let bar = try Self.source("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift")
        #expect(bar.contains("MuesliNotice(style: .info, presentation: .toast"))
        let layout = try Self.source("muesli-native/sources/muesli-native-app/activity-list-layout.swift")
        #expect(layout.contains("MuesliNotice("))
        #expect(layout.contains("func noticeView(appState:"))
    }

    @Test("the pane header reads the pane title role")
    func paneHeaderRole() throws {
        let pane = try Self.source("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift")
        #expect(pane.contains("MuesliTheme.paneTitle()"))
        #expect(pane.contains("struct MuesliPaneHeader"))
    }

    @Test("the menu button uses the shared menu label")
    func menuLabel() throws {
        let menu = try Self.source("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift")
        #expect(menu.contains(".muesliMenuLabel(variant: .chip)"))
        let label = try Self.source("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-menu-label.swift")
        #expect(label.contains("func muesliMenuLabel("))
        #expect(label.contains("struct MuesliMenuLabel"))
    }

    @Test("the row page accounts for every custom row")
    func rowPageAccountsForCustomRows() throws {
        let page = try Self.source("design-system/components/list-row/README.md")
        for name in [
            "ActivityRowView", "ModelsListRow", "SettingsSectionRow", "SearchMeetingRow", "SearchDictationRow",
            "DictionaryWordRow", "DictionaryEditRow", "DictionarySuggestionRow", "TimelineVidshotRow",
            "ICloudLinkedDeviceRow", "PermissionGuideAppRow", "AccessibilityPermissionDragRowView",
            "TimelineRowActionButton", "SidebarRowFeedback",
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
        #expect(MuesliListMetrics.setupRowHeight == 64)
        #expect(MuesliListMetrics.setupControlRowHeight == 68)
        #expect(MuesliListMetrics.setupHorizontalPadding == 16)
        #expect(MuesliListMetrics.setupSpacing == 12)
        #expect(MuesliListMetrics.setupTitleSize == 13)
        #expect(MuesliListMetrics.setupSubtitleSize == 12)
        #expect(MuesliPaneHeaderSetupMetrics.titleSize == 24)
        #expect(MuesliPaneHeaderSetupMetrics.titleLineHeight == 30)
        #expect(MuesliPaneHeaderSetupMetrics.subtitleSize == 14)
        #expect(MuesliPaneHeaderSetupMetrics.subtitleSpacing == 8)
        let row = try Self.source("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift")
        for needle in ["case status(", "case action(", "case hint(", "case keyCap(", "case list, setup", "var trailing: AnyView?", "var onAccessoryAction"] {
            #expect(row.contains(needle), "list row lacks \(needle)")
        }
        let rowPage = try Self.source("design-system/components/list-row/README.md")
        #expect(rowPage.contains("layout"))
        #expect(rowPage.contains("setup"))
        let pane = try Self.source("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift")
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
        let simultaneous = MuesliFieldStyle.edges(chrome: .boxed, isFocused: true, isInvalid: true)
        #expect(simultaneous.count == 2)
        let form = try Self.source("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift")
        #expect(form.contains("MuesliFieldStyle.edges(chrome: .boxed, isFocused: isFocused, isInvalid: isInvalid)"))
        #expect(!form.contains("MuesliFieldStyle.edge(chrome: .boxed"))
    }

    @Test("a disabled segmented control keeps the selected shape")
    func disabledSegmentedControlKeepsSelectedShape() throws {
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: true) == false)
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: false))
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .tinted, isEnabled: true))
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .tinted, isEnabled: false))
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: false, selectedKind: .primary, isEnabled: false) == false)
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: true,
                                                                  forcedInteraction: .disabled))
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .primary, isEnabled: true,
                                                                  forcedInteraction: .rest) == false)
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: true, selectedKind: .tinted, isEnabled: true,
                                                                  forcedInteraction: .disabled))
        #expect(MuesliSegmentedControlLogic.showsSelectionOutline(isSelected: false, selectedKind: .primary, isEnabled: true,
                                                                  forcedInteraction: .disabled) == false)
        let source = try Self.source("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-segmented-control.swift")
        #expect(source.contains("MuesliSegmentedControlLogic.showsSelectionOutline"))
        #expect(source.contains("forcedInteraction: forcedInteraction"))
        #expect(source.contains("guard isControlEnabled else { return MuesliTheme.textSecondary }"))
        #expect(!source.contains("guard isEnabled else { return MuesliTheme.textTertiary }"))
    }
}
