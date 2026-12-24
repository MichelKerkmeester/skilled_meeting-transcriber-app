// ───────────────────────────────────────────────────────────────
// MODULE: People List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the People screen: its shortcuts, its scope menu, the sections it draws
// from the stored voices, and the words of its group lines and action bar. The table that draws
// them is in people-table-layout.swift.
// MARK: - 1. IMPORTS
import Foundation
import SwiftUI

// MARK: - 2. SHORTCUTS
enum PeopleShortcuts {
    /// Return edits the selected person's name, as Finder renames on Return, or opens the meeting
    /// of an unnamed voice, where its label is named.
    static let primary = TranscriberShortcut.returnKey
    /// Space plays or stops the selected row's voice, as Quick Look previews a file in Finder.
    static let play = TranscriberShortcut(" ")
    static let rename = MeetingsBottomEdge.renameShortcut
    static let merge = TranscriberShortcut("m", [.command, .shift])
    static let forget = MeetingsBottomEdge.deleteShortcut
    static let ask = MeetingsBottomEdge.askShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the People list answers itself. None may belong to a menu item.
    static let listShortcuts: [TranscriberShortcut] = [ask, actions, rename, merge, forget]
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

    /// The range of each search word in displayed text, using the same case and diacritic
    /// insensitive match as the list filter, so the lit range is the one that found the row.
    static func matchRanges(in text: String, query: String) -> [Range<String.Index>] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        var found: [Range<String.Index>] = []
        for word in words {
            var start = text.startIndex
            while start < text.endIndex,
                  let match = text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive],
                                         range: start..<text.endIndex) {
                guard match.lowerBound < match.upperBound else { break }
                found.append(match)
                start = match.upperBound
            }
        }
        return TranscriberSearchHighlightLogic.ranges(in: text, explicit: found)
    }

    /// The displayed text with the actual search matches lit by the shared highlight treatment.
    static func highlighted(_ text: String, query: String) -> AttributedString {
        TranscriberSearchHighlightLogic.attributed(text, ranges: matchRanges(in: text, query: query))
    }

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
            let items = people.filter { matches([$0.displayName, $0.email ?? ""]) }.map(PeopleListItem.person)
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

    static func count(_ value: Int, _ noun: String) -> String {
        value == 1 ? "1 \(noun)" : "\(value) \(noun)s"
    }

    /// The left of the action bar: how many people the list shows, named or not.
    static func peopleCount(_ count: Int) -> String {
        count == 1 ? "1 person" : "\(count) people"
    }

    /// "11 Dec": the day and the short month, as a folded-out meeting and a sample show a date.
    static func dayMonth(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        date.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).day().month(.abbreviated))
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

    /// The ActionBar's count: "People · 12 people". A compact bar keeps the unnamed split
    /// ("12 people · 2 unnamed") so the count stays actionable when the detail is short, and
    /// while a name edits the bar names the editing context with its Escape cancel hint.
    static func compactBarDetail(people: Int, unnamed: Int) -> String {
        let count = peopleCount(people)
        switch unnamed {
        case 0: return count
        case 1: return "\(count) · 1 unnamed"
        default: return "\(count) · \(unnamed) unnamed"
        }
    }

    /// The same count while a search or a scope is on: "2 of 6 people · 1 unnamed", with the
    /// unnamed voices the list still shows.
    static func filteredBarDetail(shownPeople: Int, people: Int, shownUnnamed: Int) -> String {
        let count = "\(shownPeople) of \(peopleCount(people))"
        return shownUnnamed == 0 ? count : "\(count) · \(shownUnnamed) unnamed"
    }

    /// What the page says when a search or a scope leaves no row, and the button that brings
    /// everyone back.
    struct NothingFound: Equatable {
        let title: String
        let detail: String
        let action: String
    }

    static func nothingFound(query: String, scope: PeopleScope) -> NothingFound {
        let words = query.trimmingCharacters(in: .whitespacesAndNewlines)
        switch (words.isEmpty, scope) {
        case (false, .everyone):
            return NothingFound(title: "No people match “\(words)”", detail: "Clear the search to see everyone.",
                                action: "Clear search")
        case (false, _):
            return NothingFound(title: "No people match “\(words)”",
                                detail: "Clear the search and show everyone, named or not.", action: "Show everyone")
        case (true, .named):
            return NothingFound(title: "No named voices", detail: "Name a voice to see it here, or show everyone.",
                                action: "Show everyone")
        case (true, _):
            return NothingFound(title: "No unnamed voices", detail: "Every voice on this Mac has a name.",
                                action: "Show everyone")
        }
    }

    /// The edit session's context after the page title: whose field holds the keyboard and which
    /// one, so the header says what Save will write.
    static func editingContext(name: String?, email: Bool) -> String {
        let field = email ? "Email" : "Name"
        guard let name, !name.isEmpty else { return field }
        return "\(name) · \(field)"
    }

    /// What the empty state says and where its action goes: Meetings, so the reader can start
    /// or open a meeting, with the agent CLI guidance kept in help rather than the body.
    static let emptyStateActionTitle = "Open Meetings"
    static let emptyStateActionHelp = "Go to Meetings to record or open a meeting"
    static let emptyStateBody = "Start by recording or opening a meeting. Each meeting's speakers can be named here afterwards."
    static let emptyStateHelp = "An agent can name speakers too, with transcriber-cli speakers assign."

    /// What Return does on a row, named on the action bar. A name Contacts owns cannot be typed
    /// here, so Return goes to the address, which can.
    static func primaryLabel(for item: PeopleListItem?) -> String? {
        switch item {
        case .person(let person): return person.namedByContacts ? PeopleTable.editEmailTitle : "Rename"
        case .voice: return "Name voice"
        case nil: return nil
        }
    }

    /// The bar's second action: the address of a person whose name is the first one.
    static func secondaryLabel(for item: PeopleListItem?) -> String? {
        guard case .person(let person) = item, !person.namedByContacts else { return nil }
        return PeopleTable.editEmailTitle
    }

    static let playSampleTitle = "Play a sample…"
    /// The page that row opens, named as the panel names it.
    static let playSamplePageTitle = "Play a sample"
    static let sampleNotKeptNote = "The recording is not kept"
    static let sampleRowPrefix = "play-sample-"

    /// One row of the sample page.
    struct SampleRow: Equatable, Identifiable {
        let sample: PersonVoiceSample
        let title: String
        /// Why the row cannot play, or nil when it can.
        let note: String?
        let isPlaying: Bool
        var id: String { PeopleListLogic.sampleRowPrefix + String(sample.id) }
    }

    /// Every kept sample as a row that plays it, for a person with more than one. The row table
    /// itself plays the newest, so a single sample needs no page.
    static func sampleRows(_ samples: [PersonVoiceSample], playingID: Int64?, locale: Locale = .current,
                           timeZone: TimeZone = .current) -> [SampleRow] {
        guard samples.count > 1 else { return [] }
        return samples.map { sample in
            let name = sampleTitle(sample, locale: locale, timeZone: timeZone)
            let playing = playingID == sample.id
            return SampleRow(sample: sample, title: playing ? "Stop \(name)" : name,
                             note: sample.recordingURL == nil ? sampleNotKeptNote : nil, isPlaying: playing)
        }
    }

    /// One stored sample as a menu names it: its meeting, the day and how long it runs.
    static func sampleTitle(_ sample: PersonVoiceSample, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        "\(sample.meetingTitle), \(dayMonth(sample.createdAt, locale: locale, timeZone: timeZone)) · \(sampleLength(sample))"
    }
}

// MARK: - 5. FIRST SELECTION
/// The row People selects as it appears, when the screen is opened for one person. The app
/// opens on the first row, and the screenshot reference sets a named person.
private struct PeopleInitialSelectionKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

/// A name the screenshot reference opens mid-edit, with the text typed so far.
struct PeopleInitialEdit: Equatable {
    let personID: String
    let original: String
    let text: String
    /// The cell the edit is in: the name unless a reference opens an email mid-edit.
    var column: PeopleSortKey = .name
    /// The inline correction a reference shows under an email that is not shaped like one.
    var error: String? = nil
}

private struct PeopleInitialEditKey: EnvironmentKey {
    static let defaultValue: PeopleInitialEdit? = nil
}

/// The person whose meetings the screenshot reference opens folded out.
private struct PeopleInitialExpandedKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

/// What a reference picture puts on the page in place of the stored voices.
enum PeopleRenderContent: Equatable {
    case loading, failed
    case rows([PersonWithVoice], unnamed: [UnnamedVoiceRow])
}

private struct PeopleRenderContentKey: EnvironmentKey {
    static let defaultValue: PeopleRenderContent? = nil
}

/// The row a reference picture draws under the pointer.
private struct PeopleInitialHoverKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

/// The row a reference picture draws with the keyboard focus ring, without opening its edit.
private struct PeopleInitialFocusKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var peopleInitialFocus: String? {
        get { self[PeopleInitialFocusKey.self] }
        set { self[PeopleInitialFocusKey.self] = newValue }
    }

    var peopleRenderContent: PeopleRenderContent? {
        get { self[PeopleRenderContentKey.self] }
        set { self[PeopleRenderContentKey.self] = newValue }
    }

    var peopleInitialHover: String? {
        get { self[PeopleInitialHoverKey.self] }
        set { self[PeopleInitialHoverKey.self] = newValue }
    }

    var peopleInitialSelection: String? {
        get { self[PeopleInitialSelectionKey.self] }
        set { self[PeopleInitialSelectionKey.self] = newValue }
    }

    var peopleInitialEdit: PeopleInitialEdit? {
        get { self[PeopleInitialEditKey.self] }
        set { self[PeopleInitialEditKey.self] = newValue }
    }

    var peopleInitialExpanded: String? {
        get { self[PeopleInitialExpandedKey.self] }
        set { self[PeopleInitialExpandedKey.self] = newValue }
    }
}
