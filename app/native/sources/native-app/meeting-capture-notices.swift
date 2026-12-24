// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Notices
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// What a running meeting tells the person when a part of its capture is in trouble while the
// rest goes on. The microphone health line has its own source and shares the same place.
import Foundation

// MARK: - 1. NOTICE

enum MeetingCaptureNotice: Equatable, Sendable {
    /// The disk is nearly full, nothing is lost yet.
    case lowDiskSpace
    /// The recording file took a write error. It keeps what it had.
    case recordingStopped
    /// The recording file is as large as a WAV file can be.
    case recordingFull
    /// The call audio broke off and could not be brought back.
    case callAudioLost

    var message: String {
        switch self {
        case .lowDiskSpace:
            return "Your Mac is almost out of disk space. Free some up, or the audio and parts of the transcript are lost when it is full."
        case .recordingStopped:
            return "The audio recording stopped here because it could not be written, often because the disk is full. The audio until now is kept. The meeting goes on, but the transcript can miss parts until there is room again."
        case .recordingFull:
            return "The audio recording reached its largest size and stopped here. The audio until now is kept and the transcript goes on."
        case .callAudioLost:
            return "The other side of the call is not recorded anymore. Your microphone goes on. Pause and resume to try again."
        }
    }
}

// MARK: - 2. NOTICES OF ONE MEETING

/// The notices that stand now. The one that costs the most shows first.
struct MeetingCaptureNotices: Equatable {
    private(set) var standing: [MeetingCaptureNotice] = []

    mutating func raise(_ notice: MeetingCaptureNotice) {
        guard !standing.contains(notice) else { return }
        standing.append(notice)
        standing.sort { Self.rank($0) < Self.rank($1) }
    }

    mutating func clear(_ notice: MeetingCaptureNotice) {
        standing.removeAll { $0 == notice }
    }

    /// The microphone goes first: without it the person's own side is missing.
    func message(microphone: String?) -> String? {
        microphone ?? standing.first?.message
    }

    private static func rank(_ notice: MeetingCaptureNotice) -> Int {
        switch notice {
        case .callAudioLost: return 0
        case .recordingStopped, .recordingFull: return 1
        case .lowDiskSpace: return 2
        }
    }
}

// MARK: - 3. DISK SPACE

enum MeetingRecordingDiskSpace {
    /// The tracks of one meeting take about 0.6 GB an hour before they are compressed.
    static let lowBytes: Int64 = 1_000_000_000
    /// Room above the limit before the warning goes away, so it does not come and go.
    static let recoveryMargin: Int64 = 200_000_000
    /// Recorded microphone time between two looks at the disk.
    static let checkInterval: TimeInterval = 60

    /// Space the system can free for a recording, or nil when it does not say.
    static func availableBytes(at directory: URL = FileManager.default.temporaryDirectory) -> Int64? {
        let values = try? directory.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage
    }

    /// Without an answer from the system nothing changes.
    static func isLow(_ available: Int64?, wasLow: Bool = false) -> Bool {
        guard let available else { return wasLow }
        return available < lowBytes + (wasLow ? recoveryMargin : 0)
    }
}

// MARK: - 4. LINE BESIDE THE RECORDING CONTROLS

extension AppState {
    /// The one warning line of a running meeting: capture trouble goes before a note about models.
    func recordingNote(for meetingID: Int64) -> String? {
        if let warning = activeMeetingAudioWarning, warning.meetingID == meetingID { return warning.message }
        return meetingModels.note(for: meetingID)
    }
}
