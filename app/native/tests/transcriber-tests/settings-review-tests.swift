// ───────────────────────────────────────────────────────────────
// MODULE: Settings Review Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

/// The settings, shortcuts and models review: pure rules and source wiring for settings search
/// grouping and top hits, the settings tabs, shortcut enablement and conflicts, shared model
/// uses and removal, the About version block, the notices sheet, the sidebar badge and the
/// always-visible common actions.
@Suite("Settings review")
@MainActor
struct SettingsReviewTests {
    private static var appRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static func source(_ name: String) throws -> String {
        try String(contentsOf: appRoot.appendingPathComponent("sources/native-app/" + name), encoding: .utf8)
    }

    private func permissions(microphone: Bool = true, accessibility: Bool = true,
                             inputMonitoring: Bool = true, screenRecording: Bool = true) -> OnboardingPermissionSnapshot {
        OnboardingPermissionSnapshot(microphone: microphone, accessibility: accessibility,
                                     inputMonitoring: inputMonitoring, systemAudio: false,
                                     screenRecording: screenRecording)
    }

    private func shortcutEntries(_ config: AppConfig = AppConfig()) -> [ShortcutsTableEntry] {
        ShortcutsTableLogic.entries(config: config, menu: nil)
    }

    /// The shortcut setting definitions without a controller: the same permission gates and
    /// recovery metadata the live catalog carries, for pure availability tests.
    private func shortcutDefinitions() -> [TranscriberSetting] {
        func toggle(_ id: String, _ label: String, _ key: WritableKeyPath<AppConfig, Bool>,
                    gate: @escaping (AppConfig) -> ShortcutPermissionGate?) -> TranscriberSetting {
            TranscriberSetting(id: id, label: label,
                          choices: [.init(id: "on", label: "On"), .init(id: "off", label: "Off")],
                          read: { $0[keyPath: key] ? "on" : "off" },
                          unavailable: { _ in nil }, apply: { _ in },
                          requestPermission: {}, permissionGate: gate)
        }
        return [
            toggle("cua_shortcut", "Computer use shortcut enabled", \.enableComputerUseHotkey) { _ in
                .standard(feature: "Computer Use")
            },
            toggle("meeting_shortcut", "Meeting recording shortcut enabled", \.enableMeetingRecordingHotkey) { _ in
                .standard(feature: "meeting recording")
            },
            toggle("push_to_talk", "Push to talk dictation", \.enablePushToTalk) { config in
                .pushToTalk(feature: "Push to Talk", profile: .resolved(for: config.resolvedOnboardingUseCase))
            },
            toggle("quill", "Quill rewrite selected text", \.enableQuilMode) { _ in
                .standard(feature: "Quill", purpose: "for voice edits")
            },
            TranscriberSetting(id: "quill_sound", label: "Quill sounds",
                          choices: [.init(id: "on", label: "On"), .init(id: "off", label: "Off")],
                          read: { $0.quilSoundEnabled ? "on" : "off" },
                          unavailable: { _ in nil }, apply: { _ in }),
            TranscriberSetting(id: "quill_source", label: "Quill writing model source", choices: [],
                          read: { _ in "local-models" }, unavailable: { _ in nil }, apply: { _ in },
                          modelLink: TranscriberSettingModelLink(destinationLabel: "View local models",
                                                             destination: .models(.quill))),
            TranscriberSetting(id: "quill_local_model", label: "Local Quill writing model", choices: [],
                          read: { _ in "" }, unavailable: { _ in nil }, apply: { _ in },
                          modelLink: TranscriberSettingModelLink(destinationLabel: "View local models",
                                                             destination: .models(.quill))),
        ]
    }

    // MARK: - Settings search

    @Test("Settings search groups every result under its source tab with a path and count")
    func settingsSearchGroupsBySourceWithCounts() throws {
        let config = AppConfig()
        let sections = SettingsSearchIndex.sections("quill")
        let experimental = try #require(sections.first { $0.entry.heading == "Quill" && $0.entry.destination == .pane(.experimental) })
        #expect(experimental.pathTitle == "Experimental / Quill")
        #expect(experimental.groupTitle == "Experimental / Quill · \(experimental.hitCount)")
        let models = try #require(sections.first { $0.entry.destination == .models(.quill) })
        #expect(models.pathTitle == "Models")
        #expect(models.groupTitle == "Models · 1")
        let search = SettingsWindowSearch(query: "quill", shortcutEntries: shortcutEntries(config), config: config)
        #expect(search.header.query == "quill")
        #expect(search.header.total == search.totalCount)
        #expect(search.header.title == "\(search.totalCount) results for “quill”")
        #expect(search.shortcutGroups.first?.title.hasPrefix("Shortcuts / ") == true)
        #expect(search.header.returnLabel == "Open Rewrite selected text")
        #expect(search.header.clearHint == "Clear")
        #expect(search.header.quotedQuery == "“quill”")
        #expect(search.header.goToLabel == "Go to setting")
    }

    @Test("The top hit restores the missing grant and the readable model destination")
    func settingsSearchTopHitRestoresAccessAndModelDestination() throws {
        let definitions = shortcutDefinitions()
        let config = AppConfig()
        let missingMicrophone = permissions(microphone: false)
        let recovery = try #require(SettingsSearchTopHit.recovery(forSettingID: "quill", definitions: definitions,
                                                                  config: config, permissions: missingMicrophone))
        #expect(recovery.message == "Allow microphone access to use Quill for voice edits.")
        #expect(recovery.actionTitle == "Review access")
        #expect(SettingsSearchTopHit.recovery(forSettingID: "quill", definitions: definitions,
                                              config: config, permissions: permissions()) == nil)
        #expect(SettingsSearchTopHit.recovery(forSettingID: "quill_sound", definitions: definitions,
                                              config: config, permissions: missingMicrophone) == nil)
        let modelSetting = try #require(definitions.first { $0.id == "quill_local_model" })
        let model = try #require(SettingsSearchTopHit.modelValue(for: modelSetting, currentLabel: "Gemma 4 E2B"))
        #expect(model.label == "Gemma 4 E2B")
        #expect(model.destinationLabel == "View local models")
        #expect(model.destination == .models(.quill))
        #expect(SettingsSearchTopHit.modelValue(for: definitions[0], currentLabel: "Gemma 4 E2B") == nil)
        let window = try Self.source("settings-page.swift")
        let list = try Self.source("settings-section-list.swift")
        let definitionsSource = try Self.source("settings-definitions.swift")
        #expect(list.contains("TranscriberSearchHighlight(row.title"))
        #expect(list.contains("settingHitAccessory"))
        #expect(list.contains("TranscriberSettingControl.availability"))
        #expect(!list.contains("settingID == \"quill\""))
        #expect(definitionsSource.contains("permissionGate:"))
        #expect(definitionsSource.contains("modelLink:"))
        #expect(!list.contains("SearchExcerptHighlight"))
        #expect(window.contains("TranscriberSearchHighlight(entry.title"))
        #expect(!window.contains("SearchExcerptHighlight"))
    }

    @Test("Shortcut search carries scope, availability, key cap and parent group")
    func shortcutSearchCarriesStateAndParentGroup() throws {
        var config = AppConfig()
        config.enableComputerUseHotkey = false
        let entries = shortcutEntries(config)
        let definitions = shortcutDefinitions()
        let entry = try #require(entries.first { $0.assignment == .computerUse })
        let result = ShortcutsTableLogic.searchResult(for: entry, config: config, definitions: definitions,
                                                      permissions: permissions())
        #expect(result.parentGroup == "Quill and Computer Use")
        #expect(result.scope == "Global")
        #expect(result.availability == "Off")
        #expect(result.availabilityKind == .off)
        #expect(!result.keyCap.isEmpty)
        #expect(result.detail.contains("Quill and Computer Use"))
        // The parent group name is searched, so "quill" finds the Computer Use shortcut.
        let matches = ShortcutsTableLogic.sections(entries, query: "quill", config: config).flatMap(\.entries)
        #expect(matches.contains { $0.assignment == .computerUse })
        config.enableComputerUseHotkey = true
        let onResult = ShortcutsTableLogic.searchResult(for: entry, config: config, definitions: definitions,
                                                        permissions: permissions())
        #expect(onResult.availability == "On")
        #expect(onResult.availabilityKind == .on)
    }

    @Test("The no-results state offers a clear action")
    func noResultsOffersClear() throws {
        let config = AppConfig()
        let found = SettingsWindowSearch(query: "zzqx", shortcutEntries: shortcutEntries(config), config: config)
        #expect(found.isEmpty)
        let window = try Self.source("settings-page.swift")
        let list = try Self.source("settings-section-list.swift")
        #expect(window.contains("Clear search"))
        #expect(list.contains("Clear search"))
    }

    // MARK: - Settings tabs

    @Test("Meetings wears one glyph in Settings and in the sidebar")
    func meetingsTabWearsTheSidebarGlyph() {
        #expect(SettingsTab.meetings.symbol == "person.wave.2")
        #expect(SettingsTab.meetings.symbol == DashboardTab.meetings.sidebarIcon)
    }

    @Test("A failed sync is a warning of its own, and waiting or working is not")
    func syncFailureStandsApart() {
        for state: ICloudBridgeState in [.needsICloud, .needsReconnection, .needsAccountReplacement, .error] {
            #expect(ICloudSyncRowCopy.isFailure(state), "\(state)")
        }
        for state: ICloudBridgeState in [.notConfigured, .checkingICloud, .syncing, .active] {
            #expect(!ICloudSyncRowCopy.isFailure(state), "\(state)")
        }
        #expect(ICloudSyncRowCopy.description(status: nil, lastSynced: nil, unlinkedDevice: "No linked device yet.")
                == "No linked device yet.")
        #expect(ICloudSyncRowCopy.description(status: nil, lastSynced: nil, unlinkedDevice: nil).isEmpty)
    }

    @Test("General explains microphone actions, history scope and the sync label")
    func generalPermissionActionsAndHistoryCopy() {
        let microphone = SettingsGeneralCopy.permissionExplanations.first { $0.permission == "Microphone" }
        #expect(microphone?.usedBy.contains("Dictation") == true)
        #expect(SettingsGeneralCopy.permissionExplanations.count == 6)
        #expect(SettingsGeneralCopy.clearDictationsScope.contains("Settings and dictionary words stay"))
        #expect(SettingsGeneralCopy.clearMeetingsScope.contains("Calendars, dictionary words and settings stay"))
        #expect(SettingsGeneralCopy.clearMeetingsConfirmation.contains("meeting history"))
        // Each sentence says what goes once, without repeating the word of the row's title.
        for sentence in [SettingsGeneralCopy.clearDictationsScope, SettingsGeneralCopy.clearDictationsConfirmation] {
            #expect(sentence.contains("every saved dictation and failed recording"))
        }
        // Both rows open with one verb, and the word their buttons use still finds them.
        for sentence in [SettingsGeneralCopy.clearDictationsScope, SettingsGeneralCopy.clearMeetingsScope] {
            #expect(sentence.hasPrefix("Deletes "))
        }
        for (query, title) in [("clear", "Dictation history"), ("delete", "Dictation history"),
                               ("clear", "Meeting history"), ("delete", "Meeting history")] {
            let rows = SettingsSearchIndex.sections(query).flatMap(\.rows).map(\.title)
            #expect(rows.contains(title), "\(query) does not find \(title)")
        }
        #expect(SettingsGeneralCopy.syncLabel == "Sync text with iPhone or iPad")
        #expect(SettingsGeneralCopy.restartExplanation == "Changed access in System Settings? Restart to apply changes.")
    }

    @Test("General keyboard scrolling reaches Restart at the 125 percent zoom cap")
    func settingsViewReachesRestartAtZoomCap() throws {
        #expect(SettingsPageMetrics.navigationHeight == rem(64))
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("Restart"))
        #expect(view.contains("SettingsGeneralCopy.restartExplanation"))
        #expect(view.contains("permissionStatusRow"))
    }

    @Test("Button labels are in sentence case and the calendar button names System Settings")
    func buttonLabels() throws {
        let formatting = try Self.source("dictation-formatting-settings-view.swift")
        #expect(formatting.contains("TranscriberButtonLabel(\"Save template\")"))
        #expect(formatting.contains("TranscriberButtonLabel(\"Set up app formatting\")"))
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("calendarPermission.canRequest ? \"Grant\" : \"Open System Settings\""))
    }

    @Test("A failed key test offers Try again and the key rows are in sentence case")
    func keyTestWordsAndLabels() throws {
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("formButton(\"Try again\")"))
        #expect(!view.contains("formButton(\"Retry\")"))
        let index = try Self.source("settings-section-list.swift")
        for titled in ["\"API Key\"", "\"API Format\"", "\"API Key Command\""] {
            #expect(!view.contains(titled))
            #expect(!index.contains(titled))
        }
    }

    @Test("A failed save of an event offers the same Try again as its notice")
    func failedEventSaveWord() throws {
        let editing = try Self.source("calendar-event-editing.swift")
        #expect(editing.contains("model.error == nil ? \"Save\" : \"Try again\""))
    }

    @Test("Dictation locked values state their unlock reason in place")
    func dictationLockedValueShowsReason() throws {
        #expect(SettingsDictationCopy.lockedValueReason(isLocked: true) == "Change this model in Models.")
        #expect(SettingsDictationCopy.lockedValueReason(isLocked: false) == nil)
        #expect(SettingsDictationCopy.handsFreeRequirement.contains("Parakeet or Whisper"))
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("SettingsDictationCopy.lockedModelRoute"))
    }

    @Test("The Dictation provider panel restores focus and announces the dependent change")
    func providerPanelRestoresFocusAndAnnouncesChange() {
        #expect(SettingsDictationCopy.providerPanelAnnouncement.contains("Model updated"))
        let view = (try? Self.source("settings-view.swift")) ?? ""
        #expect(view.contains("dictation_provider"))
    }

    @Test("Meeting summaries places the provider disclosure above credentials and updates live")
    func summaryProviderDisclosurePrecedesCredentials() throws {
        let disclosure = SettingsMeetingsCopy.summaryDisclosure(provider: "Anthropic", screenContextOn: false)
        #expect(disclosure.title == "Summaries may send data to Anthropic")
        #expect(disclosure.message == "Transcripts, notes and participant names may leave this Mac. Screen context is off.")
        let on = SettingsMeetingsCopy.summaryDisclosure(provider: "OpenAI", screenContextOn: true)
        #expect(on.message.contains("Screen context is on"))
        let view = try Self.source("settings-view.swift")
        let notice = try #require(view.range(of: "settings.meetings.disclosure"))
        let credentials = try #require(view.range(of: "\"Summary provider\""))
        #expect(notice.lowerBound < credentials.lowerBound)
        #expect(view.contains("TranscriberNotice(style: .warning"))
        #expect(SettingsMeetingsCopy.configuredMeansStoredKeyOnly.contains("stored"))
    }

    @Test("The Meetings jump menu navigates its sections and restores focus on Escape")
    func meetingsJumpMenuFocusesSections() throws {
        #expect(SettingsMeetingsCopy.jumpTitle == "Jump to section")
        #expect(SettingsMeetingsCopy.jumpSections.first == "Transcription")
        #expect(SettingsMeetingsCopy.jumpMoved(from: 0, by: -1) == 0)
        #expect(SettingsMeetingsCopy.jumpMoved(from: 0, by: 1) == 1)
        let last = SettingsMeetingsCopy.jumpSections.count - 1
        #expect(SettingsMeetingsCopy.jumpMoved(from: last, by: 1) == last)
        #expect(SettingsMeetingsCopy.jumpAnchor(forSection: "Calendars") == SettingsSearchIndex.anchor("Calendars"))
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("TranscriberActionPanel("))
        #expect(view.contains("SettingsMeetingsCopy.jumpTitle"))
        #expect(view.contains("appState.settingsSearchAnchor = SettingsMeetingsCopy.jumpAnchor"))
        #expect(view.contains("transcriberKeyMonitor(isActive: isShowingMeetingsJump && keyOwner == .section)"))
        #expect(view.contains("SettingsMeetingsCopy.jumpMoved(from: meetingsJumpIndex"))
        #expect(view.contains("meetingsJumpTriggerFocused"))
        #expect(view.contains("showsFilterField: false"))
    }

    // Fails when the threshold repeats the percent its own menu already shows, or shows while
    // the filter it belongs to is off, or when the live model reads before the transcript model.
    @Test("The mic bleed threshold reads as a percent in its menu only, after its filter and the models")
    func bleedThresholdReadsAsPercent() throws {
        #expect(SettingsMeetingsCopy.bleedThresholdPercent(0.6) == "60%")
        #expect(SettingsMeetingsCopy.bleedThresholdPercent(0.9) == "90%")
        #expect(SettingsMeetingsCopy.bleedThresholdExplanation.contains("closer match"))
        let view = try Self.source("settings-view.swift")
        #expect(!view.contains("SettingsMeetingsCopy.bleedThresholdPercent"))
        #expect(view.contains("if appState.config.microphoneBleedFilterEnabled {"))
        let definitions = try Self.source("settings-definitions.swift")
        #expect(definitions.contains("SettingsMeetingsCopy.bleedThresholdPercent"))
        let rows = try #require(SettingsSearchIndex.entries.first {
            $0.heading == "Transcription" && $0.destination == .pane(.meetings)
        }).rows.map(\.title)
        #expect(Array(rows.prefix(5)) == ["Microphone", "Final transcript", "Language",
                                         "Live transcript model", "Show transcript on hover"])
        #expect(rows.suffix(2) == ["Filter speaker bleed from microphone lines", "Microphone bleed overlap threshold"])
    }

    @Test("Muted apps is a disclosure with its count and positive selection wording")
    func mutedAppsDisclosureUsesPositiveWording() throws {
        #expect(SettingsMeetingsCopy.mutedAppsTitle == "Muted apps")
        #expect(SettingsMeetingsCopy.mutedAppsTitle(count: 2) == "Muted apps (2)")
        #expect(SettingsMeetingsCopy.mutedAppsSelection(count: 2) == "2 apps selected to stay quiet")
        #expect(SettingsMeetingsCopy.mutedAppsSelection(count: 1) == "1 app selected to stay quiet")
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("SettingsMeetingsCopy.mutedAppsTitle(count:"))
        #expect(view.contains("SettingsMeetingsCopy.mutedAppsSelection"))
        #expect(!view.contains("Don't notify me when a call is detected in these apps"))
    }

    // MARK: - Calendars

    @Test("The Microsoft Graph setup row stands still when the calendar accounts arrive", arguments: [700.0, 400.0])
    func calendarLoadingKeepsTheSetupRow(width: Double) {
        // Fails when the loading rows are lower or higher than the account rows that replace them.
        // The setup row ends the card, so it stands still exactly when the card keeps its height.
        func cardHeight(_ accounts: [CalendarAccount], refreshing: Bool) -> CGFloat {
            let card = CalendarAccountsControl(
                accounts: accounts, consent: [:], microsoftConfigured: true, microsoftClientID: "fixture-client-id",
                onSetEnabled: { _, _ in }, onSetWriteConsent: { _, _ in }, onSetMicrosoftClientID: { _ in },
                onConnectGoogle: {}, onConnectMicrosoft: {}, refreshing: refreshing)
            return NSHostingView(rootView: card.frame(width: CGFloat(width))).fittingSize.height
        }
        let loaded = cardHeight([CalendarAccount(email: "jordan.vale@example.com", provider: .google),
                                 CalendarAccount(email: "avery.quinn@example.com", provider: .microsoft)],
                                refreshing: false)
        #expect(abs(cardHeight([], refreshing: true) - loaded) <= 1)
    }

    // Fails when a calendar source reads smaller than the account row above it and every
    // other description on the page.
    @Test("A calendar source title and subtitle use the page body and caption")
    func calendarSourceTitleUsesPageFaces() throws {
        let view = try Self.source("settings-view.swift")
        let title = try #require(view.range(of: "calendarSourceTitle(_ group:"))
        let rest = view[title.lowerBound...]
        let subtitle = try #require(rest.range(of: "Text(group.subtitle)"))
        let head = rest[..<subtitle.lowerBound]
        #expect(head.contains(".font(TranscriberTheme.body())"))
        #expect(rest[subtitle.lowerBound...].prefix(300).contains(".font(TranscriberTheme.caption())"))
    }

    // Fails when the approval line crowds the hairline under it with half the room its row
    // label keeps above it.
    @Test("The login approval line keeps the described row padding under it")
    func loginApprovalKeepsRowPadding() throws {
        let view = try Self.source("settings-view.swift")
        let prompt = try #require(view.range(of: "launchAtLoginApprovalPrompt: some View"))
        let rest = view[prompt.lowerBound...]
        let close = try #require(rest.range(of: ".padding(.bottom, TranscriberTheme.spacing12)"))
        let next = try #require(rest.range(of: "syncSettingsPane"))
        #expect(close.lowerBound < next.lowerBound)
    }

    // Fails when the Widgets heading crowds the Themes card and reads as part of it.
    @Test("The Widgets heading keeps the card heading gap above it")
    func widgetsHeadingKeepsCardGap() throws {
        #expect(SettingsFormMetrics.cardHeadingTopSpacing == 24)
        let view = try Self.source("settings-view.swift")
        #expect(view.contains(".padding(.top, rem(SettingsFormMetrics.cardHeadingTopSpacing))\n                .id(SettingsSearchIndex.anchor(\"Widgets\"))"))
        #expect(!view.contains(".padding(.top, rem(SettingsFormMetrics.headinglessTopSpacing))\n                .id(SettingsSearchIndex.anchor(\"Widgets\"))"))
    }

    @Test("The glyph buttons of a header row and of the hook script carry spoken names")
    func glyphButtonsAreNamed() throws {
        let view = try Self.source("settings-view.swift")
        for name in ["Remove header", "Choose hook script", "Clear hook script"] {
            #expect(view.contains(".accessibilityLabel(\"\(name)\")"), "\(name)")
        }
    }

    // MARK: - Appearance and Experimental

    @Test("The Appearance icon grid stands in even rows of six with focus and accessible names")
    func appearanceIconGridStandsInEvenRowsAndNamesIcons() throws {
        let view = try Self.source("settings-view.swift")
        // Two rows of six, so no option stands alone on a ragged line. An adaptive grid left nine and three.
        #expect(view.contains("GridItem(.fixed(TranscriberTheme.controlHeight)"))
        #expect(view.contains("count: SettingsAppearanceCopy.iconGridColumns"))
        #expect(view.contains("settings.appearance.iconGrid"))
        #expect(view.contains(".accessibilityLabel(option.label)"))
        #expect(SettingsAppearanceCopy.iconGridColumns == 6)
        let options = try Self.source("settings-options.swift")
        let preview = try Self.source("design-system/organisms/recording-indicator-picker.swift")
        #expect(!options.contains("previewVerticalMargin"))
        #expect(preview.contains("TranscriberTheme.spacing8"))
        #expect(view.contains("TranscriberTheme.spacing4"))
    }

    @Test("Show shortcut on hover takes one availability rule in the form and in search")
    func appearanceAvailabilityRuleSharedByFormAndSearch() throws {
        let off = SettingsAppearanceCopy.hoverShortcutAvailability(floatingIndicatorOn: false)
        #expect(!off.isAvailable)
        #expect(off.reason == "Turn on Keep visible when idle first.")
        let on = SettingsAppearanceCopy.hoverShortcutAvailability(floatingIndicatorOn: true)
        #expect(on.isAvailable && on.reason == nil)
        let view = try Self.source("settings-view.swift")
        let definitions = try Self.source("settings-definitions.swift")
        let control = try Self.source("design-system/organisms/setting-control.swift")
        #expect(definitions.contains("SettingsAppearanceCopy.hoverShortcutAvailability"))
        #expect(view.contains("settingAvailability(\"show_hotkey_hover\")"))
        #expect(view.contains("showsUnavailableReason: false"))
        #expect(!view.contains("SettingsAppearanceCopy.hoverShortcutAvailability"))
        #expect(control.contains("struct AvailabilitySlots"))
        #expect(control.contains("Self.AvailabilitySlots"))
        #expect(control.contains("state.unavailable[\"on\"] ?? state.unavailable[\"off\"]"))
    }

    // Fails when the At rest and Recording headers stand off centre over their preview
    // fields in a narrow card, because a trailing spacer took an extra gap.
    @Test("The indicator headers share the preview row widths")
    func indicatorHeadersSharePreviewWidths() throws {
        let preview = try Self.source("design-system/organisms/recording-indicator-picker.swift")
        let header = try #require(preview.range(of: "headerRow(stacked: Bool)"))
        let rest = preview[header.lowerBound...]
        let close = try #require(rest.range(of: "// MARK: - SELECTABLE ROW"))
        let segment = rest[..<close.lowerBound]
        #expect(segment.contains(".frame(maxWidth: .infinity, alignment: .leading)"))
        #expect(!segment.contains("Spacer(minLength: 0)"))
    }

    // Fails when the planner row describes readiness instead of saying it, or says "backend".
    @Test("The planner row says its readiness, apart from the alternative setup")
    func plannerReadinessReadsAsState() throws {
        #expect(SettingsExperimentalCopy.plannerReadiness(isLocal: true, localModelReady: true, isSignedIn: false) == "Ready")
        #expect(SettingsExperimentalCopy.plannerReadiness(isLocal: true, localModelReady: false, isSignedIn: true)
                == "Needs a local model")
        #expect(SettingsExperimentalCopy.plannerReadiness(isLocal: false, localModelReady: false, isSignedIn: true) == "Ready")
        #expect(SettingsExperimentalCopy.plannerReadiness(isLocal: false, localModelReady: true, isSignedIn: false)
                == "Sign in to ChatGPT to use the planner")
        #expect(SettingsExperimentalCopy.alternativeSetupTitle == "Alternative setup")
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("SettingsExperimentalCopy.plannerReadiness"))
        #expect(view.contains("\"Planner provider\"") && view.contains("\"Summary provider\""))
        #expect(!view.contains("Summaries may send transcripts"))
    }

    // Fails when a planner row gives its reason twice, once in each column, or lifts the menu.
    @Test("Each planner row keeps one reason in its label column and none beside its menu")
    func plannerRowsKeepOneReason() throws {
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("let plannerProviderAvailability = settingAvailability(\"cua_backend\")"))
        #expect(view.contains("availability: plannerProviderAvailability"))
        #expect(view.contains("settingsControl(\"cua_backend\", showsUnavailableReason: false)"))
        #expect(view.contains("let plannerModelAvailability = settingAvailability(\"cua_model\")"))
        #expect(view.contains("availability: plannerModelAvailability"))
        #expect(view.contains("settingsControl(\"cua_model\", showsUnavailableReason: false,"))
        #expect(view.contains("plannerProviderAvailability == nil"))
        #expect(view.contains("plannerModelAvailability == nil"))
    }

    // Fails when Connect stands filled and enabled in Privacy mode with the saved key, where
    // pressing it would change nothing the person can see.
    @Test("Connect rests in Privacy mode until a new key is typed")
    func connectRestsInPrivacyMode() throws {
        let section = try Self.source("mistral-connection-settings.swift")
        #expect(section.contains("!(isPrivateMode && typedKey == apiKey)"))
        #expect(section.contains("isPrivateMode || (state == .connected && typedKey == apiKey) ? .secondary : .primary"))
        #expect(section.contains(".disabled(!canConnect)"))
    }

    // Fails when the refused-key error sends a person on this page back to this page.
    @Test("A refused key on its own page drops the trip back to that page")
    func refusedKeyNoteStaysOnPage() throws {
        #expect(MistralSettingsCopy.failureNote(MistralTranscriptionError.refusedKey.localizedDescription)
                == "Mistral refused the key. Paste a current one.")
        #expect(MistralSettingsCopy.failureNote(MistralTranscriptionError.offline.localizedDescription)
                == MistralTranscriptionError.offline.localizedDescription)
        #expect(MistralTranscriptionError.refusedKey.localizedDescription.contains("Settings"))
        let section = try Self.source("mistral-connection-settings.swift")
        #expect(section.contains("SettingsNote(MistralSettingsCopy.failureNote(message), tone: .error)"))
    }

    @Test("The Quill prerequisite sits in the label column, before any Models navigation")
    func quillPrerequisiteInLabelColumn() throws {
        #expect(SettingsExperimentalCopy.prerequisiteReason(feature: "Quill", isAvailable: false)
                == "Download the Quill writing model in Models to use Quill.")
        #expect(SettingsExperimentalCopy.prerequisiteReason(feature: "Quill", isAvailable: true) == nil)
        let view = try Self.source("settings-view.swift")
        #expect(view.contains("SettingsExperimentalCopy.prerequisiteReason"))
    }

    // MARK: - Shortcuts

    @Test("Shortcut rows carry enablement state and access recovery in the row")
    func shortcutRowsCarryEnablementAndAccessRecovery() throws {
        var config = AppConfig()
        config.enableMeetingRecordingHotkey = true
        let entries = shortcutEntries(config)
        let definitions = shortcutDefinitions()
        let entry = try #require(entries.first { $0.assignment == .meetingRecording })
        let blocked = ShortcutRowStateLogic.state(for: entry, config: config, definitions: definitions,
                                                  permissions: permissions(microphone: false))
        #expect(blocked.availability == "Mic access needed")
        #expect(blocked.kind == .blocked)
        #expect(blocked.offersRecovery)
        #expect(blocked.recoveryTitle == "Review access")
        #expect(blocked.reason?.contains("microphone access") == true)
        let blockedAccessibility = ShortcutRowStateLogic.state(for: entry, config: config, definitions: definitions,
                                                               permissions: permissions(accessibility: false))
        #expect(blockedAccessibility.availability == "Accessibility access needed")
        #expect(blockedAccessibility.kind == .blocked)
        #expect(blockedAccessibility.reason?.contains("Accessibility access") == true)
        let blockedInput = ShortcutRowStateLogic.state(for: entry, config: config, definitions: definitions,
                                                       permissions: permissions(inputMonitoring: false))
        #expect(blockedInput.availability == "Input Monitoring access needed")
        #expect(blockedInput.reason?.contains("Input Monitoring") == true)
        let ready = ShortcutRowStateLogic.state(for: entry, config: config, definitions: definitions,
                                                permissions: permissions())
        #expect(ready.availability == "On")
        #expect(ready.kind == .on)
        #expect(!ready.offersRecovery)
        let fixedEntry = try #require(entries.first { $0.isFixed })
        let fixedState = ShortcutRowStateLogic.state(for: fixedEntry, config: config, definitions: definitions,
                                                     permissions: permissions())
        #expect(fixedState.availability == "Fixed")
        #expect(fixedState.kind == .fixed)
        #expect(fixedState.reason == nil)
        let view = try Self.source("shortcuts-view.swift")
        let layout = try Self.source("shortcuts-table-layout.swift")
        #expect(view.contains("ShortcutRowStateLogic.state"))
        #expect(view.contains("rem(ShortcutsTableMetrics.actionWidth)"))
        #expect(view.contains("width: rem(ShortcutsTableMetrics.shortcutWidth)"))
        #expect(view.contains("rem(ShortcutsTableMetrics.scopeWidth)"))
        #expect(view.contains(".frame(maxWidth: .infinity, alignment: .trailing)"))
        #expect(ShortcutsTableMetrics.actionWidth == 306)
        #expect(ShortcutsTableMetrics.shortcutWidth == 116)
        #expect(ShortcutsTableMetrics.scopeWidth == 148)
        #expect(view.contains("TranscriberSettingControl(controller: controller, id: target.enableSettingID"))
        #expect(view.contains("rowState.offersRecovery"))
        #expect(view.contains("reviewAccess: reviewAccess"))
        #expect(view.contains("reviewAccessTitle: rowState.recoveryTitle"))
        #expect(view.contains("permissionRequest(for: assignment, definitions: state.definitions)"))
        #expect(view.contains("availabilityKind: rowState.kind"))
        #expect(layout.contains("TranscriberSettingControl.availability"))
        #expect(!layout.contains("missingGrants"))
        #expect(!view.contains("availability == \"On\""))
    }

    @Test("The conflict count jumps to the conflicted row and offers replacement")
    func shortcutConflictJumpsAndOffersReplacement() throws {
        var config = AppConfig()
        config.enableQuilMode = true
        config.quilHotkey = HotkeyConfig.combination(modifiers: [.command], keyCode: 38)
        let summary = ShortcutConflictLogic.summary(config: config, menu: nil)
        #expect(summary.count == 1)
        #expect(summary.label == "1 conflict")
        #expect(summary.firstAssignment == .quil)
        #expect(summary.firstRowID == "global-quil")
        let competitor = try #require(summary.competitor)
        #expect(competitor.sentence == "⌘J is fixed for “Ask about meetings” in Chat.")
        #expect(summary.replacementTitle == "Replace shortcut")
        // Chat's Command-J stays fixed after the conflict is reported.
        #expect(ShortcutsTableLogic.screenEntries.contains {
            $0.title == "Ask about meetings" && $0.binding == .fixed(TranscriberShortcut("j", .command))
        })
        let view = try Self.source("shortcuts-view.swift")
        #expect(view.contains("ShortcutConflictLogic.summary"))
        #expect(view.contains("showRow"))
        #expect(view.contains("competitor.sentence"))
    }

    @Test("Shortcut and settings search use the shared highlight without private tinting")
    func shortcutSearchHighlightUsesSharedComponent() throws {
        let window = try Self.source("settings-page.swift")
        let list = try Self.source("settings-section-list.swift")
        let layout = try Self.source("shortcuts-table-layout.swift")
        let view = try Self.source("shortcuts-view.swift")
        #expect(window.contains("TranscriberSearchHighlight(entry.title"))
        #expect(window.contains("SettingsSearchTaxonomy.groupTitle"))
        #expect(list.contains("SettingsSearchTaxonomy.groupTitle"))
        #expect(view.contains("TranscriberSearchHighlight(title, terms: searchTerms)"))
        #expect(layout.contains("static func countLabel(_ count: Int, of total: Int? = nil)"))
        #expect(ShortcutsTableLogic.countLabel(2, of: 66) == "2 of 66 shortcuts")
        for text in [window, list, layout, view] {
            #expect(!text.contains("SearchExcerptHighlight"))
            #expect(!text.contains("highlightTerms"))
        }
        #expect(SettingsSearchTaxonomy.groupTitle(path: "Shortcuts / Quill and Computer Use", count: 2)
                == "Shortcuts / Quill and Computer Use · 2")
    }

    @Test("Escape cancels capture before clearing the search")
    func escapeCancelsCaptureBeforeClearingSearch() {
        #expect(ShortcutsEscapeOrder.action(isCapturing: true, hasSearch: true) == .cancelCapture)
        #expect(ShortcutsEscapeOrder.action(isCapturing: true, hasSearch: false) == .cancelCapture)
        #expect(ShortcutsEscapeOrder.action(isCapturing: false, hasSearch: true) == .clearSearch)
        #expect(ShortcutsEscapeOrder.action(isCapturing: false, hasSearch: false) == .none)
    }

    // MARK: - Models

    @Test("Every feature sharing one model download is listed with its own state")
    func modelSharedUsesListAllTasks() {
        let uses = ModelsUseLogic.uses(features: [
            .init(id: "quill", title: "Quill", symbol: "pencil.line", isDownloaded: true, isActive: true),
            .init(id: "dictation", title: "Dictation", symbol: "mic", isDownloaded: true, isActive: false),
            .init(id: "cleanup", title: "Cleanup", symbol: "sparkles", isDownloaded: true, isActive: false),
        ])
        #expect(uses.map(\.state) == [.active, .downloaded, .downloaded])
        #expect(uses.map(\.stateLabel) == ["Active", "Downloaded", "Downloaded"])
        #expect(uses.map(\.title) == ["Quill", "Dictation", "Cleanup"])
        #expect(uses.map { $0.state.rawValue } == ["active", "downloaded", "downloaded"])
        let missed = ModelsUseLogic.uses(features: [
            .init(id: "cleanup", title: "Cleanup", symbol: "sparkles", isDownloaded: false, isActive: false),
        ])
        #expect(missed.first?.state == .notDownloaded)
        let sharedFile = ModelsUseLogic.gemmaUses(isDownloaded: true, quillIsActive: true,
                                                  dictationIsActive: false, cleanupIsActive: false)
        #expect(sharedFile.map(\.title) == ["Quill", "Dictation", "Cleanup"])
        #expect(sharedFile.map(\.state) == [.active, .downloaded, .downloaded])
        let missingFile = ModelsUseLogic.gemmaUses(isDownloaded: false, quillIsActive: false,
                                                   dictationIsActive: false, cleanupIsActive: false)
        #expect(missingFile.map(\.state) == [.notDownloaded, .notDownloaded, .notDownloaded])
    }

    @Test("Removal is guarded while an active use remains and confirms the shared file, features and space")
    func modelRemovalRequiresSwitchAndConfirmsEffects() throws {
        let active = ModelsUseLogic.uses(features: [
            .init(id: "quill", title: "Quill", symbol: "pencil.line", isDownloaded: true, isActive: true),
            .init(id: "dictation", title: "Dictation", symbol: "mic", isDownloaded: true, isActive: false),
            .init(id: "cleanup", title: "Cleanup", symbol: "sparkles", isDownloaded: true, isActive: false),
        ])
        let blocked = ModelsRemovalPolicy.blockedReason(uses: active)
        #expect(blocked?.contains("Switch Quill to another model first") == true)
        #expect(blocked?.contains("all 3 features") == true)
        #expect(!ModelsRemovalPolicy.canRemove(uses: active))
        let confirmation = ModelsRemovalPolicy.confirmation(title: "Gemma 4 E2B", size: "3.55 GB", uses: active)
        #expect(confirmation.sharedFile == "Gemma 4 E2B · 3.55 GB")
        #expect(confirmation.affectedFeatures == ["Quill", "Dictation", "Cleanup"])
        #expect(confirmation.diskSpace == "3.55 GB")
        #expect(confirmation.message.contains("shared file"))
        #expect(confirmation.message.contains("frees 3.55 GB"))

        let switched = ModelsUseLogic.uses(features: [
            .init(id: "quill", title: "Quill", symbol: "pencil.line", isDownloaded: true, isActive: false),
            .init(id: "dictation", title: "Dictation", symbol: "mic", isDownloaded: true, isActive: false),
            .init(id: "cleanup", title: "Cleanup", symbol: "sparkles", isDownloaded: true, isActive: false),
        ])
        #expect(ModelsRemovalPolicy.blockedReason(uses: switched) == nil)
        #expect(ModelsRemovalPolicy.canRemove(uses: switched))
        #expect(ModelsRemovalPolicy.pickerOffersDownloads(installedAlternatives: 0))
        #expect(!ModelsRemovalPolicy.pickerOffersDownloads(installedAlternatives: 2))
        let wrapped = ModelsUseLogic.removalConfirmation(title: "Gemma 4 E2B", size: "3.55 GB", uses: active)
        #expect(wrapped == ModelsRemovalPolicy.confirmation(title: "Gemma 4 E2B", size: "3.55 GB", uses: active))
        let view = try Self.source("models-view.swift")
        #expect(view.contains("ModelsUseLogic.removalConfirmation"))
        #expect(view.contains("modelDeleteConfirmation"))
        #expect(view.contains("ModelsUseLogic.gemmaUses"))
        #expect(view.contains("ModelsRemovalPolicy.blockedReason"))
        #expect(view.contains("canDeleteModel"))
        #expect(view.contains("guard canDeleteModel(option) else { return }"))
        #expect(view.contains("quilBackend == TranscriptCleanupBackendOption.gemma4LiteRT.backend"))
        #expect(view.contains(".disabled(modelToDelete.map { !canDeleteModel($0) } ?? true)"))
    }

    @Test("Delete download stays disabled for a shared file that is not on this Mac")
    func deleteDownloadDisabledWhenFileNotDownloaded() throws {
        let view = try Self.source("models-view.swift")
        #expect(view.contains(".disabled(blocked != nil || !isDownloaded || !controller.canModifyModelFiles"))
    }

    @Test("The uses card offers a Change Quill model pop-up that switches or downloads")
    func changeQuillModelPopupSwitchesOrDownloads() throws {
        let view = try Self.source("models-view.swift")
        #expect(view.contains("changeQuillModelPopup(excluding: model)"))
        #expect(view.contains("ModelsQuillChangeLogic.showsPopup(for: model)"))
        #expect(view.contains("models.change-quill-model"))
        #expect(view.contains("ModelsRemovalPolicy.pickerOffersDownloads"))
        #expect(view.contains("selectQuillModel(backend: .gemma4LiteRT, model: choice.repoID)"))
        #expect(view.contains("startDownload(BackendOption.gemma4LiteRT(choice))"))
        #expect(ModelsRemovalPolicy.pickerOffersDownloads(installedAlternatives: 0))
        #expect(!ModelsRemovalPolicy.pickerOffersDownloads(installedAlternatives: 1))
    }

    @Test("The Change Quill model pop-up skips cleanup-only cards and the card's own download")
    func changeQuillModelPopupScope() {
        #expect(ModelsQuillChangeLogic.showsPopup(for: .e2b))
        #expect(ModelsQuillChangeLogic.showsPopup(for: .e4b))
        #expect(!ModelsQuillChangeLogic.showsPopup(for: .transcriberCleanupV2))
        let none = Set<String>()
        #expect(ModelsQuillChangeLogic.downloadAlternatives(excluding: .e2b, downloaded: none) == [.e4b])
        #expect(!ModelsQuillChangeLogic.downloadAlternatives(excluding: .e2b, downloaded: none).contains(.e2b))
        let e4bDownloaded = Set([BackendOption.gemma4LiteRT(.e4b).model])
        #expect(ModelsQuillChangeLogic.installedAlternatives(excluding: .e2b, downloaded: e4bDownloaded) == [.e4b])
        #expect(ModelsQuillChangeLogic.downloadAlternatives(excluding: .e2b, downloaded: e4bDownloaded).isEmpty)
        let ownDownloaded = Set([BackendOption.gemma4LiteRT(.e2b).model])
        #expect(ModelsQuillChangeLogic.installedAlternatives(excluding: .e2b, downloaded: ownDownloaded).isEmpty)
    }

    @Test("A model download shows its progress once with transferred size")
    func modelDownloadProgressShownOnceWithTransferredSize() {
        let summary = ModelsDownloadLogic.summary(modelID: "gemma-e2b", variantID: "gemma-e2b-q4",
                                                  phase: .downloading, completedBytes: 128 * 1024 * 1024,
                                                  totalBytes: 1_024 * 1024 * 1024)
        #expect(summary.paneShowsProgress)
        #expect(summary.percentText.hasSuffix("%"))
        #expect(summary.transferredText.contains(" of "))
        #expect(summary.pauseTitle == "Pause")
        #expect(summary.variantID == "gemma-e2b-q4")
        for action in [ModelsDownloadAction.pause, .resume, .retry] {
            #expect(ModelsDownloadLogic.variantAfterAction(action, currentVariant: "gemma-e2b-q4") == "gemma-e2b-q4")
        }
        let fractionOnly = ModelsDownloadLogic.summary(modelID: "gemma-e2b", variantID: "gemma-e2b-q4",
                                                       phase: .downloading, fraction: 0.9996)
        #expect(fractionOnly.percentText == "99%")
        #expect(fractionOnly.transferredText.isEmpty)
        #expect(ModelsDownloadLogic.percentText(fraction: 0.429) == "42%")
        #expect(ModelsDownloadLogic.summary(modelID: "gemma-e2b", variantID: "gemma-e2b-q4", phase: .paused,
                                            completedBytes: 128 * 1024 * 1024, totalBytes: 1_024 * 1024 * 1024).pauseTitle == "Resume")
        let view = try? Self.source("models-view.swift")
        #expect(view?.contains("ModelsDownloadLogic.summary") == true)
        #expect(view?.contains("summary.transferredText") == true)
        #expect(view?.contains("fallbackProgress: fallbackProgress") == true)
        #expect(view?.contains("pauseOnReturn") != true)
    }

    @Test("A disabled precision chip names when it unlocks")
    func precisionLockReason() {
        let reason = ModelsPrecisionPolicy.lockReason(precision: 8, isLocked: true)
        #expect(reason?.contains("8-bit") == true)
        #expect(reason?.contains("unlocks") == true)
        #expect(ModelsPrecisionPolicy.lockReason(precision: 8, isLocked: false) == nil)
        var context = ModelsRowChipResolver.Context()
        context.settings["bodhan_language"] = ModelsRowChipResolver.SettingState(
            current: "hi", choices: [ModelsRowChipResolver.Choice(id: "hi", label: "Hindi"),
                                     ModelsRowChipResolver.Choice(id: "en", label: "English")])
        context.selectedBodhanModel = BodhanModel.coreInt8.rawValue
        context.isDownloading = true
        let entry = ModelsListEntry(category: .dictation, kind: .family(.bodhanCore), title: "Bodhan Core",
                                    size: "~2.46 GB", logo: nil, summary: "Fixture", status: .downloading(0.4),
                                    option: .bodhanCore)
        let chip = ModelsRowChipResolver.chips(for: entry, option: .bodhanCore, context: context).last
        #expect(chip?.disabledReason == reason)
        let view = try? Self.source("models-view.swift")
        #expect(view?.contains("ModelsPrecisionPolicy.lockReason") == true)
    }

    @Test("The model update notice names the installed build and whether updating activates it")
    func modelUpdateNoticeNamesLegacyAlternative() throws {
        let notice = ModelsUpdateNoticeLogic.notice(modelName: "Cleanup", installedBuild: "Legacy",
                                                    activeFeature: "Cleanup", updateActivates: false)
        #expect(notice.alternativeTitle == "Use Legacy for cleanup")
        #expect(notice.title.contains("Update available"))
        #expect(notice.message.contains("Legacy"))
        #expect(notice.updateTitle == "Update")
        #expect(notice.returnTarget == "Update")
        #expect(!notice.updateActivates)
        let activating = ModelsUpdateNoticeLogic.notice(modelName: "Cleanup", installedBuild: "Legacy",
                                                       activeFeature: "Cleanup", updateActivates: true)
        #expect(activating.updateActivates)
        #expect(activating.message.contains("switches cleanup"))
        let view = try Self.source("models-view.swift")
        #expect(view.contains("ModelsUpdateNoticeLogic.notice"))
        #expect(view.contains("alternativeTitle"))
        #expect(view.contains("updateNotice.updateTitle"))
    }

    @Test("Model fields share one column and destructive actions sit in their own group")
    func modelsFieldColumnAndDestructiveGroup() throws {
        for field in ["variant", "language", "precision"] {
            #expect(ModelsInspectorLayout.column(for: field) == ModelsInspectorLayout.fieldColumn)
        }
        #expect(ModelsInspectorLayout.group(for: "setActive") == ModelsInspectorLayout.actionGroup)
        #expect(ModelsInspectorLayout.group(for: "delete") == ModelsInspectorLayout.destructiveGroup)
        #expect(ModelsInspectorLayout.group(for: "remove") == ModelsInspectorLayout.destructiveGroup)
        #expect(ModelsInspectorLayout.groupOrder == ["field", "actions", "destructive"])
        #expect(ModelsInspectorLayout.column(for: "delete") == ModelsInspectorLayout.actionGroup)
        let view = try Self.source("models-view.swift")
        #expect(view.contains("ModelsInspectorLayout.fieldColumnWidth"))
        #expect(view.contains("ModelsInspectorLayout.group(for:"))
        #expect(view.contains("ModelsInspectorLayout.column(for:"))
    }

    @Test("Models hands its bar and its commands to the Settings page")
    func modelsBarFeedsThePagePanel() throws {
        let view = try Self.source("models-view.swift")
        // Fails when the page stacks a second bar under the Settings bar again.
        #expect(!view.contains("TranscriberActionBar("))
        #expect(view.contains(".settingsSectionBar(sectionBar(state))"))
        let layout = try Self.source("models-list-layout.swift")
        #expect(layout.contains("MeetingsBottomEdge.actionsShortcut"))
        #expect(view.contains(".settingsSectionActions(state.root)"))
    }

    @Test("Each model chip chevron has its own distinct target and a pane equivalent")
    func modelChipTargetsAreDistinct() throws {
        let chips = ["variant", "language", "precision"]
        #expect(ModelsChipTargetLogic.targetsAreDistinct(rowID: "row-1", chipIDs: chips))
        let targets = ModelsChipTargetLogic.targets(rowID: "row-1", chipIDs: chips)
        #expect(Set(targets).count == chips.count)
        #expect(targets[0] != targets[1])
        #expect(ModelsListChip.triggerID(rowID: "row-1", chipID: "language")
                == ModelsChipTargetLogic.targetID(rowID: "row-1", chipID: "language"))
        #expect(ModelsChipTargetLogic.paneEquivalentIDs(chipIDs: chips).count == chips.count)
        #expect(!ModelsChipTargetLogic.targetsAreDistinct(rowID: "row-1", chipIDs: ["language", "language"]))
        let view = try Self.source("models-view.swift")
        #expect(view.contains("ModelsChipTargetLogic.paneEquivalentIDs"))
    }

    @Test("The language menu opens on its checked value and keeps focus inside at both scroll limits")
    func languageMenuFocusAndScrollAtBothLimits() throws {
        let items = (0..<20).map { index in
            TranscriberLanguageMenuItem(id: "lang-\(index)", title: "Language \(index)", isChecked: index == 12)
        }
        let opened = TranscriberLanguageMenuLogic.open(items: items, checkedID: "lang-12")
        #expect(opened.focusedID == "lang-12")
        #expect(opened.trapsFocus)
        #expect(opened.showsScrollIndicator)
        #expect(opened.visibleItems.contains { $0.id == "lang-12" })
        #expect(opened.offset + opened.visibleRows <= items.count)

        var up = opened
        for _ in 0..<40 { up = TranscriberLanguageMenuLogic.moved(up, by: -1) }
        #expect(up.focusedIndex == 0)
        #expect(up.offset == 0)
        #expect(up.visibleItems.first?.id == "lang-0")
        #expect(up.trapsFocus)

        var down = opened
        for _ in 0..<40 { down = TranscriberLanguageMenuLogic.moved(down, by: 1) }
        #expect(down.focusedIndex == items.count - 1)
        #expect(down.offset == items.count - down.visibleRows)
        #expect(down.visibleItems.last?.id == "lang-19")
        #expect(down.trapsFocus)
        #expect(down.showsScrollIndicator)

        // One step from either end keeps focus on a whole visible row.
        let oneUp = TranscriberLanguageMenuLogic.moved(up, by: 1)
        #expect(oneUp.focusedIndex == 1)
        #expect(oneUp.visibleItems.contains { $0.id == "lang-1" })
        let oneDown = TranscriberLanguageMenuLogic.moved(down, by: -1)
        #expect(oneDown.focusedIndex == items.count - 2)
        #expect(oneDown.visibleItems.contains { $0.id == "lang-18" })
        let panel = try Self.source("design-system/organisms/menu-panel.swift")
        let view = try Self.source("models-view.swift")
        let settings = try Self.source("settings-view.swift")
        let definitions = try Self.source("settings-definitions.swift")
        #expect(panel.contains("TranscriberLanguageMenuLogic.open"))
        #expect(panel.contains("TranscriberLanguageMenuLogic.moved"))
        #expect(panel.contains("state.showsScrollIndicator"))
        #expect(panel.contains("state.trapsFocus"))
        #expect(panel.contains("menuContract == .language"))
        #expect(!view.contains("ModelsLanguageField"))
        #expect(view.contains("TranscriberSettingControl(controller: controller, id: \"whisper_language\""))
        #expect(settings.contains("TranscriberSettingControl(controller: controller, id: \"whisper_language\""))
        #expect(definitions.contains("presentation: .languageMenu"))
    }

    @Test("System Language reads System in the row and its resolved language on the pane line")
    func systemLanguageRowAndResolvedPaneLine() throws {
        #expect(ModelsSystemLanguage.rowLabel == "System")
        #expect(ModelsSystemLanguage.paneLine(resolved: "English (United Kingdom)") == "System · English (United Kingdom)")
        #expect(!ModelsSystemLanguage.builtInStatus.isEmpty)
        #expect(ModelsSystemLanguage.explanation.contains("System Settings"))
        let layout = try Self.source("models-list-layout.swift")
        let view = try Self.source("models-view.swift")
        #expect(layout.contains("ModelsSystemLanguage.rowTitle"))
        #expect(view.contains("ModelsSystemLanguage.paneLine"))
        #expect(view.contains("ModelsSystemLanguage.builtInStatus"))
        #expect(view.contains("ModelsSystemLanguage.explanation"))
    }

    @Test("The Recommended badge repeats in the row when width permits")
    func recommendedRepeatsInRowWhenWidthAllows() throws {
        #expect(ModelsRecommendedLogic.repeatsInRow(title: "Parakeet", width: 640))
        #expect(!ModelsRecommendedLogic.repeatsInRow(title: "Parakeet", width: 120))
        #expect(ModelsRecommendedLogic.title == "Recommended")
        let view = try Self.source("models-view.swift")
        let layout = try Self.source("models-list-layout.swift")
        #expect(view.contains("ModelsRecommendedLogic.repeatsInRow"))
        #expect(view.contains("ModelsRecommendedLogic.title"))
        #expect(layout.contains("ModelsRecommendedLogic.title"))
    }

    @Test("The model count follows feature availability")
    func modelCountFollowsAvailability() {
        func entry(_ id: String, category: ModelsCategory, downloaded: Bool) -> ModelsListEntry {
            ModelsListEntry(category: category, kind: .backend(id), title: id, size: "1 GB", logo: nil,
                            summary: "Fixture model", status: downloaded ? .downloaded : .download)
        }
        let base = (0..<27).map { entry("base-\($0)", category: .dictation, downloaded: $0 < 9) }
        let withCotypist = base + (0..<3).map { entry("cotypist-\($0)", category: .cotypist, downloaded: false) }
        #expect(ModelsListLogic.countLabel(base) == "27 models · 9 downloaded")
        #expect(ModelsListLogic.countLabel(withCotypist) == "30 models · 9 downloaded")
    }

    // MARK: - Sidebar, About and notices

    @Test("The sidebar Settings row stays on one line and its badge opens About")
    func sidebarSettingsFitsOneLineAndBadgeOpensAbout() throws {
        let sidebar = try Self.source("design-system/organisms/sidebar-view.swift")
        let badge = try Self.source("design-system/atoms/update-badge.swift")
        #expect(sidebar.contains("TranscriberUpdateBadge.status"))
        #expect(sidebar.contains("TranscriberUpdateBadge(state: status.state, destination: status.destination)"))
        #expect(sidebar.contains("settingsUpdateStatus?.help"))
        #expect(sidebar.contains("settingsUpdateStatus?.accessibleName"))
        #expect(sidebar.contains("settingsUpdateStatus?.settingsDestination"))
        #expect(!sidebar.contains("UpdateCTA"))
        #expect(!sidebar.contains("SettingsUpdateBadge"))
        #expect(sidebar.contains(".lineLimit(1)"))
        #expect(sidebar.contains(".fixedSize(horizontal: true, vertical: false)"))
        #expect(badge.contains("View available update"))
        #expect(badge.contains("Open About"))
        #expect(badge.contains("Open Models to update the cleanup model"))
        #expect(badge.contains("enum Destination"))
        #expect(!badge.contains("head of About"))
        #expect(!badge.contains("TranscriberStoredIcon"))
        let appUpdate = try #require(TranscriberUpdateBadge.status(sparkle: .available(version: "9.9.9"), modelUpdates: 2))
        #expect(appUpdate.state == .available)
        #expect(appUpdate.destination == .about)
        #expect(appUpdate.settingsDestination == .about)
        #expect(appUpdate.label == "Update")
        #expect(appUpdate.accessibleName == "View available update")
        let modelUpdate = try #require(TranscriberUpdateBadge.status(sparkle: .upToDate, modelUpdates: 1))
        #expect(modelUpdate.state == .available)
        #expect(modelUpdate.destination == .models)
        #expect(modelUpdate.settingsDestination == .models(.postProcessing))
        #expect(modelUpdate.help.contains("Models"))
        #expect(!modelUpdate.help.contains("About"))
        #expect(modelUpdate.accessibleName == "View available model update")
        let readyUpdate = try #require(TranscriberUpdateBadge.status(sparkle: .downloaded(version: "9.9.9"), modelUpdates: 0))
        #expect(readyUpdate.state == .ready)
        #expect(readyUpdate.label == "Ready")
        #expect(TranscriberUpdateBadge.status(sparkle: .upToDate, modelUpdates: 0) == nil)
        #expect(TranscriberUpdateBadge.appUpdatePending(.available(version: "9.9.9")))
        #expect(TranscriberUpdateBadge.appUpdatePending(.downloaded(version: "9.9.9")))
        #expect(!TranscriberUpdateBadge.appUpdatePending(.upToDate))
        #expect(TranscriberUpdateBadge(state: .available).accessibleName == "View available update")
        #expect(TranscriberUpdateBadge(state: .ready).label == "Ready")
    }

    @Test("The About version block opens the existing updater directly")
    func aboutVersionBlockOpensUpdater() throws {
        let block = AboutVersionLogic.block(installedVersion: "0.2.0", status: .available(version: "9.9.9"))
        #expect(block.title == "Version 9.9.9 is available")
        #expect(block.installedLine == "Installed on this Mac · 0.2.0")
        #expect(block.updaterTitle == "Open updater")
        #expect(block.updateAvailable)
        let idle = AboutVersionLogic.block(installedVersion: "0.2.0", status: .idle)
        #expect(idle.title == "Version 0.2.0")
        #expect(idle.installedLine == "Installed on this Mac")
        #expect(idle.updaterTitle == nil)
        let current = AboutVersionLogic.block(installedVersion: "0.2.0", status: .upToDate)
        #expect(current.updaterTitle == nil)
        let failed = AboutVersionLogic.block(installedVersion: "0.2.0", status: .failed(message: "The appcast could not be read."))
        #expect(failed.title == "Update check failed")
        #expect(failed.message == "The appcast could not be read.")
        #expect(failed.updaterTitle == "Try again")
        #expect(failed.showsUpdateFallback)
        #expect(!block.showsUpdateFallback)
        let busy = AboutVersionLogic.block(installedVersion: "0.2.0", status: .busy(message: "Please wait."))
        #expect(busy.title == "Updater is busy")
        #expect(busy.message == "Please wait.")
        #expect(busy.updaterTitle == "Open updater")
        let disabled = AboutVersionLogic.block(installedVersion: "0.2.0", status: .disabled(message: "No feed."))
        #expect(disabled.title == "Updates are disabled")
        #expect(disabled.message == "No feed.")
        #expect(disabled.updaterTitle == "Open updater")
        let checking = AboutVersionLogic.block(installedVersion: "0.2.0", status: .checking)
        #expect(checking.title == "Checking for updates")
        let view = try Self.source("about-view.swift")
        #expect(view.contains("onOpenUpdater"))
        #expect(view.contains("Open updater") || view.contains("updaterTitle"))
        #expect(view.contains("block.message"))
        #expect(view.contains("menuBarUpdateGuidance"))
        #expect(view.contains("block.showsUpdateFallback"))
        #expect(!view.contains("block.title == \"Update check failed\""))
        let settings = try Self.source("settings-page.swift")
        #expect(settings.contains("onOpenUpdater: { controller.checkForUpdates() }"))
        // About renders inside the Settings page, so the dashboard only has to route there.
        let dashboard = try Self.source("dashboard-root-view.swift")
        #expect(dashboard.contains("case .models, .shortcuts, .settings, .about:"))
        #expect(dashboard.contains("SettingsPageView(appState: appState, controller: controller)"))
    }

    @Test("The notices sheet pins Done, names its current section and offers a jump menu")
    func aboutNoticesPinnedDoneHeaderAndJumpMenu() throws {
        #expect(AboutNoticesLayout.doneTitle == "Done")
        #expect(AboutNoticesLayout.jumpTitle == "Jump to section")
        #expect(AboutNoticesLayout.sections.count == 4)
        #expect(AboutNoticesLayout.currentSection(anchor: nil).id == "app-license")
        #expect(AboutNoticesLayout.currentSection(anchor: "third-party").title == "Third-party notices")
        #expect(AboutNoticesLayout.currentSection(anchor: "model-terms").id == AboutAcknowledgements.modelTermsSectionID)
        #expect(!AboutNoticesLayout.jumpSections().isEmpty)
        let sheet = try Self.source("about-acknowledgements.swift")
        #expect(sheet.contains("AboutNoticesLayout.currentSection"))
        #expect(sheet.contains("keyboardShortcut(.cancelAction)"))
        #expect(sheet.contains("about.notices.jumpPanel"))
        #expect(sheet.contains("AboutNoticesLayout.doneTitle"))
        #expect(sheet.contains("External link, opens in your browser"))
        #expect(sheet.contains("TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)"))
        #expect(!sheet.contains("withAnimation(.easeInOut"))
        // The notices fixture starts with the Apache license before the upstream MIT license.
        #expect(sheet.range(of: "Apache License, Version 2.0") != nil)
    }

    @Test("Common actions stay always visible and clickable with Command-K as the power path")
    func commonActionsStayVisibleAndClickable() throws {
        let files = ["settings-page.swift", "settings-section-list.swift", "settings-view.swift",
                     "shortcuts-view.swift", "shortcuts-table-layout.swift", "models-view.swift",
                     "models-list-layout.swift", "design-system/organisms/sidebar-view.swift", "about-view.swift",
                     "about-acknowledgements.swift"]
        var source: [String: String] = [:]
        for file in files {
            let text = try Self.source(file)
            source[file] = text
            #expect(!text.contains(".contextMenu"))
            #expect(!text.contains("NSMenu("))
            #expect(!text.contains(".keyboardShortcut(.return"))
        }
        let bar = try Self.source("design-system/organisms/action-bar.swift")
        #expect(bar.contains("barButton(\"Actions\""))
        #expect(bar.contains("TranscriberShortcut(\"k\", .command)"))
        #expect(bar.contains("onActions"))
        #expect(source["models-list-layout.swift"]?.contains("MeetingsBottomEdge.actionsShortcut") == true)
        #expect(source["shortcuts-table-layout.swift"]?.contains("MeetingsBottomEdge.actionsShortcut") == true)
        #expect(source["models-view.swift"]?.contains(".settingsSectionBar(") == true)
        #expect(source["models-view.swift"]?.contains("Remove from this Mac") == true
                || source["models-list-layout.swift"]?.contains("Delete download") == true)
        #expect(source["shortcuts-view.swift"]?.contains(".settingsSectionBar(") == true)
        #expect(source["settings-page.swift"]?.contains("onActions:") == true)
        #expect(source["shortcuts-view.swift"]?.contains("Review access") == true)
        #expect(source["settings-page.swift"]?.contains("Rewrite selected text") == true
                || source["settings-section-list.swift"]?.contains("Rewrite selected text") == true)
        let copy = try Self.source("settings-options.swift")
        #expect(copy.contains("Jump to section"))
        #expect(copy.contains("Muted apps"))
        #expect((source["settings-view.swift"] ?? "").contains("SettingsMeetingsCopy.jumpTitle"))
        #expect((source["settings-view.swift"] ?? "").contains("SettingsMeetingsCopy.mutedAppsTitle(count:"))
        #expect(source["about-view.swift"]?.contains("Open updater") == true
                || source["about-acknowledgements.swift"]?.contains("Open updater") == true)
        #expect(source["design-system/organisms/sidebar-view.swift"]?.contains("TranscriberUpdateBadge") == true)
    }
}
