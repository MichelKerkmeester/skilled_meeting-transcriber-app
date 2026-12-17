// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Start Presentation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
enum MeetingStartPresentation: Equatable {
    case foregroundNotes
    case backgroundPill

    var opensMeetingDocument: Bool {
        self == .foregroundNotes
    }

    var presentsHistoryWindow: Bool {
        self == .foregroundNotes
    }
}
