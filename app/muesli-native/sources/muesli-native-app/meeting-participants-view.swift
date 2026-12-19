// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Participants View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Contacts
import MuesliCore

// MARK: - 2. PARTICIPANT SUGGESTION PRIVACY
enum ParticipantSuggestionPrivacy {
    static let disclosure = "AI may send part of this meeting to your provider."
}
// MARK: - 3. UI IMPORTS
import SwiftUI

// MARK: - 4. NOTIFICATION NAME EXTENSION
extension Notification.Name {
    static let meetingParticipantsDidChange = Notification.Name("MuesliMeetingParticipantsDidChange")
}

// MARK: - 5. MEETING PARTICIPANTS VIEW
struct MeetingParticipantsView: View {
    let meetingID: Int64
    let controller: MuesliController
    /// Changes when another control asks for the people popover, such as a keyboard action.
    let openRequest: Int

    @State private var participants: [MeetingParticipant] = []
    @State private var isContactPickerPresented = false
    @State private var isNewContactPresented = false
    @State private var isPeoplePopoverPresented = false
    @State private var isManualPersonPresented = false
    @State private var manualPersonName = ""
    @State private var suggestions: [MeetingParticipantSuggestion] = []
    @State private var suggestionFingerprint = ""
    @State private var suggestionTask: Task<Void, Never>?
    @State private var findingPeople = false
    @State private var suggestionMessage: String?
    @State private var evidenceSuggestionID: String?
    @State private var matchingPeople: [String: [MeetingParticipantDraft]] = [:]
    @State private var errorMessage: String?

    init(
        meetingID: Int64,
        controller: MuesliController,
        openRequest: Int = 0
    ) {
        self.meetingID = meetingID
        self.controller = controller
        self.openRequest = openRequest
    }

    private var peopleDescription: String {
        participants.count == 1 ? "1 person" : "\(participants.count) people"
    }

    private var firstParticipantName: String? {
        participants.first.map {
            MeetingContactIdentity.compactDisplayName(
                $0.displayName,
                emailAddress: $0.emailAddress
            )
        }
    }

    var body: some View {
        participantControl
        .featureTourTarget(.meetingPeople)
        .popover(isPresented: $isPeoplePopoverPresented, arrowEdge: .bottom) {
            peoplePopover
        }
        .background {
            MeetingContactPicker(isPresented: $isContactPickerPresented) { contact in
                Task { await attach(contact) }
            }
        }
        .task(id: meetingID) {
            await reload()
            await reloadSuggestions()
        }
        .onDisappear { suggestionTask?.cancel(); suggestionTask = nil }
        .onChange(of: openRequest) { _, _ in isPeoplePopoverPresented = true }
        .onChange(of: isPeoplePopoverPresented) { _, presented in
            if presented {
                Task {
                    await reload()
                    await reloadSuggestions()
                }
            }
        }
        .onChange(of: meetingID) { _, _ in
            suggestionTask?.cancel(); suggestionTask = nil
            suggestions = []; matchingPeople = [:]; suggestionMessage = nil; evidenceSuggestionID = nil; findingPeople = false
        }
        .onReceive(NotificationCenter.default.publisher(for: .meetingParticipantsDidChange)) { notification in
            guard notification.object as? Int64 == meetingID else { return }
            Task { await reload() }
        }
        .sheet(isPresented: $isNewContactPresented) {
            NewMeetingContactView { participant in
                Task { await attach(participant) }
            }
        }
        .alert("Add person", isPresented: $isManualPersonPresented) {
            TextField("Name", text: $manualPersonName)
            Button("Cancel", role: .cancel) { manualPersonName = "" }
            Button("Add") {
                let name = manualPersonName.trimmingCharacters(in: .whitespacesAndNewlines)
                manualPersonName = ""
                guard !name.isEmpty else { return }
                Task { await attach(MeetingParticipantDraft(participantIdentifier: "manual:\(UUID().uuidString)", displayName: name)) }
            }
        }
        .alert("Couldn't Update People", isPresented: errorBinding) {
            Button("OK", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "The meeting's people could not be updated.")
        }
    }

    private var participantControl: some View {
        Button {
            isPeoplePopoverPresented.toggle()
        } label: {
            HStack(spacing: MuesliTheme.spacing6) {
                MuesliIcon(.users, size: MuesliTheme.glyphMedium, weight: participants.isEmpty ? .line : .state)

                if let firstParticipantName {
                    Text(firstParticipantName)
                        .lineLimit(1)
                        .truncationMode(.tail)

                    if participants.count > 1 {
                        Text("+\(participants.count - 1)")
                            .foregroundStyle(MuesliTheme.textTertiary)
                    }
                } else {
                    Text("Add people")
                }
            }
            .font(MuesliTheme.caption())
            .foregroundStyle(MuesliTheme.textSecondary)
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(height: MeetingHeaderLayout.contextControlHeight)
            .frame(maxWidth: rem(220))
            .background(MuesliTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: false, vertical: true)
        .help(participants.isEmpty ? "Add people to this meeting" : "Show \(peopleDescription)")
        .accessibilityLabel(
            participants.isEmpty ? "Add people to this meeting" : "\(peopleDescription) in this meeting"
        )
    }

    private var peoplePopover: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            HStack(spacing: MuesliTheme.spacing8) {
                Text("People")
                    .font(MuesliTheme.title3())

                if !participants.isEmpty {
                    Text(peopleDescription)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textTertiary)
                }

                Spacer()

                addPersonMenu
            }

            Divider()
            ScrollViewReader { proxy in
            ScrollView {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            if participants.isEmpty && suggestions.isEmpty {
                Text("No one has been added yet.")
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, MuesliTheme.spacing8)
            } else if !participants.isEmpty {
                LazyVStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                    ForEach(participants) { participant in
                        participantListRow(participant)
                    }
                }
            }

            if !participants.isEmpty || suggestions.isEmpty { Divider() }
            HStack {
                Button(findingPeople ? "Finding people…" : "Find participants") { findParticipants() }
                    .disabled(findingPeople)
                if findingPeople { ProgressView().controlSize(MuesliTheme.controlSize(.small)) }
            }
            Text(ParticipantSuggestionPrivacy.disclosure)
                .font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let suggestionMessage {
                Text(suggestionMessage).font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).id("suggestionMessage")
            }
            if !suggestions.isEmpty {
                    Text("Suggested")
                        .font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                    LazyVStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                        ForEach(suggestions) { suggestion in
                            HStack(spacing: MuesliTheme.spacing8) {
                                    MuesliIcon(.userCircle, size: MuesliTheme.glyphMedium)
                                        .foregroundStyle(MuesliTheme.textTertiary)
                                    Text(suggestion.name).font(MuesliTheme.callout()).lineLimit(2)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Button { evidenceSuggestionID = suggestion.id } label: {
                                        MuesliIcon(.info, size: MuesliTheme.glyphMedium)
                                    }
                                    .buttonStyle(.plain)
                                    .help("Show supporting excerpt")
                                    .accessibilityLabel("Show evidence for \(suggestion.name)")
                                    .popover(isPresented: Binding(
                                        get: { evidenceSuggestionID == suggestion.id },
                                        set: { if !$0 { evidenceSuggestionID = nil } }
                                    )) {
                                        ScrollView {
                                            Text(suggestion.excerpt).font(MuesliTheme.callout())
                                                .textSelection(.enabled)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }.frame(width: rem(260), height: rem(110)).padding(MuesliTheme.spacing12)
                                    }
                                    MuesliMenuTrigger(itemID: "participant.suggestion.\(suggestion.id)",
                                                      title: "Add \(suggestion.name)",
                                                      sections: suggestionSections(suggestion),
                                                      keepsSectionTitles: true, variant: .list) {
                                        Text("Add").font(MuesliTheme.callout())
                                    }
                                    Button { resolve(suggestion, add: false) } label: {
                                        MuesliIcon(.x, size: MuesliTheme.glyphMedium).frame(width: rem(24), height: rem(24))
                                    }
                                    .buttonStyle(.plain)
                                    .help("Dismiss suggestion")
                                    .accessibilityLabel("Dismiss \(suggestion.name)")
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }.id("suggestions")
            }
            }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: suggestions) { _, updated in
                if !updated.isEmpty { proxy.scrollTo("suggestions", anchor: .top) }
            }
            .onChange(of: suggestionMessage) { _, updated in
                if updated != nil { proxy.scrollTo("suggestionMessage", anchor: .bottom) }
            }
            }
        }
        .padding(MuesliTheme.spacing16)
        .frame(width: rem(340), height: rem(220))
    }

    /// One suggestion's Add menu: matching people first as Use rows, then Add as new person.
    private func suggestionSections(_ suggestion: MeetingParticipantSuggestion) -> [MuesliActionSection] {
        let matches = matchingPeople[suggestion.id] ?? []
        var sections: [MuesliActionSection] = []
        if !matches.isEmpty {
            sections.append(MuesliActionSection(id: "suggestion-matches", actions: matches.map { person in
                MuesliAction(id: "suggestion-use-\(person.participantIdentifier)",
                             title: "Use \(person.displayName)\(person.emailAddress.map { " · " + $0 } ?? "")",
                             symbol: "userCircle") {
                    resolve(suggestion, add: true, existingPerson: person)
                }
            }))
        }
        sections.append(MuesliActionSection(id: "suggestion-new", actions: [
            MuesliAction(id: "suggestion-add-new", title: "Add as new person", symbol: "userPlus") {
                resolve(suggestion, add: true)
            },
        ]))
        return sections
    }

    private var addPersonMenu: some View {
        MuesliMenuTrigger(itemID: "participants.add-person", title: "Add person",
                          sections: addPersonSections, keepsSectionTitles: true,
                          help: "Choose or create an Apple contact", variant: .list) {
            HStack(spacing: MuesliTheme.spacing6) {
                MuesliIcon(.userPlus, size: MuesliTheme.glyphSmall)
                Text("Add person")
                MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
            }
            .font(MuesliTheme.caption())
            .foregroundStyle(MuesliTheme.textSecondary)
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(height: MeetingHeaderLayout.contextControlHeight)
            .background(MuesliTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
            }
        }
        .fixedSize()
    }

    private var addPersonSections: [MuesliActionSection] {
        [
            MuesliActionSection(id: "add-person-ways", actions: [
                MuesliAction(id: "add-person-contacts", title: "Choose from Contacts…", symbol: "userCirclePlus") {
                    chooseExistingContact()
                },
                MuesliAction(id: "add-person-name", title: "Enter a name…", symbol: "userPlus") {
                    isPeoplePopoverPresented = false
                    Task { @MainActor in
                        await Task.yield()
                        isManualPersonPresented = true
                    }
                },
            ]),
            MuesliActionSection(id: "add-person-create", actions: [
                MuesliAction(id: "add-person-new-contact", title: "Create new contact…", symbol: "userPlus") {
                    createNewContact()
                },
            ]),
        ]
    }

    private func participantListRow(_ participant: MeetingParticipant) -> some View {
        let displayName = MeetingContactIdentity.compactDisplayName(
            participant.displayName,
            emailAddress: participant.emailAddress
        )
        return HStack(spacing: MuesliTheme.spacing8) {
            MuesliIcon(.userCircle, size: MuesliTheme.glyphLarge, weight: .state)
                .foregroundStyle(MuesliTheme.textTertiary)

            VStack(alignment: .leading, spacing: MeetingParticipantsMetrics.nameEmailSpacing) {
                Text(displayName)
                    .font(MuesliTheme.callout())
                if let email = participant.emailAddress, email != displayName {
                    Text(email)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textTertiary)
                }
            }

            Spacer()

            Button {
                remove(participant)
            } label: {
                MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                    .frame(width: rem(28), height: rem(28))
            }
            .buttonStyle(.muesli(.quiet))
            .help("Remove \(displayName)")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { presented in
                if !presented {
                    errorMessage = nil
                }
            }
        )
    }

    private func chooseExistingContact() {
        isPeoplePopoverPresented = false
        Task { @MainActor in
            await Task.yield()
            isContactPickerPresented = true
        }
    }

    private func createNewContact() {
        isPeoplePopoverPresented = false
        Task { @MainActor in
            await Task.yield()
            isNewContactPresented = true
        }
    }

    private func reload() async {
        do {
            participants = try await controller.meetingParticipants(meetingID: meetingID)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func reloadSuggestions() async {
        do {
            let (fingerprint, found) = try await controller.participantSuggestions(meetingID: meetingID)
            guard !Task.isCancelled else { return }
            suggestionFingerprint = fingerprint; suggestions = found
            var matches: [String: [MeetingParticipantDraft]] = [:]
            for suggestion in found {
                try Task.checkCancellation()
                matches[suggestion.id] = try await controller.globalSearchWorker.people(matching: suggestion.name)
            }
            guard !Task.isCancelled else { return }
            matchingPeople = matches
        } catch is CancellationError {} catch {
            guard !Task.isCancelled else { return }
            suggestionMessage = error.localizedDescription
        }
    }

    private func findParticipants() {
        suggestionTask?.cancel()
        findingPeople = true; suggestionMessage = nil
        suggestionTask = Task {
            defer { findingPeople = false }
            do {
                let wasTruncated = try await controller.findParticipantSuggestions(meetingID: meetingID)
                try Task.checkCancellation()
                await reloadSuggestions()
                if wasTruncated {
                    suggestionMessage = suggestions.isEmpty ? "No suggestions found. Only part of this meeting was reviewed." : "Only part of this meeting was reviewed."
                } else if suggestions.isEmpty { suggestionMessage = "No new suggestions in the reviewed text." }
            } catch is CancellationError {} catch { suggestionMessage = error.localizedDescription }
        }
    }

    private func resolve(_ suggestion: MeetingParticipantSuggestion, add: Bool, existingPerson: MeetingParticipantDraft? = nil) {
        Task {
            do {
                try await controller.resolveParticipantSuggestion(meetingID: meetingID, fingerprint: suggestionFingerprint, name: suggestion.name, add: add, existingPerson: existingPerson)
                await reloadSuggestions()
                if add { await reload() }
            } catch {
                suggestionMessage = error.localizedDescription
                await reloadSuggestions()
            }
        }
    }

    private func attach(_ contact: CNContact) async {
        let resolvedContact = await MeetingContactResolver().resolve(contact)
        await attach(
            MeetingContactIdentity.participant(
                for: resolvedContact,
                preservingIdentifierFrom: contact
            )
        )
    }

    private func attach(_ participant: MeetingParticipantDraft) async {
        do {
            try await controller.attachMeetingParticipant(
                meetingID: meetingID,
                participant: participant
            )
            await reload()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func remove(_ participant: MeetingParticipant) {
        Task {
            do {
                try await controller.removeMeetingParticipant(
                    meetingID: meetingID,
                    participantIdentifier: participant.participantIdentifier
                )
                await reload()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - MEETING PARTICIPANTS METRICS
/// Local spacing between a participant's name and email in the people list. The theme applies
/// the window zoom when it reads a length.
private enum MeetingParticipantsMetrics {
    static var nameEmailSpacing: CGFloat { rem(1) }
}
