// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

extension AppConfig {
    /// Whether this use is set to the Mistral model.
    func usesMistral(_ use: MistralUse) -> Bool {
        switch use {
        case .dictation: return resolvedDictationProvider == .mistral
        case .live: return defaultMeetingLiveModel == .backend(.mistralRealtime)
        case .final: return meetingFinalHostedModel == MeetingFinalModel.mistralID
        }
    }
}

@MainActor
extension TranscriberController {
    // MARK: - 2. AVAILABILITY
    var mistralAvailability: MeetingModelAvailability {
        MistralAccess.availability(apiKey: config.mistralAPIKey, isPrivateMode: appState.privateMode)
    }

    /// What every send asks. It differs from the list's answer until the person said yes.
    var mistralPermission: MeetingModelAvailability {
        MistralAccess.permission(apiKey: config.mistralAPIKey, isPrivateMode: appState.privateMode,
                                 hasConsent: config.mistralAudioConsent)
    }

    func availability(ofFinal model: MeetingFinalModel) -> MeetingModelAvailability {
        switch model {
        case .mistral: return mistralPermission
        case .local(let option):
            if let reason = option.incompatibilityReason() { return .blocked(reason) }
            guard option.supportsMeetingTranscription else { return .blocked("Made for dictation") }
            return hasDownloaded(option) ? .ready : .notDownloaded
        }
    }

    func availability(ofLive model: MeetingLiveModel) -> MeetingModelAvailability {
        switch model {
        case .off: return .ready
        case .backend(.mistralRealtime): return mistralPermission
        case .backend(.selectedModelBuffered):
            let selected = meetingModels.recordingBackend ?? selectedMeetingTranscriptionBackend
            return selected.supportsBufferedLiveTranscription && selected.isDownloaded
                ? .ready : .blocked("The final model on this Mac has no preview")
        case .backend(let backend): return backend.isDownloaded ? .ready : .notDownloaded
        }
    }

    // MARK: - 3. DEFAULTS
    /// The model that writes finished transcripts unless a meeting says otherwise.
    var defaultFinalModel: MeetingFinalModel {
        config.meetingFinalHostedModel == MeetingFinalModel.mistralID
            ? .mistral : .local(selectedMeetingTranscriptionBackend)
    }

    private var modelDefaults: MeetingModelResolver.Defaults {
        let local = selectedMeetingTranscriptionBackend
        return MeetingModelResolver.Defaults(
            final: defaultFinalModel, localFinal: local, live: config.defaultMeetingLiveModel,
            localLive: localLiveFallback
        )
    }

    private var localLiveFallback: MeetingLiveModel {
        let local = meetingModels.recordingBackend ?? selectedMeetingTranscriptionBackend
        return MeetingModelResolver.liveFallback(
            parakeetDownloaded: MeetingLiveCaptionBackend.parakeetRealtimeEOU.isDownloaded,
            finalModelSupportsPreview: local.supportsBufferedLiveTranscription && local.isDownloaded
        )
    }

    /// Settings, the overview and the model control all change the default through here.
    func setDefaultFinalModel(_ model: MeetingFinalModel) {
        switch model {
        case .mistral:
            updateConfig { $0.meetingFinalHostedModel = MeetingFinalModel.mistralID }
        case .local(let option):
            updateConfig { $0.meetingFinalHostedModel = "" }
            if option != selectedMeetingTranscriptionBackend { selectMeetingTranscriptionBackend(option) }
            // Going back to this Mac also counts for a running meeting that followed the default.
            if activeMeetingFollowsDefaultModel, appState.meetingModels.active?.final.isHosted == true {
                appState.meetingModels.active?.final = .local(option)
            }
        }
        syncAppState()
    }

    func setDefaultLiveModel(_ model: MeetingLiveModel) {
        updateConfig {
            $0.enableLiveStreamingPartials = model != .off
            if case .backend(let backend) = model { $0.meetingLiveCaptionBackend = backend.rawValue }
        }
    }

    // MARK: - 4. CHOICES BEFORE A MEETING
    func storeMeetingModelChoice(_ choice: MeetingModelChoice?, for target: MeetingModelChoiceTarget) {
        let target = listedTarget(target)
        let copies = appState.calendarMeetingNames[target.key] ?? []
        updateConfig {
            $0.meetingModelChoices.prune()
            $0.meetingModelChoices.set(choice, for: target, copies: copies)
        }
    }

    /// The same meeting under the copy that is listed now, with its choice moved there. A menu can still be
    /// open on the copy that the list showed before a move.
    func listedTarget(_ target: MeetingModelChoiceTarget) -> MeetingModelChoiceTarget {
        guard case .event(let key, let end) = target else { return target }
        return .event(key: listedCalendarKey(key) ?? key, end: end)
    }

    /// Keeps the choices with their meetings when the list shows another copy of one.
    func moveMeetingModelChoices(with events: [UnifiedCalendarEvent], known: [String: Set<String>]) {
        var choices = config.meetingModelChoices
        choices.follow(events, known: known)
        if choices != config.meetingModelChoices { updateConfig { $0.meetingModelChoices = choices } }
    }

    /// Keeps what was picked for a meeting of a series on the Mac when the whole series moves, also when
    /// that happened while the app was closed. Its page follows by the same rule in `followMovedSeries`.
    func followMovedModelChoices(at now: Date) {
        let answers = calendarAnswers, keys = calendarKeys, held = Set(answers.macSeries.map(\.key))
        var picks: [(key: String, occurrences: [CalendarOccurrenceReference], end: Date)] = []
        for (key, entry) in config.meetingModelChoices.entries {
            guard let expiresAt = entry.expiresAt, !held.contains(key) else { continue }
            let occurrences = answers.seriesOccurrences(forKey: key)
            guard !occurrences.isEmpty else { continue }
            picks.append((key, occurrences, expiresAt.addingTimeInterval(-MeetingModelChoices.retention)))
        }
        guard !picks.isEmpty else { return }
        let taken = Set(picks.flatMap(\.occurrences).map { CalendarAnswers.key($0) })
        var moves: [(key: String, event: UnifiedCalendarEvent)] = []
        for pick in picks {
            for occurrence in pick.occurrences {
                guard let copy = CalendarMeetings.movedCopy(of: occurrence, endingAt: pick.end, in: answers, keys: keys,
                                                            taken: taken, at: now) else { continue }
                moves.append((pick.key, copy.event))
                break
            }
        }
        guard !moves.isEmpty else { return }
        updateConfig {
            for move in moves { $0.meetingModelChoices.move(from: move.key, to: move.event) }
        }
    }

    // MARK: - 5. MEETING START
    /// Settles the models a starting recording uses and remembers why. A resumed meeting keeps
    /// what was picked for it and never takes the choice kept for the next new one.
    func beginMeetingModels(occurrence: CalendarOccurrenceReference?, eventID: String?,
                            resuming meetingID: Int64? = nil) -> MeetingModelResolution {
        // The key first, because looking it up moves the choices along. An older or synced meeting has the
        // event's ID alone, which is no key of a series, so it never takes the pick of another occurrence.
        let eventKey = listedCalendarKey(occurrence.map { CalendarAnswers.key($0) } ?? eventID)
        let choices = config.meetingModelChoices
        meetingModels.during = MeetingModelChoice()
        meetingModels.recordingBackend = nil
        meetingModels.usesNextMeetingChoice = false
        meetingModels.stored = meetingID.flatMap { choices.choice(for: .meeting(id: $0)) }
            ?? choices.choice(occurrenceKey: eventKey)
        if meetingID == nil, occurrence == nil, eventID == nil {
            meetingModels.stored = choices.choice(for: .nextMeeting)
            meetingModels.usesNextMeetingChoice = meetingModels.stored != nil
        }
        let resolution = resolveMeetingModels()
        meetingModels.finalSource = resolution.finalSource
        return resolution
    }

    private func resolveMeetingModels() -> MeetingModelResolution {
        MeetingModelResolver.resolve(
            during: meetingModels.during, stored: meetingModels.stored, defaults: modelDefaults,
            finalAvailability: { self.availability(ofFinal: $0) }, liveAvailability: { self.availability(ofLive: $0) }
        )
    }

    /// The local model that writes text while recording. A hosted final model works on the
    /// finished recording, so the local default writes until then.
    func recordingBackend(for resolution: MeetingModelResolution, standard: BackendOption) -> BackendOption {
        if case .local(let option) = resolution.final { return option }
        return standard
    }

    /// Hands the settled models to the new session, before it starts recording.
    func applyMeetingModels(_ resolution: MeetingModelResolution, to session: MeetingSession, meetingID: Int64,
                            backend: BackendOption) {
        meetingModels.recordingBackend = backend
        session.keepsRecordingForFinalPass = true
        session.setLiveModel(resolution.live, mistral: mistralLiveConfiguration)
        session.onLiveModelFallback = { [weak self, weak session] failed, fallback, error in
            fputs("[meeting-partials] \(failed.label) dropped out: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            Task { @MainActor [weak self, weak session] in
                guard let self, let session, self.meetingCapture?.session === session else { return }
                self.appState.meetingModels.active?.live = fallback
                self.noteMeetingModels(MeetingModelCopy.liveFallback(from: failed, to: fallback), meetingID: meetingID)
            }
        }
        appState.meetingModels.active = .init(meetingID: meetingID, final: resolution.final, live: resolution.live)
        if let note = resolution.note { noteMeetingModels(note, meetingID: meetingID) }
    }

    /// Settles the stored choices once the recording runs. A start that fails leaves them for
    /// the next try, and a choice made for the following meeting in the meantime stays.
    func commitMeetingModels(meetingID: Int64) {
        rememberMeetingModels(meetingID: meetingID)
        guard meetingModels.usesNextMeetingChoice else { return }
        meetingModels.usesNextMeetingChoice = false
        guard config.meetingModelChoices.choice(for: .nextMeeting) == meetingModels.stored else { return }
        updateConfig { $0.meetingModelChoices.consumeNextMeeting() }
    }

    /// Keeps what was picked with the meeting itself, for the day it is resumed.
    private func rememberMeetingModels(meetingID: Int64) {
        let picked = meetingModels.during.over(meetingModels.stored)
        guard !picked.isEmpty, picked != config.meetingModelChoices.choice(for: .meeting(id: meetingID)) else { return }
        storeMeetingModelChoice(picked, for: .meeting(id: meetingID))
    }

    private var mistralLiveConfiguration: MistralRealtimeConfiguration? {
        mistralPermission.isReady ? config.mistralRealtimeConfiguration : nil
    }

    private func noteMeetingModels(_ text: String, meetingID: Int64) {
        appState.meetingModels.note = .init(id: UUID(), meetingID: meetingID, text: text)
    }

    // MARK: - 6. CHOICES DURING A MEETING
    func chooseLiveModelForActiveMeeting(_ model: MeetingLiveModel) {
        guard let capture = meetingCapture, availability(ofLive: model).isReady else { return }
        meetingModels.during.liveID = model.id
        capture.session.setLiveModel(model, mistral: mistralLiveConfiguration)
        if model == .off {
            appState.liveMeetingPartialYou = ""
            appState.liveMeetingPartialOthers = ""
        }
        appState.meetingModels.active?.live = model
        appState.meetingModels.note = nil
        rememberMeetingModels(meetingID: capture.id)
    }

    func chooseFinalModelForActiveMeeting(_ model: MeetingFinalModel) {
        guard let capture = meetingCapture, availability(ofFinal: model).isReady else { return }
        meetingModels.during.finalID = model.id
        meetingModels.finalSource = .duringMeeting
        appState.meetingModels.active?.final = model
        appState.meetingModels.note = nil
        rememberMeetingModels(meetingID: capture.id)
        // A local pick also writes the rest of this meeting, so its text is there right away.
        guard case .local(let option) = model, option != meetingModels.recordingBackend else { return }
        let coordinator = transcriptionCoordinator
        let language = config.resolvedAppleSpeechLanguage
        Task { [weak self] in
            // The model loads first. Until then the earlier one keeps writing.
            await coordinator.preload(backend: option, enablePostProcessor: false, includeMeetingHelpers: false,
                                      appleSpeechLanguage: language)
            guard let self, self.meetingCapture?.session === capture.session,
                  self.meetingModels.during.finalID == model.id else { return }
            self.meetingModels.recordingBackend = option
            capture.session.updateBackend(option)
        }
    }

    /// Whether a change of the default may also change the running meeting's model. A meeting
    /// with its own pick keeps it.
    var activeMeetingFollowsDefaultModel: Bool {
        meetingCapture == nil || meetingModels.finalSource == .standard
    }

    /// Follows a new default through the running meeting when nothing was picked for it.
    func updateActiveMeetingBackend(_ option: BackendOption) {
        guard let session = meetingCapture?.session, activeMeetingFollowsDefaultModel else { return }
        meetingModels.recordingBackend = option
        session.updateBackend(option)
        appState.meetingModels.active?.final = defaultFinalModel
    }

    /// Privacy mode, or a removed key, ends what is being sent right away.
    func stopHostedMeetingModelsIfUnavailable() {
        guard !mistralPermission.isReady else { return }
        for id in meetingModels.hostedRuns { cancelMeetingRetranscription(id: id) }
        stopMistralSpeech()
        guard let active = appState.meetingModels.active,
              let session = meetingCapture?.session else { return }
        guard active.live.isHosted || active.final.isHosted else { return }
        if active.live.isHosted {
            let fallback = localLiveFallback
            session.setLiveModel(fallback, mistral: nil)
            appState.meetingModels.active?.live = fallback
        }
        if active.final.isHosted {
            appState.meetingModels.active?.final = .local(meetingModels.recordingBackend ?? selectedMeetingTranscriptionBackend)
        }
        noteMeetingModels(MeetingModelCopy.hostedStopped, meetingID: active.meetingID)
    }

    // MARK: - 7. MEETING END
    /// Decides, as the recording stops, what the final model still has to do. The answer is
    /// fixed here so a later change of the default cannot reach a meeting that already ended.
    func endMeetingModels(meetingID: Int64?, session: MeetingSession) -> MeetingFinalPass {
        let active = appState.meetingModels.active
        appState.meetingModels.active = nil
        let resolution = resolveMeetingModels()
        // The published pick is what the person saw last, so it wins while it can still run.
        var model = active?.final ?? resolution.final
        if !availability(ofFinal: model).isReady { model = .local(meetingModels.recordingBackend ?? selectedMeetingTranscriptionBackend) }
        let source = meetingModels.finalSource
        let used = session.modelsUsedWhileRecording
        let priorTranscript = meetingID.flatMap { pendingResumePriorTranscript[$0] }
        var priorPauses = MeetingPauses()
        if priorTranscript != nil, let stored = meetingID.flatMap({ self.meeting(id: $0) })?.pauses {
            // The row can hold the pauses of the session that ends now as well.
            priorPauses = session.startTime.map { stored.removing(sessionStartingAt: $0) } ?? stored
        }
        return MeetingFinalPass(
            model: model,
            isRequired: MeetingModelResolver.needsFinalPass(final: model, source: source, modelsUsedWhileRecording: used),
            priorTranscript: priorTranscript,
            priorPauses: priorPauses
        )
    }

    /// Stores which model wrote the text of a meeting that just finished.
    func recordTranscriptModels(meetingID: Int64?, session: MeetingSession) {
        guard let meetingID else { return }
        let used = session.modelsUsedWhileRecording.sorted()
        guard !used.isEmpty else { return }
        recordTranscriptModel(meetingID: meetingID, model: used.joined(separator: ","))
    }

    func recordTranscriptModel(meetingID: Int64, model: String) {
        do {
            try dictationStore.updateMeetingTranscriptionModel(id: meetingID, model: model)
        } catch {
            fputs("[transcriber-native] failed to store the transcript model of meeting \(meetingID): \(ContentPrivacy.shared.logDescription(error))\n", stderr)
        }
    }

    // MARK: - 8. FINAL PASS
    /// Runs the final model over a finished recording: always when the meeting asked for a model
    /// that did not write its text, and otherwise when the automatic setting is on.
    func startFinalPass(_ pass: MeetingFinalPass, meetingID: Int64?, awaitingRetentionDecision: Bool) {
        guard let meetingID, let meeting = meeting(id: meetingID) else { return discardTemporaryRecording(of: pass) }
        supersedeFinalPass(meetingID: meetingID)
        var pass = pass
        pass.editGuard = MeetingFullPassGuard(transcript: meeting.rawTranscript, formattedNotes: meeting.formattedNotes)
        let savedRecordingPath = pass.hasSavedRecording ? meeting.savedRecordingPath : nil
        pass.savedRecordingPath = savedRecordingPath
        let hasRecording = pass.temporaryRecording != nil || savedRecordingPath?.isEmpty == false
        let isWanted = pass.isRequired
            ? hasRecording && meeting.status == .completed
            : MeetingFullPassPolicy.shouldStart(
                enabled: config.autoRetranscribeAfterMeeting, savedRecordingPath: savedRecordingPath,
                awaitingRetentionDecision: awaitingRetentionDecision, status: meeting.status
            )
        guard isWanted else {
            fputs("[transcriber-native] final pass skipped for meeting \(meetingID)\n", stderr)
            return discardTemporaryRecording(of: pass)
        }
        guard !pass.recordingIsIncomplete else { return keepLiveTranscript(of: pass, meetingID: meetingID) }
        guard availability(ofFinal: pass.model).isReady else {
            if pass.isRequired { failFinalPass(pass, meetingID: meetingID, reason: unavailableReason(pass.model)) }
            return
        }
        let isEdited = meetingModels.editedTranscriptID == meetingID
        guard canRetranscribeMeeting(meeting), !isEdited else {
            // A meeting that starts right after this one must not cost it its final transcript,
            // and an open transcript editor only delays a pass.
            if pass.isRequired || isEdited {
                meetingModels.waitingPasses[meetingID] = pass
                watchWaitingFinalPasses()
            }
            return
        }
        run(pass, meeting: meeting)
    }

    /// Drops what an earlier session of a resumed meeting still had open. That pass would write
    /// one session over the joined transcript.
    private func supersedeFinalPass(meetingID: Int64) {
        let waiting = meetingModels.waitingPasses.removeValue(forKey: meetingID)
        let last = meetingModels.lastPasses.removeValue(forKey: meetingID)
        for pass in [waiting, last].compactMap({ $0 }) { discardTemporaryRecording(of: pass) }
        appState.meetingModels.retryModelIDs[meetingID] = nil
        if last != nil { appState.meetingRetranscriptions[meetingID] = nil }
    }

    /// The person refused the audio an open pass still has to read. A required pass gets a private
    /// copy, as it does when that answer comes before the save. Any other pass ends here, and so
    /// does one that cannot get its copy, because the row may name an earlier session next.
    func releaseFinalPass(from path: String, meetingID: Int64) {
        guard var pass = meetingModels.waitingPasses[meetingID] ?? meetingModels.lastPasses[meetingID],
              pass.temporaryRecording == nil, pass.savedRecordingPath == path else { return }
        let recording = URL(fileURLWithPath: path)
        Task { await MistralFinishedChannels.shared.forget(recording: recording) }
        guard pass.isRequired, let copy = MeetingFinalPassAudio.copy(recording, in: meetingModels.passAudioFolder) else {
            return supersedeFinalPass(meetingID: meetingID)
        }
        pass.temporaryRecording = copy
        if meetingModels.waitingPasses[meetingID] != nil { meetingModels.waitingPasses[meetingID] = pass }
        if meetingModels.lastPasses[meetingID] != nil { meetingModels.lastPasses[meetingID] = pass }
    }

    /// Ends the open pass of a deleted meeting with the audio kept for it. Nil means all meetings.
    func dropFinalPasses(ofDeletedMeeting id: Int64?) {
        let open = Set(meetingModels.waitingPasses.keys).union(meetingModels.lastPasses.keys)
        for meetingID in open where id == nil || id == meetingID { supersedeFinalPass(meetingID: meetingID) }
    }

    private func unavailableReason(_ model: MeetingFinalModel) -> String {
        "\(model.label) could not run. \(availability(ofFinal: model).reason ?? "")".trimmingCharacters(in: .whitespaces)
    }

    private func run(_ pass: MeetingFinalPass, meeting: MeetingRecord, isRetry: Bool = false) {
        let id = meeting.id
        // Nobody asked for the automatic pass, so an edit that beats it needs no message. A model
        // the person picked, and a Retry, still say why their text did not come.
        let endsQuietly = !pass.isRequired && !isRetry
        meetingModels.waitingPasses[id] = nil
        meetingModels.lastPasses[id] = pass
        appState.meetingModels.retryModelIDs[id] = nil
        if pass.editGuard?.allowsReplacing(transcript: meeting.rawTranscript, formattedNotes: meeting.formattedNotes) == false {
            // Nothing is sent for a text that would not be used.
            if endsQuietly {
                appState.meetingRetranscriptions[id] = nil
                return finishFinalPass(meetingID: id)
            }
            failFinalPass(pass, meetingID: id, reason: MeetingRetranscriptionError.editedDuringPass.localizedDescription)
            return finishFinalPass(meetingID: id)
        }
        automaticFullPassMeetingIDs.insert(id)
        retranscribe(
            meeting: meeting,
            editGuard: pass.editGuard,
            model: pass.model,
            recordingURL: pass.temporaryRecording ?? pass.savedRecordingPath.map { URL(fileURLWithPath: $0) },
            storedRecordingPath: pass.savedRecordingPath,
            priorTranscript: pass.priorTranscript,
            priorPauses: pass.priorPauses
        ) { [weak self] result in
            guard let self else { return }
            self.automaticFullPassMeetingIDs.remove(id)
            switch result {
            case .success:
                // It may have finished just as something else asked for its models.
                self.meetingModels.waitingPasses[id] = nil
                self.finishFinalPass(meetingID: id)
            case .failure(let error):
                if case MeetingRetranscriptionError.editedDuringPass = error {
                    if endsQuietly { self.appState.meetingRetranscriptions[id] = nil }
                    return self.finishFinalPass(meetingID: id)
                }
                // A new recording cancels the pass to get the models. It runs again after that.
                if self.meetingModels.waitingPasses[id] != nil {
                    // It is not cancelled for good, so no page may say that it is.
                    self.appState.meetingRetranscriptions[id] = nil
                    return
                }
                self.appState.meetingModels.retryModelIDs[id] = pass.model.id
            }
        }
    }

    /// Dictation, imports, recordings and other passes all hold the models, so one slow check
    /// covers every way they come free.
    private func watchWaitingFinalPasses() {
        guard meetingModels.waitingCheck == nil else { return }
        meetingModels.waitingCheck = Task { [weak self] in
            while let self, !self.isShuttingDown, !self.meetingModels.waitingPasses.isEmpty {
                try? await Task.sleep(for: .seconds(3))
                self.runWaitingFinalPasses()
            }
            self?.meetingModels.waitingCheck = nil
        }
    }

    /// Runs the first pass that had to wait and can start now.
    func runWaitingFinalPasses() {
        guard !isShuttingDown, Date() >= meetingModels.waitingPassesRestUntil else { return }
        for (id, pass) in meetingModels.waitingPasses.sorted(by: { $0.key < $1.key }) {
            guard let meeting = meeting(id: id) else {
                meetingModels.waitingPasses[id] = nil
                discardTemporaryRecording(of: pass)
                continue
            }
            // A pass would write its text under an open transcript editor. Once that closes, the
            // pass runs, or drops its text when the person corrected the transcript.
            guard canRetranscribeMeeting(meeting), meetingModels.editedTranscriptID != id else { continue }
            return run(pass, meeting: meeting)
        }
    }

    /// Keeps a pass for later when something else needs the models it holds. A new meeting keeps
    /// only a required pass. A dictation takes the models for a moment, so it keeps every pass.
    func keepFinalPassForLater(meetingID: Int64, evenIfOptional: Bool = false) {
        guard let pass = meetingModels.lastPasses[meetingID], pass.isRequired || evenIfOptional else { return }
        meetingModels.waitingPasses[meetingID] = pass
        watchWaitingFinalPasses()
    }

    /// Runs a failed pass again with the same model and recording. It still never replaces an
    /// edit: Re-transcribe does that, and asks first.
    func retryFinalPass(meetingID: Int64) {
        // The button is off while the transcript editor is open.
        guard meetingModels.editedTranscriptID != meetingID, let meeting = meeting(id: meetingID) else { return }
        if let pass = meetingModels.lastPasses[meetingID] {
            guard availability(ofFinal: pass.model).isReady else {
                return failFinalPass(pass, meetingID: meetingID, reason: unavailableReason(pass.model))
            }
            guard canRetranscribeMeeting(meeting) else {
                return failFinalPass(pass, meetingID: meetingID, reason: MeetingRetranscriptionError.busy.localizedDescription)
            }
            run(pass, meeting: meeting, isRetry: true)
        }
    }

    private func failFinalPass(_ pass: MeetingFinalPass, meetingID: Int64, reason: String) {
        meetingModels.lastPasses[meetingID] = pass
        var progress = MeetingRetranscriptionProgress()
        progress.phase = .failed
        progress.message = reason
        appState.meetingRetranscriptions[meetingID] = progress
        appState.meetingModels.retryModelIDs[meetingID] = pass.model.id
    }

    /// Says why the transcript stays as it was written. There is no Retry, because the recording will
    /// not get its missing part back.
    private func keepLiveTranscript(of pass: MeetingFinalPass, meetingID: Int64) {
        fputs("[transcriber-native] final pass skipped for meeting \(meetingID): the recording is incomplete\n", stderr)
        var progress = MeetingRetranscriptionProgress()
        progress.phase = .failed
        progress.message = MeetingModelCopy.incompleteRecording(pass.model)
        appState.meetingRetranscriptions[meetingID] = progress
        discardTemporaryRecording(of: pass)
    }

    /// Closes the status line of a pass and lets go of a recording that was kept for it only.
    func dismissFinalPass(meetingID: Int64) {
        appState.meetingRetranscriptions[meetingID] = nil
        finishFinalPass(meetingID: meetingID)
    }

    private func finishFinalPass(meetingID: Int64) {
        appState.meetingModels.retryModelIDs[meetingID] = nil
        if let pass = meetingModels.lastPasses.removeValue(forKey: meetingID) { discardTemporaryRecording(of: pass) }
    }

    private func discardTemporaryRecording(of pass: MeetingFinalPass) {
        guard let url = pass.temporaryRecording else { return }
        try? FileManager.default.removeItem(at: url)
        Task { await MistralFinishedChannels.shared.forget(recording: url) }
    }

    // MARK: - 9. HOSTED PASS
    /// Builds the hosted transcriber for one recording, or nil when the model is local.
    func hostedTranscriber(for model: MeetingFinalModel, recording: URL, snapshot: AppConfig,
                           diarizeMicrophone: Bool) throws -> MistralRecordedTranscriber? {
        guard model.isHosted else { return nil }
        switch mistralPermission {
        case .ready: break
        case .blocked(let reason): throw MistralTranscriptionError.rejected(detail: reason)
        default: throw MistralTranscriptionError.missingKey
        }
        return MistralRecordedTranscriber(
            recording: recording, client: makeMistralClient(snapshot.mistralAPIKey),
            options: { snapshot.mistralTranscriptionOptions(diarize: $0) }, diarizeMicrophone: diarizeMicrophone
        )
    }

    // MARK: - 10. MISTRAL CONNECTION
    private func makeMistralClient(_ apiKey: String) -> MistralTranscriptionClient { meetingModels.makeClient(apiKey) }

    /// The Connect button and Return: keeps the key, then asks Mistral at once whether it works.
    /// The check sends no audio, and Privacy mode sends nothing at all.
    func connectMistral(_ apiKey: String) {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              setMistralAPIKey(apiKey), !appState.privateMode else { return }
        testMistralConnection()
    }

    /// Saves a pasted key, or removes it when empty. The key goes to the Keychain only. False when
    /// the Keychain did not take the change, with the reason in the connection state.
    @discardableResult
    func setMistralAPIKey(_ apiKey: String) -> Bool {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let previous = config.mistralAPIKey
        // Clearing a key that was never saved only drops it. The saved connection stays.
        if trimmed.isEmpty, !appState.meetingModels.unsavedMistralKey.isEmpty {
            appState.meetingModels.unsavedMistralKey = ""
            appState.meetingModels.connection = .idle
            return true
        }
        if trimmed.isEmpty, !previous.isEmpty {
            removeMistralConnection()
            return configStore.credentialFailure == nil
        }
        guard trimmed != previous else {
            if !appState.meetingModels.unsavedMistralKey.isEmpty {
                appState.meetingModels.unsavedMistralKey = ""
                appState.meetingModels.connection = .idle
            }
            return true
        }
        updateConfig { $0.mistralAPIKey = trimmed }
        if let failure = configStore.credentialFailure {
            // A refused key must not pass for a saved one, and no later save may carry it.
            updateConfig { $0.mistralAPIKey = previous }
            appState.meetingModels.unsavedMistralKey = trimmed
            appState.meetingModels.connection = .failed(MistralSettingsCopy.keyNotSaved(failure))
            return false
        }
        appState.meetingModels.unsavedMistralKey = ""
        appState.meetingModels.connection = .idle
        return true
    }

    /// Removes the key with every default and stored choice that needs it, and asks again before
    /// a later first use. Live text goes on with a model on this Mac when there is one.
    func removeMistralConnection() {
        updateConfig {
            $0.mistralAPIKey = ""
            $0.mistralAudioConsent = false
        }
        // The running meeting moves over first, so the new default cannot switch its text off.
        stopHostedMeetingModelsIfUnavailable()
        let live = localLiveFallback
        let dictatedWithMistral = selectedDictationProvider == .mistral
        updateConfig { $0.moveMistralChoicesToThisMac(live: live) }
        if dictatedWithMistral { prepareLocalDictationWhenIdle() }
        meetingModels.during = meetingModels.during.localOnly
        meetingModels.stored = meetingModels.stored?.localOnly
        appState.meetingModels.connection = configStore.credentialFailure.map {
            .failed(MistralSettingsCopy.keyNotRemoved($0))
        } ?? .idle
        appState.meetingModels.unsavedMistralKey = ""
        declineHostedSetting()
    }

    func testMistralConnection() {
        guard appState.meetingModels.connection != .testing else { return }
        let key = config.mistralAPIKey
        let client = makeMistralClient(key)
        let limit = meetingModels.connectionCheckLimit
        appState.meetingModels.connection = .testing
        Task { [weak self] in
            let state = await Self.mistralCheck(client, within: limit)
            // A key changed during the check makes its answer meaningless.
            guard let self, self.config.mistralAPIKey == key else { return }
            self.appState.meetingModels.connection = state
        }
    }

    /// The transport waits half an hour for a long upload, far too long for a person to watch
    /// a connection check.
    private nonisolated static func mistralCheck(_ client: MistralTranscriptionClient,
                                                 within limit: Duration) async -> MistralConnectionState {
        let timedOut = MistralConnectionState.failed(MistralTranscriptionError.timedOut.localizedDescription)
        return await withTaskGroup(of: MistralConnectionState.self) { group in
            group.addTask {
                do {
                    try await client.checkConnection()
                    return .connected
                } catch {
                    return .failed(error.localizedDescription)
                }
            }
            group.addTask {
                try? await Task.sleep(for: limit)
                return timedOut
            }
            let first = await group.next() ?? timedOut
            group.cancelAll()
            return first
        }
    }

    func showMistralConnection() {
        openSettings(.pane(.dictation), anchor: SettingsSearchIndex.anchor(MistralSettingsCopy.heading))
    }

    // MARK: - 11. CONSENT
    func giveMistralConsent() { updateConfig { $0.mistralAudioConsent = true } }

    /// Runs a hosted pick from a settings row, or first asks the person on that row.
    func applyHostedSetting(id: String, _ apply: () -> Void) {
        guard config.mistralAudioConsent else {
            appState.meetingModels.consentSettingID = id
            return
        }
        appState.meetingModels.consentSettingID = nil
        apply()
    }

    func confirmHostedSetting() {
        guard let id = appState.meetingModels.consentSettingID else { return }
        let waiting = appState.meetingModels.usesAwaitingConsent
        declineHostedSetting()
        giveMistralConsent()
        if let use = MistralUse.allCases.first(where: { $0.settingID == id }) {
            useMistral(use)
        } else if MistralUse.allCases.contains(where: { $0.consentID == id }) {
            MistralUse.allCases.filter(waiting.contains).forEach(useMistral)
        }
    }

    /// Closes the open question without a yes.
    func declineHostedSetting() {
        appState.meetingModels.usesAwaitingConsent = []
        appState.meetingModels.consentSettingID = nil
    }

    /// A local pick answers the question that was open for the same use, so a later yes cannot
    /// undo it.
    func dropHostedQuestion(for use: MistralUse) {
        appState.meetingModels.usesAwaitingConsent.remove(use)
        let id = appState.meetingModels.consentSettingID
        guard id == use.settingID || id == use.consentID else { return }
        appState.meetingModels.consentSettingID = MistralUse.allCases
            .first(where: appState.meetingModels.usesAwaitingConsent.contains)?.consentID
    }

    // MARK: - 12. THE THREE USES
    /// Turns the Mistral model on or off for each use named. Nil leaves a use as it is. The first
    /// use that is turned on asks for the yes once, and the yes applies every use that waits.
    /// Without a key it opens the connection, and in Privacy mode nothing is turned on.
    func setMistralUse(dictation: Bool? = nil, live: Bool? = nil, final: Bool? = nil) {
        appState.meetingModels.refusedMistralUse = nil
        var turningOn: [MistralUse] = []
        for (use, isOn) in [(MistralUse.dictation, dictation), (.live, live), (.final, final)] {
            guard let isOn else { continue }
            if isOn {
                turningOn.append(use)
            } else {
                dropHostedQuestion(for: use)
                leaveMistral(use)
            }
        }
        guard let first = turningOn.first else { return }
        switch mistralAvailability {
        case .notConnected: return showMistralConnection()
        case .blocked: return
        case .ready, .notDownloaded: break
        }
        guard config.mistralAudioConsent else {
            let asked = appState.meetingModels.consentSettingID
            if !MistralUse.allCases.contains(where: { $0.consentID == asked }) {
                appState.meetingModels.usesAwaitingConsent = []
                appState.meetingModels.consentSettingID = first.consentID
            }
            appState.meetingModels.usesAwaitingConsent.formUnion(turningOn)
            return
        }
        turningOn.forEach(useMistral)
    }

    private func useMistral(_ use: MistralUse) {
        switch use {
        case .dictation:
            selectDictationProvider(.mistral)
            if selectedDictationProvider != .mistral { appState.meetingModels.refusedMistralUse = use }
        case .live: setDefaultLiveModel(.backend(.mistralRealtime))
        case .final: setDefaultFinalModel(.mistral)
        }
    }

    private func leaveMistral(_ use: MistralUse) {
        guard config.usesMistral(use) else { return }
        switch use {
        case .dictation:
            selectDictationProvider(.local)
            if selectedDictationProvider == .mistral { appState.meetingModels.refusedMistralUse = use }
        case .live:
            let fallback = localLiveFallback
            setDefaultLiveModel(fallback)
            // Switched back on from the menu, live text must not come back as the hosted model.
            if fallback == .off {
                updateConfig { $0.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.defaultBackend.rawValue }
            }
        case .final: setDefaultFinalModel(.local(selectedMeetingTranscriptionBackend))
        }
    }

    // MARK: - 13. DOWNLOAD
    /// Fetches a model the person picked in the model list. During a recording the memory
    /// belongs to the meeting, so the Models page opens instead of loading a second model.
    func downloadMeetingModel(_ option: BackendOption) {
        let library = appState.modelLibrary
        guard option != .medASR, meetingCapture == nil, library.canStartDownload(option.model, kind: .backend) else {
            ModelsRevealRequest.shared.ask(option.model, in: .dictation)
            return showModels(category: .dictation)
        }
        let generation = UUID()
        library.downloadingModels.insert(option.model)
        library.downloadProgress[option.model] = 0.05
        library.downloadMessages[option.model] = nil
        library.downloadGenerations[option.model] = generation
        library.downloadTasks[option.model] = Task { [weak self] in
            guard let self else { return }
            var failure: String?
            do {
                try await self.transcriptionCoordinator.preloadRequired(
                    backend: option, includeMeetingHelpers: false, meetingHelperTrigger: .modelLibrary,
                    appleSpeechLanguage: self.config.resolvedAppleSpeechLanguage
                ) { progress, _ in
                    Task { @MainActor in
                        guard library.downloadGenerations[option.model] == generation else { return }
                        library.downloadProgress[option.model] = max(progress, 0.05)
                    }
                }
            } catch {
                failure = error.localizedDescription
            }
            guard library.downloadGenerations[option.model] == generation else { return }
            library.downloadingModels.remove(option.model)
            library.downloadProgress[option.model] = nil
            library.downloadGenerations[option.model] = nil
            library.downloadTasks[option.model] = nil
            library.downloadMessages[option.model] = failure
            self.refreshSettingsModelAvailability(force: true)
        }
    }
}
