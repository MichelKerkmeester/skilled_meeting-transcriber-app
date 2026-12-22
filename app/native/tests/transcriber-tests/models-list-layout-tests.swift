// ───────────────────────────────────────────────────────────────
// MODULE: Models List Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberApp

// MARK: - 1. MODELS LIST
@Suite("Models list layout")
@MainActor
struct ModelsListLayoutTests {
    private func entry(_ category: ModelsCategory, _ kind: ModelsListEntry.Kind, _ title: String,
                       status: ModelsListStatus = .download, experimental: Bool = false) -> ModelsListEntry {
        ModelsListEntry(category: category, kind: kind, title: title, size: "~450 MB", logo: nil,
                        summary: "Fast dictation in 25 languages", status: status, isExperimental: experimental)
    }

    private var fixture: [ModelsListEntry] {
        [
            entry(.dictation, .family(.parakeet), "Parakeet", status: .active),
            entry(.dictation, .backend("medasr"), "MedASR"),
            entry(.dictation, .backend("qwen"), "Qwen3 ASR", experimental: true),
            entry(.dictation, .unavailableDownload("old"), "Old model", status: .incompatible),
            entry(.streaming, .liveCaption, "Parakeet Realtime", status: .downloading(0.42)),
            entry(.postProcessing, .postProcessor("lite"), "Cleanup Lite", status: .update),
            entry(.quill, .gemma("e2b", forQuill: true), "Gemma 4 E2B", status: .downloaded),
        ]
    }

    @Test("A chip says the most pressing state: incompatible, downloading, update, active, downloaded")
    func statusOrder() {
        #expect(ModelsListLogic.status(isActive: true, isDownloaded: true, isDownloading: false) == .active)
        // The model in use keeps its Active mark while an update is offered.
        #expect(ModelsListLogic.status(isActive: true, isDownloaded: true, isDownloading: false, hasUpdate: true) == .activeUpdate)
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: true, isDownloading: false, hasUpdate: true) == .update)
        #expect(ModelsListStatus.activeUpdate.chipLabel == "Update" && ModelsListStatus.activeUpdate.isDownloaded)
        #expect(ModelsListStatus.activeUpdate.spokenLabel == "Active, update available")
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: false, isDownloading: true, progress: 0.42) == .downloading(0.42))
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: true, isDownloading: false) == .downloaded)
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: false, isDownloading: false) == .download)
        // An active selection whose files are gone reads as a download, not as active.
        #expect(ModelsListLogic.status(isActive: true, isDownloaded: false, isDownloading: false) == .download)
        #expect(ModelsListLogic.status(isActive: true, isDownloaded: true, isDownloading: false, isIncompatible: true) == .incompatible)
        // A model macOS provides reads as available, not as a download it never had.
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: true, isDownloading: false, isSystemManaged: true) == .available)
        #expect(ModelsListStatus.available.chipLabel == "Available" && ModelsListStatus.available.isDownloaded)
    }

    @Test("A downloading chip shows a whole percent, clamped to the bar")
    func percentChip() {
        #expect(ModelsListStatus.downloading(0.429).chipLabel == "42%")
        #expect(ModelsListStatus.downloading(1.7).chipLabel == "100%")
        #expect(ModelsListStatus.downloading(-1).chipLabel == "0%")
        #expect(ModelsListStatus.active.chipLabel == "Active")
        #expect(ModelsListStatus.update.isDownloaded && !ModelsListStatus.download.isDownloaded)
    }

    @Test("A model not on this Mac reads as a state in plain text, not as a Download pill")
    func notDownloadedReadsAsState() {
        #expect(ModelsListStatus.download.chipLabel == "Not downloaded")
        #expect(!ModelsListStatus.download.drawsPill)
        #expect(ModelsListStatus.downloaded.drawsPill && ModelsListStatus.incompatible.drawsPill)
    }

    @Test("The list groups by category in page order, experimental and unavailable models under their own headings")
    func grouping() {
        let sections = ModelsListLogic.sections(fixture, query: "", scope: nil)
        #expect(sections.map(\.title) == ["Dictation", "Dictation · Experimental", "Unavailable on this Mac",
                                          "Live meetings", "Cleanup", "Quill"])
        #expect(sections.first?.entries.map(\.title) == ["Parakeet", "MedASR"])
        #expect(ModelsListLogic.order(sections).count == fixture.count)
    }

    @Test("A search keeps the rows whose name, summary or category hold every word; the scope keeps one category")
    func searchAndScope() {
        let realtime = ModelsListLogic.sections(fixture, query: "parakeet live", scope: nil)
        #expect(realtime.flatMap(\.entries).map(\.title) == ["Parakeet Realtime"])
        let languages = ModelsListLogic.sections(fixture, query: "25 LANGUAGES", scope: .quill)
        #expect(languages.flatMap(\.entries).map(\.title) == ["Gemma 4 E2B"])
        #expect(ModelsListLogic.sections(fixture, query: "zzzz", scope: nil).isEmpty)
        #expect(ModelsListLogic.sections(fixture, query: "", scope: .cotypist).isEmpty)
    }

    @Test("A category or a tour step opens on its first row")
    func openingRows() {
        let sections = ModelsListLogic.sections(fixture, query: "", scope: nil)
        #expect(ModelsListLogic.firstEntryID(in: .postProcessing, sections: sections) == fixture[5].id)
        #expect(ModelsListLogic.firstEntryID(in: .cotypist, sections: sections) == nil)
        #expect(ModelsListLogic.entryID(for: .parakeetFamilyCard, entries: fixture) == fixture[0].id)
        #expect(ModelsListLogic.entryID(for: .experimentalModels, entries: fixture) == fixture[2].id)
        #expect(ModelsListLogic.entryID(for: .streamingModels, entries: fixture) == fixture[4].id)
        #expect(ModelsListLogic.entryID(for: .meetingsSidebar, entries: fixture) == nil)
        // The same download listed in two categories keeps two rows.
        let shared = [entry(.postProcessing, .gemma("e2b", forQuill: false), "Gemma 4 E2B"),
                      entry(.quill, .gemma("e2b", forQuill: true), "Gemma 4 E2B")]
        #expect(Set(shared.map(\.id)).count == 2)
    }

    @Test("The bar counts the listed models and the ones on this Mac, or the downloads in flight; the pane names category and place")
    func labels() {
        let idle = fixture.filter { if case .downloading = $0.status { return false } else { return true } }
        #expect(ModelsListLogic.countLabel(idle) == "6 models · 3 downloaded")
        #expect(ModelsListLogic.countLabel(fixture) == "Downloading 1 model")
        let twoInFlight = fixture + [entry(.quill, .gemma("e4b", forQuill: true), "Gemma 4 E4B", status: .downloading(0.1))]
        #expect(ModelsListLogic.countLabel(twoInFlight) == "Downloading 2 models")
        #expect(ModelsListLogic.countLabel([fixture[0]]) == "1 model · 1 downloaded")
        #expect(ModelsListLogic.paneSubtitle(fixture[2]) == "Dictation · experimental · on device")
        let apple = entry(.streaming, .liveBackend(BackendOption.appleSpeechAnalyzer.model), "Apple Speech")
        #expect(ModelsListLogic.paneSubtitle(apple) == "Live meetings · built into macOS")
        #expect(ModelsGlyph.initials("Parakeet TDT 0.6B") == "PT")
        #expect(ModelsGlyph.initials("Whisper") == "WH")
        #expect(ModelsGlyph.initials("0.6B") == "?")
    }

    @Test("The Models keys are free in the app menu and distinct")
    func keysAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in ModelsShortcuts.listShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
        #expect(Set(ModelsShortcuts.listShortcuts).count == ModelsShortcuts.listShortcuts.count)
        #expect(ModelsShortcuts.delete.label == "⌃X")
    }
}

// MARK: - 2. ROW CHIP RESOLVER
@Suite("Models row chip resolver")
@MainActor
struct ModelsRowChipResolverTests {
    private func entry(_ kind: ModelsListEntry.Kind, status: ModelsListStatus = .downloaded,
                       option: BackendOption? = nil) -> ModelsListEntry {
        ModelsListEntry(category: .dictation, kind: kind, title: "Test model", size: "~450 MB",
                        logo: nil, summary: "Synthetic model", status: status, option: option)
    }

    private func choices(_ values: [(String, String)]) -> [ModelsRowChipResolver.Choice] {
        values.map { ModelsRowChipResolver.Choice(id: $0.0, label: $0.1) }
    }

    private func languageState(
        _ current: String,
        _ values: [(String, String)] = [("auto", "Auto-detect"), ("en", "English")]
    ) -> ModelsRowChipResolver.SettingState {
        ModelsRowChipResolver.SettingState(current: current, choices: choices(values))
    }

    @Test("A model with no setting returns no chip")
    func noSettingReturnsNoChip() {
        let model = entry(.backend(BackendOption.medASR.model))
        let chips = ModelsRowChipResolver.chips(for: model)
        #expect(chips.isEmpty)
    }

    @Test("A model with one Language setting returns one Language chip with its current value")
    func oneLanguageReturnsOneChip() {
        let model = entry(.backend(BackendOption.qwen3Asr.model))
        var context = ModelsRowChipResolver.Context()
        context.settings["qwen_language"] = languageState("en")
        let chips = ModelsRowChipResolver.chips(for: model, context: context)
        #expect(chips.count == 1)
        #expect(chips.first?.id == "language")
        #expect(chips.first?.title == "Language")
        #expect(chips.first?.value == "English")
        #expect(chips.first?.action == .setting(controlID: "qwen_language", allowedChoiceIDs: nil))
        #expect(chips.first?.isEnabled == true)
    }

    @Test("Bodhan Core returns Language and Precision chips in order")
    func twoSettingsReturnTwoChipsInOrder() {
        let model = entry(.family(.bodhanCore), option: .bodhanCore)
        var context = ModelsRowChipResolver.Context()
        context.settings["bodhan_language"] = languageState("hi", [("hi", "Hindi"), ("en", "English")])
        context.selectedBodhanModel = BodhanModel.coreInt8.rawValue
        let chips = ModelsRowChipResolver.chips(for: model, option: .bodhanCore, context: context)
        #expect(chips.map(\.title) == ["Language", "Precision"])
        #expect(chips.map(\.value) == ["Hindi", "Lite"])
        #expect(chips[1].action == .bodhanPrecision(
            variants: [
                .init(model: BodhanModel.core.rawValue, title: "Pro"),
                .init(model: BodhanModel.coreInt8.rawValue, title: "Lite"),
            ],
            selectedModel: BodhanModel.coreInt8.rawValue
        ))
        #expect(chips[1].isEnabled)
    }

    @Test("Bodhan Flex returns Language, Precision and Output chips in order")
    func bodhanFlexAddsOutputChip() {
        let model = entry(.family(.bodhanFlex), option: .bodhanFlex)
        var context = ModelsRowChipResolver.Context()
        context.settings["bodhan_language"] = languageState("hi", [("hi", "Hindi"), ("en", "English")])
        context.settings["bodhan_output"] = languageState("mixed", [("mixed", "Mixed"), ("native", "Native")])
        context.selectedBodhanModel = BodhanModel.flexInt8.rawValue
        let chips = ModelsRowChipResolver.chips(for: model, option: .bodhanFlex, context: context)
        #expect(chips.map(\.title) == ["Language", "Precision", "Output"])
        #expect(chips.map(\.value) == ["Hindi", "Lite", "Mixed"])
        #expect(chips[2].action == .setting(controlID: "bodhan_output", allowedChoiceIDs: nil))
    }

    @Test("An incompatible model returns disabled chips with a reason")
    func incompatibleModelReturnsDisabledChipsWithReason() {
        let model = entry(.family(.bodhanCore), status: .incompatible, option: .bodhanCore)
        let reason = "Bodhan Core requires macOS 15 or later."
        var context = ModelsRowChipResolver.Context()
        context.settings["bodhan_language"] = languageState("hi", [("hi", "Hindi"), ("en", "English")])
        context.selectedBodhanModel = BodhanModel.coreInt8.rawValue
        context.incompatibilityReason = reason
        let chips = ModelsRowChipResolver.chips(for: model, option: .bodhanCore, context: context)
        #expect(chips.count == 2)
        #expect(chips.allSatisfy { !$0.isEnabled })
        #expect(chips.allSatisfy { $0.disabledReason == reason })
        #expect(chips.allSatisfy { !$0.value.isEmpty })
    }

    @Test("A one-value setting returns a disabled chip with its value")
    func oneValueSettingReturnsDisabledChipWithValue() {
        let model = entry(.backend(BackendOption.appleSpeechAnalyzer.model), option: .appleSpeechAnalyzer)
        var context = ModelsRowChipResolver.Context()
        context.settings["apple_speech_language"] = ModelsRowChipResolver.SettingState(
            current: "en",
            choices: [ModelsRowChipResolver.Choice(id: "en", label: "English")]
        )
        let chips = ModelsRowChipResolver.chips(for: model, context: context)
        #expect(chips.count == 1)
        #expect(chips.first?.title == "Language")
        #expect(chips.first?.value == "English")
        #expect(chips.first?.isEnabled == false)
        #expect(chips.first?.disabledReason != nil)
    }
}

// MARK: - 3. ROW LAYOUT
@Suite("Models list row layout")
@MainActor
struct ModelsListRowLayoutTests {
    @Test("The row order is status, glyph, name, chips and size in a 36 point row")
    func rowOrderAndStatusColumn() {
        #expect(ModelsListRowLayout.fields == [.status, .glyph, .name, .chips, .size])
        #expect(ModelsListRowLayout.statusColumnWidth == 100)
        #expect(ModelsListRowLayout.rowHeight == 36)
        #expect(TranscriberListMetrics.rowHeight == 36)
    }

    @Test("The fixed status column fits the widest status label at metadata size")
    func widestStatusLabelFitsTheFixedColumn() {
        let statuses: [ModelsListStatus] = [
            .active, .update, .activeUpdate, .downloading(0.42), .downloaded,
            .available, .download, .incompatible, .unavailable,
        ]
        let metrics = TranscriberMetrics.fixed
        let font = AppFonts.medium(11)
        // Every label keeps the pill's side padding; only Active and its update draw the dot.
        let widest = statuses.map { status -> CGFloat in
            let text = NSAttributedString(string: status.chipLabel, attributes: [.font: font]).size().width
            let hasDot = status == .active || status == .activeUpdate
            return text + metrics.rem(12) + (hasDot ? metrics.rem(10) : 0)
        }.max() ?? 0
        #expect(metrics.rem(ModelsListRowLayout.statusColumnWidth) >= widest)
    }
}

// MARK: - 4. CHIP ACTIONS
@Suite("Models row chip actions")
@MainActor
struct ModelsRowChipActionTests {
    private func qwenEntry() -> ModelsListEntry {
        ModelsListEntry(category: .dictation, kind: .backend(BackendOption.qwen3Asr.model),
                        title: "Qwen3 ASR", size: "~1.3 GB", logo: nil, summary: "Synthetic model",
                        status: .downloaded)
    }

    private func languageState(_ current: String) -> ModelsRowChipResolver.SettingState {
        ModelsRowChipResolver.SettingState(current: current, choices: [
            ModelsRowChipResolver.Choice(id: "auto", label: "Auto-detect"),
            ModelsRowChipResolver.Choice(id: "en", label: "English"),
            ModelsRowChipResolver.Choice(id: "hi", label: "Hindi"),
        ])
    }

    @Test("A chip click routes to the chip and never selects or opens the row")
    func hitRoutingChipClickNeverSelectsOrOpensRow() {
        let frames: [(id: String, frame: CGRect)] = [
            (id: "language", frame: CGRect(x: 120, y: 10, width: 80, height: 18)),
            (id: "precision", frame: CGRect(x: 208, y: 10, width: 70, height: 18)),
        ]
        #expect(ModelsRowHitRouter.region(atX: 130, chipFrames: frames) == .chip("language"))
        #expect(ModelsRowHitRouter.region(atX: 250, chipFrames: frames) == .chip("precision"))
        #expect(ModelsRowHitRouter.region(atX: 20, chipFrames: frames) == .body)
        #expect(ModelsRowHitRouter.region(atX: 380, chipFrames: frames) == .body)
    }

    @Test("A Language chip reads back the new value after the existing setter runs")
    func languageChipReadsBackAfterSetter() {
        let model = qwenEntry()
        var context = ModelsRowChipResolver.Context()
        context.settings["qwen_language"] = languageState("auto")
        let before = ModelsRowChipResolver.chips(for: model, context: context)
        #expect(before.first?.value == "Auto-detect")
        #expect(before.first?.action == .setting(controlID: "qwen_language", allowedChoiceIDs: nil))
        context.settings["qwen_language"] = languageState("hi")
        let after = ModelsRowChipResolver.chips(for: model, context: context)
        #expect(after.first?.id == before.first?.id)
        #expect(after.first?.value == "Hindi")
        #expect(after.first?.value != before.first?.value)
    }

    @Test("A Precision chip selects an on-disk variant without a prompt and asks before a download")
    func precisionChipSelectsOnDiskVariantAndAsksBeforeDownload() {
        let model = ModelsListEntry(category: .dictation, kind: .family(.bodhanCore),
                                    title: "Bodhan Core", size: "~2.46 GB", logo: nil,
                                    summary: "Synthetic model", status: .downloaded, option: .bodhanCore)
        var context = ModelsRowChipResolver.Context()
        context.settings["bodhan_language"] = languageState("hi")
        context.selectedBodhanModel = BodhanModel.coreInt8.rawValue
        let before = ModelsRowChipResolver.chips(for: model, option: .bodhanCore, context: context)
        #expect(before.last?.title == "Precision")
        #expect(before.last?.value == "Lite")
        #expect(before.last?.action == .bodhanPrecision(
            variants: [
                .init(model: BodhanModel.core.rawValue, title: "Pro"),
                .init(model: BodhanModel.coreInt8.rawValue, title: "Lite"),
            ],
            selectedModel: BodhanModel.coreInt8.rawValue
        ))
        context.selectedBodhanModel = BodhanModel.core.rawValue
        let after = ModelsRowChipResolver.chips(for: model, option: .bodhanCore, context: context)
        #expect(after.last?.value == "Pro")
        #expect(after.last?.isEnabled == true)
        let pro = BodhanModel.core.rawValue
        let lite = BodhanModel.coreInt8.rawValue
        #expect(ModelsRowChipResolver.precisionChoice(for: pro, currentSelection: lite, downloaded: [pro]) == .select(pro))
        #expect(ModelsRowChipResolver.precisionChoice(for: pro, currentSelection: lite, downloaded: []) == .confirmDownload(pro))
        #expect(ModelsRowChipResolver.precisionChoice(for: lite, currentSelection: lite, downloaded: []) == .unchanged)
        #expect(after.last?.choices.map(\.label) == ["Pro", "Lite"])
        #expect(after.last?.selectedID == pro)
    }

    @Test("A chip's menu lists its choices with the current one checked and refused ones disabled")
    func chipMenuListsChoicesWithCurrentChecked() {
        var context = ModelsRowChipResolver.Context()
        var state = languageState("hi")
        state.unavailableIDs = ["en"]
        context.settings["qwen_language"] = state
        let chip = ModelsRowChipResolver.chips(for: qwenEntry(), context: context).first
        #expect(chip?.choices.map(\.label) == ["Auto-detect", "English", "Hindi"])
        #expect(chip?.selectedID == "hi")
        #expect(chip?.choices.map(\.isAvailable) == [true, false, true])
        // A saved value the menu does not list checks nothing rather than a wrong entry.
        context.settings["qwen_language"] = languageState("custom")
        let custom = ModelsRowChipResolver.chips(for: qwenEntry(), context: context).first
        #expect(custom?.selectedID == nil)
        #expect(custom?.value == "custom")
    }

    @Test("The download question names the variant and its size in one plain sentence each")
    func variantDownloadMessage() {
        #expect(ModelsRowChipResolver.variantDownloadMessage(label: "Bodhan Core Lite", size: "~1.27 GB")
                == "Bodhan Core Lite isn't on this Mac yet. Download it now (~1.27 GB)?")
        #expect(ModelsRowChipResolver.variantDownloadMessage(label: nil, size: "")
                == "This variant isn't on this Mac yet. Download it now?")
    }
}

// MARK: - 5. ROW ACCESSIBILITY
@Suite("Models list row accessibility")
@MainActor
struct ModelsListRowAccessibilityTests {
    @Test("The row label names status, name and size; the chips are read once, as their own buttons")
    func accessibilityLabelReadsStatusNameAndSizeOnce() {
        let model = ModelsListEntry(category: .dictation, kind: .family(.bodhanCore),
                                    title: "Bodhan Core", size: "~2.46 GB", logo: nil,
                                    summary: "Synthetic model", status: .active, option: .bodhanCore)
        var context = ModelsRowChipResolver.Context()
        context.settings["bodhan_language"] = ModelsRowChipResolver.SettingState(
            current: "hi",
            choices: [
                ModelsRowChipResolver.Choice(id: "hi", label: "Hindi"),
                ModelsRowChipResolver.Choice(id: "en", label: "English"),
            ]
        )
        context.selectedBodhanModel = BodhanModel.coreInt8.rawValue
        let chips = ModelsRowChipResolver.chips(for: model, option: .bodhanCore, context: context)
        let label = ModelsListAccessibility.rowLabel(entry: model)
        #expect(label == "Active, Bodhan Core, ~2.46 GB")
        #expect(!label.contains("Hindi") && !label.contains("Lite"))
        #expect(chips.map(\.title) == ["Language", "Precision"])
        #expect(chips.map(\.value) == ["Hindi", "Lite"])
        let update = ModelsListEntry(category: .dictation, kind: .family(.bodhanCore), title: "Bodhan Core",
                                     size: "~2.46 GB", logo: nil, summary: "Synthetic model", status: .activeUpdate)
        #expect(ModelsListAccessibility.rowLabel(entry: update) == "Active, update available, Bodhan Core, ~2.46 GB")
    }
}
