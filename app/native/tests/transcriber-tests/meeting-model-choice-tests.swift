// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Choice Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meeting model choice")
struct MeetingModelChoiceTests {
    private let parakeet = MeetingFinalModel.local(.parakeetMultilingual)
    private let whisper = MeetingFinalModel.local(.whisperSmall)
    private let live = MeetingLiveModel.backend(.parakeetRealtimeEOU)
    private let hostedLive = MeetingLiveModel.backend(.mistralRealtime)

    private func resolve(
        during: MeetingModelChoice = .init(), stored: MeetingModelChoice? = nil,
        final: MeetingFinalModel? = nil, missing: Set<String> = []
    ) -> MeetingModelResolution {
        MeetingModelResolver.resolve(
            during: during, stored: stored,
            defaults: .init(final: final ?? parakeet, localFinal: .parakeetMultilingual, live: live, localLive: .off),
            finalAvailability: { missing.contains($0.id) ? .notDownloaded : .ready },
            liveAvailability: { missing.contains($0.id) ? .notDownloaded : .ready }
        )
    }

    // MARK: PRECEDENCE
    @Test("during the meeting wins, then the stored choice, then the default")
    func precedence() {
        let stored = MeetingModelChoice(finalID: whisper.id, liveID: MeetingLiveModel.offID)
        let during = MeetingModelChoice(finalID: MeetingFinalModel.mistralID, liveID: hostedLive.id)
        let all = resolve(during: during, stored: stored)
        #expect(all.final == .mistral && all.finalSource == .duringMeeting)
        #expect(all.live == hostedLive && all.liveSource == .duringMeeting)
        let kept = resolve(stored: stored)
        #expect(kept.final == whisper && kept.finalSource == .storedForMeeting && kept.live == .off)
        let standard = resolve()
        #expect(standard.final == parakeet && standard.finalSource == .standard && standard.live == live)
        #expect([all.note, kept.note, standard.note] == [nil, nil, nil])
        let half = resolve(during: .init(liveID: hostedLive.id), stored: stored)
        #expect(half.final == whisper && half.live == hostedLive, "each side resolves on its own")
    }

    @Test("a model that is gone falls back to the default and names both")
    func fallbackNote() throws {
        let gone = resolve(stored: .init(finalID: whisper.id), missing: [whisper.id])
        #expect(gone.final == parakeet && gone.finalSource == .standard)
        let note = try #require(gone.note)
        #expect(note.contains(whisper.label) && note.contains(parakeet.label))
        let retired = resolve(stored: .init(finalID: "old:retired-model"))
        #expect(retired.final == parakeet && retired.note?.contains("retired-model") == true)
        let hostedDefault = resolve(final: .mistral, missing: [MeetingFinalModel.mistralID])
        #expect(hostedDefault.final == parakeet && hostedDefault.note != nil)
        let liveGone = resolve(stored: .init(liveID: hostedLive.id), missing: [hostedLive.id])
        #expect(liveGone.live == live && liveGone.note != nil)
        // The note stands under the control, so both use the same names.
        let both = try #require(resolve(stored: .init(finalID: MeetingFinalModel.mistralID, liveID: hostedLive.id),
                                        missing: [MeetingFinalModel.mistralID, hostedLive.id]).note)
        for name in ["Voxtral Small 3.1", "Voxtral Realtime 3.1", parakeet.label, live.label] {
            #expect(both.contains(name))
        }
        #expect(!both.contains("Transcribe") && !both.contains("Captions"))
        #expect(MeetingModelCopy.rerunIntro(parakeet).contains(parakeet.label), "the question names the model that runs")
    }

    // MARK: STORED CHOICES
    @Test("a choice belongs to one occurrence and never to a meeting without an event")
    func storage() throws {
        let end = Date(timeIntervalSince1970: 2_000_000_000)
        var choices = MeetingModelChoices()
        choices.set(.init(finalID: whisper.id), for: .event(key: "series-1", end: end))
        choices.set(.init(finalID: MeetingFinalModel.mistralID), for: .event(key: "series-2", end: end.addingTimeInterval(604_800)))
        choices.set(.init(liveID: "off"), for: .nextMeeting)
        #expect(choices.choice(occurrenceKey: "series-2")?.finalID == MeetingFinalModel.mistralID)
        #expect(choices.choice(occurrenceKey: "series-0") == nil, "an occurrence never takes the choice of another one")
        #expect(choices.choice(occurrenceKey: nil) == nil)
        #expect(choices.choice(for: .nextMeeting)?.liveID == "off")

        let copy = try JSONDecoder().decode(MeetingModelChoices.self, from: JSONEncoder().encode(choices))
        #expect(copy == choices)
        choices.consumeNextMeeting()
        #expect(choices.choice(for: .nextMeeting) == nil)
        choices.prune(now: end.addingTimeInterval(MeetingModelChoices.retention - 1))
        #expect(choices.entries.count == 2)
        choices.prune(now: end.addingTimeInterval(MeetingModelChoices.retention + 1))
        #expect(choices.entries.keys.sorted() == ["series-2"])
        choices.set(MeetingModelChoice(), for: .event(key: "series-2", end: end))
        #expect(choices.entries.isEmpty)
    }

    @Test("a choice moves along with its occurrence, and one made at the new time wins")
    func movedChoice() throws {
        func event(at seconds: TimeInterval) -> UnifiedCalendarEvent {
            let start = Date(timeIntervalSince1970: 2_000_000_000 + seconds)
            var event = UnifiedCalendarEvent(id: "series", title: "Standup", startDate: start, endDate: start.addingTimeInterval(1800),
                                             isAllDay: false, source: .eventKit, calendarID: "mac")
            event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                   seriesID: "s|1", originalStartTime: start)
            return event
        }
        let old = event(at: 0), new = event(at: 7200)
        let identity = old.resolvedCalendarOccurrence.identityKey, key = CalendarAnswers.key(old)
        let read = try #require(CalendarOccurrenceReference(recurringIdentityKey: identity))
        #expect(read.identityKey == identity && CalendarAnswers.key(read) == key && read.calendarID == "mac")

        // The key of the choice says which series it is, and the calendars that hold it say the rest.
        var answers = CalendarAnswers()
        #expect(answers.seriesOccurrences(forKey: key).isEmpty)
        let question = answers.ask(CalendarAnswers.macID, at: old.startDate.addingTimeInterval(-60), upTo: new.endDate)
        answers.settle(question, CalendarAccountFetchResult(events: [new]))
        #expect(answers.seriesOccurrences(forKey: key).map(\.identityKey) == [identity])
        #expect(answers.seriesOccurrences(forKey: identity).map(\.identityKey) == [identity])
        #expect(answers.seriesOccurrences(forKey: "another|2000000000.0").isEmpty && answers.seriesOccurrences(forKey: "g1").isEmpty)
        for other in ["next-meeting", "meeting:7", "", unifiedKey(calendarID: "mac")] {
            #expect(CalendarOccurrenceReference(recurringIdentityKey: other) == nil)
        }

        var choices = MeetingModelChoices()
        choices.set(.init(finalID: whisper.id), for: .event(old))
        choices.move(from: key, to: new)
        #expect(choices.choice(for: .event(new))?.finalID == whisper.id && choices.entries.count == 1)
        #expect(choices.entries.values.first?.expiresAt == new.endDate.addingTimeInterval(MeetingModelChoices.retention))
        // Nothing is left to bring back what was reset at the new time.
        choices.set(nil, for: .event(new))
        choices.move(from: key, to: new)
        #expect(choices.entries.isEmpty)

        choices.set(.init(finalID: MeetingFinalModel.mistralID), for: .event(old))
        choices.set(.init(finalID: whisper.id), for: .event(new))
        choices.move(from: key, to: new)
        #expect(choices.choice(for: .event(new))?.finalID == whisper.id && choices.entries.count == 1)
    }

    /// After a restart, or while an account does not answer, only one calendar tells of the meeting. Its copy
    /// did not name the one the pick stood under, so the default model ran.
    @Test("a choice is found under every calendar's copy of its meeting, also when only one calendar answers")
    func everyCopyFindsTheChoice() throws {
        func event(_ id: String, _ source: UnifiedCalendarEvent.CalendarSource, at seconds: TimeInterval = 0) -> UnifiedCalendarEvent {
            let start = Date(timeIntervalSince1970: 2_000_000_000 + seconds)
            return UnifiedCalendarEvent(id: id, title: "Planning", startDate: start, endDate: start.addingTimeInterval(1800),
                                        isAllDay: false, source: source, calendarID: id)
        }
        let mac = event("m1", .eventKit), account = event("g1", .googleCalendar), other = event("m2", .eventKit, at: 7200)
        let macKey = CalendarAnswers.key(mac), accountKey = CalendarAnswers.key(account), otherKey = CalendarAnswers.key(other)
        var picked = MeetingModelChoices()
        picked.set(.init(finalID: whisper.id), for: .event(account), copies: [accountKey, macKey])
        let restarted = try JSONDecoder().decode(MeetingModelChoices.self, from: JSONEncoder().encode(picked))
        #expect(restarted == picked)
        #expect(restarted.choice(for: .event(mac))?.finalID == whisper.id)
        #expect(restarted.choice(for: .event(other)) == nil)

        // The Mac answers alone, so nothing it says names the account's copy.
        var followed = restarted
        followed.follow([mac, other], known: [macKey: [macKey], otherKey: [otherKey]])
        #expect(Set(followed.entries.keys) == [macKey])
        #expect(followed.choice(for: .event(account))?.finalID == whisper.id && followed.choice(for: .event(other)) == nil)

        // A reset from either copy leaves nothing that comes back.
        for copy in [mac, account] {
            var reset = followed
            reset.set(nil, for: .event(copy))
            reset.follow([mac, other], known: [macKey: [macKey, accountKey], otherKey: [otherKey]])
            #expect(reset.choice(for: .event(mac)) == nil && reset.choice(for: .event(account)) == nil)
        }

        // Two copies that were picked for apart keep both sides, and the listed one wins.
        var apart = MeetingModelChoices()
        apart.set(.init(liveID: "off"), for: .event(mac))
        apart.set(.init(finalID: whisper.id, liveID: "other"), for: .event(account))
        apart.follow([mac], known: [macKey: [macKey, accountKey]])
        #expect(apart.choice(for: .event(mac)) == .init(finalID: whisper.id, liveID: "off") && apart.entries.count == 1)

        // Copies that turn out to be two meetings no longer share a choice.
        followed.follow([mac, account], known: [macKey: [macKey], accountKey: [accountKey]])
        #expect(followed.choice(for: .event(mac))?.finalID == whisper.id && followed.choice(for: .event(account)) == nil)
    }

    /// The key of a meeting that is in no series.
    private func unifiedKey(calendarID: String) -> String {
        CalendarOccurrenceReference(provider: .eventKit, calendarID: calendarID, eventID: "one", originalStartTime: Date()).identityKey
    }

    @Test("removing Mistral takes only the hosted side out of every choice, and old meetings are forgotten in order")
    func hostedAndMeetingChoices() {
        var choices = MeetingModelChoices()
        choices.set(.init(finalID: MeetingFinalModel.mistralID, liveID: "off"), for: .nextMeeting)
        choices.set(.init(liveID: hostedLive.id), for: .event(key: "event", end: Date()))
        choices.set(.init(finalID: whisper.id), for: .meeting(id: 7))
        choices.dropHosted()
        #expect(choices.choice(for: .nextMeeting) == .init(liveID: "off"))
        #expect(choices.choice(occurrenceKey: "event") == nil)
        #expect(choices.choice(for: .meeting(id: 7))?.finalID == whisper.id)
        for id in 8..<(8 + Int64(MeetingModelChoices.meetingLimit)) { choices.set(.init(finalID: whisper.id), for: .meeting(id: id)) }
        #expect(choices.choice(for: .meeting(id: 7)) == nil && choices.choice(for: .meeting(id: 8)) != nil)
    }

    @Test("live text goes to a model on this Mac when Mistral is removed, and only to Off without one")
    func removedLiveDefault() {
        var config = AppConfig()
        config.meetingFinalHostedModel = MeetingFinalModel.mistralID
        config.enableLiveStreamingPartials = true
        config.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.mistralRealtime.rawValue
        var bare = config
        config.moveMistralChoicesToThisMac(live: live)
        #expect(config.defaultMeetingLiveModel == live && config.meetingFinalHostedModel.isEmpty)
        bare.moveMistralChoicesToThisMac(live: .off)
        #expect(bare.defaultMeetingLiveModel == .off && !bare.resolvedMeetingLiveCaptionBackend.isHosted)
        var other = AppConfig()
        other.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.nemotron35.rawValue
        other.moveMistralChoicesToThisMac(live: .off)
        #expect(other.resolvedMeetingLiveCaptionBackend == .nemotron35)
    }

    @Test("settings from before this feature load, and damaged choices do not reset the rest")
    func settingsCompatibility() throws {
        let plain = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(plain.meetingFinalHostedModel.isEmpty && !plain.mistralAudioConsent && plain.meetingModelChoices.entries.isEmpty)
        let damaged = try JSONDecoder().decode(AppConfig.self, from: Data(#"{"meeting_model_choices":[1],"sound_enabled":false}"#.utf8))
        #expect(damaged.meetingModelChoices.entries.isEmpty && !damaged.soundEnabled)
    }

    // MARK: RULES
    @Test("a final pass runs for Mistral and for a pick that did not write the text")
    func finalPassRule() {
        func needs(_ model: MeetingFinalModel, _ source: MeetingModelResolution.Source, _ used: Set<String>) -> Bool {
            MeetingModelResolver.needsFinalPass(final: model, source: source, modelsUsedWhileRecording: used)
        }
        #expect(needs(.mistral, .standard, [parakeet.id]))
        #expect(!needs(parakeet, .standard, [whisper.id]))
        #expect(!needs(whisper, .storedForMeeting, [whisper.id]))
        #expect(needs(whisper, .duringMeeting, [parakeet.id, whisper.id]))
    }

    @Test("stored model ids read back as names, several of them in order")
    func names() {
        #expect(MeetingFinalModel.madeByText(storedIDs: nil) == nil)
        #expect(MeetingFinalModel.madeByText(storedIDs: "\(parakeet.id),\(MeetingFinalModel.mistralID)")
            == "\(parakeet.label), Voxtral Small 3.1")
        #expect(MeetingFinalModel.madeByText(storedIDs: "old:retired") == "retired")
        for option in BackendOption.catalog(appleSpeechAvailable: true).all where option.supportsMeetingTranscription {
            #expect(MeetingFinalModel(id: MeetingFinalModel.id(for: option)) == .local(option))
        }
        #expect(MistralAccess.availability(apiKey: "k", isPrivateMode: true) == .blocked(MistralAccess.privateModeReason))
        #expect(MistralAccess.availability(apiKey: " ", isPrivateMode: false) == .notConnected)
        #expect(MistralAccess.availability(apiKey: "k", isPrivateMode: false) == .ready)
        #expect(MistralAccess.permission(apiKey: "k", isPrivateMode: false, hasConsent: true) == .ready)
        #expect(MistralAccess.permission(apiKey: "k", isPrivateMode: false, hasConsent: false) == .blocked(MistralAccess.consentReason))
        #expect(MistralAccess.permission(apiKey: "", isPrivateMode: false, hasConsent: false) == .notConnected)
    }

    // MARK: DATABASE
    @Test("a meeting keeps the model that made its transcript")
    func databaseColumn() throws {
        let store = DictationStore(databaseURL: FileManager.default.temporaryDirectory.appendingPathComponent("model-\(UUID().uuidString).db"))
        try store.migrateIfNeeded()
        let id = try store.insertMeeting(title: "Synthetic", calendarEventID: nil, startTime: Date(), endTime: Date(),
                                         rawTranscript: "Text", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
        #expect(try store.meeting(id: id)?.transcriptionModel == nil)
        try store.updateMeetingTranscriptionModel(id: id, model: MeetingFinalModel.mistralID)
        try store.migrateIfNeeded()
        #expect(try store.meeting(id: id)?.transcriptionModel == MeetingFinalModel.mistralID)
        #expect(try store.recentMeetings(limit: 1).first?.transcriptionModel == MeetingFinalModel.mistralID)
    }
}

@Suite("Meeting model menu")
@MainActor
struct MeetingModelMenuTests {
    private func menu(_ scope: MeetingModelMenu.Scope = .activeMeeting, final: MeetingFinalModel = .local(.parakeetMultilingual),
                      live: MeetingLiveModel = .off, mistral: MeetingModelAvailability = .ready, languages: [String] = [],
                      consent: Bool = false, own: Bool = false) -> MeetingModelMenu {
        MeetingModelMenu(
            scope: scope, final: final, live: live, hasOwnChoice: own,
            defaultFinal: .local(.parakeetMultilingual), defaultLive: .off,
            finalOptions: MeetingModelCatalog.finalOptions(
                compatible: [.parakeetMultilingual, .parakeetEnglish, .whisperSmall], isDownloaded: { $0 != .whisperSmall },
                mistral: mistral, languages: languages),
            liveOptions: MeetingModelCatalog.liveOptions(availableIDs: [], finalModelHasPreview: true, mistral: mistral, languages: languages),
            needsConsent: !consent
        )
    }

    private func actions(_ sections: [TranscriberActionSection]) -> [TranscriberAction] { sections.flatMap(\.actions) }

    @Test("the first page names both models and says what each choice changes")
    func rootPage() throws {
        let rows = actions(menu(final: .mistral).sections)
        #expect(rows.map(\.title) == ["Final transcript", "Live text", "Make this the default"])
        #expect(rows[1].valueText == "Off")
        #expect(rows[1].subtitle == MeetingModelCopy.liveEffect, "Off is no model, so it names no company")
        #expect(rows[0].subtitle == "Mistral AI · " + MeetingModelCopy.hostedFinalEffect)
        let running = actions(menu(live: .backend(.parakeetRealtimeEOU)).sections)
        #expect(running.prefix(2).map(\.subtitle) == ["NVIDIA · " + MeetingModelCopy.finalEffect,
                                            "NVIDIA · " + MeetingModelCopy.liveEffect])
        #expect(actions(menu().sections).map(\.title) == ["Final transcript", "Live text"], "nothing to save as default")
        #expect(actions(menu(.upcomingEvent, final: .mistral, own: true).sections).map(\.title).last == MeetingModelCopy.useDefaultTitle)
        #expect(actions(menu(.standard, final: .mistral).sections).count == 2)
    }

    @Test("Re-transcribe says under the name that a model sends audio, so the name is never cut")
    func rerunSaysWhereAudioGoes() throws {
        let hosted = try #require(menu().finalSections(prefix: "again", isRerun: true) { _ in }.flatMap(\.actions)
            .first { $0.id == "again-" + MeetingFinalModel.mistralID })
        #expect(hosted.badges.isEmpty
                && hosted.subtitle?.hasPrefix("Mistral AI · " + MistralSettingsCopy.sendsAudio) == true)
    }

    @Test("every model stays listed, with the one step that makes it usable")
    func fixingActions() throws {
        var downloaded: BackendOption?
        var connected = 0
        var picked: [MeetingFinalModel] = []
        var sut = menu(mistral: .notConnected)
        sut.onDownload = { downloaded = $0 }
        sut.onConnect = { connected += 1 }
        sut.onFinal = { picked.append($0) }
        let rows = actions(sut.finalSections(prefix: "t", onPick: sut.onFinal))
        #expect(rows.count == 4)
        let whisper = try #require(rows.first { $0.title == BackendOption.whisperSmall.label })
        #expect(whisper.valueText == "Download")
        #expect(whisper.valueIsStep, "the step wears the outlined regular button, not a bare word")
        let size = ModelsDownloadLogic.sizeText(BackendOption.whisperSmall.sizeLabel)
        #expect(whisper.subtitle == "OpenAI · Not downloaded, " + size)
        #expect(!size.contains("~"))
        whisper.perform()
        #expect(downloaded == .whisperSmall)
        let hosted = try #require(rows.first { $0.title == MeetingFinalModel.mistral.label })
        #expect(hosted.valueText == "Connect")
        #expect(hosted.valueIsStep)
        #expect(hosted.subtitle == "Mistral AI · Not connected", "the company is named once")
        #expect(MeetingModelAvailability.notConnected.reason == "Mistral is not connected")
        #expect(hosted.badges.first?.text == MeetingModelCopy.sendsAudio)
        hosted.perform()
        #expect(connected == 1 && picked.isEmpty)
        let ready = try #require(rows.first { $0.title == BackendOption.parakeetMultilingual.label })
        #expect(ready.mark == .on)
        #expect(ready.valueText == nil && !ready.valueIsStep, "a chosen model keeps its plain value")
    }

    @Test("the first hosted pick asks once in plain words, later ones do not")
    func consent() throws {
        var agreed = 0
        var picked: [MeetingFinalModel] = []
        var sut = menu()
        sut.onConsent = { agreed += 1 }
        sut.onFinal = { picked.append($0) }
        func hosted(_ menu: MeetingModelMenu) throws -> TranscriberAction {
            try #require(actions(menu.finalSections(prefix: "t", onPick: menu.onFinal)).first { $0.title == MeetingFinalModel.mistral.label })
        }
        let question = actions(try #require(try hosted(sut).children))
        #expect(question.map(\.title) == [MeetingModelCopy.consentYesTitle, MeetingModelCopy.consentNoTitle])
        question[1].perform()
        #expect(agreed == 0 && picked.isEmpty)
        question[0].perform()
        #expect(agreed == 1 && picked == [.mistral])
        sut.needsConsent = false
        let direct = try hosted(sut)
        #expect(direct.children == nil)
        direct.perform()
        #expect(agreed == 1 && picked.count == 2)
    }

    @Test("a model says when it cannot write the language, and Privacy mode names itself")
    func limits() throws {
        let rows = actions(menu(mistral: .blocked(MistralAccess.privateModeReason), languages: ["nl", "ur"]).finalSections(prefix: "t") { _ in })
        #expect(rows.first { $0.title == BackendOption.parakeetEnglish.label }?.subtitle == "NVIDIA · English only")
        let hosted = try #require(rows.first { $0.title == MeetingFinalModel.mistral.label })
        #expect(!hosted.isEnabled)
        #expect(hosted.subtitle?.contains("Privacy mode") == true && hosted.subtitle?.contains("Urdu") == true)
        #expect(menu().liveSections[0].note == MeetingModelCopy.liveNote)
    }

    @Test("Use the default says off as a plain word and keeps the capitals of a model name")
    func useDefaultSentence() throws {
        let sut = menu(.upcomingEvent, final: .mistral, own: true)
        let off = try #require(actions(sut.sections).first { $0.id == "event-use-default" })
        #expect(off.subtitle == "\(sut.defaultFinal.label), live text off")

        var named = sut
        named.defaultLive = .backend(.parakeetRealtimeEOU)
        let model = try #require(actions(named.sections).first { $0.id == "event-use-default" })
        #expect(model.subtitle == "\(named.defaultFinal.label), live text \(named.defaultLive.label)")
    }

    @Test("every page of models and the question before audio leaves ask as every model search does")
    func modelPageSearch() throws {
        let models = menu().finalSections(prefix: "retranscribe", isRerun: true) { _ in }
        let search = try #require(models.first?.pageSearch)
        #expect(search.placeholder == "Search models…")
        #expect(search.label == "Search models")
        #expect(search.emptyMessage == "No matching models")
        #expect(menu().liveSections.first?.pageSearch == MeetingModelCopy.modelSearch)
        #expect(MeetingModelMenu.consentSections(prefix: "retranscribe-mistral") {}.first?.pageSearch
                == MeetingModelCopy.modelSearch)
    }

    @Test("a page of models starts at the current one, so Return keeps it")
    func pageStartsAtTheCurrentModel() throws {
        let sut = menu(final: .mistral)
        let current = "active-final-" + MeetingFinalModel.mistralID
        let page = try #require(actions(sut.sections).first { $0.id == "active-final" })
        var state = TranscriberActionPanelState()
        state.open()
        #expect(state.selectedID(root: sut.sections) == "active-final")
        _ = state.run(page)
        #expect(state.selectedID(root: sut.sections) == current)
        state.query = "parakeet"
        #expect(state.selectedID(root: sut.sections) != current, "a search starts at its first match")

        let again = menu(final: .mistral).finalSections(prefix: "again", isRerun: true) { _ in }
        state.open()
        state.openPage(title: "Re-transcribe", sections: again)
        #expect(state.selectedID(root: []) == "again-" + MeetingFinalModel.mistralID)

        let hosted = TranscriberMenuPanelModel(request: .init(title: "Models", sections: sut.sections, variant: .list))
        hosted.open()
        hosted.run(page)
        #expect(hosted.selectedID == current)
    }

    @Test("a list of switches starts at its first row, so Return turns nothing off that was only looked at")
    @MainActor func switchesStartAtTheTop() {
        let word = CustomWord(word: "fenkaru", replacement: nil, tags: ["Names"])
        let tags = DictionaryListLogic.tagsPanelSections(for: word, allTags: ["Clients", "Names"], id: "tags", onToggle: { _ in }, onAdd: {})
        var state = TranscriberActionPanelState()
        state.open()
        state.openPage(title: "Tags", sections: tags)
        #expect(state.selectedID(root: []) == "tags-Clients")
        // Fails when Add tag sits among the switches again, where running it would only tick it.
        #expect(tags.map(\.kind) == [.checkbox, .plain] && tags.first?.staysOpen == true)
        #expect(tags.last?.actions.map(\.id) == ["tags-add"])

        #expect(TranscriberActionPanelLogic.checkedID(in: tags) == nil, "a list of switches holds no choice to open on")

        // The rule reads the kind of the list, so a check mark in a plain one is no choice either.
        func marked(_ kind: TranscriberActionGroupKind) -> [TranscriberActionSection] {
            [TranscriberActionSection(id: "rows", actions: [
                TranscriberAction(id: "a", title: "A", symbol: "", mark: .off), TranscriberAction(id: "b", title: "B", symbol: "", mark: .on),
            ], kind: kind)]
        }
        #expect(TranscriberActionPanelLogic.startID(in: marked(.checkbox), isPage: true, query: "") == "a")
        #expect(TranscriberActionPanelLogic.startID(in: marked(.plain), isPage: true, query: "") == "a")
        #expect(TranscriberActionPanelLogic.startID(in: marked(.radio), isPage: true, query: "") == "b")
    }

    @Test("a live model has one name in the control, in Settings and on the Models page")
    func oneNamePerLiveModel() {
        for backend in MeetingLiveCaptionBackend.allCases {
            #expect(MeetingLiveModel.backend(backend).label == backend.label)
        }
        #expect(MeetingLiveCaptionBackend.parakeetRealtimeEOU.label == MeetingLiveCaptionModelStore.label)
    }

    @Test("rows of two scopes in one list never share an id")
    func uniqueIDs() {
        let both = menu(.nextMeeting, final: .mistral, own: true).sections + menu(.standard).sections
        let ids = both.map(\.id) + actions(both).map(\.id)
        #expect(Set(ids).count == ids.count)
    }
}
