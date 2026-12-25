// ───────────────────────────────────────────────────────────────
// MODULE: Models List Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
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

    @Test("A stopped download reads Paused or Failed, a running one and a model on this Mac do not")
    func stoppedDownloads() {
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: false, isDownloading: false, stoppedPhase: .paused) == .paused)
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: false, isDownloading: false, stoppedPhase: .failed) == .failed)
        // Fails when an old message hides the download that runs now or the files that arrived.
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: false, isDownloading: true, progress: 0.1, stoppedPhase: .failed) == .downloading(0.1))
        #expect(ModelsListLogic.status(isActive: false, isDownloaded: true, isDownloading: false, stoppedPhase: .paused) == .downloaded)
        #expect(ModelsDownloadLogic.stoppedPhase(snapshot: nil, message: "Paused. Resume to finish downloading.") == .paused)
        #expect(ModelsDownloadLogic.stoppedPhase(snapshot: nil, message: "HTTP 404 while downloading a.bin") == .failed)
        #expect(ModelsDownloadLogic.stoppedPhase(snapshot: .paused, message: "HTTP 404") == .paused)
        #expect(ModelsDownloadLogic.stoppedPhase(snapshot: .downloading, message: "Starting") == nil)
        #expect(ModelsDownloadLogic.stoppedPhase(snapshot: nil, message: nil) == nil)
    }

    @Test("One title names the download in the bar, the panel, the menu and the pane")
    func downloadTitles() {
        #expect(ModelsDownloadLogic.startTitle(stopped: nil, size: "~1.27 GB") == "Download · 1.27 GB")
        #expect(ModelsDownloadLogic.startTitle(stopped: .paused, size: "~1.27 GB") == "Resume download")
        #expect(ModelsDownloadLogic.startTitle(stopped: .failed, size: "~1.27 GB") == "Retry download")
        #expect(ModelsDownloadLogic.pauseTitle(cancelling: false) == "Pause download")
        #expect(ModelsDownloadLogic.sizeText("~1.27 GB") == "1.27 GB")
        #expect(ModelsDownloadLogic.sizeText(BackendOption.appleSpeechAnalyzer.sizeLabel) == "System")
    }

    @Test("A failure says what to do in plain words")
    func failureWords() {
        #expect(ModelsDownloadLogic.failureText("Not enough disk space (need 3000000000 bytes, have 1000000000)")
                == "Free up \(ModelsDownloadLogic.bytes(2_000_000_000)) on this Mac, then retry.")
        #expect(ModelsDownloadLogic.failureText("HTTP 503 while downloading weights/model.bin")
                == "The connection was interrupted. Check your network, then retry.")
        #expect(ModelsDownloadLogic.failureText("The model is gone") == "The model is gone. Then retry.")
        // Each fact holds together, so a line breaks between facts alone, and a middot holds to
        // the fact before it, so no line starts with one.
        #expect(ModelsDownloadLogic.factLine(["2 of 5 files", "1 min left"])
                == "2\u{00A0}of\u{00A0}5\u{00A0}files\u{00A0}· 1\u{00A0}min\u{00A0}left")
    }

    @Test("The longest variant of every family fits its field once the family leaves it",
          arguments: [TranscriberZoomStep.percent100, .percent150])
    func longestVariantFitsItsField(step: TranscriberZoomStep) {
        // The closed pop-up's padding, caret and the two 6 point gaps around its spacer.
        let chrome = TranscriberMenuTriggerLayout.popUpTitlePadding + TranscriberMenuTriggerLayout.popUpIndicatorPadding
            + TranscriberMenuTriggerLayout.popUpIndicatorSize + 12
        let font = AppFonts.font(size: TranscriberTheme.textSize(TranscriberTextFont.callout.size, factor: step.factor))
        let families = [("Parakeet", BackendOption.parakeetFamily), ("Whisper", BackendOption.whisperFamily)]
        for (family, options) in families {
            for option in options {
                let title = ModelsInspectorLayout.closedVariantTitle(option.label, family: family)
                #expect(!title.hasPrefix(family), "\(option.label) keeps its family")
                let text = ceil((title as NSString).size(withAttributes: [.font: font]).width)
                #expect(text + chrome * step.factor <= ModelsInspectorLayout.fieldWidth * step.factor,
                        "\(option.label) is cut in a full field")
            }
        }
        #expect(ModelsInspectorLayout.closedVariantTitle("Whisper Small Multilingual", family: "Whisper")
                == "Small Multilingual")
        // A name that only starts with the same letters keeps them.
        #expect(ModelsInspectorLayout.closedVariantTitle("WhisperKit", family: "Whisper") == "WhisperKit")
    }

    @Test("The pane says why a download failed, and only then")
    func failureSentenceOfThePane() {
        let cause = "HTTP 404 while downloading a.bin"
        #expect(ModelsDownloadLogic.failureMessage(isDownloading: false, snapshot: nil, message: cause) == cause)
        #expect(ModelsDownloadLogic.failureMessage(isDownloading: true, snapshot: nil, message: cause) == nil)
        #expect(ModelsDownloadLogic.failureMessage(isDownloading: false, snapshot: nil,
                                                   message: "Paused. Resume to finish downloading.") == nil)
        #expect(ModelsDownloadLogic.failureMessage(isDownloading: false, snapshot: nil, message: nil) == nil)
        let failed = ModelDownloadProgress(
            modelID: "m", phase: .failed, currentFile: "a.bin", completedBytes: 1, totalBytes: 2,
            currentFileCompletedBytes: 1, currentFileTotalBytes: 2, bytesPerSecond: 0,
            estimatedSecondsRemaining: nil, retryCount: 0, completedFileCount: 0, totalFileCount: 1,
            message: "Download stalled")
        #expect(ModelsDownloadLogic.failureMessage(isDownloading: false, snapshot: failed, message: cause)
                == "Download stalled")
    }

    @Test("A feature name inside an update sentence takes no capital")
    func updateWording() {
        let chosen = ModelsUpdateNoticeLogic.notice(modelName: "Cleanup Lite", installedBuild: "Legacy",
                                                    activeFeature: "Cleanup", updateActivates: false)
        #expect(chosen.alternativeTitle == "Use Legacy for cleanup")
        #expect(chosen.message.contains("Your choice for cleanup stays"))
        let activating = ModelsUpdateNoticeLogic.notice(modelName: "Cleanup Lite", installedBuild: "Legacy",
                                                        activeFeature: "Cleanup", updateActivates: true)
        #expect(activating.message.contains("switches cleanup to the new build. Cleanup keeps working"))
    }

    @Test("A locked field stays dim while a panel covers the page")
    func lockedFieldStaysDimUnderAPanel() {
        var page = EnvironmentValues()
        page.isEnabled = false
        page.transcriberCoveredByPanel = ModelsInspectorLayout.coveredByPanel(true, isLocked: false)
        #expect(page.transcriberLooksEnabled)
        page.transcriberCoveredByPanel = ModelsInspectorLayout.coveredByPanel(true, isLocked: true)
        #expect(!page.transcriberLooksEnabled)
    }

    @Test("The pane repeats the row's percent only where no row is on screen and no amount is known")
    func paneLineSaysTheBytesOrNothing() {
        let bytes = ModelsDownloadLogic.summary(modelID: "m", variantID: "m", phase: .downloading,
                                                completedBytes: 180_600_000, totalBytes: 430_000_000)
        #expect(ModelsDownloadLogic.paneLine(bytes) == "181 MB of 430 MB")
        let fractionOnly = ModelsDownloadLogic.summary(modelID: "m", variantID: "m", phase: .downloading, fraction: 0.42)
        #expect(ModelsDownloadLogic.paneLine(fractionOnly) == nil)
        let preparing = ModelsDownloadLogic.summary(modelID: "m", variantID: "m", phase: .preparing, fraction: 0)
        #expect(ModelsDownloadLogic.paneLine(preparing) == "Preparing")
        // The details view of a narrow page has no row beside it to carry the percent.
        #expect(ModelsDownloadLogic.paneLine(fractionOnly, rowOnScreen: false) == "42%")
        #expect(ModelsDownloadLogic.paneLine(bytes, rowOnScreen: false) == "181 MB of 430 MB")
        #expect(ModelsDownloadLogic.paneLine(preparing, rowOnScreen: false) == "Preparing")
    }

    @Test("The details stand beside a list of at least 400, else as a view of their own")
    func narrowDetails() {
        // The pane is a side panel: 284 on a middling page, 30 percent of a wider one, at most 344.
        #expect(!ModelsPageLayout.showsPaneBeside(width: 619 * 1.5, factor: 1.5))
        #expect(ModelsPageLayout.showsPaneBeside(width: 819, factor: 1))
        #expect(!ModelsPageLayout.showsPaneBeside(width: 684, factor: 1))
        #expect(ModelsPageLayout.showsPaneBeside(width: 685, factor: 1))
        #expect(ModelsPageLayout.paneWidth(1100, factor: 1) == 330)
        // Fails when a wide window keeps stretching the list.
        #expect(ModelsPageLayout.listWidth(1920, factor: 1) == CGFloat(1240 - 344 - 1))
        func move(_ command: TranscriberListCommand, open: Bool, query: Bool = false) -> ModelsPageLayout.DetailsMove? {
            ModelsPageLayout.move(for: command, showsDetails: open, hasSelection: true, hasQuery: query)
        }
        #expect(move(.shortcut(.rightArrow), open: false) == .open)
        #expect(move(.shortcut(.leftArrow), open: true) == .close)
        #expect(move(.escape, open: true) == .close)
        #expect(move(.escape, open: false) == nil)
        // Return keeps the main action of the model, and a search keeps its side arrows.
        #expect(move(.activate, open: false) == nil && move(.activate, open: true) == nil)
        #expect(move(.shortcut(.rightArrow), open: false, query: true) == nil)
    }

    @Test("A model not on this Mac reads as a state in plain text, and only a model in use has a dot")
    func notDownloadedReadsAsState() {
        #expect(ModelsListStatus.download.chipLabel == "Not downloaded")
        #expect(ModelsListStatus.active.showsDot && ModelsListStatus.activeUpdate.showsDot)
        #expect(!ModelsListStatus.download.showsDot && !ModelsListStatus.downloaded.showsDot && !ModelsListStatus.update.showsDot)
    }

    @Test("The list groups by category in page order, experimental and unavailable models under their own headings")
    func grouping() {
        let sections = ModelsListLogic.sections(fixture, query: "", scope: nil)
        #expect(sections.map(\.title) == ["Transcription", "Transcription · Experimental", "Unavailable on this Mac",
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

    @Test("The row chip and the Quill model change wear the shared trigger faces")
    func triggersWearTheSharedFaces() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        let list = try String(contentsOf: sources.appendingPathComponent("models-list-layout.swift"), encoding: .utf8)
        let view = try String(contentsOf: sources.appendingPathComponent("models-view.swift"), encoding: .utf8)
        // Fails when the chip loses its hover, open and focus states, or draws as a header filter.
        #expect(list.contains(".transcriberTriggerChrome(.bare)"))
        #expect(view.contains(".transcriberTriggerChrome(.field)"))
        // Fails when the narrow details view forgets that its row is out of sight.
        #expect(view.contains("paneLine(summary, rowOnScreen: !detailsReplaceList)"))
    }

    @Test("Precision fills its column as Language and Output do")
    func precisionTakesTheFieldColumn() throws {
        let view = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/models-view.swift"), encoding: .utf8)
        let start = try #require(view.range(of: "label: \"Precision\""))
        let end = try #require(view.range(of: "{ index in", range: start.upperBound..<view.endIndex))
        // Fails when a fixed width makes the pop-up wider than the column and it passes the pane's inset.
        #expect(!view[start.upperBound..<end.lowerBound].contains("width:"))
    }

    @Test("Command-J and the Ask row go where the Ask button of the Settings bar goes")
    func askTakesOneRoute() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        // Fails when the key printed on the bar's button opens the chat somewhere else than the button.
        for file in ["settings-page.swift", "models-view.swift", "shortcuts-view.swift"] {
            let text = try String(contentsOf: sources.appendingPathComponent(file), encoding: .utf8)
            #expect(text.contains("controller.showMeetingChatIndex()"), "\(file)")
            #expect(!text.contains("showMeetingChatWindow"), "\(file)")
        }
    }

    @Test("A model another page asks for is found in its category, and the request is taken once")
    @MainActor
    func revealsOneModel() throws {
        let whisper = BackendOption.whisperSmall.model
        let rows = [entry(.dictation, .backend("apple"), "Apple Speech"),
                    entry(.dictation, .family(.whisper), "Whisper"),
                    entry(.streaming, .liveCaption, "Parakeet Live"),
                    entry(.postProcessing, .gemma("e2b", forQuill: false), "Gemma 4 E2B"),
                    entry(.quill, .gemma("e2b", forQuill: true), "Gemma 4 E2B")]
        // Fails when a variant finds no row because only its family is listed.
        #expect(ModelsListLogic.revealEntryID(modelID: whisper, category: .dictation, entries: rows) == rows[1].id)
        let live = try #require(ModelsRevealRequest.modelID(for: .parakeetRealtimeEOU))
        #expect(ModelsListLogic.revealEntryID(modelID: live, category: .streaming, entries: rows) == rows[2].id)
        // Fails when a shared download opens in the other category's row.
        #expect(ModelsListLogic.revealEntryID(modelID: "e2b", category: .quill, entries: rows) == rows[4].id)
        #expect(ModelsListLogic.revealEntryID(modelID: "gone", category: .dictation, entries: rows) == nil)
        #expect(ModelsRevealRequest.modelID(for: .nemotron35) == BackendOption.nemotron35Multilingual.model)
        #expect(ModelsRevealRequest.modelID(for: .appleSpeech) == nil)

        let request = ModelsRevealRequest()
        request.ask("e2b", in: .quill)
        #expect(request.take(for: .quill) == "e2b")
        #expect(request.take(for: .quill) == nil)
        request.ask("e2b", in: .quill)
        // Fails when an old request jumps the list on a later visit to another category.
        #expect(request.take(for: .dictation) == nil)
        #expect(request.pending == nil)
    }

    @Test("A Download button says how much it fetches")
    func downloadTitleCarriesTheSize() {
        #expect(ModelsDownloadLogic.buttonTitle("Download", size: "~1.27 GB") == "Download · 1.27 GB")
        #expect(ModelsDownloadLogic.buttonTitle("Download", size: "1 GB") == "Download · 1 GB")
        // Fails when a size without a figure is appended, or when Pause or Resume gains a size.
        #expect(ModelsDownloadLogic.buttonTitle("Download", size: "System managed") == "Download")
        #expect(ModelsDownloadLogic.buttonTitle("Download", size: "") == "Download")
        #expect(ModelsDownloadLogic.buttonTitle("Resume", size: "~1.27 GB") == "Resume")
        let summary = ModelsDownloadLogic.summary(modelID: "m", variantID: "v", phase: .downloading,
                                                  completedBytes: 534_000_000, totalBytes: 1_270_000_000)
        // Literal strings, so a locale comma or a spelled-out zero fails here.
        #expect(summary.transferredText == "534 MB of 1.27 GB")
        let start = ModelsDownloadLogic.summary(modelID: "m", variantID: "v", phase: .downloading,
                                                completedBytes: 0, totalBytes: 1_270_000_000)
        #expect(start.transferredText == "0 MB of 1.27 GB")
        #expect(ModelsDownloadLogic.bytes(-1) == "0 MB")
        #expect(ModelsDownloadLogic.bytes(999_400_000) == "999 MB")
        #expect(ModelsDownloadLogic.bytes(999_600_000) == "1.00 GB")
    }

    @Test("The page's one bar carries the count, Return's action and Set active on Command-Return")
    func publishedBar() {
        let update = ModelsListLogic.sectionBar(count: "6 models · 3 downloaded", primaryLabel: "Update…",
                                                secondaryLabel: "Set active", toast: nil) { _ in }
        #expect(update.title == "Models")
        #expect(update.count == "6 models · 3 downloaded")
        #expect(update.primary?.label == "Update…")
        #expect(update.primary?.shortcut == .returnKey)
        #expect(update.secondary?.shortcut == ModelsShortcuts.setActive)
        #expect(!update.isRecordingKeys)
        let idle = ModelsListLogic.sectionBar(count: "1 model · 1 downloaded", primaryLabel: nil,
                                              secondaryLabel: nil, toast: "Checking for model updates") { _ in }
        #expect(idle.primary == nil && idle.secondary == nil)
        #expect(idle.toast == "Checking for model updates")
    }

    @Test("The bar counts the listed models and the ones on this Mac, or the downloads in flight; the pane names category and place")
    func labels() {
        let idle = fixture.filter { if case .downloading = $0.status { return false } else { return true } }
        #expect(ModelsListLogic.countLabel(idle) == "6 models · 3 downloaded")
        #expect(ModelsListLogic.countLabel(fixture) == "Downloading 1 model")
        let twoInFlight = fixture + [entry(.quill, .gemma("e4b", forQuill: true), "Gemma 4 E4B", status: .downloading(0.1))]
        #expect(ModelsListLogic.countLabel(twoInFlight) == "Downloading 2 models")
        #expect(ModelsListLogic.countLabel([fixture[0]]) == "1 model · 1 downloaded")
        // Under a search or a category the bar never reads as an empty library.
        #expect(ModelsListLogic.countLabel([], of: 26, isFiltered: true) == "0 of 26 models")
        #expect(ModelsListLogic.countLabel([fixture[0]], of: 26, isFiltered: true) == "1 of 26 models")
        #expect(ModelsListLogic.countLabel([fixture[0]], of: 26) == "1 model · 1 downloaded")
        #expect(ModelsListLogic.paneSubtitle(fixture[2]) == "Alibaba · Transcription · experimental · on this Mac")
        let apple = entry(.streaming, .liveBackend(BackendOption.appleSpeechAnalyzer.model), "Apple Speech")
        #expect(ModelsListLogic.paneSubtitle(apple) == "Apple · Live meetings · built into macOS")
        #expect(ModelsListLogic.paneSubtitle(apple, showsRecommended: true)
                == "Apple · Live meetings · built into macOS · Recommended")
        #expect(ModelsListLogic.paneSubtitleFacts(apple, showsRecommended: true)
                == ["Apple", "Live meetings", "built into macOS", "Recommended"])
        #expect(ModelsGlyph.initials("Parakeet TDT 0.6B") == "PT")
        #expect(ModelsGlyph.initials("Whisper") == "WH")
        #expect(ModelsGlyph.initials("0.6B") == "?")
    }

    @Test("A line of facts breaks before where the audio goes where that fits, else at the latest cut")
    func factCuts() {
        let facts = ["Apple", "Live meetings", "built into macOS", "Recommended"]
        #expect(ModelsListLogic.factCuts(facts, preferring: "built into macOS") == [2, 3, 1])
        #expect(ModelsListLogic.factCuts(facts) == [3, 2, 1])
        // Nothing stands before the first fact, so no break can go there.
        #expect(ModelsListLogic.factCuts(facts, preferring: "Apple") == [3, 2, 1])
        #expect(ModelsListLogic.factCuts(["Apple"]).isEmpty)
        #expect(ModelsListLogic.panePlace(fixture[2]) == "on this Mac")
        // Each word of the category is a fact, so a break between them leaves no dot either.
        #expect(ModelsListLogic.paneSubtitleFacts(fixture[2]) == ["Alibaba", "Transcription", "experimental", "on this Mac"])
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

    @Test("A download locks every chip of its model, and Precision still names what unlocks")
    func downloadLocksChips() {
        let model = entry(.family(.bodhanCore), status: .downloading(0.4), option: .bodhanCore)
        var context = ModelsRowChipResolver.Context()
        context.settings["bodhan_language"] = languageState("hi", [("hi", "Hindi"), ("en", "English")])
        context.selectedBodhanModel = BodhanModel.coreInt8.rawValue
        context.isDownloading = true
        let chips = ModelsRowChipResolver.chips(for: model, option: .bodhanCore, context: context)
        #expect(chips.count == 2)
        #expect(chips.allSatisfy { !$0.isEnabled })
        #expect(chips.first?.disabledReason == ModelsRowChipResolver.downloadLockNote)
        #expect(chips.last?.disabledReason == ModelsPrecisionPolicy.lockReason(precision: 8, isLocked: true))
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
        #expect(ModelsListRowLayout.rowHeight == 36)
        #expect(TranscriberListMetrics.rowHeight == 36)
    }

    @Test("A heading keeps exactly the room its first row is drawn at")
    func headingRoom() {
        func height(_ kind: ModelsListEntry.Kind, _ title: String, makerWidth: CGFloat?,
                    nameWidth: CGFloat? = nil) -> CGFloat {
            let entry = ModelsListEntry(category: .dictation, kind: kind, title: title, size: "~450 MB",
                                        logo: nil, summary: "", status: .download)
            return ModelsListRowLayout.drawnHeight(entry, makerWidth: makerWidth, nameWidth: nameWidth)
        }
        // With the company in its own column the row has one line, so more room would drop the heading.
        #expect(height(.family(.parakeet), "Parakeet", makerWidth: 80) == rem(TranscriberListMetrics.rowHeight))
        #expect(height(.family(.parakeet), "Parakeet", makerWidth: nil) == rem(TranscriberListMetrics.avatarRowHeight))
        // A name on two lines over its company is a third line, past the height of two.
        #expect(height(.family(.bodhanCore), "Bodhan Core", makerWidth: nil, nameWidth: 1)
                > rem(TranscriberListMetrics.avatarRowHeight))
    }

    @Test("A move up shows the row before the target, so the cue over the list never covers it")
    func revealClearsTheCue() {
        let order = ["a", "b", "c", "d"]
        typealias Reveal = ModelsListLogic.Reveal
        #expect(ModelsListLogic.reveal("b", from: "c", in: order) == Reveal(id: "a", anchor: nil))
        #expect(ModelsListLogic.reveal("d", from: "c", in: order) == Reveal(id: "d", anchor: nil))
        // At rest nothing says which way, and the first row rests the list at its top.
        #expect(ModelsListLogic.reveal("c", from: nil, in: order) == Reveal(id: "c", anchor: nil))
        #expect(ModelsListLogic.reveal("a", from: "b", in: order) == Reveal(id: "a", anchor: .center))
        // Back from below the list to the row it left.
        #expect(ModelsListLogic.reveal("d", from: "d", in: order) == Reveal(id: "c", anchor: nil))
    }

    @Test("A hosted pane says where the audio goes once, and each action group hides on its own")
    func paneSaysAudioOnceAndKeepsFittingActions() throws {
        let view = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/models-view.swift"), encoding: .utf8)
        let card = try #require(view.range(of: "private func hostedCard"))
        let cardEnd = try #require(view.range(of: "private func dictationCard", range: card.upperBound..<view.endIndex))
        #expect(!view[card.upperBound..<cardEnd.lowerBound].contains("sendsAudio"))
        let groups = try #require(view.range(of: "private func inspectorActionGroups"))
        let groupsEnd = try #require(view.range(of: "private func inspectorField", range: groups.upperBound..<view.endIndex))
        let body = view[groups.upperBound..<groupsEnd.lowerBound]
        let wholeRow = try #require(body.range(of: ".modifier(SidebarWholeRow())"))
        let outerInset = try #require(body.range(of: ".padding(.top, TranscriberTheme.spacing4)"))
        // Fails when one wrapper around every group lets a cut Delete hide Update as well.
        #expect(wholeRow.lowerBound < outerInset.lowerBound)
        #expect(body.components(separatedBy: "SidebarWholeRow").count == 2)
    }

    @Test("The status column measures its widest word as the row draws it")
    func widestStatusLabelFitsTheMeasuredColumn() {
        let statuses: [ModelsListStatus] = [
            .active, .update, .activeUpdate, .downloading(0.42), .downloaded,
            .available, .download, .paused, .failed, .incompatible, .unavailable, .notConnected, .connected, .inUse,
        ]
        // Plain words from the heading's line, in the floored face. The dot hangs outside the
        // column, so the word of the model in use starts where every other word does.
        let widest = statuses.map { TranscriberListColumn.tabularWidth($0.chipLabel) }.max() ?? 0
        #expect(ModelsListRowLayout.statusColumnWidth == widest)
        // A narrow list wraps a two word state, so its column is narrower and the name keeps more.
        #expect(ModelsListRowLayout.narrowStatusColumnWidth < ModelsListRowLayout.statusColumnWidth)
    }

    @Test("A narrow name breaks between words and never inside one")
    func narrowNameKeepsWholeWords() {
        // Ten points a character, so the expected lines can be read off the names.
        let measure: (String) -> CGFloat = { CGFloat($0.count) * 10 }
        #expect(ModelsNameLayout.lines("Bodhan Core", width: 200, measure: measure) == ["Bodhan Core"])
        #expect(ModelsNameLayout.lines("Bodhan Core", width: 70, measure: measure) == ["Bodhan", "Core"])
        #expect(ModelsNameLayout.lines("Pro Cleanup Lite Max", width: 120, measure: measure)
                == ["Pro Cleanup", "Lite Max"])
        // A word wider than the column keeps its own line, which ends in an ellipsis.
        #expect(ModelsNameLayout.lines("Cohere Transcribe", width: 70, measure: measure) == ["Cohere", "Transcribe"])
        #expect(ModelsNameLayout.lines("Transcribe", width: 70, measure: measure) == ["Transcribe"])
        #expect(ModelsNameLayout.wordsFit("Bodhan Core", width: 60, measure: measure))
        #expect(!ModelsNameLayout.wordsFit("Cohere Transcribe", width: 70, measure: measure))
    }

    @Test("The name column takes the room of a mark column that leaves")
    func nameColumnGainsTheMarkColumn() {
        func width(mark: CGFloat?) -> CGFloat {
            ModelsNameLayout.columnWidth(listWidth: 400, markWidth: mark, size: "~1.27 GB",
                                         showsRecommended: false, hasChips: false, hasCaret: true)
        }
        #expect(abs(width(mark: nil) - width(mark: 24) - (24 + TranscriberTheme.spacing6)) < 0.001)
    }

    @Test("A letter mark grows with its letters and the list keeps one mark column")
    func letterMarksAreNeverCut() {
        let font = AppFonts.semibold(TranscriberTheme.textSize(11))
        for letters in ["ME", "QW", "MM"] {
            let text = (letters as NSString).size(withAttributes: [.font: font]).width
            #expect(ModelsGlyph.letterMarkWidth(letters, size: ModelsGlyph.listSize) > text)
        }
        let entries = ["Med Engine", "Quick Words"].enumerated().map { index, title in
            ModelsListEntry(category: .dictation, kind: .backend("model-\(index)"), title: title,
                            size: "~1 GB", logo: nil, summary: "Synthetic model", status: .download)
        }
        let widest = entries.map {
            ModelsGlyph.letterMarkWidth(ModelsGlyph.initials($0.title), size: ModelsGlyph.listSize)
        }.max()
        #expect(ModelsListRowLayout.markColumnWidth(entries) == widest)
        #expect(ModelsListRowLayout.markColumnWidth([]) == rem(ModelsGlyph.listSize))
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

    @Test("While its model downloads, every chip of a row is locked with the same note")
    func downloadLocksEveryChip() {
        var context = ModelsRowChipResolver.Context()
        context.settings["qwen_language"] = languageState("hi")
        context.isDownloading = true
        let chips = ModelsRowChipResolver.chips(for: qwenEntry(), context: context)
        #expect(!chips.isEmpty)
        #expect(chips.allSatisfy { !$0.isEnabled && $0.disabledReason == ModelsRowChipResolver.downloadLockNote })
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
                == "Bodhan Core Lite isn't on this Mac yet. Download it now (1.27 GB)?")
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
        #expect(label == "Active, Bodhan Core, Bodhan AI, 2.46 GB")
        #expect(!label.contains("Hindi") && !label.contains("Lite"))
        #expect(chips.map(\.title) == ["Language", "Precision"])
        #expect(chips.map(\.value) == ["Hindi", "Lite"])
        let update = ModelsListEntry(category: .dictation, kind: .family(.bodhanCore), title: "Bodhan Core",
                                     size: "~2.46 GB", logo: nil, summary: "Synthetic model", status: .activeUpdate)
        #expect(ModelsListAccessibility.rowLabel(entry: update) == "Active, update available, Bodhan Core, Bodhan AI, 2.46 GB")
    }
}
