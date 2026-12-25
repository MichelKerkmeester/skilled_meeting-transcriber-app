// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Speaker Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The people picker a transcript row's speaker opens. A pick names every line of the speaker
// through the same assignment path as the speaker chips, so the label locks and its voice
// teaches. "Just this line" moves one line to a fresh numbered label first, so the rest of the
// speaker keeps its name. A reserved label such as You or Others covers a channel or a group,
// so it only ever takes a per-line pick.
import Foundation
import SwiftUI
import TranscriberCore

// MARK: - 1. PICK

/// One choice made in the picker, carried to the meeting page that owns the writes.
struct TranscriptSpeakerPick: Equatable, Sendable {
    enum Scope: Equatable, Sendable {
        case speaker
        case line
    }

    enum Target: Equatable, Sendable {
        case person(id: String, name: String)
        case newPerson
        /// Takes the person off the whole speaker again.
        case clear
    }

    /// The stored label of the row, never the shown name.
    let label: String
    /// The name the page shows for the speaker, for every text about the pick.
    let shownName: String
    /// The ordinal of the stored line the row came from, which a per-line pick rewrites.
    let sourceLine: Int?
    let scope: Scope
    let target: Target

    /// What the pick names, in the words the page uses.
    var subject: String { scope == .line ? "This line" : TranscriptSpeakerPicker.everyLine(of: shownName) }

    /// The message of the New person alert.
    var newPersonMessage: String {
        "Add a person to People and name \(scope == .line ? "this line" : "every line of \(shownName)") after them."
    }

    /// The toast once the pick is saved.
    func savedMessage(name: String) -> String { "\(subject) is now \(name)" }
}

/// A person the picker lists, read once with the meeting's speaker names.
struct TranscriptSpeakerPerson: Equatable, Sendable {
    let personID: String
    let displayName: String
}

// MARK: - 2. PICKER LOGIC

enum TranscriptSpeakerPicker {
    static let newPersonTitle = "New person…"
    static let lineTitle = "Just this line"
    static let clearTitle = "Clear name"
    static let clearedMessage = "Cleared name"

    static func everyLine(of name: String) -> String { "Every line of \(name)" }

    /// The trigger a transcript turn wraps its avatar and name in, or nil when the row offers no
    /// picker, so the name stays plain text.
    static func trigger(itemID: String, speaker: String,
                        sections: [TranscriberActionSection]) -> ((AnyView) -> AnyView)? {
        guard !sections.isEmpty else { return nil }
        return { identity in
            AnyView(TranscriberMenuTrigger(
                itemID: itemID,
                title: "Who is \(speaker)?",
                sections: sections,
                keepsSectionTitles: true,
                placeholder: "Search people…",
                queryLabel: "Search people",
                emptyMessage: "No matching people",
                help: "Choose who \(speaker) is"
            ) { identity })
        }
    }

    /// A whole speaker takes a person only when the name layer can show that person for it.
    static func takesWholeSpeaker(_ label: String) -> Bool {
        !SpeakerVoiceprintMatcher.reservedLabels.contains(label) && SpeakerNameLayer.isGenericSpeakerLabel(label)
    }

    /// The quiet line a per-line-only picker opens with, saying why the whole speaker is not
    /// offered. You and Others each hold several voices, and any other label is a name already in
    /// the transcript. The panel shows one line of about 36 characters and cuts off the rest.
    static func perLineReason(label: String) -> String {
        SpeakerVoiceprintMatcher.reservedLabels.contains(label)
            ? "Several voices, so this line only"
            : "Already named, so this line only"
    }

    /// The picker's sections: people that name the whole speaker, a New person row, and a
    /// Just this line page with the same choices for one line. A reserved label gets the per-line
    /// choices directly, under the reason.
    static func sections(
        label: String,
        sourceLine: Int?,
        people: [TranscriptSpeakerPerson],
        currentPersonID: String?,
        perform: @escaping (TranscriptSpeakerPick) -> Void
    ) -> [TranscriberActionSection] {
        let canSplit = sourceLine != nil
        // The page shows a named voice by its person, so every text about the pick does too.
        let shownName = people.first { $0.personID == currentPersonID }?.displayName ?? label
        guard takesWholeSpeaker(label) else {
            guard canSplit else { return [] }
            return [TranscriberActionSection(
                id: "speaker-line",
                title: perLineReason(label: label),
                actions: rows(label: label, shownName: shownName, sourceLine: sourceLine, scope: .line, people: people,
                              currentPersonID: nil, perform: perform)
            )]
        }
        var actions = rows(label: label, shownName: shownName, sourceLine: sourceLine, scope: .speaker, people: people,
                           currentPersonID: currentPersonID, perform: perform)
        if canSplit {
            actions.append(TranscriberAction(
                id: "speaker-line-page",
                title: lineTitle,
                symbol: "text.line.first.and.arrowtriangle.forward",
                children: [TranscriberActionSection(
                    id: "speaker-line",
                    title: lineTitle,
                    actions: rows(label: label, shownName: shownName, sourceLine: sourceLine, scope: .line, people: people,
                                  currentPersonID: nil, perform: perform)
                )]
            ))
        }
        if currentPersonID != nil {
            actions.append(TranscriberAction(id: "speaker-clear", title: clearTitle, symbol: "xmark",
                                             searchTerms: "remove unassign") {
                perform(TranscriptSpeakerPick(label: label, shownName: shownName, sourceLine: sourceLine,
                                              scope: .speaker, target: .clear))
            })
        }
        return [TranscriberActionSection(id: "speaker-all", title: everyLine(of: shownName), actions: actions)]
    }

    private static func rows(
        label: String,
        shownName: String,
        sourceLine: Int?,
        scope: TranscriptSpeakerPick.Scope,
        people: [TranscriptSpeakerPerson],
        currentPersonID: String?,
        perform: @escaping (TranscriptSpeakerPick) -> Void
    ) -> [TranscriberAction] {
        let prefix = scope == .speaker ? "speaker-person" : "line-person"
        var actions = people.map { person in
            TranscriberAction(
                id: "\(prefix)-\(person.personID)",
                title: person.displayName,
                symbol: "person.crop.circle",
                // The list opens on this row, so a Return before any move renames nobody.
                isChosen: person.personID == currentPersonID,
                mark: person.personID == currentPersonID ? .on : .none,
                avatarName: person.displayName
            ) {
                perform(TranscriptSpeakerPick(label: label, shownName: shownName, sourceLine: sourceLine, scope: scope,
                                              target: .person(id: person.personID, name: person.displayName)))
            }
        }
        actions.append(TranscriberAction(
            id: scope == .speaker ? "speaker-new-person" : "line-new-person",
            title: newPersonTitle,
            symbol: "person.crop.circle.badge.plus",
            searchTerms: "new person add"
        ) {
            perform(TranscriptSpeakerPick(label: label, shownName: shownName, sourceLine: sourceLine, scope: scope, target: .newPerson))
        })
        return actions
    }

    // MARK: - 3. ONE-LINE SPLIT

    /// The next numbered label of the same audio route, so a split line keeps its route: a
    /// microphone label or You becomes a local speaker, anything else a numbered speaker.
    static func freshLabel(splitting label: String, in transcript: String) -> String {
        let local = label == "You" || label == "Local speaker" || label.hasPrefix("Local speaker ")
        let prefix = local ? "Local speaker " : "Speaker "
        let used = TranscriptChatMessage.messages(from: transcript).compactMap { message -> Int? in
            guard let speaker = message.speaker, speaker.hasPrefix(prefix) else { return nil }
            return Int(speaker.dropFirst(prefix.count))
        }
        return prefix + String((used.max() ?? 0) + 1)
    }

    /// The transcript with the label of a one-line pick put back, or nil when no line has the fresh label any
    /// more. The pick gave that label to one line alone, which can stand elsewhere since, because the rest of
    /// the transcript can be edited in between.
    static func relabelBack(transcript: String, from fresh: String, to label: String) -> String? {
        transcript.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .enumerated().lazy
            .filter { $0.element.contains(fresh + ":") }
            .compactMap { relabel(transcript: transcript, sourceLine: $0.offset, from: fresh, to: label) }
            .first
    }

    /// What stands before the label of one stored line, its time as a rule. It tells the same line from
    /// another one of that speaker, also after its words were corrected.
    static func opening(of sourceLine: Int, before label: String, in transcript: String) -> Substring? {
        let lines = transcript.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard lines.indices.contains(sourceLine), let start = lines[sourceLine].range(of: label + ":")?.lowerBound else { return nil }
        return lines[sourceLine][..<start]
    }

    /// The transcript with one stored line's speaker label replaced, or nil when that line does not
    /// open with the label, so a pick on a turn split out of a longer line never rewrites the wrong text.
    static func relabel(transcript: String, sourceLine: Int, from label: String, to newLabel: String) -> String? {
        let normalized = transcript.replacingOccurrences(of: "\r\n", with: "\n")
        var lines = normalized.components(separatedBy: "\n")
        var ordinal = -1
        for index in lines.indices {
            guard !lines[index].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
            ordinal += 1
            guard ordinal == sourceLine else { continue }
            let line = lines[index]
            var searchStart = line.startIndex
            if line.trimmingCharacters(in: .whitespaces).hasPrefix("["), let close = line.firstIndex(of: "]") {
                searchStart = line.index(after: close)
            }
            let rest = line[searchStart...]
            let leading = rest.prefix { $0 == " " || $0 == "\t" }
            let labelStart = rest.index(rest.startIndex, offsetBy: leading.count)
            guard line[labelStart...].hasPrefix(label + ":") else { return nil }
            let labelEnd = line.index(labelStart, offsetBy: label.count)
            lines[index] = String(line[..<labelStart]) + newLabel + String(line[labelEnd...])
            return lines.joined(separator: "\n")
        }
        return nil
    }
}

// MARK: - 4. WRITING A PICK

/// Writes one pick and takes it back. Each step answers whether it was saved, so the page never
/// says that a name was saved when it was not, and a line keeps its speaker when its name fails.
@MainActor
struct TranscriptSpeakerPickWriter {
    /// A pick that was saved, with what Undo needs.
    struct Saved: Equatable {
        let pick: TranscriptSpeakerPick
        /// The label that now carries the name: the picked one, or the fresh one of a split line.
        let label: String
        let name: String
        let previousPersonID: String?

        var message: String {
            pick.target == .clear ? TranscriptSpeakerPicker.clearedMessage : pick.savedMessage(name: name)
        }
    }

    /// What the page says when nothing was named.
    enum Failure: Error, Equatable {
        case lineNotFound, notSaved, nameRefused, severalNamesakes

        var message: String {
            switch self {
            case .lineNotFound: return "This line could not be split from its speaker"
            case .notSaved: return "The name could not be saved"
            case .nameRefused: return "That name could not be added"
            case .severalNamesakes: return "Several people have that name, so choose one in the list"
            }
        }
    }

    static let undoFailedMessage = "The name could not be taken back"
    static let undoWhileRecordingMessage = "The name stays. Stop the recording before you take it back."

    static func undoFailure(status: MeetingStatus?) -> String {
        status == .recording || status == .processing ? undoWhileRecordingMessage : undoFailedMessage
    }

    let model: MeetingSpeakerNamesModel
    /// The stored transcript before the pick.
    let transcript: String
    /// The transcript as it is stored now, which can hold a later correction. Nil when the store
    /// cannot answer.
    var storedTranscript: (() -> String?)?
    /// Stores a transcript and says whether it was saved.
    let writeTranscript: (String) -> Bool

    /// A whole-speaker pick names the label. A one-line pick first moves the line to a fresh numbered
    /// label, then names that label, and puts the line back when the name cannot be saved.
    func save(_ pick: TranscriptSpeakerPick, newName: String? = nil) async throws(Failure) -> Saved {
        let previousPersonID = model.assignedPersonID(for: pick.label)
        var label = pick.label
        if pick.scope == .line {
            // The name sheet can stand open while the meeting records again, so the line is split in the
            // transcript as it is stored now, and only while the same line stands there.
            var current = transcript
            if let storedTranscript {
                guard let stored = storedTranscript() else { throw .notSaved }
                current = stored
            }
            let fresh = TranscriptSpeakerPicker.freshLabel(splitting: pick.label, in: current)
            guard let line = pick.sourceLine,
                  TranscriptSpeakerPicker.opening(of: line, before: pick.label, in: current)
                      == TranscriptSpeakerPicker.opening(of: line, before: pick.label, in: transcript),
                  let split = TranscriptSpeakerPicker.relabel(transcript: current, sourceLine: line,
                                                              from: pick.label, to: fresh) else { throw .lineNotFound }
            guard writeTranscript(split) else { throw .notSaved }
            label = fresh
        }
        do throws(Failure) {
            let name = try await write(pick.target, newName: newName, label: label)
            return Saved(pick: pick, label: label, name: name, previousPersonID: previousPersonID)
        } catch {
            if pick.scope == .line, let back = withoutSplit(pick, label: label) { _ = writeTranscript(back) }
            throw error
        }
    }

    /// Takes a saved pick back. False when the store refused, and the name then stays.
    func undo(_ saved: Saved) async -> Bool {
        if saved.pick.scope == .line {
            // The text first. It is refused while the meeting records again, and the line keeps its name then.
            let split = storedTranscript.flatMap { $0() } ?? transcript
            guard let back = withoutSplit(saved.pick, label: saved.label), writeTranscript(back) else { return false }
            if await model.clear(label: saved.label) { return true }
            // The name stays, so the line gets its own label back, unless the text changed in the meantime.
            if (storedTranscript.flatMap { $0() } ?? back) == back { _ = writeTranscript(split) }
            return false
        }
        if let previousPersonID = saved.previousPersonID {
            return await model.assign(label: saved.label, personID: previousPersonID)
        }
        return await model.clear(label: saved.label)
    }

    /// The stored text with only the split line back at its old label, so a correction made since
    /// the pick stays. Nil when that line is no longer there.
    private func withoutSplit(_ pick: TranscriptSpeakerPick, label: String) -> String? {
        guard let storedTranscript else { return transcript }
        guard let stored = storedTranscript() else { return nil }
        return TranscriptSpeakerPicker.relabelBack(transcript: stored, from: label, to: pick.label)
    }

    private func write(_ target: TranscriptSpeakerPick.Target, newName: String?,
                       label: String) async throws(Failure) -> String {
        switch target {
        case .person(let id, let name):
            guard await model.assign(label: label, personID: id) else { throw .notSaved }
            return name
        case .newPerson:
            do {
                return try await model.addOrChoosePerson(label: label, name: newName ?? "")
            } catch DictationStoreError.personNameTaken {
                throw .severalNamesakes
            } catch MeetingSpeakerNamesError.notSaved {
                throw .notSaved
            } catch {
                throw .nameRefused
            }
        case .clear:
            guard await model.clear(label: label) else { throw .notSaved }
            return ""
        }
    }
}
