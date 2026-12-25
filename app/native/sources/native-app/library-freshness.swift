// ───────────────────────────────────────────────────────────────
// MODULE: Library Freshness
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

/// What a library page draws from without the app state telling it. The state skips a write of
/// equal rows, so a page that also depends on one of these would stay as it was. A refresh
/// compares them with the last one and lets the pages draw again when any changed.
struct LibrarySurroundings: Equatable {
    /// "Today", "Yesterday" and the date filters follow the day, the time zone and the language.
    var day: Date
    var timeZone: String
    var locale: String
    /// The open meeting's recording, and whether its file is there for the player.
    var openRecordingPath: String?
    var openRecordingExists = false
    /// The controller's own state that switches a meeting's actions on and off.
    var retranscribingMeetings: Set<Int64> = []
    var liveMeetingID: Int64?
    var liveMeetingStart: Date?
    var stuckLiveMeetings: Set<Int64> = []
    var isProcessingInBackground = false
    var isImporting = false
    var isDictating = false
    var canSummarize = false

    static func calendarDay(now: Date = Date(), calendar: Calendar = .current, locale: Locale = .current)
        -> (day: Date, timeZone: String, locale: String) {
        (calendar.startOfDay(for: now), calendar.timeZone.identifier, locale.identifier)
    }
}

/// Decides whether pages have to draw again although a refresh found the same rows.
@MainActor
final class LibraryFreshness {
    /// Above this many separately read meetings one more drawing pass is cheaper than reading
    /// each of them again.
    static let separateReadLimit = 60

    private var surroundings: LibrarySurroundings?
    private var place: MeetingsFolderLocation?
    /// Meetings a page read one by one because the loaded rows leave them out: the parent column
    /// of a subfolder, and rows beyond the first 200.
    /// The first version read since the pages last drew again.
    private var separateReads: [Int64: MeetingRecord] = [:]
    /// Read again in another version. A page may still show the older one, and nothing here knows
    /// which reader draws, so the next refresh lets the pages draw again.
    private var readInTwoVersions: Set<Int64> = []

    func didReadSeparately(_ meeting: MeetingRecord) {
        guard let first = separateReads[meeting.id] else {
            separateReads[meeting.id] = meeting
            return
        }
        if first != meeting { readInTwoVersions.insert(meeting.id) }
    }

    /// The meeting a page read before, which each refresh checks against the store. A page that
    /// draws again for another reason, such as a new window width, takes it from here.
    func separateRead(id: Int64) -> MeetingRecord? {
        readInTwoVersions.contains(id) ? nil : separateReads[id]
    }

    func surroundingsChanged(to current: LibrarySurroundings) -> Bool {
        defer { surroundings = current }
        guard let surroundings else { return false }
        return surroundings != current
    }

    /// Reads the separately read meetings again. A changed or missing one means a page shows old
    /// text. The page reads what it still needs while it draws, so the list starts empty then.
    func separateReadsChanged(
        loaded: [MeetingRecord], place current: MeetingsFolderLocation, read: (Int64) -> MeetingRecord?
    ) -> Bool {
        defer { place = current }
        for row in loaded {
            separateReads[row.id] = nil
            readInTwoVersions.remove(row.id)
        }
        guard !separateReads.isEmpty else { return false }
        if place == current, readInTwoVersions.isEmpty, separateReads.count <= Self.separateReadLimit,
           separateReads.allSatisfy({ read($0.key) == $0.value }) {
            return false
        }
        separateReads.removeAll()
        readInTwoVersions.removeAll()
        return true
    }
}

extension AppState {
    /// Lets every page that shows library rows draw again with the rows it has.
    func announceLibraryRows() {
        libraryAnnouncements &+= 1
        withMutation(keyPath: \.meetingRows) {}
        withMutation(keyPath: \.dictationRows) {}
        withMutation(keyPath: \.folders) {}
    }
}
