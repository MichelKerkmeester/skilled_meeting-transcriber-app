// ───────────────────────────────────────────────────────────────
// MODULE: Feedback Capture Audio Writing
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

protocol FeedbackCaptureAudioWriting: AnyObject {
    func setMicrophoneOrigin(at frame: Int64)
    func appendMicrophone(_ samples: [Int16], startFrame: Int64) throws
    func finishMicrophone() throws -> URL?
}
