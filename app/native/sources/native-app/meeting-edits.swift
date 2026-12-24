// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Edits
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. MODELS

/// What the store answered to an edit of a finished meeting.
enum MeetingEditSave: Equatable {
    case saved
    /// The store could not take it now. The text is kept and tried again.
    case refused
    /// The meeting holds newer text than the edit began from, or it is gone. The typed text is offered.
    case superseded
}

/// One open edit of a transcript. It knows the stored text it began from or last saved, so it is
/// written over that text alone and never over what a resumed recording added.
@MainActor
final class TranscriptEdit {
    let meetingID: Int64
    /// The text the corrections started from. A difference with it offers new notes.
    private(set) var original: String
    var stored: String
    var typed: String
    /// Set once `typed` was offered, because the store holds newer text or the meeting is gone,
    /// so the editor of this edit closes.
    var isSuperseded = false

    init(meetingID: Int64, stored: String) {
        self.meetingID = meetingID
        original = stored
        self.stored = stored
        typed = stored
    }

    /// False for a draft without a correction, which must never replace a newer transcript.
    var needsSave: Bool { typed != stored }

    /// Takes a transcript that something else wrote. Answers false when there is nothing new or when the
    /// draft holds a correction that is not saved yet, which stays the person's.
    func follow(_ transcript: String) -> Bool {
        guard transcript != stored, !needsSave else { return false }
        original = transcript
        stored = transcript
        typed = transcript
        return true
    }
}

/// Typed text that was not saved, because its meeting changed or was deleted while it was open,
/// or because the store refused it up to the end of the app.
struct SupersededMeetingEdit: Identifiable, Equatable, Codable {
    enum Kind: String, Codable { case transcript, notes }

    var id = UUID()
    let meetingID: Int64
    let kind: Kind
    let text: String

    var title: String {
        switch kind {
        case .transcript: return "Your edit of a transcript was not saved"
        case .notes: return "Your edit of AI notes was not saved"
        }
    }

    static let message = "The meeting got newer text meanwhile, or its library could not be written. Copy your text if you want to put it in again."
}

// MARK: - 2. FILE

/// The offered edits on disk, beside the library. An offer nobody answered comes back at the next start.
struct SupersededMeetingEditFile {
    let url: URL

    init(databaseURL: URL) {
        url = databaseURL.deletingLastPathComponent().appendingPathComponent("meeting-unsaved-edits.json")
    }

    func read() throws -> [SupersededMeetingEdit] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        return try JSONDecoder().decode([SupersededMeetingEdit].self, from: Data(contentsOf: url))
    }

    /// Without offers there is no file, so no typed text stays behind.
    func write(_ edits: [SupersededMeetingEdit]) throws {
        if edits.isEmpty {
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
            return
        }
        try JSONEncoder().encode(edits).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}

// MARK: - 3. ALERT

/// Shows one offer at a time. The alert closes before the next one opens, because SwiftUI does not
/// open an alert whose binding stayed true.
private struct SupersededMeetingEditAlert: ViewModifier {
    let appState: AppState
    let copy: (String) -> Void
    let onAnswered: (UUID) -> Void
    @State private var shown: SupersededMeetingEdit?
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .alert(shown?.title ?? "", isPresented: $isShown, presenting: shown) { edit in
                // Escape takes the first button too, so the text is never dropped by accident.
                Button("Copy my text", role: .cancel) { copy(edit.text) }
                Button("Discard my text", role: .destructive) {}
            } message: { _ in
                Text(SupersededMeetingEdit.message)
            }
            .onChange(of: appState.supersededMeetingEdits.first?.id, initial: true) { _, _ in showNext() }
            .onChange(of: isShown) { _, isOpen in
                guard !isOpen, let answered = shown else { return }
                onAnswered(answered.id)
                showNext()
            }
    }

    private func showNext() {
        Task { @MainActor in
            guard !isShown, let next = appState.supersededMeetingEdits.first else { return }
            shown = next
            isShown = true
        }
    }
}

extension View {
    /// Offers typed text that was not saved, on whatever page the person is by then.
    func supersededMeetingEditAlert(appState: AppState, copy: @escaping (String) -> Void,
                                    onAnswered: @escaping (UUID) -> Void) -> some View {
        modifier(SupersededMeetingEditAlert(appState: appState, copy: copy, onAnswered: onAnswered))
    }
}
