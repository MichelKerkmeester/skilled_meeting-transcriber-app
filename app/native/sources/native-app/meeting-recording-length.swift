// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Recording Length
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import TranscriberCore

/// How long a saved recording plays. A meeting that a crash cut off takes its length from the last
/// line of its live text, and its audio can go on after that line.
enum MeetingRecordingLength {
    /// The length in seconds, nil for a file that cannot be read as audio.
    static func seconds(of url: URL) -> TimeInterval? {
        guard let file = try? AVAudioFile(forReading: url), file.length > 0, file.fileFormat.sampleRate > 0 else { return nil }
        return Double(file.length) / file.fileFormat.sampleRate
    }

    /// Raises the length of a meeting to that of its recording, when the recording holds all of it.
    /// - Returns: True when the length was too short.
    @discardableResult
    static func settle(meetingID: Int64, in store: DictationStore) throws -> Bool {
        guard let path = try store.meeting(id: meetingID)?.savedRecordingPath, !path.isEmpty,
              let length = seconds(of: URL(fileURLWithPath: path)) else { return false }
        return try store.raiseMeetingDuration(id: meetingID, toRecordingLength: length)
    }
}
