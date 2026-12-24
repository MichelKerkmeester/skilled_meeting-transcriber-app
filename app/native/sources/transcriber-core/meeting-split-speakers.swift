// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Split Speakers
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import SQLite3

// MARK: - 2. SAVED SPEAKERS
/// The speaker names and rejections of a meeting at the moment it is split, for its undo record.
///
/// Voice prints are not in it. They are personal data, and a copy in a file would outlive the request
/// to forget a voice.
public struct MeetingSplitSpeakers: Codable, Equatable, Sendable {
    struct Name: Codable, Equatable, Sendable {
        var route: String
        var label: String
        var personID: String
        var score: Double?
        var source: String
        var state: String
        var locked: Bool
        var batchID: String?
    }

    struct Rejection: Codable, Equatable, Sendable {
        var route: String
        var label: String
        var personID: String
    }

    var names: [Name] = []
    var rejections: [Rejection] = []
}

/// A part of a split that undo joins again. `keptLabels` are the speaker numbers that still mean the
/// voices of the whole transcript after a new pass over the part. Nil when all of them do.
public struct MeetingSplitPart: Equatable, Sendable {
    public var meetingID: Int64
    public var keptLabels: Set<String>?

    public init(meetingID: Int64, keptLabels: Set<String>?) {
        self.meetingID = meetingID
        self.keptLabels = keptLabels
    }

    func keeps(_ label: String) -> Bool { keptLabels?.contains(label) ?? true }
}

// MARK: - 3. SAVE AND JOIN
/// Both functions run on the connection of the split, so they are part of its transaction.
extension DictationStore {
    public func splitSpeakers(meetingID: Int64, db: OpaquePointer?) throws -> MeetingSplitSpeakers {
        MeetingSplitSpeakers(
            names: try splitNames(meetingID: meetingID, db: db),
            rejections: try splitRejections(meetingID: meetingID, db: db)
        )
    }

    /// Joins the speakers and people of the parts for the transcript that undo puts back.
    ///
    /// The names of a label that kept its voice stay on that label. The other labels of the first part
    /// get the names from before the split instead. A name the user corrected in a later part replaces
    /// the one from before the split. A copy the user left alone in a later part is no answer, so a name
    /// they removed in the first part stays away. Any other name with no place in the whole transcript
    /// goes to the list of names without a speaker, so none is lost without a word.
    /// - Parameter saved: The speakers at the time of the split. Nil for a split of an older version.
    public func joinSplitSpeakers(
        first: MeetingSplitPart,
        later: [MeetingSplitPart],
        saved: MeetingSplitSpeakers?,
        db: OpaquePointer?
    ) throws {
        let meetingID = first.meetingID
        var unplaced: Set<String> = []
        if let kept = first.keptLabels {
            let names = try splitNames(meetingID: meetingID, db: db)
            unplaced.formUnion(names.filter { $0.isConfirmed && !first.keeps($0.label) }.map(\.personID))
            try restoreSplitSpeakers(saved ?? MeetingSplitSpeakers(), except: kept.sorted(), meetingID: meetingID, db: db)
        }
        let savedNames = try currentNames(saved, db: db)
        let copied = try unchangedSplitNames(savedNames, meetingID: meetingID, db: db)
        let lost = try namesLostByPass(meetingID: meetingID, db: db)
        for part in later {
            for name in try splitNames(meetingID: part.meetingID, db: db) {
                // The split only copied this name, so the first part says what became of it since. The one
                // the user removed or rejected there does not come back.
                if part.keeps(name.label), name.isCopy(of: savedNames), !lost(name) { continue }
                let isPlaced = try part.keeps(name.label)
                    && placeSplitName(name, over: copied[name.label] ?? [], meetingID: meetingID, db: db)
                if !isPlaced && name.isConfirmed { unplaced.insert(name.personID) }
            }
            let keptLabels = part.keptLabels?.sorted()
            let isKept = keptLabels.map { "AND r.speaker_label IN (\(Self.placeholders($0)))" } ?? ""
            // A rejection never stands beside the same name on the same label.
            try MeetingChatSQL.execute(
                """
                INSERT OR IGNORE INTO meeting_speaker_rejections (meeting_id, route, speaker_label, person_id, created_at)
                SELECT ?1, r.route, r.speaker_label, r.person_id, r.created_at
                FROM meeting_speaker_rejections r
                WHERE r.meeting_id = ?2 AND NOT EXISTS (
                    SELECT 1 FROM meeting_speaker_assignments a
                    WHERE a.meeting_id = ?1 AND a.speaker_label = r.speaker_label AND a.person_id = r.person_id)
                \(isKept)
                """,
                [.integer(meetingID), .integer(part.meetingID)] + (keptLabels ?? []).map { MeetingChatSQL.Value.text($0) },
                db: db
            )
            unplaced.formUnion(try MeetingChatSQL.rows(
                "SELECT person_id FROM meeting_speaker_dropped_names WHERE meeting_id = ?",
                [.integer(part.meetingID)],
                db: db
            ) { MeetingChatSQL.text($0, 0) })
            try joinSplitPeople(from: part.meetingID, into: meetingID, db: db)
            try deleteSpeakerRows(meetingID: part.meetingID, db: db)
        }
        for personID in unplaced.sorted() {
            try MeetingChatSQL.execute(
                "INSERT OR IGNORE INTO meeting_speaker_dropped_names (meeting_id, person_id, created_at) VALUES (?, ?, ?)",
                [.integer(meetingID), .text(personID), .real(Date().timeIntervalSince1970)],
                db: db
            )
        }
        try MeetingChatSQL.execute(
            """
            DELETE FROM meeting_speaker_dropped_names
            WHERE meeting_id = ?1 AND person_id IN (
                SELECT person_id FROM meeting_speaker_assignments WHERE meeting_id = ?1 AND state = 'applied')
            """,
            [.integer(meetingID)],
            db: db
        )
    }

    // MARK: - 4. NAMES OF THE FIRST PART

    /// Replaces the speaker rows of a new pass by those from before the split, except on the labels that
    /// kept their voice. A confirmed voice sample moves to the label its person has there. Every other
    /// print names a label of the new pass and goes.
    private func restoreSplitSpeakers(
        _ saved: MeetingSplitSpeakers, except kept: [String], meetingID: Int64, db: OpaquePointer?
    ) throws {
        let isMoved = "NOT IN (\(Self.placeholders(kept)))"
        let keptValues = kept.map { MeetingChatSQL.Value.text($0) }
        let names = try currentNames(saved, db: db).filter { !kept.contains($0.label) }
        var samples = try MeetingChatSQL.rows(
            """
            SELECT id, person_id FROM meeting_speaker_voiceprints
            WHERE meeting_id = ? AND confirmed = 1 AND person_id IS NOT NULL AND speaker_label \(isMoved) ORDER BY id
            """,
            [.integer(meetingID)] + keptValues,
            db: db
        ) { (id: sqlite3_column_int64($0, 0), personID: MeetingChatSQL.text($0, 1)) }
        var moves: [(id: Int64, name: MeetingSplitSpeakers.Name)] = []
        for name in names where name.isConfirmed {
            guard let index = samples.firstIndex(where: { $0.personID == name.personID }) else { continue }
            moves.append((samples.remove(at: index).id, name))
        }
        let movedIDs = moves.map { String($0.id) }.joined(separator: ",")
        let isDropped = "meeting_id = \(meetingID) AND id NOT IN (\(movedIDs)) AND speaker_label \(isMoved)"
        try MeetingChatSQL.execute(
            """
            DELETE FROM meeting_people_merge_speaker_rows
            WHERE kind = 'voiceprint' AND row_key IN (SELECT CAST(id AS TEXT) FROM meeting_speaker_voiceprints WHERE \(isDropped))
            """,
            keptValues,
            db: db
        )
        // The other keys read meeting|route|label.
        let prefix = "\(meetingID)|"
        try MeetingChatSQL.execute(
            """
            DELETE FROM meeting_people_merge_speaker_rows
            WHERE kind <> 'voiceprint' AND substr(row_key, 1, ?1) = ?2
              AND substr(row_key, ?1 + 1 + instr(substr(row_key, ?1 + 1), '|')) \(isMoved)
            """,
            [.integer(Int64(prefix.count)), .text(prefix)] + keptValues,
            db: db
        )
        try MeetingChatSQL.execute("DELETE FROM meeting_speaker_voiceprints WHERE \(isDropped)", keptValues, db: db)
        // Two samples can trade labels, and a label is unique at every step.
        for move in moves {
            try MeetingChatSQL.execute(
                "UPDATE meeting_speaker_voiceprints SET speaker_label = 'moving ' || id WHERE id = ?", [.integer(move.id)], db: db
            )
        }
        for move in moves {
            try MeetingChatSQL.execute(
                "UPDATE meeting_speaker_voiceprints SET route = ?, speaker_label = ? WHERE id = ?",
                [.text(move.name.route), .text(move.name.label), .integer(move.id)],
                db: db
            )
        }
        for table in ["meeting_speaker_assignments", "meeting_speaker_rejections"] {
            try MeetingChatSQL.execute(
                "DELETE FROM \(table) WHERE meeting_id = ? AND speaker_label \(isMoved)", [.integer(meetingID)] + keptValues, db: db
            )
        }
        // A name or rejection made from a voice goes when that voice was forgotten since the split.
        for name in names where try name.isConfirmed || hasVoice(name.personID, db: db) {
            try writeSplitName(name, meetingID: meetingID, db: db)
        }
        for rejection in saved.rejections where !kept.contains(rejection.label) {
            guard let personID = try currentPerson(rejection.personID, db: db), try hasVoice(personID, db: db) else { continue }
            try MeetingChatSQL.execute(
                """
                INSERT OR IGNORE INTO meeting_speaker_rejections (meeting_id, route, speaker_label, person_id, created_at)
                VALUES (?, ?, ?, ?, ?)
                """,
                [.integer(meetingID), .text(rejection.route), .text(rejection.label), .text(personID),
                 .real(Date().timeIntervalSince1970)],
                db: db
            )
        }
    }

    /// The person a saved id stands for now: the one it was merged into, or nil when nobody has the id.
    private func currentPerson(_ personID: String, db: OpaquePointer?) throws -> String? {
        var current = personID
        var seen: Set<String> = []
        while seen.insert(current).inserted, let target = try MeetingChatSQL.rows(
            "SELECT target_id FROM meeting_people_merges WHERE source_id = ? AND undone = 0 ORDER BY rowid DESC LIMIT 1",
            [.text(current)],
            db: db,
            map: { MeetingChatSQL.text($0, 0) }
        ).first {
            current = target
        }
        let known = try MeetingChatSQL.rows("SELECT 1 FROM meeting_people WHERE id = ?", [.text(current)], db: db) { _ in true }
        return known.isEmpty ? nil : current
    }

    private func hasVoice(_ personID: String, db: OpaquePointer?) throws -> Bool {
        try !MeetingChatSQL.rows(
            "SELECT 1 FROM meeting_speaker_voiceprints WHERE person_id = ? AND confirmed = 1 LIMIT 1",
            [.text(personID)],
            db: db,
            map: { _ in true }
        ).isEmpty
    }

    // MARK: - 5. NAMES AND PEOPLE OF A LATER PART

    /// The saved names with the people they stand for now. A name whose person is gone is left out.
    private func currentNames(_ saved: MeetingSplitSpeakers?, db: OpaquePointer?) throws -> [MeetingSplitSpeakers.Name] {
        try (saved?.names ?? []).compactMap { name in
            guard let personID = try currentPerson(name.personID, db: db) else { return nil }
            var name = name
            name.personID = personID
            return name
        }
    }

    /// The labels of the first part whose confirmed name is still the one from the split, with the people
    /// they named then. The split only copied those names, so they are older than a correction in a later part.
    private func unchangedSplitNames(
        _ saved: [MeetingSplitSpeakers.Name], meetingID: Int64, db: OpaquePointer?
    ) throws -> [String: Set<String>] {
        var people: [String: Set<String>] = [:]
        for name in saved where name.isConfirmed { people[name.label, default: []].insert(name.personID) }
        let present = Dictionary(grouping: try splitNames(meetingID: meetingID, db: db).filter(\.isConfirmed), by: \.label)
        return people.filter { label, people in present[label]?.allSatisfy { people.contains($0.personID) } ?? false }
    }

    /// Tells a name a new pass over the first part found no voice for from one the user took away. The pass
    /// lists it as not matched. A label the first part does not quote loses its name this way, and then a
    /// later part still has it. A rejection counts in either case.
    private func namesLostByPass(
        meetingID: Int64, db: OpaquePointer?
    ) throws -> (MeetingSplitSpeakers.Name) -> Bool {
        let dropped = Set(try MeetingChatSQL.rows(
            "SELECT person_id FROM meeting_speaker_dropped_names WHERE meeting_id = ?", [.integer(meetingID)], db: db
        ) { MeetingChatSQL.text($0, 0) })
        let rejected = try splitRejections(meetingID: meetingID, db: db)
        return { name in
            dropped.contains(name.personID)
                && !rejected.contains { $0.label == name.label && $0.personID == name.personID }
        }
    }

    /// Gives a label of the whole meeting the name it has in a later part. A name the user confirmed
    /// goes before one that was heard, and a correction goes before a name the split only copied.
    /// Between two answers given after the split the first part goes before a later one.
    /// - Parameter copied: The people the label had at the split, empty when the first part has another answer.
    /// - Returns: False when the label keeps another person.
    private func placeSplitName(
        _ name: MeetingSplitSpeakers.Name, over copied: Set<String>, meetingID: Int64, db: OpaquePointer?
    ) throws -> Bool {
        let present = try splitNames(meetingID: meetingID, db: db).filter { $0.label == name.label }
        if present.contains(where: { $0.personID == name.personID && ($0.isConfirmed || !name.isConfirmed) }) { return true }
        guard present.isEmpty || (name.isConfirmed && present.allSatisfy { !$0.isConfirmed || copied.contains($0.personID) })
        else { return false }
        for old in present {
            try MeetingChatSQL.execute(
                "DELETE FROM meeting_people_merge_speaker_rows WHERE kind = 'assignment' AND row_key = ?",
                [.text("\(meetingID)|\(old.route)|\(old.label)")],
                db: db
            )
        }
        try MeetingChatSQL.execute(
            "DELETE FROM meeting_speaker_assignments WHERE meeting_id = ? AND speaker_label = ?",
            [.integer(meetingID), .text(name.label)],
            db: db
        )
        try writeSplitName(name, meetingID: meetingID, db: db)
        guard name.isConfirmed else { return true }
        // The same writes as a name the user gives in the whole meeting. A later part has no voice print
        // to tell its route, so a print confirmed as a replaced person is found by its label.
        let replaced = present.filter(\.isConfirmed).map(\.personID)
        let isNamed = """
        meeting_id = ? AND speaker_label = ?
          AND (route = ? OR (confirmed = 1 AND person_id IN (\(Self.placeholders(replaced)))))
        """
        let named: [MeetingChatSQL.Value] = [.integer(meetingID), .text(name.label), .text(name.route)] + replaced.map { .text($0) }
        try MeetingChatSQL.execute(
            """
            DELETE FROM meeting_people_merge_speaker_rows
            WHERE kind = 'voiceprint' AND row_key IN (SELECT CAST(id AS TEXT) FROM meeting_speaker_voiceprints WHERE \(isNamed))
            """,
            named,
            db: db
        )
        try MeetingChatSQL.execute(
            "UPDATE meeting_speaker_voiceprints SET person_id = ?, confirmed = 1 WHERE \(isNamed)",
            [.text(name.personID)] + named,
            db: db
        )
        try MeetingChatSQL.execute(
            "DELETE FROM meeting_speaker_rejections WHERE meeting_id = ? AND speaker_label = ? AND person_id = ?",
            [.integer(meetingID), .text(name.label), .text(name.personID)],
            db: db
        )
        return true
    }

    /// Somebody a later part lists was there, so they are listed for the whole meeting too, also when
    /// they were removed from the first part.
    private func joinSplitPeople(from partID: Int64, into meetingID: Int64, db: OpaquePointer?) throws {
        let ids: [MeetingChatSQL.Value] = [.integer(meetingID), .integer(partID)]
        try MeetingChatSQL.execute(
            """
            UPDATE meeting_participants SET is_suppressed = 0
            WHERE meeting_id = ?1 AND is_suppressed = 1 AND participant_identifier IN (
                SELECT participant_identifier FROM meeting_participants WHERE meeting_id = ?2 AND is_suppressed = 0)
            """,
            ids,
            db: db
        )
        try MeetingChatSQL.execute(
            """
            INSERT OR IGNORE INTO meeting_participants
              (meeting_id, participant_identifier, display_name, email_address, insertion_order, source, is_suppressed, person_id)
            SELECT ?1, participant_identifier, display_name, email_address,
              insertion_order + (SELECT COALESCE(MAX(insertion_order), -1) + 1 FROM meeting_participants WHERE meeting_id = ?1),
              source, 0, person_id
            FROM meeting_participants WHERE meeting_id = ?2 AND is_suppressed = 0
            """,
            ids,
            db: db
        )
    }

    // MARK: - 6. ROWS

    private static func placeholders(_ values: [String]) -> String {
        values.map { _ in "?" }.joined(separator: ", ")
    }

    private func splitNames(meetingID: Int64, db: OpaquePointer?) throws -> [MeetingSplitSpeakers.Name] {
        try MeetingChatSQL.rows(
            """
            SELECT route, speaker_label, person_id, score, source, state, locked, batch_id
            FROM meeting_speaker_assignments WHERE meeting_id = ? ORDER BY route, speaker_label
            """,
            [.integer(meetingID)],
            db: db
        ) { row in
            MeetingSplitSpeakers.Name(
                route: MeetingChatSQL.text(row, 0),
                label: MeetingChatSQL.text(row, 1),
                personID: MeetingChatSQL.text(row, 2),
                score: sqlite3_column_type(row, 3) == SQLITE_NULL ? nil : sqlite3_column_double(row, 3),
                source: MeetingChatSQL.text(row, 4),
                state: MeetingChatSQL.text(row, 5),
                locked: sqlite3_column_int(row, 6) != 0,
                batchID: sqlite3_column_type(row, 7) == SQLITE_NULL ? nil : MeetingChatSQL.text(row, 7)
            )
        }
    }

    private func splitRejections(meetingID: Int64, db: OpaquePointer?) throws -> [MeetingSplitSpeakers.Rejection] {
        try MeetingChatSQL.rows(
            """
            SELECT route, speaker_label, person_id FROM meeting_speaker_rejections
            WHERE meeting_id = ? ORDER BY route, speaker_label, person_id
            """,
            [.integer(meetingID)],
            db: db
        ) {
            MeetingSplitSpeakers.Rejection(
                route: MeetingChatSQL.text($0, 0), label: MeetingChatSQL.text($0, 1), personID: MeetingChatSQL.text($0, 2)
            )
        }
    }

    private func writeSplitName(_ name: MeetingSplitSpeakers.Name, meetingID: Int64, db: OpaquePointer?) throws {
        let now = Date().timeIntervalSince1970
        try MeetingChatSQL.execute(
            """
            INSERT INTO meeting_speaker_assignments
              (meeting_id, route, speaker_label, person_id, score, source, state, locked, batch_id, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            [
                .integer(meetingID), .text(name.route), .text(name.label), .text(name.personID),
                name.score.map { .real($0) } ?? .null, .text(name.source), .text(name.state),
                .integer(name.locked ? 1 : 0), name.batchID.map { .text($0) } ?? .null, .real(now), .real(now),
            ],
            db: db
        )
    }
}

extension MeetingSplitSpeakers.Name {
    /// A name the user gave or confirmed, as opposed to one the app heard.
    var isConfirmed: Bool { state == "applied" && (locked || source == "user") }

    /// Whether this is still the name the label had at the split. A name that was only heard then and is
    /// confirmed now is a new answer.
    func isCopy(of saved: [Self]) -> Bool {
        saved.contains { $0.label == label && $0.personID == personID && ($0.isConfirmed || !isConfirmed) }
    }
}
