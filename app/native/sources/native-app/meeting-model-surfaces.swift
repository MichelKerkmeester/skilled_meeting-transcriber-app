// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Surfaces
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Where the model control sits: the live meeting page, the floating transcript, an event and
// the meetings overview. Each surface adds one view and nothing about models itself.
// MARK: - 1. IMPORTS
import AVFoundation
import SwiftUI
import TranscriberCore

// MARK: - 2. MENUS FROM APP STATE
@MainActor
extension TranscriberController {
    /// The list for the running meeting, nil when nothing records.
    var activeMeetingModelMenu: MeetingModelMenu? {
        guard let active = appState.meetingModels.active else { return nil }
        var menu = baseMeetingModelMenu(
            scope: .activeMeeting,
            final: displayedFinal(active.final, picked: meetingModels.finalSource != .standard, live: active.live),
            live: active.live, hasOwnChoice: true
        )
        menu.onFinal = { [weak self] in self?.chooseFinalModelForActiveMeeting($0) }
        menu.onLive = { [weak self] in self?.chooseLiveModelForActiveMeeting($0) }
        return menu
    }

    /// The list for a meeting that has not started. The choice is stored for that meeting only.
    func meetingModelMenu(for target: MeetingModelChoiceTarget) -> MeetingModelMenu {
        let stored = appState.config.meetingModelChoices.choice(for: target)
        let live = stored?.liveID.flatMap { MeetingLiveModel(id: $0) } ?? config.defaultMeetingLiveModel
        let picked = stored?.finalID.flatMap { MeetingFinalModel(id: $0) }
        var menu = baseMeetingModelMenu(
            scope: target == .nextMeeting ? .nextMeeting : .upcomingEvent,
            final: displayedFinal(picked ?? defaultFinalModel, picked: picked != nil, live: live),
            live: live, hasOwnChoice: stored?.isEmpty == false
        )
        func store(_ change: (inout MeetingModelChoice) -> Void) {
            // Read under the copy that is listed now, or a pick on one side would drop the other side.
            let target = listedTarget(target)
            var choice = config.meetingModelChoices.choice(for: target) ?? MeetingModelChoice()
            change(&choice)
            storeMeetingModelChoice(choice, for: target)
        }
        menu.onFinal = { model in store { $0.finalID = model.id } }
        menu.onLive = { model in store { $0.liveID = model.id } }
        menu.onUseDefault = { [weak self] in self?.storeMeetingModelChoice(nil, for: target) }
        return menu
    }

    /// The list that changes the default itself.
    var defaultMeetingModelMenu: MeetingModelMenu {
        var menu = baseMeetingModelMenu(scope: .standard, final: displayedDefaultFinal,
                                        live: config.defaultMeetingLiveModel, hasOwnChoice: false)
        menu.onFinal = { [weak self] in self?.setDefaultFinalModel($0) }
        menu.onLive = { [weak self] in self?.setDefaultLiveModel($0) }
        return menu
    }

    /// The list for Re-transcribe, marked at the model that made the current transcript.
    func retranscribeModelMenu(for meeting: MeetingRecord) -> MeetingModelMenu {
        let made = MeetingFinalModel.models(forStoredIDs: meeting.transcriptionModel).last
        return baseMeetingModelMenu(scope: .standard, final: made ?? displayedDefaultFinal,
                                    live: config.defaultMeetingLiveModel, hasOwnChoice: false)
    }

    /// The warning before Re-transcribe when the saved recording does not cover the meeting.
    func retranscriptionWarning(for meeting: MeetingRecord) -> String? {
        guard let path = meeting.savedRecordingPath,
              let file = try? AVAudioFile(forReading: URL(fileURLWithPath: path)) else { return nil }
        return MeetingModelCopy.shortRecording(Double(file.length) / file.fileFormat.sampleRate, meeting: meeting.durationSeconds)
    }

    private var displayedDefaultFinal: MeetingFinalModel {
        displayedFinal(defaultFinalModel, picked: false, live: config.defaultMeetingLiveModel)
    }

    /// A live model that also writes the finished text is the final model, unless one was picked.
    private func displayedFinal(_ final: MeetingFinalModel, picked: Bool, live: MeetingLiveModel) -> MeetingFinalModel {
        guard !picked, !final.isHosted, let unified = live.unifiedFinalModel else { return final }
        return unified
    }

    private func baseMeetingModelMenu(scope: MeetingModelMenu.Scope, final: MeetingFinalModel, live: MeetingLiveModel,
                                      hasOwnChoice: Bool) -> MeetingModelMenu {
        let facts = appState.settingsModelAvailability
        let library = appState.modelLibrary
        let languages = config.mistralLanguageCodes
        let writer = meetingCapture == nil ? selectedMeetingTranscriptionBackend
            : (meetingModels.recordingBackend ?? selectedMeetingTranscriptionBackend)
        var menu = MeetingModelMenu(
            scope: scope, final: final, live: live, hasOwnChoice: hasOwnChoice,
            defaultFinal: displayedDefaultFinal, defaultLive: config.defaultMeetingLiveModel,
            finalOptions: MeetingModelCatalog.finalOptions(
                compatible: BackendOption.compatibleOptions(), isDownloaded: facts.contains, mistral: mistralAvailability,
                languages: languages,
                downloadShare: { library.downloadingModels.contains($0.model) ? library.downloadProgress[$0.model] ?? 0 : nil }
            ),
            liveOptions: MeetingModelCatalog.liveOptions(
                availableIDs: facts.liveCaptionIDs,
                finalModelHasPreview: writer.supportsBufferedLiveTranscription && facts.contains(writer),
                mistral: mistralAvailability, languages: languages
            )
        )
        menu.needsConsent = !config.mistralAudioConsent
        menu.onConsent = { [weak self] in self?.giveMistralConsent() }
        menu.onConnect = { [weak self] in
            self?.openHistoryWindow()
            self?.showMistralConnection()
        }
        menu.onDownload = { [weak self] in self?.downloadMeetingModel($0) }
        menu.onDownloadLive = { [weak self] in
            self?.openHistoryWindow()
            self?.showModels(category: .streaming)
        }
        menu.onMakeDefault = { [weak self] in
            guard let self else { return }
            self.setDefaultLiveModel(live)
            if live.unifiedFinalModel != final {
                self.setDefaultFinalModel(final)
            } else if self.defaultFinalModel.isHosted {
                // The live model writes the final text as well, so only the hosted default goes.
                self.setDefaultFinalModel(.local(self.selectedMeetingTranscriptionBackend))
            }
        }
        return menu
    }
}

// MARK: - 3. LIVE MEETING PAGE
/// The line under the recording bar. The meeting page has the control in its date line, so there
/// the line is only there to say that audio leaves this Mac or that another model took over.
/// Elsewhere the control stands here.
struct MeetingModelStrip: View {
    let menu: MeetingModelMenu
    var note: String?
    var showsControl = true

    static let chooseTitle = "Choose model"

    private var words: String? { note ?? menu.privacyLine }

    var body: some View {
        if showsControl || words != nil {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing12) {
                    if showsControl { control }
                    if let words { line(words).fixedSize() }
                    if note != nil { chooseModel }
                    Spacer(minLength: 0)
                }
                // The words go under the control when they do not fit beside it, and are never cut.
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    if showsControl { control }
                    if let words { line(words).fixedSize(horizontal: false, vertical: true) }
                    if note != nil { chooseModel }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .transcriberPageGutter()
            .padding(.vertical, TranscriberTheme.spacing6)
            .overlay(alignment: .bottom) {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
        }
    }

    private var control: some View {
        MeetingModelControl(itemID: "meeting.models.live", final: menu.final, live: menu.live, sections: menu.sections)
    }

    /// The way on after a model was replaced. It opens the list of the control.
    private var chooseModel: some View {
        TranscriberMenuTrigger(itemID: "meeting.models.choose", title: Self.chooseTitle, sections: menu.sections,
                               keepsSectionTitles: true, placeholder: "Search models…",
                               width: MeetingModelControlMetrics.panelWidth, queryLabel: "Search models",
                               emptyMessage: "No matching models", variant: .listWithField, kind: .secondary) {
            TranscriberButtonLabel(Self.chooseTitle, size: .regular)
        }
        .fixedSize()
    }

    private func line(_ words: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing6) {
            if note != nil {
                TranscriberIcon(.info, size: TranscriberTheme.glyphSmall).accessibilityHidden(true)
            }
            Text(words).font(TranscriberTheme.caption())
        }
        .foregroundStyle(note == nil ? TranscriberTheme.textTertiary : TranscriberTheme.warningText)
        .accessibilityElement(children: .combine)
    }
}

/// The strip for the meeting that records now, and nothing for any other page.
struct ActiveMeetingModelStrip: View {
    let meetingID: Int64
    let controller: TranscriberController
    let appState: AppState
    var showsControl = true

    var body: some View {
        if appState.meetingModels.active?.meetingID == meetingID, let menu = controller.activeMeetingModelMenu {
            MeetingModelStrip(menu: menu, note: appState.meetingModels.note(for: meetingID), showsControl: showsControl)
        }
    }
}

// MARK: - 4. FLOATING TRANSCRIPT
/// What the floating transcript needs to show the control without knowing the controller.
struct FloatingMeetingModels {
    let menu: MeetingModelMenu
    var note: String?
}

struct FloatingMeetingModelRow: View {
    let models: FloatingMeetingModels
    /// Called with the presented request's id when the list opens, so the transcript can tell its
    /// own menu from any other menu the app shows.
    var onPresent: (UUID) -> Void = { _ in }
    /// Called when the list closes, because the pointer may be outside the transcript by then.
    var onClose: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing4) {
            MeetingModelControl(itemID: "meeting.models.floating", final: models.menu.final, live: models.menu.live,
                                sections: models.menu.sections, onClose: onClose, onPresent: onPresent)
            if let note = models.note {
                Text(note)
                    .font(TranscriberTheme.fixed.caption())
                    .foregroundStyle(TranscriberTheme.warningText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, TranscriberTheme.fixed.spacing16)
        .padding(.vertical, TranscriberTheme.fixed.spacing6)
        // The transcript scrolls under this row, so an edge keeps a cut line from touching it.
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.surfaceBorder).frame(height: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - 5. BEFORE A MEETING
/// The control in the overview and beside Start meeting. The list opens on what the control names:
/// the default for new meetings, or the choice made for the next one, with the other below it.
struct MeetingStartModelControl: View {
    let next: MeetingModelMenu
    let standard: MeetingModelMenu
    var size: MeetingModelControl.Size = .compact

    var body: some View {
        MeetingModelControl(itemID: "meetings.models.start", final: next.final, live: next.live,
                            sections: next.hasOwnChoice ? next.sections + standard.sections : standard.sections + next.sections,
                            size: size,
                            prefix: next.hasOwnChoice ? "Next" : "Default")
    }
}

// MARK: - 6. AFTER A MEETING
extension MeetingFinalModel {
    /// The models behind a stored value, which joins several with commas when the model changed
    /// during the meeting.
    static func models(forStoredIDs ids: String?) -> [MeetingFinalModel] {
        (ids ?? "").split(separator: ",").compactMap { MeetingFinalModel(id: String($0)) }
    }

    /// "Parakeet v3, Voxtral Small 3.1", or nil for a meeting from before models
    /// were stored.
    static func madeByText(storedIDs ids: String?) -> String? {
        let names = (ids ?? "").split(separator: ",").compactMap { label(forStoredID: String($0)) }
        return names.isEmpty ? nil : names.joined(separator: ", ")
    }
}

extension MeetingLiveModel {
    /// The final model a live model already is, when its text needs no second pass.
    var unifiedFinalModel: MeetingFinalModel? {
        switch self {
        case .backend(.nemotron35): return .local(.nemotron35Multilingual)
        case .backend(.appleSpeech): return .local(.appleSpeechAnalyzer)
        default: return nil
        }
    }
}

extension MeetingModelsState {
    func note(for meetingID: Int64) -> String? { note?.meetingID == meetingID ? note?.text : nil }
}

extension MeetingModelMenu {
    /// One line while audio leaves this Mac, and nothing for models that run here.
    var privacyLine: String? {
        switch (live.isHosted, final.isHosted) {
        case (true, true): return "Mistral hears this meeting now and gets the whole recording at the end."
        case (true, false): return MeetingModelCopy.hostedLiveEffect
        case (false, true): return MeetingModelCopy.hostedFinalEffect
        case (false, false): return nil
        }
    }
}
