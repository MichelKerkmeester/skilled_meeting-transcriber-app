// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Status
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import CoreGraphics
import Foundation

// MARK: - 2. SYSTEM AUDIO STATE
/// Where the call side of a recording stands. The microphone never waits for it.
enum MeetingSystemAudioState: Equatable, Sendable {
    /// The meeting records the room only.
    case notUsed
    /// Asked for and not there yet.
    case starting
    case joined
    /// It runs, but gives no sound and macOS does not say whether it may hear any.
    case silent
    /// macOS refused it or the device failed.
    case unavailable

    /// The person can do something about it.
    var canRetry: Bool { self == .silent || self == .unavailable }
}

// MARK: - 3. CAPTURE STATUS
/// What a capture waits for, as the page and the floating pill read it.
struct MeetingCaptureStatus: Equatable, Sendable {
    var systemAudio: MeetingSystemAudioState = .notUsed
    /// macOS shows a question the person has to answer before a source can start.
    var isQuestionOpen = false
    /// What macOS last said about hearing other apps.
    var systemAudioAccess: SystemAudioAccess = .unknown

    /// The person can act on a call side that macOS did not allow. A device that fails while it is
    /// allowed is no matter of permission.
    var needsSystemAudioPermission: Bool { systemAudio.canRetry && systemAudioAccess != .allowed }
}

// MARK: - 4. PERMISSION QUESTIONS
enum MeetingPermissionQuestion {
    /// The process that draws the permission questions of macOS.
    private static let questionOwner = "UserNotificationCenter"

    /// Whether macOS shows a question now. The one for system audio comes up while its tap starts,
    /// and Core Audio gives up on that start after 30 seconds, answered or not. The window list
    /// names the owner of a window without any permission.
    static func isOpen() -> Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
        return isOpen(windows: windows as? [[String: Any]] ?? [])
    }

    static func isOpen(windows: [[String: Any]]) -> Bool {
        windows.contains { $0[kCGWindowOwnerName as String] as? String == questionOwner }
    }

    /// Asks for the microphone when nobody answered yet and waits for the answer, however long it
    /// takes. Returns whether the microphone may be used.
    static func answerMicrophone(
        status: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .audio),
        onAsk: () -> Void,
        ask: () async -> Bool = { await AVCaptureDevice.requestAccess(for: .audio) }
    ) async -> Bool {
        switch status {
        case .authorized: return true
        case .notDetermined:
            onAsk()
            return await ask()
        default: return false
        }
    }
}

// MARK: - 5. START ERRORS
enum MeetingStartError: LocalizedError {
    case microphoneRefused

    var errorDescription: String? {
        "macOS does not let \(AppIdentity.displayName) use the microphone."
    }
}

// MARK: - 6. FAILED START
/// A start that did not become a recording, kept until the next start or until it is dismissed.
struct MeetingStartFailure: Equatable {
    /// The meeting whose page shows it: a resumed meeting or a new one that holds notes.
    /// Nil when nothing was kept, and then the Meetings page shows it.
    var meetingID: Int64?
    let cause: String
    /// What else the error says, such as how to mend a model.
    var nextStep: String? = nil
    /// macOS refuses the microphone, so another try alone meets the same refusal.
    var needsMicrophonePermission = false
    /// False while the audio device still lets go of the failed capture.
    var canRetry = true
}

// MARK: - 7. COPY
enum MeetingStartCopy {
    static let startingTitle = "Starting"
    static let startingMessage = "Nothing is recorded yet."
    static let startQuestion = "Answer the macOS question to start recording. Nothing is recorded yet."
    static let microphoneQuestion = "macOS asks if the microphone may be used. Recording starts after your answer."

    static let failureTitle = "Recording did not start"
    static let retryTitle = "Try again"
    static let permissionsTitle = "Open permissions"
    static let microphoneOnlyTitle = "Record with the microphone only"
    static let releasing = "The audio device is still closing. You can try again in a moment."

    static func startMessage(_ status: MeetingCaptureStatus) -> String {
        status.isQuestionOpen ? startQuestion : startingMessage
    }

    /// The note over a running recording, nil when both sides are recorded or only one is wanted.
    /// A paused meeting records nothing, so the note does not say that the microphone does.
    /// It leaves the microphone out while that has a warning of its own.
    static func systemAudioNote(_ status: MeetingCaptureStatus, isPaused: Bool,
                                microphoneIsHeard: Bool = true) -> (title: String, message: String)? {
        let recording = isPaused || !microphoneIsHeard ? "" : " Your microphone is recording."
        let permission = "check the system audio permission, then try again."
        switch status.systemAudio {
        case .notUsed, .joined:
            return nil
        case .starting where status.isQuestionOpen:
            return ("System audio waits for your answer",
                    "Answer the macOS question to add the other side of the call." + recording)
        case .starting:
            return ("System audio is not there yet",
                    "It joins as soon as it is ready." + recording)
        case .silent:
            return ("No system audio heard yet",
                    "If others \(isPaused ? "were" : "are") speaking, " + permission + recording)
        case .unavailable where status.needsSystemAudioPermission:
            return ("System audio could not start", "To add the other side of the call, " + permission + recording)
        case .unavailable:
            return ("System audio could not start", "Try again to add the other side of the call." + recording)
        }
    }

    /// The cause of a failed start in one sentence.
    static func cause(of error: Error) -> String { parts(of: error).cause }

    /// The rest of what the error says, nil when the cause is all of it.
    static func nextStep(of error: Error) -> String? { parts(of: error).nextStep }

    /// An error without words of its own only yields a system text with a code. A model or a file can
    /// fail a start as well as the microphone, so such an error names no cause that is not known.
    private static func parts(of error: Error) -> (cause: String, nextStep: String?) {
        let plain = error as NSError
        var own = (error as? LocalizedError)?.errorDescription ?? plain.userInfo[NSLocalizedDescriptionKey] as? String
        // Files and damaged data keep their words outside the error's own dictionary.
        if own == nil, error is DecodingError || [NSCocoaErrorDomain, NSPOSIXErrorDomain].contains(plain.domain) {
            own = error.localizedDescription
        }
        let text = (own ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return ("The recording could not start.", nil) }
        var end = text.endIndex
        text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { _, range, _, stop in
            end = range.upperBound
            stop = true
        }
        let sentence = text[..<end].trimmingCharacters(in: .whitespacesAndNewlines)
        let rest = text[end...].trimmingCharacters(in: .whitespacesAndNewlines)
        return (sentence.last.map { ".!?".contains($0) } == true ? sentence : sentence + ".", rest.isEmpty ? nil : rest)
    }

    /// Why a meeting could not be written down, without the words of the database.
    static func storeFailure(_ error: Error) -> String {
        let plain = error as NSError
        guard plain.domain == "TranscriberDB" else { return error.localizedDescription }
        let isFull = plain.code & 0xff == 13
        return "The meeting could not be saved, so recording did not start. "
            + (isFull ? "Free some disk space and try again." : "Try again in a moment.")
    }
}
