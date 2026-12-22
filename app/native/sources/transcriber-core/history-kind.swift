// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber History Kind
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

public enum TranscriberHistoryKind: String, CaseIterable, Codable, Sendable {
    case meetings, dictations, commands, quill, cotypist, chat
    public var label: String {
        switch self {
        case .meetings: "Meetings"
        case .dictations: "Dictations"
        case .commands: "Computer Use commands"
        case .quill: "Quill"
        case .cotypist: "Accepted Cotypist text"
        case .chat: "Saved chats"
        }
    }
}
