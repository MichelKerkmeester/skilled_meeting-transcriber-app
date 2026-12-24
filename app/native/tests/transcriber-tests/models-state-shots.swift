// ───────────────────────────────────────────────────────────────
// MODULE: Models State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of Models, Shortcuts and About, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import SwiftUI
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum ModelsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    /// The operator's window, a low one, a wide one and the narrowest.
    private static let usual = NSSize(width: 1225, height: 800)
    private static let low = NSSize(width: 1410, height: 690)
    private static let wide = NSSize(width: 1920, height: 1000)
    private static let small = NSSize(width: 520, height: 600)

    static func screens() -> [Shot] { shortcuts + models + hostedModels + about }

    static func components() -> [Shot] {
        [
            .init(name: "shortcut-recorder-states", state: "The recorder of a global key at rest, off with full ink, listening, with two and with five modifiers held, saving, cleared with Delete and so off with its keys kept, with the keyboard ring, and a clash with its sentence under the row", fitWidth: 860, view: { _ in
                AnyView(recorder.padding(TranscriberTheme.spacing20)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase))
            }),
            .init(name: "model-menu-companies", state: "The final transcript menu of a meeting: every model names its company on its second line, before its state", fitWidth: MeetingModelControlMetrics.panelWidth + 40, view: { _ in
                AnyView(companyMenu.padding(TranscriberTheme.spacing20)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase))
            }),
        ]
    }

    // MARK: - 1. SHOT BUILDERS

    /// A nil zoom follows the run, so the same shot draws at 100 and at 150 percent.
    private static func window(_ name: String, _ state: String, size: NSSize = usual, zoom: TranscriberZoomStep? = nil,
                               preview: ModelsRenderPreview = ModelsRenderPreview(),
                               prepare: @escaping (Fixture) -> Void) -> Shot {
        .init(name: name, state: state, size: size, zoom: zoom, prepare: prepare,
              view: { AnyView($0.dashboard.environment(\.modelsRenderPreview, preview)) }, canvas: .window)
    }

    // MARK: - 2. SHORTCUTS

    private static var shortcuts: [Shot] {
        [
            window("22-shortcuts-wide", "Shortcuts in a wide window: the table stops growing and stands in the middle", size: wide) {
                $0.show(.shortcuts)
            },
            window("22-shortcuts-small", "Shortcuts in the narrowest window: the scope under the action, the keys in one column and the switches at the right", size: small) {
                $0.show(.shortcuts)
            },
            window("22e-shortcuts-conflicts", "Shortcuts with a menu key selected with Replace shortcut, Spotlight's key and another global key, each with its whole sentence under the row", prepare: conflicts),
            window("22e-shortcuts-conflicts-small", "The three clashes in the narrowest window, every sentence whole", size: small, prepare: conflicts),
            window("22f-shortcuts-recording-none", "The dictation key recording with nothing held: Press keys beside the coral dot") {
                $0.shortcutsPreview = ShortcutsRenderPreview(selection: "global-dictation", recording: .dictation)
                $0.show(.shortcuts)
            },
            window("22g-shortcuts-recording-five", "The dictation key recording with five modifiers held, in one cap that leaves the Scope column free") {
                $0.shortcutsPreview = ShortcutsRenderPreview(selection: "global-dictation", recording: .dictation,
                                                             held: [.function, .control, .option, .shift, .command])
                $0.show(.shortcuts)
            },
            window("22h-shortcuts-saving", "The dictation key while its new keys are saved") {
                $0.shortcutsPreview = ShortcutsRenderPreview(selection: "global-dictation", saving: .dictation)
                $0.show(.shortcuts)
            },
            blocked("22i-shortcuts-blocked", "Shortcuts with microphone access missing, all keys on: each reason whole with Review access and its switch",
                    missing: .microphone),
            blocked("22i-shortcuts-blocked-100", "The blocked keys with Accessibility access missing, where the reason takes a line of its own when it does not fit",
                    missing: .accessibility),
            blocked("22i-shortcuts-blocked-low", "The blocked keys with Input Monitoring access missing in a low window", size: low,
                    missing: .inputMonitoring),
            blocked("22i-shortcuts-blocked-small", "The blocked keys without any access in the narrowest window", size: small, missing: .all),
            window("22j-shortcuts-no-match", "Shortcuts with a search that finds nothing: one block with Clear search and no column headings") {
                $0.shortcutsPreview = ShortcutsRenderPreview(query: "zzqx")
                $0.show(.shortcuts)
            },
            window("22k-shortcuts-row-hover", "Shortcuts with one row under the pointer beside the selected row, each on its own plate") {
                $0.shortcutsPreview = ShortcutsRenderPreview(selection: "global-dictation", hover: "global-\(ShortcutAssignment.meetingRecording.rawValue)")
                $0.show(.shortcuts)
            },
        ]
    }

    private static func conflicts(_ fixture: Fixture) {
        fixture.controller.updateConfig {
            $0.enableMeetingRecordingHotkey = true
            $0.enableQuilMode = true
            $0.enableComputerUseHotkey = true
            // Command-N belongs to Start meeting, Command-Space to Spotlight, and Quill and
            // Computer use overlap.
            $0.meetingRecordingHotkey = .combination(modifiers: [.command], keyCode: 45)
            $0.dictationHotkey = .combination(modifiers: [.command], keyCode: 49)
            $0.quilHotkey = .combination(modifiers: [.control, .option], keyCode: 15)
            $0.computerUseHotkey = .combination(modifiers: [.control, .option], keyCode: 15)
        }
        fixture.shortcutsPreview = ShortcutsRenderPreview(selection: "global-\(ShortcutAssignment.meetingRecording.rawValue)")
        fixture.show(.shortcuts)
    }

    /// One blocked kind per picture: the snapshot denies the named grant and holds the rest, so
    /// each row names the access it actually misses.
    private static func blocked(_ name: String, _ state: String, size: NSSize = usual, zoom: TranscriberZoomStep? = nil,
                                missing: BlockedGrant = .all) -> Shot {
        window(name, state, size: size, zoom: zoom) { fixture in
            fixture.controller.updateConfig {
                $0.enableMeetingRecordingHotkey = true
                $0.enableQuilMode = true
                $0.enableComputerUseHotkey = true
            }
            fixture.show(.shortcuts)
        }
        // After the page has read this Mac's own permissions.
        .opening { fixture, _ in
            fixture.appState.interactionPermissionSnapshot = missing.snapshot
        }
    }

    /// The grant a blocked picture denies, with the snapshot that denies only it.
    private enum BlockedGrant {
        case microphone, accessibility, inputMonitoring, all

        var snapshot: InteractionPermissionSnapshot {
            switch self {
            case .microphone:
                return InteractionPermissionSnapshot(microphone: false, accessibility: true,
                                                     inputMonitoring: true, screenRecording: true)
            case .accessibility:
                return InteractionPermissionSnapshot(microphone: true, accessibility: false,
                                                     inputMonitoring: true, screenRecording: true)
            case .inputMonitoring:
                return InteractionPermissionSnapshot(microphone: true, accessibility: true,
                                                     inputMonitoring: false, screenRecording: true)
            case .all:
                return InteractionPermissionSnapshot(microphone: false, accessibility: false,
                                                     inputMonitoring: false, screenRecording: false)
            }
        }
    }

    // MARK: - 3. MODELS

    private static var models: [Shot] {
        [
            window("31-models-wide", "Models in a wide window: the list and its details stop growing and stand in the middle", size: wide) {
                $0.showModels(.dictation, selecting: .family(.parakeet))
            },
            window("31-models-narrow", "Models at 150 percent: the list over the whole width, every name and size whole, and a caret at each row that opens its details") {
                $0.showModels(.dictation, selecting: .family(.bodhanCore))
            },
            window("31-models-small", "Models in the narrowest window", size: small) {
                $0.showModels(.dictation, selecting: .family(.bodhanCore))
            },
            window("31o-models-details", "The details of a model as their own view, with All models above them", preview: ModelsRenderPreview(showsDetails: true)) {
                $0.showModels(.dictation, selecting: .family(.whisper))
            },
            window("31o-models-details-small", "The details as their own view in the narrowest window", size: small,
                   preview: ModelsRenderPreview(showsDetails: true)) {
                $0.showModels(.dictation, selecting: .family(.whisper))
            },
            download("31b-models-downloading-bytes", "A download with its bytes: the percent in the row, the bar, how much has arrived and one quiet line of facts", phase: .downloading),
            download("31b2-models-downloading-fraction", "A download known only as a fraction: the bar, the percent in the row, and under the bar too where the details stand alone",
                     phase: .downloading, totalBytes: nil),
            download("31m-models-paused", "A paused download: Paused in the row and the details, Resume download in the bar and on the button", phase: .paused,
                     message: "Paused. Resume to finish downloading."),
            // The details are asked for, so the sentence and Retry download also show where the page
            // is too narrow for a pane beside the list.
            download("31n-models-failed", "A download that stopped for lack of space: the notice under the pane's name says the cause and the step, over Retry download", phase: .failed,
                     message: "Not enough disk space (need 3400000000 bytes, have 1200000000)"),
            window("31p-models-no-match", "Models with a search without a match in one category: Clear search and Show all categories in one block",
                   preview: ModelsRenderPreview(query: "zzqx", scope: .dictation)) {
                $0.showModels(.dictation)
            },
        ]
    }

    private static func download(_ name: String, _ state: String, phase: ModelDownloadPhase,
                                 message: String? = nil, totalBytes: Int64? = 430_000_000) -> Shot {
        window(name, state, preview: ModelsRenderPreview(showsDetails: true)) { fixture in
            fixture.showModels(.streaming, selecting: .liveCaption)
            // The seeded scan reports the live-caption model as downloaded. A stopped phase needs
            // a scan that does not, so the reconcile on appear keeps the seeded phase.
            let seeded = fixture.controller.settingsAvailabilityScan
            fixture.controller.settingsAvailabilityScan = { path in
                var snapshot = seeded(path)
                snapshot.liveCaptionIDs.remove(MeetingLiveCaptionBackend.parakeetRealtimeEOU.rawValue)
                return snapshot
            }
            let library = fixture.appState.modelLibrary
            let id = MeetingLiveCaptionModelStore.modelID
            library.isLiveCaptionModelDownloaded = false
            library.isDownloadingLiveCaptionModel = phase == .downloading
            library.liveCaptionDownloadProgress = 0.42
            library.downloadMessages[id] = message
            library.downloadSnapshots[id] = ModelDownloadProgress(
                modelID: id, phase: phase, currentFile: "encoder/weights.bin",
                completedBytes: 180_600_000, totalBytes: totalBytes,
                currentFileCompletedBytes: 100_000_000, currentFileTotalBytes: 300_000_000,
                bytesPerSecond: phase == .downloading ? 12_400_000 : 0,
                estimatedSecondsRemaining: phase == .downloading ? 20 : nil, retryCount: 0,
                completedFileCount: 2, totalFileCount: 5, message: message)
        }
    }

    // MARK: - 3A. HOSTED MODELS

    /// The search keeps both Mistral rows on screen, beside the details of the file model.
    private static func hosted(_ name: String, _ state: String, prepare: @escaping (Fixture) -> Void) -> Shot {
        window(name, state, preview: ModelsRenderPreview(query: "voxtral")) { fixture in
            prepare(fixture)
            fixture.showModels(.dictation)
        }
    }

    private static var hostedModels: [Shot] {
        [
            hosted("31q-models-mistral-not-connected", "The Mistral models without a key: Not connected, Sends audio to Mistral under each name and Connect") { _ in },
            hosted("31r-models-mistral-connected", "The Mistral models with a key and no use of them: Connected and Use") {
                connectMistral($0)
            },
            hosted("31s-models-mistral-in-use", "The Mistral models in use for final transcripts and live text: Active with its dot, never counted as downloaded") {
                connectMistral($0)
                $0.controller.updateConfig {
                    $0.meetingFinalHostedModel = MeetingFinalModel.mistralID
                    $0.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.mistralRealtime.rawValue
                    $0.enableLiveStreamingPartials = true
                }
            },
        ]
    }

    private static func connectMistral(_ fixture: Fixture) {
        fixture.controller.updateConfig {
            $0.mistralAPIKey = "synthetic-key-for-pictures"
            $0.mistralAudioConsent = true
        }
    }

    private static var companyMenu: some View {
        let menu = MeetingModelMenu(
            scope: .standard, final: .local(.parakeetMultilingual), live: .off,
            defaultFinal: .local(.parakeetMultilingual), defaultLive: .off,
            finalOptions: MeetingModelCatalog.finalOptions(
                compatible: [.parakeetUnified, .parakeetMultilingual, .whisperSmall, .voxtralMini, .graniteSpeech41],
                isDownloaded: { [.parakeetUnified, .parakeetMultilingual].contains($0) }, mistral: .ready,
                languages: []),
            liveOptions: [])
        return TranscriberActionPanel(pageTitle: MeetingModelCopy.finalTitle,
                                      sections: menu.finalSections(prefix: "companies") { _ in }, selectedID: nil,
                                      query: .constant(""), placeholder: "Search models…",
                                      width: MeetingModelControlMetrics.panelWidth, onRun: { _ in })
    }

    // MARK: - 4. ABOUT

    private static var about: [Shot] {
        [
            window("23-about-low", "About in a low window at 150 percent", size: low) { $0.show(.about) },
            window("23-about-narrow", "About in a narrow, tall window", size: NSSize(width: 740, height: 900)) { $0.show(.about) },
            version("23-about-downloaded", "About with an update ready to install: one title, one line and Open updater once", .downloaded(version: "9.9.9")),
            version("23-about-checking", "About while it looks for an update", .checking),
            version("23-about-failed", "About after an update check failed, with the way to try again", .failed(message: "The update feed could not be read.")),
            version("23-about-disabled", "About with updates disabled and a long reason", .disabled(
                message: "This copy was built on this Mac and is not signed for updates. Install a released version to receive them.")),
            notices("23-about-notices-jump", "The notices with the jump menu open under its button and the open section checked",
                    AboutNoticesView(focus: .thirdParty, showsJumpMenu: true)),
            // The plain third-party list has no name here: the screen catalog draws that state
            // from View notices, and two names for one capture would repeat the same bytes.
        ]
    }

    private static func version(_ name: String, _ state: String, _ status: SparkleUpdateStatus) -> Shot {
        window(name, state) { fixture in
            fixture.appState.sparkleUpdateStatus = status
            fixture.show(.about)
        }
    }

    private static func notices(_ name: String, _ state: String, _ sheet: AboutNoticesView) -> Shot {
        .init(name: name, state: state, fitWidth: AboutNoticesLayout.sheetWidth, view: { _ in
            AnyView(sheet.background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet)
    }

    // MARK: - 5. RECORDER

    private static var recorder: some View {
        VStack(alignment: .leading, spacing: 0) {
            row("Rest")
            row("Off", isOn: false)
            row("Listening", .recording(held: []))
            row("Two held", .recording(held: [.control, .option]))
            row("Five held", .recording(held: [.function, .control, .option, .shift, .command]))
            row("Saving", .saving)
            // Delete while it listens turns a global key off and keeps its keys.
            row("Cleared", isOn: false)
            row("Keyboard ring").environment(\.transcriberForcedInteractionState, .focused)
            row("Clash", note: "Conflicts with Hold to dictate", detail: ShortcutsRowDetail(
                text: "⌃⌥R clashes with the keys of “Hold to dictate”. Record other keys for one of them.", isWarning: true))
        }
    }

    private static func row(_ title: String, _ state: ShortcutRecorderCell.CellState = .idle, isOn: Bool = true,
                            note: String? = nil, detail: ShortcutsRowDetail? = nil) -> some View {
        ShortcutsTableRow(title: title, scope: ShortcutsScope.global, availability: isOn ? "On" : "Off",
                          availabilityKind: isOn ? .on : .off, isSelected: false, note: note, detail: detail,
                          onSelect: {}, onActivate: {}) {
            ShortcutRecorderCell(capText: "⌃⌥R", state: state, isEnabled: isOn, accessibilityName: title, onPress: {})
        }
    }
}
