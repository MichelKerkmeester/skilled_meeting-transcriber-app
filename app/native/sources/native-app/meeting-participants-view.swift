// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Participants View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Contacts
import TranscriberCore

// MARK: - 2. PARTICIPANT SUGGESTION PRIVACY
enum ParticipantSuggestionPrivacy {
    static let disclosure = "AI may send part of this meeting to your provider."
}
// MARK: - 3. UI IMPORTS
import SwiftUI

// MARK: - 4. NOTIFICATION NAME EXTENSION
extension Notification.Name {
    static let meetingParticipantsDidChange = Notification.Name("TranscriberMeetingParticipantsDidChange")
}

// MARK: - 5. PEOPLE SHEET
/// The people of one meeting: who was there, adding and removing them, and the names the app
/// can find in the meeting itself.
struct MeetingPeopleSheet: View {
    let meetingID: Int64
    let controller: TranscriberController

    static let title = "People"
    static let editTitle = "Edit people…"
    static let addTitle = "Add people"

    @Environment(\.dismiss) private var dismiss
    @Environment(\.zoomPresentingContentSize) private var windowSize
    @State private var participants: [MeetingParticipant] = []
    @State private var hasLoaded = false
    @State private var isContactPickerPresented = false
    @State private var isNewContactPresented = false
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

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                        peopleList
                        TranscriberDivider(tone: .list)
                        finder
                        if !suggestions.isEmpty { suggestionList }
                    }
                    .padding(TranscriberTheme.spacing16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .onChange(of: suggestions) { _, updated in
                    if !updated.isEmpty { proxy.scrollTo("suggestions", anchor: .top) }
                }
                .onChange(of: suggestionMessage) { _, updated in
                    if updated != nil { proxy.scrollTo("suggestionMessage", anchor: .bottom) }
                }
            }
            TranscriberSheetFooter(height: MeetingPeopleSheetMetrics.footerHeight, horizontalPadding: TranscriberTheme.spacing16) {
                Spacer(minLength: 0)
                Button { dismiss() } label: { TranscriberSheetActionLabel("Done") }
                    .buttonStyle(.transcriber(.primary))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .frame(width: MeetingPeopleSheetMetrics.size(window: windowSize, factor: TranscriberTheme.zoom.factor).width,
               height: MeetingPeopleSheetMetrics.size(window: windowSize, factor: TranscriberTheme.zoom.factor).height)
        .background(TranscriberTheme.backgroundBase)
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
        .alert("Couldn't update people", isPresented: errorBinding) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "The people of this meeting could not be updated.")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("meeting.people.sheet")
    }

    private var header: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Text(Self.title)
                .font(TranscriberTheme.title3())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if !participants.isEmpty {
                Text(MeetingHeaderText.peopleCount(participants.count))
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            TranscriberMenuTrigger(itemID: "participants.add-person", title: "Add person", sections: addPersonSections,
                                   keepsSectionTitles: true, help: "Add someone by name or from Contacts", variant: .list) {
                TranscriberButtonLabel("Add person", size: .regular, trailing: .caretDown)
                    .transcriberTriggerChrome(.chip, size: .regular)
            }
            .fixedSize()
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .frame(minHeight: rem(MeetingPeopleSheetMetrics.headerHeight))
        .overlay(alignment: .bottom) { TranscriberDivider(tone: .list) }
    }

    // MARK: - People

    @ViewBuilder
    private var peopleList: some View {
        if participants.isEmpty {
            if hasLoaded {
                Text("Nobody was added yet.")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.vertical, TranscriberTheme.spacing8)
            }
        } else {
            LazyVStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                ForEach(participants) { participantRow($0) }
            }
        }
    }

    private func participantRow(_ participant: MeetingParticipant) -> some View {
        let name = MeetingContactIdentity.compactDisplayName(participant.displayName, emailAddress: participant.emailAddress)
        let email = participant.emailAddress.flatMap { $0 == name ? nil : $0 }
        return HStack(spacing: TranscriberTheme.spacing4) {
            TranscriberListRow(icon: .avatar(name), title: name, subtitle: email, stacksSubtitle: true,
                               rowHeight: MeetingPeopleSheetMetrics.rowHeight, isSelected: false, isInteractive: false,
                               onSelect: {}, onActivate: {})
            Button { remove(participant) } label: { TranscriberIcon(.x, size: TranscriberTheme.glyphMedium) }
                .buttonStyle(.transcriberIcon())
                .help("Remove \(name)")
                .accessibilityLabel("Remove \(name)")
        }
    }

    // MARK: - Finding people

    @ViewBuilder
    private var finder: some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
            Button { findParticipants() } label: {
                TranscriberButtonLabel(findingPeople ? "Finding people…" : "Find participants")
            }
            .buttonStyle(.transcriber(.secondary))
            .fixedSize()
            .disabled(findingPeople)
            Text(ParticipantSuggestionPrivacy.disclosure)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let suggestionMessage {
            Text(suggestionMessage)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .id("suggestionMessage")
        }
    }

    private var suggestionList: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Text("Suggested")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
            ForEach(suggestions) { suggestionRow($0) }
        }
        .id("suggestions")
    }

    /// One found name with the words it comes from on a line under it, on request.
    private func suggestionRow(_ suggestion: MeetingParticipantSuggestion) -> some View {
        let showsEvidence = evidenceSuggestionID == suggestion.id
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberListRow(icon: .avatar(suggestion.name), title: suggestion.name,
                                   rowHeight: MeetingPeopleSheetMetrics.rowHeight, isSelected: false, isInteractive: false,
                                   onSelect: {}, onActivate: {})
                Button { evidenceSuggestionID = showsEvidence ? nil : suggestion.id } label: {
                    TranscriberIcon(.info, size: TranscriberTheme.glyphMedium)
                }
                .buttonStyle(.transcriberIcon())
                .help(showsEvidence ? "Hide where this name was found" : "Show where this name was found")
                .accessibilityLabel("Evidence for \(suggestion.name)")
                .accessibilityValue(showsEvidence ? "Shown" : "Hidden")
                TranscriberMenuTrigger(itemID: "participant.suggestion.\(suggestion.id)", title: "Add \(suggestion.name)",
                                       sections: suggestionSections(suggestion), keepsSectionTitles: true, variant: .list) {
                    TranscriberButtonLabel("Add", size: .compact, trailing: .caretDown)
                        .transcriberTriggerChrome(.chip, size: .compact)
                }
                .fixedSize()
                Button { resolve(suggestion, add: false) } label: { TranscriberIcon(.x, size: TranscriberTheme.glyphMedium) }
                    .buttonStyle(.transcriberIcon())
                    .help("Dismiss suggestion")
                    .accessibilityLabel("Dismiss \(suggestion.name)")
            }
            if showsEvidence {
                Text(suggestion.excerpt)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .padding(.bottom, TranscriberTheme.spacing8)
            }
        }
    }

    /// One suggestion's Add menu: matching people first as Use rows, then Add as new person.
    private func suggestionSections(_ suggestion: MeetingParticipantSuggestion) -> [TranscriberActionSection] {
        let matches = matchingPeople[suggestion.id] ?? []
        var sections: [TranscriberActionSection] = []
        if !matches.isEmpty {
            sections.append(TranscriberActionSection(id: "suggestion-matches", actions: matches.map { person in
                TranscriberAction(id: "suggestion-use-\(person.participantIdentifier)",
                             title: "Use \(person.displayName)\(person.emailAddress.map { " · " + $0 } ?? "")",
                             symbol: "person.crop.circle", avatarName: person.displayName) {
                    resolve(suggestion, add: true, existingPerson: person)
                }
            }))
        }
        sections.append(TranscriberActionSection(id: "suggestion-new", actions: [
            TranscriberAction(id: "suggestion-add-new", title: "Add as new person", symbol: "person.badge.plus") {
                resolve(suggestion, add: true)
            },
        ]))
        return sections
    }

    private var addPersonSections: [TranscriberActionSection] {
        [
            TranscriberActionSection(id: "add-person-ways", actions: [
                TranscriberAction(id: "add-person-name", title: "Enter a name…", symbol: "person.badge.plus") {
                    present { isManualPersonPresented = true }
                },
                TranscriberAction(id: "add-person-contacts", title: "Choose from Contacts…", symbol: "person.crop.circle.badge.plus") {
                    present { isContactPickerPresented = true }
                },
            ]),
            TranscriberActionSection(id: "add-person-create", actions: [
                TranscriberAction(id: "add-person-new-contact", title: "Create new contact…", symbol: "person.badge.plus") {
                    present { isNewContactPresented = true }
                },
            ]),
        ]
    }

    /// The menu is gone before the next window opens over the sheet.
    private func present(_ open: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            await Task.yield()
            open()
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

    private func reload() async {
        do {
            participants = try await controller.meetingParticipants(meetingID: meetingID)
            hasLoaded = true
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

// MARK: - 6. PEOPLE SHEET METRICS
/// Plain points. The sheet stays inside the window it hangs from, and its list scrolls.
enum MeetingPeopleSheetMetrics {
    static let width: CGFloat = 480
    static let height: CGFloat = 460
    static let headerHeight: CGFloat = 52
    static let footerHeight: CGFloat = 52
    static let rowHeight: CGFloat = 44
    static let windowMargin: CGFloat = 24

    static func size(window: CGSize?, factor: CGFloat) -> CGSize {
        let wanted = CGSize(width: width * factor, height: height * factor)
        guard let window else { return wanted }
        let margin = 2 * windowMargin
        return CGSize(width: max(min(wanted.width, window.width - margin), 0),
                      height: max(min(wanted.height, window.height - margin), 0))
    }
}
