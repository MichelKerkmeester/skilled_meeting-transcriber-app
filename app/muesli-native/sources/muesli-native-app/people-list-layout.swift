// ───────────────────────────────────────────────────────────────
// MODULE: People List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the People screen: its shortcuts, its scope menu, the sections and rows it
// draws from the stored voices, and the words of its rows, pane and action bar.
// MARK: - 1. IMPORTS
import Foundation
import SwiftUI

// MARK: - 2. SHORTCUTS
enum PeopleShortcuts {
    /// Return plays the selected person's voice sample, or opens the meeting of an unnamed voice.
    static let primary = MuesliShortcut.returnKey
    static let rename = MeetingsBottomEdge.renameShortcut
    static let merge = MuesliShortcut("m", [.command, .shift])
    static let forget = MeetingsBottomEdge.deleteShortcut
    static let ask = MeetingsBottomEdge.askShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the People list answers itself. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [ask, actions, rename, merge, forget]
}

// MARK: - 3. SCOPE
/// What the scope menu on the right of the search bar shows: everyone, only the named voices or
/// only the voices nobody has named yet.
enum PeopleScope: String, CaseIterable, Identifiable {
    case everyone, named, unnamed

    var id: String { rawValue }

    var label: String {
        switch self {
        case .everyone: return "Everyone"
        case .named: return "Named voices"
        case .unnamed: return "Unnamed voices"
        }
    }
}

// MARK: - 4. ROWS
/// One line of the People list: a person with a stored voice, or a voice nobody has named.
enum PeopleListItem: Equatable, Identifiable {
    case person(PersonWithVoice)
    case voice(UnnamedVoiceRow)

    var id: String {
        switch self {
        case .person(let person): return PeopleListLogic.personItemID(person.personID)
        case .voice(let voice): return "voice:\(voice.id)"
        }
    }
}

struct PeopleListSection: Equatable, Identifiable {
    let id: String
    let title: String
    let items: [PeopleListItem]
}

enum PeopleListLogic {
    /// The list id of a person row, also used to select the person a merge kept.
    static func personItemID(_ personID: String) -> String { "person:\(personID)" }

    /// The sections the list draws: the voices nobody named first, then the named voices, each kept
    /// to what the scope shows and to the rows whose words hold every word of the search.
    static func sections(
        people: [PersonWithVoice],
        unnamed: [UnnamedVoiceRow],
        query: String,
        scope: PeopleScope
    ) -> [PeopleListSection] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        func matches(_ fields: [String]) -> Bool {
            words.allSatisfy { word in
                fields.contains { $0.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            }
        }
        // Unnamed voices come first: they wait for a name, which is the one thing to do here.
        var sections: [PeopleListSection] = []
        if scope != .named {
            let items = unnamed.filter { matches([$0.speakerLabel, $0.meetingTitle]) }.map(PeopleListItem.voice)
            if !items.isEmpty { sections.append(PeopleListSection(id: "unnamed", title: "Unnamed voices", items: items)) }
        }
        if scope != .unnamed {
            let items = people.filter { matches([$0.displayName]) }.map(PeopleListItem.person)
            if !items.isEmpty { sections.append(PeopleListSection(id: "voices", title: "Voices", items: items)) }
        }
        return sections
    }

    static func order(_ sections: [PeopleListSection]) -> [String] {
        sections.flatMap { $0.items.map(\.id) }
    }

    static func item(_ id: String?, in sections: [PeopleListSection]) -> PeopleListItem? {
        guard let id else { return nil }
        return sections.lazy.flatMap(\.items).first { $0.id == id }
    }

    /// The selected row: the stored one while it is listed, else the first row.
    static func effectiveSelection(_ selection: String?, order: [String]) -> String? {
        if let selection, order.contains(selection) { return selection }
        return order.first
    }

    /// The gray accessories on the right of a row: "4 meetings", "1 sample"; an unnamed voice shows
    /// the day it was heard and the return key that names it.
    static func accessories(for item: PeopleListItem, locale: Locale = .current,
                            timeZone: TimeZone = .current) -> [MuesliListAccessory] {
        switch item {
        case .person(let person):
            return [.text(count(person.meetingCount, "meeting")), .text(count(person.sampleCount, "sample"))]
        case .voice(let voice):
            return [.text(dayMonth(voice.createdAt, locale: locale, timeZone: timeZone)), .shortcut(.returnKey), .text("name")]
        }
    }

    static func count(_ value: Int, _ noun: String) -> String {
        value == 1 ? "1 \(noun)" : "\(value) \(noun)s"
    }

    /// The left of the action bar: how many people the list shows, named or not.
    static func peopleCount(_ count: Int) -> String {
        count == 1 ? "1 person" : "\(count) people"
    }

    /// "11 Dec": the day and the short month, as a row and the pane's meeting list show a date.
    static func dayMonth(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        date.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).day().month(.abbreviated))
    }

    /// "Last heard 9 Oct 2025", the line under a person's name in the pane.
    static func lastHeard(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let style = Date.FormatStyle(locale: locale, timeZone: timeZone).day().month(.abbreviated).year()
        return "Last heard \(date.formatted(style))"
    }

    /// "0:06": a sample's length in minutes and seconds.
    static func sampleLength(_ sample: PersonVoiceSample) -> String {
        let seconds: Double
        if let start = sample.sampleStart, let end = sample.sampleEnd, end > start {
            seconds = end - start
        } else {
            seconds = sample.speechSeconds
        }
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    /// The header block of a section: a small eyebrow, the count as a title, one line on what the
    /// list is, and for named voices the person heard most.
    struct Hero: Equatable {
        let eyebrow: String
        let title: String
        let detail: String
        var meta: String? = nil
        /// The unnamed voices call for action, so their eyebrow takes the "needs input" amber.
        let needsAction: Bool
    }

    /// While a search narrows the list, the counts and the person heard most come from the rows
    /// shown, as "1 of 2 named voices"; otherwise from everyone.
    static func hero(for section: PeopleListSection, totalPeople: [PersonWithVoice], totalUnnamed: Int,
                     truncated: Bool, searching: Bool = false) -> Hero? {
        switch section.id {
        case "unnamed":
            let total = truncated ? "\(totalUnnamed)+" : "\(totalUnnamed)"
            let shown = section.items.count
            let narrowed = searching && shown != totalUnnamed
            // "1 of 3 unnamed voices" counts against the whole list, so its noun follows the total.
            let noun = (narrowed ? totalUnnamed : (searching ? shown : totalUnnamed)) == 1 ? "unnamed voice" : "unnamed voices"
            let title = narrowed ? "\(shown) of \(total) \(noun)" : "\(searching ? "\(shown)" : total) \(noun)"
            let detail = (searching ? shown : totalUnnamed) == 1
                ? "This voice was heard in a meeting but has no name yet. Name it so \(AppIdentity.displayName) can label future meetings."
                : "These voices were heard in meetings but have no name yet. Name them so \(AppIdentity.displayName) can label future meetings."
            return Hero(eyebrow: "Action needed", title: title, detail: detail, needsAction: true)
        case "voices":
            let shownPeople: [PersonWithVoice] = section.items.compactMap { if case .person(let person) = $0 { return person }; return nil }
            let pool = searching ? shownPeople : totalPeople
            let narrowed = searching && shownPeople.count != totalPeople.count
            let noun = (narrowed ? totalPeople.count : pool.count) == 1 ? "named voice" : "named voices"
            let title = narrowed ? "\(shownPeople.count) of \(totalPeople.count) \(noun)" : "\(pool.count) \(noun)"
            let meta = mostHeard(pool).map { "Most heard: \($0.displayName), \(count($0.meetingCount, "meeting"))" }
            return Hero(eyebrow: "Voice memory", title: title,
                        detail: "\(AppIdentity.displayName) knows these voices and labels them in new meetings by itself.",
                        meta: meta, needsAction: false)
        default:
            return nil
        }
    }

    /// The person in the most meetings; a tie goes to the one heard last, then to the name.
    static func mostHeard(_ people: [PersonWithVoice]) -> PersonWithVoice? {
        people.filter { $0.meetingCount > 0 }.max { lhs, rhs in
            if lhs.meetingCount != rhs.meetingCount { return lhs.meetingCount < rhs.meetingCount }
            if lhs.lastHeardAt != rhs.lastHeardAt { return lhs.lastHeardAt < rhs.lastHeardAt }
            return lhs.displayName > rhs.displayName
        }
    }

    /// What Return does on a row, named on the action bar.
    static func primaryLabel(for item: PeopleListItem?) -> String? {
        switch item {
        case .person: return "Play sample"
        case .voice: return "Name voice"
        case nil: return nil
        }
    }
}

// MARK: - 5. FIRST SELECTION
/// The row People selects as it appears, when the screen is opened for one person; the app
/// opens on the first row, and the screenshot reference sets a named person.
private struct PeopleInitialSelectionKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var peopleInitialSelection: String? {
        get { self[PeopleInitialSelectionKey.self] }
        set { self[PeopleInitialSelectionKey.self] = newValue }
    }
}
