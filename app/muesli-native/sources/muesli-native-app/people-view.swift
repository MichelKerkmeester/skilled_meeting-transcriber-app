// ───────────────────────────────────────────────────────────────
// MODULE: People View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. PEOPLE VIEW
/// Everyone with a stored voice as a keyboard list: the search bar with its scope menu on top, one
/// line per person and per unnamed voice, the selected one detailed in the pane on the right, and
/// the action bar with Return to play the sample. Everything else is in the Command-K panel.
struct PeopleView: View {
    let appState: AppState
    let controller: MuesliController
    /// Shared with the dashboard, which draws the bottom edge of the list.
    let chrome: MeetingsListChrome
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.peopleInitialSelection) private var initialSelection
    @State private var model: PeopleViewModel
    @State private var presentationCatalog = SettingsPresentationCatalog()
    @State private var list = ActivityListModel()
    @State private var search = ""
    @State private var scope: PeopleScope = .everyone
    @FocusState private var searchFocused: Bool
    @State private var player = SpeakerSamplePlayer()
    @State private var playbackNotes: [Int64: String] = [:]
    @State private var sheets = PeopleSheetFlow()
    @State private var undoFailedBatchID: String?
    @State private var renameTarget: PersonWithVoice?
    @State private var renameText = ""
    @State private var contactNameTarget: PersonWithVoice?
    @State private var forgetTarget: PersonWithVoice?
    @State private var sampleToDelete: PersonVoiceSample?
    @State private var mergeChoice: DuplicateMeetingPeople?
    @State private var confirmForgetAll = false

    @MainActor
    init(appState: AppState, controller: MuesliController, chrome: MeetingsListChrome? = nil) {
        self.appState = appState
        self.controller = controller
        self.chrome = chrome ?? MeetingsListChrome()
        _model = State(initialValue: PeopleViewModel(controller: controller))
    }

    /// Everything the keyboard, the panel, the pane and the bar read from one render.
    private struct ListState {
        let sections: [PeopleListSection]
        let order: [String]
        let selection: String?
        let item: PeopleListItem?
        let root: [MuesliActionSection]
    }

    private var listState: ListState {
        let sections = PeopleListLogic.sections(people: model.people, unnamed: model.unnamedVoices, query: search, scope: scope)
        let order = PeopleListLogic.order(sections)
        let selection = PeopleListLogic.effectiveSelection(list.selection, order: order)
        let item = PeopleListLogic.item(selection, in: sections)
        return ListState(sections: sections, order: order, selection: selection, item: item, root: actionSections(item))
    }

    var body: some View {
        let state = listState
        return dialogs(focusBehaviors(listBehaviors(content(state), state: state)))
            .environment(\.muesliSettingDefinitions, presentationCatalog.definitions(for: controller))
            .task { await model.reload() }
            .task { await model.followNameChanges() }
            .task(id: state.selection) { await follow(state.item) }
            .onChange(of: model.people) { _, _ in
                Task { await model.loadCalibration(margin: appState.config.speakerMatchMargin) }
            }
            .onChange(of: model.errorMessage) { _, message in
                if let message { AccessibilityNotification.Announcement(message).post() }
            }
            .sheet(item: $sheets.presented, onDismiss: {
                Task { await model.reload() }
                sheets.didDismiss()
            }) { sheet in
                switch sheet {
                case .settings: settingsSheet
                case .review: reviewSheet
                }
            }
    }

    private func content(_ state: ListState) -> some View {
        GeometryReader { proxy in
            let showsPane = MeetingsListLogic.showsDetailPane(width: proxy.size.width) && state.item != nil
            VStack(spacing: 0) {
                searchRow
                HStack(spacing: 0) {
                    listColumn(state)
                    if showsPane, let item = state.item {
                        Rectangle().fill(MuesliTheme.listHairline).frame(width: 1)
                        pane(item)
                            .frame(width: rem(MeetingsListLogic.detailPaneWidth))
                    }
                }
            }
        }
        .background(MuesliTheme.backgroundBase)
        // A long list puts the end of the page out of sight, so an error stays pinned in view.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let message = pinnedErrorMessage {
                PeopleErrorNotice(message: message)
                    .padding(.horizontal, rem(16))
                    .padding(.vertical, rem(8))
                    .background(MuesliTheme.backgroundBase)
            }
        }
    }

    private func listBehaviors(_ view: some View, state: ListState) -> some View {
        view
            .overlay(alignment: .bottomTrailing) {
                if list.panel.isOpen {
                    ActivityActionPanelOverlay(model: list, root: state.root)
                }
            }
            .muesliKeyMonitor(isActive: sheets.presented == nil, editorShortcuts: [PeopleShortcuts.ask]) { command, focus in
                if case .shortcut(let shortcut) = command, shortcut == PeopleShortcuts.ask { list.panel.close(); controller.showMeetingChatWindow(); return true }
                return list.handle(command, focus: focus, order: state.order, root: state.root, chrome: chrome, query: $search) { _ in
                    runPrimary(state.item) }
            }
            .onChange(of: state.order) { previous, current in
                list.selection = MuesliListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
            }
            .onChange(of: barContent(count: state.order.count, item: state.item), initial: true) { _, content in
                chrome.bar = content
            }
            .onChange(of: chrome.primaryRequest) { _, _ in runPrimary(state.item) }
            .onChange(of: chrome.actionsRequest) { _, _ in list.togglePanel(chrome: chrome) }
            .onChange(of: chrome.secondaryRequest) { _, _ in
                if case .person(let person) = state.item { beginRename(person) }
            }
    }

    private func focusBehaviors(_ view: some View) -> some View {
        view
            .onChange(of: list.panel.isOpen) { _, open in
                if !open { searchFocused = true }
            }
            .onChange(of: chrome.chatPanelOpen) { _, open in
                if !open && !list.panel.isOpen { searchFocused = true }
            }
            .onChange(of: search) { _, _ in list.selection = nil }
            .onChange(of: scope) { _, _ in list.selection = nil }
            .onAppear {
                searchFocused = true
                if let initialSelection { list.selection = initialSelection }
                switch openPanelOnAppear {
                case .actions: list.togglePanel(chrome: chrome)
                case .chat: chrome.toggleChatPanel()
                case .none: break
                }
            }
            .onDisappear {
                chrome.chatPanelOpen = false
                list.panel.close()
                player.stop()
            }
    }

    /// The pane follows the list: a person's samples, meetings and merge candidates load when the
    /// person is selected, and a sample that plays stops when the selection moves on.
    private func follow(_ item: PeopleListItem?) async {
        let personID: String? = if case .person(let person) = item { person.personID } else { nil }
        guard personID != model.selectedPersonID else { return }
        player.stop()
        await model.select(personID: personID)
    }

    // MARK: - 3. LIST

    private var searchRow: some View {
        MuesliSearchBar("Search people…", text: $search, isFocused: $searchFocused,
                        accessibilityLabel: "Search people", accessibilityIdentifier: "people.search") {
            Menu {
                ForEach(PeopleScope.allCases) { option in
                    Button {
                        scope = option
                    } label: {
                        if scope == option {
                            Label(option.label, systemImage: "checkmark")
                        } else {
                            Text(option.label)
                        }
                    }
                }
            } label: {
                MuesliScopeChipLabel(title: scope.label)
            }
            .muesliScopeChip()
            .help("Show everyone, named voices or unnamed voices")
        }
    }

    @ViewBuilder
    private func listColumn(_ state: ListState) -> some View {
        // A read that failed has no people to show, so the column carries the failure instead of
        // an empty state that would read as a real answer.
        if !model.hasLoaded && model.loadFailed {
            PeopleErrorLine(message: model.errorMessage ?? "Voices could not be loaded.")
                .padding(rem(16))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else if !model.hasLoaded {
            ProgressView()
                .controlSize(MuesliTheme.controlSize(.small))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if model.people.isEmpty && model.unnamedVoices.isEmpty {
            ScrollView { emptyVoices.padding(.horizontal, rem(24)) }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if state.sections.isEmpty {
            VStack(spacing: MuesliTheme.spacing12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: rem(40), weight: .thin))
                    .foregroundStyle(MuesliTheme.textTertiary)
                Text("No matching people")
                    .font(MuesliTheme.title3())
                    .foregroundStyle(MuesliTheme.textSecondary)
                Text(scope == .everyone ? "Try another search" : "Try another search or show everyone")
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textTertiary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            listScroll(state)
        }
    }

    private func listScroll(_ state: ListState) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(state.sections.enumerated()), id: \.element.id) { index, section in
                        if let hero = PeopleListLogic.hero(for: section, totalPeople: model.people,
                                                           totalUnnamed: model.unnamedVoices.count,
                                                           truncated: model.unnamedTruncated,
                                                           searching: !search.trimmingCharacters(in: .whitespaces).isEmpty) {
                            PeopleSectionHero(hero: hero, onNameNext: hero.needsAction ? {
                                guard let first = section.items.first else { return }
                                list.selection = first.id
                                runPrimary(first)
                            } : nil,
                            // Return names a voice only while an unnamed one is selected.
                            showsReturnHint: section.items.contains { $0.id == list.selection })
                            .padding(.top, rem(index == 0 ? 6 : 28))
                            .padding(.bottom, rem(6))
                        } else {
                            MuesliListSectionHeader(title: section.title)
                        }
                        ForEach(section.items) { item in
                            row(item, selected: state.selection == item.id)
                                .id(item.id)
                        }
                        if section.id == "unnamed" && model.unnamedTruncated {
                            Text("Showing the \(PeopleViewModel.unnamedVoiceLimit) most recent unnamed voices.")
                                .font(MuesliTheme.font(size: 12))
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .padding(.horizontal, rem(10))
                                .padding(.vertical, rem(8))
                        }
                    }
                }
                .padding(.horizontal, rem(6))
                .padding(.top, rem(4))
                .padding(.bottom, rem(12))
            }
            .onChange(of: list.scrollTarget) { _, target in
                guard let target else { return }
                proxy.scrollTo(target)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func row(_ item: PeopleListItem, selected: Bool) -> some View {
        let title: String
        let subtitle: String?
        let avatar: String
        switch item {
        case .person(let person):
            title = person.displayName; subtitle = nil; avatar = person.displayName
        case .voice(let voice):
            title = voice.speakerLabel; subtitle = voice.meetingTitle; avatar = "?"
        }
        let actions = itemActions(item)
        return MuesliListRow(
            icon: .avatar(avatar),
            title: title,
            subtitle: subtitle,
            accessories: PeopleListLogic.accessories(for: item),
            isSelected: selected,
            accessibilityHint: PeopleListLogic.primaryLabel(for: item) ?? "Open",
            onSelect: { list.selection = item.id },
            onActivate: {
                list.selection = item.id
                runPrimary(item)
            }
        )
        .muesliItemContextMenu(
            itemID: item.id,
            title: title,
            sections: actions.isEmpty ? [] : [MuesliActionSection(id: "person", title: title, actions: actions)],
            isEnabled: !actions.isEmpty,
            onSelect: { list.selection = item.id },
            onClose: { searchFocused = true }
        )
    }

    @ViewBuilder
    private func pane(_ item: PeopleListItem) -> some View {
        switch item {
        case .person(let person):
            PersonVoiceDetailView(
                person: person,
                model: model,
                player: player,
                playbackNotes: playbackNotes,
                onPlay: { togglePlayback($0) },
                onDeleteSample: { sampleToDelete = $0 },
                onOpenMeeting: { controller.showMeetingDocument(id: $0) }
            )
        case .voice(let voice):
            UnnamedVoiceDetailView(voice: voice, onOpenMeeting: { controller.showMeetingDocument(id: voice.meetingID) })
        }
    }

    // MARK: - 4. ACTIONS AND BAR

    /// Return: a person's first sample plays or stops; an unnamed voice opens its meeting, where
    /// its speaker label is named.
    private func runPrimary(_ item: PeopleListItem?) {
        switch item {
        case .person:
            guard let sample = model.samples.first else {
                list.showToast(model.hasLoadedSamples ? "No voice sample to play" : "Loading the voice sample")
                return
            }
            togglePlayback(sample)
        case .voice(let voice):
            controller.showMeetingDocument(id: voice.meetingID)
        case nil:
            break
        }
    }

    private func togglePlayback(_ sample: PersonVoiceSample) {
        if player.playingSampleID == sample.id {
            player.stop()
            return
        }
        Task { @MainActor in
            let result = await player.play(
                sampleID: sample.id,
                recordingURL: sample.recordingURL,
                start: sample.sampleStart,
                end: sample.sampleEnd
            )
            // The player only says what the kept file allowed, so the pane explains a refusal.
            playbackNotes[sample.id] = Self.playbackNote(result)
        }
    }

    static func playbackNote(_ result: SpeakerSamplePlayback) -> String? {
        switch result {
        case .ready, .superseded: return nil
        case .missingRecording: return "The recording of this meeting is not kept, so this sample cannot play."
        case .unreadableRecording: return "The recording of this meeting could not be read."
        case .emptyRange: return "This sample has no playable range in the recording."
        case .couldNotStart: return "The sound output could not start, so this sample cannot play."
        }
    }

    private func beginRename(_ person: PersonWithVoice) {
        if person.namedByContacts {
            contactNameTarget = person
        } else {
            renameText = person.displayName
            renameTarget = person
        }
    }

    private func actionSections(_ item: PeopleListItem?) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        switch item {
        case .person(let person):
            sections.append(MuesliActionSection(id: "person", title: person.displayName, actions: itemActions(.person(person))))
        case .voice(let voice):
            sections.append(MuesliActionSection(id: "voice", title: voice.speakerLabel, actions: itemActions(.voice(voice))))
        case nil:
            break
        }
        sections.append(MuesliActionSection(id: "screen", title: "People", actions: screenActions()))
        return sections
    }

    /// The panel actions of one row, offered again on a right click.
    private func itemActions(_ item: PeopleListItem) -> [MuesliAction] {
        switch item {
        case .voice(let voice):
            return [
                MuesliAction(id: "name-voice", title: "Name voice", symbol: "person.crop.circle.badge.questionmark",
                             shortcut: PeopleShortcuts.primary) {
                    controller.showMeetingDocument(id: voice.meetingID)
                },
            ]
        case .person(let person):
            let isSelected = model.selectedPersonID == person.personID
            let samples = isSelected ? model.samples : []
            let meetings = isSelected ? model.meetings : []
            let candidates = isSelected ? model.mergeCandidates : []
            var actions = [
                MuesliAction(id: "play", title: player.playingSampleID == samples.first?.id && !samples.isEmpty ? "Stop sample" : "Play sample",
                             symbol: "play.fill", isEnabled: !samples.isEmpty) {
                    if let sample = samples.first { togglePlayback(sample) }
                },
                MuesliAction(id: "rename", title: "Rename…", symbol: "pencil", shortcut: PeopleShortcuts.rename) {
                    beginRename(person)
                },
                MuesliAction(id: "merge", title: "Merge with…", symbol: "person.2", shortcut: PeopleShortcuts.merge,
                             isEnabled: !candidates.isEmpty,
                             children: [MuesliActionSection(id: "merge-options", actions: candidates.map { pair in
                                 let other = pair.first.personID == person.personID ? pair.second : pair.first
                                 return MuesliAction(id: "merge-\(pair.id)", title: other.displayName, symbol: "person.crop.circle") {
                                     mergeChoice = pair
                                 }
                             })]),
            ]
            if !meetings.isEmpty {
                actions.append(MuesliAction(id: "meetings", title: "Open a meeting…", symbol: "doc.text",
                                            children: [MuesliActionSection(id: "meeting-options", actions: meetings.map { meeting in
                                                MuesliAction(id: "meeting-\(meeting.id)", title: meeting.title, symbol: "doc.text") {
                                                    controller.showMeetingDocument(id: meeting.id)
                                                }
                                            })]))
            }
            if !samples.isEmpty {
                actions.append(MuesliAction(id: "delete-sample", title: "Delete a sample…", symbol: "trash", role: .destructive,
                                            children: [MuesliActionSection(id: "sample-options", actions: samples.map { sample in
                                                MuesliAction(id: "sample-\(sample.id)",
                                                             title: "\(sample.meetingTitle), \(PeopleListLogic.dayMonth(sample.createdAt))",
                                                             symbol: "waveform", role: .destructive) {
                                                    sampleToDelete = sample
                                                }
                                            })]))
            }
            actions.append(MuesliAction(id: "forget", title: "Forget voice…", symbol: "trash", shortcut: PeopleShortcuts.forget,
                                        role: .destructive) {
                forgetTarget = person
            })
            return actions
        }
    }

    private func screenActions() -> [MuesliAction] {
        var actions = [
            MuesliAction(id: "ask", title: "Ask about meetings", symbol: "bubble.left.and.text.bubble.right",
                         shortcut: PeopleShortcuts.ask) {
                list.panel.close()
                controller.showMeetingChatWindow()
            },
            MuesliAction(id: "review", title: "Review older meetings…", symbol: "waveform.badge.magnifyingglass") {
                sheets.open(.review)
            },
            MuesliAction(id: "settings", title: "Voice settings and calibration…", symbol: "slider.horizontal.3") {
                sheets.open(.settings)
            },
        ]
        actions.append(MuesliAction(id: "forget-all", title: "Forget all voices…", symbol: "trash", role: .destructive,
                                    isEnabled: !ForgetAllVoicesButton.isDisabled(loadFailed: model.loadFailed,
                                                                                 peopleEmpty: model.people.isEmpty,
                                                                                 unnamedEmpty: model.unnamedVoices.isEmpty)) {
            confirmForgetAll = true
        })
        return actions
    }

    private func barContent(count: Int, item: PeopleListItem?) -> MeetingsActionBarContent {
        let renames: Bool = if case .person = item { true } else { false }
        return MeetingsActionBarContent(title: "People", detail: PeopleListLogic.peopleCount(count),
                                        toast: list.toast,
                                        secondaryLabel: renames ? "Rename" : nil,
                                        secondaryShortcut: renames ? PeopleShortcuts.rename : nil,
                                        primaryLabel: PeopleListLogic.primaryLabel(for: item))
    }

    // MARK: - 5. DIALOGS

    private func dialogs(_ view: some View) -> some View {
        view
            .alert("Rename \(renameTarget?.displayName ?? "")", isPresented: Binding(
                get: { renameTarget != nil }, set: { if !$0 { renameTarget = nil } }
            )) {
                TextField("Name", text: $renameText)
                Button("Rename") {
                    guard let person = renameTarget else { return }
                    let name = renameText
                    Task {
                        let failure = await model.rename(personID: person.personID, to: name)
                        list.showToast(failure ?? "Renamed")
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Speaker names in every meeting follow the new name.")
            }
            .alert("\(contactNameTarget?.displayName ?? "This name") comes from Contacts", isPresented: Binding(
                get: { contactNameTarget != nil }, set: { if !$0 { contactNameTarget = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Change the name in Contacts. \(AppIdentity.displayName) takes it the next time this person is added to a meeting.")
            }
            .confirmationDialog("Forget the voice of \(forgetTarget?.displayName ?? "this person")?", isPresented: Binding(
                get: { forgetTarget != nil }, set: { if !$0 { forgetTarget = nil } }
            ), presenting: forgetTarget) { person in
                Button("Forget voice", role: .destructive) {
                    player.stop()
                    Task {
                        if await model.forgetVoices(personID: person.personID) { list.showToast("Voice forgotten") }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text(PeopleConfirmations.forgetVoiceMessage)
            }
            .confirmationDialog("Delete this voice sample?", isPresented: Binding(
                get: { sampleToDelete != nil }, set: { if !$0 { sampleToDelete = nil } }
            ), presenting: sampleToDelete) { sample in
                Button("Delete sample", role: .destructive) {
                    if player.playingSampleID == sample.id { player.stop() }
                    Task { await model.deleteSample(id: sample.id) }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text(PeopleConfirmations.deleteSampleMessage)
            }
            .confirmationDialog("Merge these people?", isPresented: Binding(
                get: { mergeChoice != nil }, set: { if !$0 { mergeChoice = nil } }
            ), titleVisibility: .visible, presenting: mergeChoice) { pair in
                ForEach([pair.first, pair.second], id: \.participantIdentifier) { keep in
                    Button("Merge as \(keep.displayName)") {
                        guard let target = keep.personID,
                              let source = (pair.first.personID == target ? pair.second : pair.first).personID else { return }
                        Task {
                            let failure = await model.merge(targetID: target, sourceID: source)
                            if failure == nil { list.selection = PeopleListLogic.personItemID(target) }
                            list.showToast(failure ?? "Merged")
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { pair in
                Text(pair.evidence.hasPrefix("contact:") ? "Both come from the same contact. Their meetings, voices and email addresses are combined, and you can undo the merge from People in Meetings."
                     : "Both use \(pair.evidence). Their meetings, voices and email addresses are combined, and you can undo the merge from People in Meetings.")
            }
            .confirmationDialog("Forget all voices?", isPresented: $confirmForgetAll) {
                Button("Forget all voices", role: .destructive) {
                    player.stop()
                    Task { await model.forgetAllVoices() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(PeopleConfirmations.forgetAllMessage)
            }
    }

    // MARK: - 6. VOICE SETTINGS SHEET

    /// The switches, the review of older meetings, the calibration and the stored voice data, as the
    /// page drew them below the list before it became a list.
    private var settingsSheet: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
            ScrollView {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing24) {
                    speakerNamesSection
                    reviewSection
                    calibrationSection
                    voiceDataSection
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Spacer()
                Button { sheets.close() } label: { PeopleActionLabel("Done") }
                    .buttonStyle(.muesli(.primary))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(MuesliTheme.spacing24)
        .frame(minWidth: reviewSheetMinimum.width, idealWidth: reviewSheetIdeal.width,
               minHeight: reviewSheetMinimum.height, idealHeight: reviewSheetIdeal.height)
        .background(MuesliTheme.backgroundBase)
        .environment(\.muesliSettingDefinitions, presentationCatalog.definitions(for: controller))
    }

    // MARK: - 7. SECTIONS

    /// The speaker name switches live in Settings only, so this row names them and opens that page.
    private var speakerNamesSection: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            SettingsSectionHeading(title: "Speaker names")
            PeopleCard {
                SettingsRow(
                    label: PeopleViewModel.switches.map(\.label).joined(separator: ", "),
                    description: "These switches are in Settings, under Meetings.",
                    controlWidth: nil
                ) {
                    Button {
                        sheets.close()
                        appState.selectedSettingsPane = .meetings
                        appState.selectedTab = .settings
                    } label: { PeopleActionLabel("Open Settings") }
                        .buttonStyle(.muesli(.secondary))
                }
            }
        }
    }

    private var emptyVoices: some View {
        VStack(spacing: MuesliTheme.spacing16) {
            Image(systemName: "person.wave.2")
                .font(.system(size: rem(22), weight: .regular))
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(56), height: rem(56))
                .background(MuesliTheme.backgroundBase, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge))
                .overlay {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge)
                        .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                }
                .accessibilityHidden(true)
            VStack(spacing: MuesliTheme.spacing8) {
                Text(appState.config.speakerVoiceMemoryEnabled ? "No voices yet" : "Voice memory is off")
                    .font(MuesliTheme.headline())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(emptyVoicesNote)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if appState.config.speakerVoiceMemoryEnabled {
                    Text("An agent can name speakers too, with muesli-cli speakers assign.")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: rem(440))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, MuesliTheme.spacing24)
    }

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            SettingsSectionHeading(title: "Older meetings")
            PeopleCard {
                SettingsRow(
                    label: "Review older meetings",
                    description: "Listens again to meetings with a kept recording and suggests names from stored voices. Nothing is named until you accept it.",
                    controlWidth: nil
                ) {
                    Button { sheets.open(.review) } label: { PeopleActionLabel("Review…") }
                        .buttonStyle(.muesli(.secondary))
                }
                if lastReview != nil {
                    Divider().background(MuesliTheme.surfaceBorder)
                    lastReviewRow
                }
            }
        }
    }

    /// A failed undo speaks for its own review only, so a later review's row starts without it.
    static func showsUndoFailure(failedBatchID: String?, shownBatchID: String?) -> Bool {
        guard let failedBatchID else { return false }
        return failedBatchID == shownBatchID
    }

    /// A review outlives its sheet, so the page offers its undo where the review started.
    @ViewBuilder
    private var lastReviewRow: some View {
        SettingsRow(
            label: "Undo last review",
            description: "Removes the names the last review wrote, including the ones you accepted, and drops the rejections it recorded.",
            controlWidth: nil
        ) {
            Button {
                undoFailedBatchID = nil
                let batchID = lastReview?.report.batchID
                Task {
                    let undone = await SpeakerBackfillLastReviews.shared.undo(
                        for: lastReviewDatabaseURL,
                        config: controller.config
                    )
                    if undone {
                        await model.reload()
                    } else {
                        undoFailedBatchID = batchID
                    }
                }
            } label: {
                PeopleActionLabel("Undo")
            }
            .buttonStyle(.muesli(.destructiveTinted))
        }
        if Self.showsUndoFailure(failedBatchID: undoFailedBatchID, shownBatchID: lastReview?.report.batchID) {
            PeopleErrorLine(message: "The review could not be undone.")
                .padding(.bottom, MuesliTheme.spacing4)
        }
    }

    private var calibrationSection: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            SettingsSectionHeading(title: "Calibration")
            PeopleCard {
                switch model.calibrationCard {
                case .table(let summary):
                    VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                        SettingsNote("From \(summary.sampleCount) confirmed samples in \(summary.meetingCount) meetings. Each meeting is held out once and named from the others, so the rates show how each threshold would name a new meeting.")
                        calibrationGrid(summary.rows)
                        SettingsNote("The row marked Current is the automatic naming threshold. Rates count samples, never names.")
                    }
                case .loading:
                    ProgressView()
                        .controlSize(MuesliTheme.controlSize(.small))
                case .failed:
                    SettingsNote(PeopleViewModel.emptyCalibrationNote(failed: true))
                case .tooFew:
                    SettingsNote(PeopleViewModel.emptyCalibrationNote(failed: false))
                }
            }
        }
    }

    /// The destructive action closes the page in its own card, with what it deletes in view.
    private var voiceDataSection: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            SettingsSectionHeading(title: "Voice data")
            PeopleCard {
                SettingsRow(
                    label: "Stored voices",
                    description: "Every voice sample, automatic speaker name and rejection on this Mac. Names you confirmed, meetings and transcripts stay when you forget them.",
                    controlWidth: nil
                ) {
                    ForgetAllVoicesButton(model: model)
                }
            }
        }
    }

    /// The review sheet's minimum and ideal sizes, capped to the window that presents it and to the
    /// screen. The bases are in unzoomed points.
    private var reviewSheetMinimum: CGSize {
        MuesliZoomWindowSizing.sheetContentSize(base: CGSize(width: 480, height: 420),
                                                factor: MuesliTheme.zoom.factor,
                                                screen: NSScreen.main?.visibleFrame.size,
                                                presenting: presentingContentSize)
    }

    private var reviewSheetIdeal: CGSize {
        MuesliZoomWindowSizing.sheetContentSize(base: CGSize(width: 560, height: 520),
                                                factor: MuesliTheme.zoom.factor,
                                                screen: NSScreen.main?.visibleFrame.size,
                                                presenting: presentingContentSize)
    }

    private var reviewSheet: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
            ScrollView {
                SpeakerBackfillReviewView(controller: controller)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Spacer()
                Button { sheets.close() } label: { PeopleActionLabel("Done") }
                    .buttonStyle(.muesli(.primary))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(MuesliTheme.spacing24)
        // The sheet grows with the zoom but stays inside the screen, so the top zoom steps
        // never push it past a laptop display. At 100% and below it keeps its base size.
        .frame(minWidth: reviewSheetMinimum.width, idealWidth: reviewSheetIdeal.width,
               minHeight: reviewSheetMinimum.height, idealHeight: reviewSheetIdeal.height)
        .background(MuesliTheme.backgroundBase)
    }

    // MARK: - 8. HELPERS

    // The undo a page offers belongs to the last review filed for this database, because a
    // newer finished review replaces the entry the earlier one left.
    private var lastReview: SpeakerBackfillLastReviews.Entry? {
        SpeakerBackfillLastReviews.shared.entry(for: lastReviewDatabaseURL)
    }

    private var lastReviewDatabaseURL: URL {
        controller.speakerIdentityStore.resolvedDatabaseURL
    }

    /// A failed first read already speaks inside the Voices card, so the pinned notice skips it.
    private var pinnedErrorMessage: String? {
        guard let message = model.errorMessage else { return nil }
        if model.selectedPerson == nil && !model.hasLoaded && model.loadFailed { return nil }
        return message
    }

    private var emptyVoicesNote: String {
        guard appState.config.speakerVoiceMemoryEnabled else {
            return "Turn on Remember voices in Settings, under Meetings, to keep voice samples. Press Command-K and choose Voice settings and calibration to go there."
        }
        return "Use Who is this on a speaker label in a meeting, and voice memory keeps a sample to recognize that person later."
    }

    private func calibrationGrid(_ rows: [SpeakerThresholdCalibration.Row]) -> some View {
        Grid(alignment: .trailing, horizontalSpacing: MuesliTheme.spacing24, verticalSpacing: MuesliTheme.spacing4) {
            GridRow {
                headerCell("Threshold")
                    .gridColumnAlignment(.leading)
                headerCell("Right")
                headerCell("Wrong")
                headerCell("No name")
                Color.clear
                    .frame(width: 1, height: 1)
                    .gridColumnAlignment(.leading)
            }
            ForEach(rows, id: \.threshold) { row in
                calibrationRow(row)
            }
        }
    }

    private func calibrationRow(_ row: SpeakerThresholdCalibration.Row) -> some View {
        let current = abs(row.threshold - Float(appState.config.speakerAutoNameSimilarity)) <= 0.001
        return GridRow {
            calibrationCell(String(format: "%.2f", row.threshold), current: current)
            calibrationCell(percent(row.rightRate), current: current)
            calibrationCell(percent(row.wrongRate), current: current)
            calibrationCell(percent(row.unnamedRate), current: current)
            // A current row also carries a word, so the state does not rely on hue alone.
            Text(current ? "Current" : "")
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(MuesliTheme.accentText)
                .accessibilityHidden(!current)
        }
    }

    private func headerCell(_ text: String) -> some View {
        Text(text)
            .font(MuesliTheme.captionMedium())
            .foregroundStyle(MuesliTheme.textSecondary)
    }

    private func calibrationCell(_ text: String, current: Bool) -> some View {
        Text(text)
            .font(MuesliTheme.callout())
            .foregroundStyle(current ? MuesliTheme.accentText : MuesliTheme.textPrimary)
            .monospacedDigit()
    }

    private func percent(_ rate: Double) -> String {
        "\(Int((rate * 100).rounded())) %"
    }
}

// MARK: - 9. PAGE PIECES

/// The two sheets the People panel opens.
enum PeopleSheet: String, Identifiable {
    case settings, review
    var id: String { rawValue }
}

/// Presents one People sheet at a time. Asking for another sheet while one is up closes the
/// first and presents the second only after the dismissal finished, because swapping the item
/// of a presented sheet in place is not reliable.
struct PeopleSheetFlow: Equatable {
    var presented: PeopleSheet?
    private(set) var pending: PeopleSheet?

    mutating func open(_ sheet: PeopleSheet) {
        guard presented != sheet else { return }
        if presented == nil {
            presented = sheet
        } else {
            pending = sheet
            presented = nil
        }
    }

    mutating func close() {
        pending = nil
        presented = nil
    }

    /// Called once the sheet has gone; presents the one that was waiting.
    mutating func didDismiss() {
        guard presented == nil, let next = pending else { return }
        pending = nil
        presented = next
    }
}

/// The block that opens a section of the People list: an eyebrow, the count as a title, one
/// line on what the list holds and, for the unnamed voices, the action that names the next one.
/// A raised well with a hairline edge, so the two lists read as separate places on one page.
struct PeopleSectionHero: View {
    let hero: PeopleListLogic.Hero
    var onNameNext: (() -> Void)? = nil
    var showsReturnHint = false

    var body: some View {
        HStack(alignment: .center, spacing: rem(16)) {
            VStack(alignment: .leading, spacing: rem(4)) {
                HStack(spacing: rem(6)) {
                    if hero.needsAction {
                        Circle().fill(MuesliTheme.warningText).frame(width: rem(6), height: rem(6))
                            .accessibilityHidden(true)
                    }
                    Text(hero.eyebrow.uppercased())
                        .font(MuesliTheme.font(size: 11, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(hero.needsAction ? MuesliTheme.warningText : MuesliTheme.listAsh)
                }
                Text(hero.title)
                    .font(MuesliTheme.font(size: 18, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .padding(.top, rem(2))
                Text(hero.detail)
                    .font(MuesliTheme.font(size: 13))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let meta = hero.meta {
                    Text(meta)
                        .font(MuesliTheme.font(size: 12))
                        .foregroundStyle(MuesliTheme.textTertiary)
                        .padding(.top, rem(2))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let onNameNext {
                Button(action: onNameNext) {
                    HStack(spacing: rem(6)) {
                        Text("Name voice")
                        if showsReturnHint {
                            Text("↵").accessibilityHidden(true)
                        }
                    }
                    .font(MuesliTheme.font(size: 13, weight: .medium))
                    .padding(.horizontal, rem(12))
                    .frame(height: rem(28))
                }
                .buttonStyle(.muesli(.primary))
                .help("Open the meeting of the first unnamed voice to name it")
                .accessibilityLabel("Name voice")
            }
        }
        .padding(.horizontal, rem(14))
        .padding(.vertical, rem(14))
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
        }
        .muesliTopHighlight(radius: MuesliTheme.cornerMedium)
        .padding(.horizontal, rem(4))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The card every People section sits in, the same recipe as a Settings card.
struct PeopleCard<Content: View>: View {
    var inset: CGFloat = MuesliTheme.spacing16
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(inset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MuesliTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

/// A compact page action. The fixed width lines the actions of a card up on one edge.
struct PeopleActionLabel: View {
    static var width: CGFloat { rem(128) }
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(MuesliTheme.captionMedium())
            .lineLimit(1)
            .padding(.horizontal, MuesliTheme.spacing12)
            .frame(minWidth: Self.width, minHeight: rem(28))
    }
}

/// Initials in a neutral circle, so a long list has a shape to scan by.
struct PeopleMonogram: View {
    static var size: CGFloat { rem(32) }
    /// The person page header pairs the circle with a section title, so it uses the larger size.
    static var headerSize: CGFloat { rem(48) }
    let name: String
    var size: CGFloat = Self.size

    var body: some View {
        Text(initials)
            .font(size > Self.size ? MuesliTheme.headline() : MuesliTheme.captionMedium())
            .foregroundStyle(MuesliTheme.textSecondary)
            .frame(width: size, height: size)
            .background(MuesliTheme.surfacePrimary, in: Circle())
            .overlay { Circle().strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1) }
            .accessibilityHidden(true)
    }

    /// The first letter of the first two words; a name that is only an address or a number
    /// gives its first letter or digit.
    private var initials: String {
        let words = name.split(whereSeparator: { $0.isWhitespace })
        let letters = words.prefix(2).compactMap { word in word.first(where: { $0.isLetter || $0.isNumber }) }
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }
}

/// An error line with an icon, so the state does not rest on its color.
struct PeopleErrorLine: View {
    let message: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: rem(11), weight: .semibold))
                .accessibilityHidden(true)
            Text(message)
                .font(MuesliTheme.captionMedium())
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(MuesliTheme.destructiveText)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The pinned page error, opaque so the list scrolling under it never shows through.
struct PeopleErrorNotice: View {
    let message: String

    var body: some View {
        PeopleErrorLine(message: message)
            .padding(.horizontal, MuesliTheme.spacing16)
            .padding(.vertical, MuesliTheme.spacing12)
            .background {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                    .fill(MuesliTheme.backgroundBase)
                    .overlay {
                        RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                            .fill(MuesliTheme.recording.opacity(MuesliTheme.destructiveTintRest))
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                    .strokeBorder(MuesliTheme.recording.opacity(MuesliTheme.opacityLight), lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}
