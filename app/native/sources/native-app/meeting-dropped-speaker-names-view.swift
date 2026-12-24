// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Dropped Speaker Names View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. MEETING DROPPED SPEAKER NAMES MODEL

/// The confirmed people a re-transcription could not place on any label of the new transcript, and
/// the unnamed labels a reader can hand each of them.
///
/// A dropped name carries a person and nothing else: the print that proved it does not survive the
/// new transcript, so a reader resolves each row. The labels come from that transcript, so the
/// model never holds a print or an embedding.
@MainActor
@Observable
final class MeetingDroppedSpeakerNamesModel {
    /// Both fields are read off the main actor, so the reply carries plain values only.
    private struct Snapshot: Sendable {
        let entries: [DroppedSpeakerName]
        let labelOptions: [String]
    }

    let meetingID: Int64
    private let transcript: String
    private let url: URL
    private(set) var entries: [DroppedSpeakerName] = []
    private(set) var labelOptions: [String] = []
    private(set) var errorMessage: String?

    init(meetingID: Int64, transcript: String, databaseURL: URL) {
        self.meetingID = meetingID
        self.transcript = transcript
        self.url = databaseURL
    }

    /// A model whose first read is already done, so the list never renders empty first.
    static func loaded(
        meetingID: Int64,
        transcript: String,
        controller: TranscriberController
    ) async -> MeetingDroppedSpeakerNamesModel {
        let model = MeetingDroppedSpeakerNamesModel(
            meetingID: meetingID,
            transcript: transcript,
            databaseURL: controller.speakerIdentityStore.resolvedDatabaseURL
        )
        await model.reload()
        return model
    }

    /// Re-reads the dropped names and their label choices. A failed read keeps what is on screen.
    func reload() async {
        let meetingID = self.meetingID
        let transcript = self.transcript
        let url = self.url
        let snapshot = await Task.detached(priority: .userInitiated) { () -> Snapshot? in
            do {
                let entries = try DictationStore(databaseURL: url)
                    .droppedSpeakerNames(meetingID: meetingID)
                // A label that already carries a name keeps it, so this list never rewrites a name.
                let named = try DictationStore(databaseURL: url)
                    .speakerDisplayNames(meetingID: meetingID)
                // A reserved label names a channel or an unknown voice, so it cannot take a person.
                let labelOptions = SpeakerIdentityCapture.transcriptLabels(in: transcript)
                    .filter {
                        SpeakerNameLayer.isGenericSpeakerLabel($0)
                            && !SpeakerVoiceprintMatcher.reservedLabels.contains($0)
                            && named[$0] == nil
                    }
                    .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
                return Snapshot(entries: entries, labelOptions: labelOptions)
            } catch {
                return nil
            }
        }.value
        guard let snapshot else {
            errorMessage = "Unmatched names could not be loaded."
            return
        }
        entries = snapshot.entries
        labelOptions = snapshot.labelOptions
        errorMessage = nil
    }

    /// Drops one row. A name the saved transcript already wrote is left untouched.
    func dismiss(personID: String) async {
        let meetingID = self.meetingID
        let url = self.url
        let saved = await Task.detached(priority: .userInitiated) { () -> Bool in
            do {
                try DictationStore(databaseURL: url)
                    .dismissDroppedSpeakerName(meetingID: meetingID, personID: personID)
                return true
            } catch {
                return false
            }
        }.value
        await reload()
        // A successful reload clears the message, so a failed change is reported after it.
        if !saved {
            errorMessage = "That change could not be saved."
        }
    }

    /// Names applied elsewhere in the meeting view reach this list at once.
    func offeredLabels(using speakerNames: MeetingSpeakerNamesModel) -> [String] {
        guard speakerNames.meetingID == meetingID else { return [] }
        return labelOptions.filter { speakerNames.names[$0] == nil }
    }

    /// Hands one dropped person a label of the current transcript, through the same write the
    /// speaker rows use, so one assignment covers both lists. A names model of another meeting
    /// is never written through, so a switch between meetings cannot name a label elsewhere.
    /// A person another list named while this one was stale is gone after the reload, so one
    /// person never collects a second label.
    func reassign(
        personID: String,
        label: String,
        using speakerNames: MeetingSpeakerNamesModel
    ) async {
        guard speakerNames.meetingID == meetingID else { return }
        await reload()
        guard entries.contains(where: { $0.personID == personID }) else { return }
        guard offeredLabels(using: speakerNames).contains(label) else { return }
        await speakerNames.assign(label: label, personID: personID)
        await reload()
    }
}

// MARK: - 3. MEETING DROPPED SPEAKER NAMES LIST

/// The people a re-transcription lost, each waiting for a label or a dismissal. It wears the
/// warning colors of a notice, because a confirmed name is work that would otherwise be gone.
struct MeetingDroppedSpeakerNamesList: View {
    let model: MeetingDroppedSpeakerNamesModel
    let speakerNames: MeetingSpeakerNamesModel

    static let title = "Not matched after re-transcription"

    var body: some View {
        if !model.entries.isEmpty || model.errorMessage != nil {
            TranscriberCard(style: .inset, inset: TranscriberTheme.spacing12,
                            fill: TranscriberTheme.warningText.opacity(TranscriberTheme.warningTintRest),
                            border: TranscriberTheme.warningBorder) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state)
                            .foregroundStyle(TranscriberTheme.warningText)
                            .accessibilityHidden(true)
                        Text(Self.title)
                            .font(TranscriberTheme.captionSemibold())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                    }
                    // One person appears once, because the store keys a dropped name on the person.
                    ForEach(model.entries, id: \.personID) { row(for: $0) }
                    if let message = model.errorMessage {
                        Text(message)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.destructiveText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, TranscriberTheme.spacing8)
        }
    }

    private func row(for entry: DroppedSpeakerName) -> some View {
        let name = entry.displayName
        return HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberAvatar(name: name)
                .accessibilityHidden(true)
            Text(name)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(2)
                .truncationMode(.tail)
            Spacer(minLength: 0)
            assignMenu(for: entry, name: name, labels: model.offeredLabels(using: speakerNames))
            Button {
                Task { await model.dismiss(personID: entry.personID) }
            } label: {
                TranscriberIcon(.x, size: TranscriberTheme.glyphMedium)
            }
            .buttonStyle(.transcriberIcon())
            .help("Dismiss")
            .accessibilityLabel("Dismiss \(name)")
        }
        .frame(minHeight: TranscriberTheme.controlHeight)
    }

    /// The Assign to… pull-down: a speaker list with a filter field once it passes eight names.
    private func assignMenu(for entry: DroppedSpeakerName, name: String, labels: [String]) -> some View {
        let usesField = labels.count > 8
        let sections = [TranscriberActionSection(id: "assign-labels", actions: labels.map { label in
            TranscriberAction(id: "assign-\(label)", title: label, symbol: "person") {
                Task {
                    await model.reassign(personID: entry.personID, label: label, using: speakerNames)
                }
            }
        })]
        return TranscriberMenuTrigger(itemID: "dropped-speaker.assign.\(entry.personID)",
                                 title: "Assign \(name) to a speaker", sections: sections,
                                 keepsSectionTitles: true,
                                 placeholder: usesField ? "Search speakers…" : "Search actions…",
                                 help: labels.isEmpty ? "Every speaker already has a name" : "Choose which speaker is \(name)",
                                 variant: usesField ? .listWithField : .list) {
            TranscriberButtonLabel("Assign to…", size: .compact, trailing: .caretDown)
                .transcriberTriggerChrome(.chip, size: .compact)
        }
        .fixedSize()
        .disabled(labels.isEmpty)
        .accessibilityLabel("Assign \(name) to a speaker")
    }
}
