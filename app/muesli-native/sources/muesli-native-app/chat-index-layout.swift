// ───────────────────────────────────────────────────────────────
// MODULE: Chat Index Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of saved chats on the Chat page: its shortcuts, the day sections it draws
// from the stored chats, and the words of its rows and action bar.
// MARK: - 1. IMPORTS
import Foundation
import MuesliCore
import SwiftUI

// MARK: - 2. SHORTCUTS
enum ChatIndexShortcuts {
    /// Return opens the selected chat.
    static let open = MuesliShortcut.returnKey
    static let rename = MeetingsBottomEdge.renameShortcut
    static let delete = MeetingsBottomEdge.deleteShortcut
    /// Puts the caret in the composer under the list, as Ask opens it on the other lists.
    static let ask = MeetingsBottomEdge.askShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the chat list answers itself. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [ask, actions, rename, delete]
}

// MARK: - 3. SECTIONS
struct ChatIndexSection: Equatable, Identifiable {
    let id: Date
    let title: String
    let chats: [MeetingChatSession]

    static func == (lhs: ChatIndexSection, rhs: ChatIndexSection) -> Bool {
        lhs.id == rhs.id && lhs.title == rhs.title
            && lhs.chats.map(\.id) == rhs.chats.map(\.id) && lhs.chats.map(\.title) == rhs.chats.map(\.title)
    }
}

enum ChatIndexLogic {
    static func itemID(_ chat: UUID) -> String { "chat:\(chat.uuidString)" }

    static func chatID(_ itemID: String?) -> UUID? {
        guard let itemID, itemID.hasPrefix("chat:") else { return nil }
        return UUID(uuidString: String(itemID.dropFirst("chat:".count)))
    }

    /// The chats whose titles hold every word of the search, by the local day they last changed:
    /// Today, Yesterday, then one section per earlier day, newest first within a day.
    static func sections(
        _ chats: [MeetingChatSession],
        query: String,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [ChatIndexSection] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        let matching = chats.filter { chat in
            words.allSatisfy { chat.title.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
        }
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
        let byDay = Dictionary(grouping: matching) { calendar.startOfDay(for: $0.updatedAt) }
        return byDay.keys.sorted(by: >).map { day in
            let title: String
            if day == today {
                title = "Today"
            } else if day == yesterday {
                title = "Yesterday"
            } else {
                var style = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)
                style.timeZone = calendar.timeZone
                title = day.formatted(style)
            }
            let sorted = (byDay[day] ?? []).sorted { $0.updatedAt > $1.updatedAt }
            return ChatIndexSection(id: day, title: title, chats: sorted)
        }
    }

    static func order(_ sections: [ChatIndexSection]) -> [String] {
        sections.flatMap { $0.chats.map { itemID($0.id) } }
    }

    /// The selected row: the stored one while it is listed, else the first row.
    static func effectiveSelection(_ selection: String?, order: [String]) -> String? {
        if let selection, order.contains(selection) { return selection }
        return order.first
    }

    /// The gray accessories on the right of a row: "4 messages" and "11 Dec", or the time
    /// ("14:05") under Today, whose header already names the day; a chat that is being renamed or
    /// deleted names that in place of its date.
    static func accessories(
        messages: Int?,
        updatedAt: Date,
        pending: MeetingChatPendingMutation?,
        now: Date = Date(),
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> [MuesliListAccessory] {
        var accessories: [MuesliListAccessory] = []
        if let messages { accessories.append(.text(count(messages, "message"))) }
        if let pending {
            accessories.append(.text(MeetingChatView.pendingLabel(pending)))
        } else {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let style = Date.FormatStyle(locale: locale, timeZone: timeZone)
            let today = calendar.isDate(updatedAt, inSameDayAs: now)
            accessories.append(.text(today ? updatedAt.formatted(style.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
                                           : updatedAt.formatted(style.day().month(.abbreviated))))
        }
        return accessories
    }

    static func count(_ value: Int, _ noun: String) -> String {
        value == 1 ? "1 \(noun)" : "\(value) \(noun)s"
    }

    /// The left of the action bar: how many chats the list shows.
    static func chatCount(_ count: Int) -> String {
        count == 1 ? "1 chat" : "\(count) chats"
    }
}

// MARK: - 4. PRESET SEARCH
/// A search the Chat list starts with. The app never sets one; the screenshot reference sets one
/// to draw a filtered list.
private struct ChatIndexPresetSearchKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var chatIndexPresetSearch: String? {
        get { self[ChatIndexPresetSearchKey.self] }
        set { self[ChatIndexPresetSearchKey.self] = newValue }
    }
}
