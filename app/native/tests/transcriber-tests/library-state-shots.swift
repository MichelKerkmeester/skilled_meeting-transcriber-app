// ───────────────────────────────────────────────────────────────
// MODULE: Library State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of People, Dictionary and Dictations, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum LibraryStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    /// The operator's window. It is drawn at 150 percent.
    private static let operatorWindow = NSSize(width: 1225, height: 800)

    static func screens() -> [Shot] { people() + dictionary() }

    static func components() -> [Shot] { [] }

    // MARK: - People

    private static func people() -> [Shot] {
        [
            peoplePage("12l-people-email-narrow",
                       "People at 150 percent with a whole address typed in the field's own line under the name, Save filled") { fixture in
                editEmail(fixture, text: "jordan.vale@example.com")
            },
            peoplePage("12l2-people-email-narrow-invalid",
                       "People at 150 percent with an address that is not shaped like one: the reason under the field, inside the row's plate") { fixture in
                editEmail(fixture, text: "jordan.vale@example", error: MeetingPersonEmail.formatMessage)
            },
            peoplePage("12l3-people-email-narrow-contacts",
                       "People at 150 percent with the address of a Contacts person open: the note says only this Mac uses it",
                       content: .rows(invented, unnamed: [])) { fixture in
                fixture.peopleSelection = PeopleListLogic.personItemID("shot:1")
                fixture.peopleEdit = PeopleInitialEdit(personID: "shot:1", original: "mira@example.com",
                                                       text: "mira.lind@example.com", column: .email)
            },
            peoplePage("12m-people-save-failed",
                       "People after a failed save: the field stays open with the typed address, the reason under it and Save still live") { fixture in
                editEmail(fixture, text: "jordan.vale@example.com", error: PeopleTable.saveFailedMessage)
            },
            peoplePage("12n-people-nothing-found",
                       "People searched for a name nobody has: no headings, the search named, Clear search, and 0 of the people in the header") { fixture in
                fixture.listSearch = "moonlit"
            },
            peoplePage("12o-people-loading", "People while the voices are read: no totals and no headings",
                       content: .loading) { _ in },
            peoplePage("12p-people-failed", "People after a failed first read: the reason with Try again",
                       content: .failed) { _ in },
            peoplePage("12q-people-hover", "People with the pointer on Oskar Fenn and the keyboard focus ring on Tilda Brook, with the ring on the scope chip, sort chip and play button",
                       content: .rows(invented, unnamed: []), hover: PeopleListLogic.personItemID("shot:2"),
                       focus: PeopleListLogic.personItemID("shot:3")) { _ in
                TranscriberFocusModality.shared.setInput(.keyboard)
            },
            peoplePage("12r-people-many",
                       "People with sixty people at the top of the list, the row of a long name and a long address selected",
                       content: .rows(many, unnamed: [])) { fixture in
                fixture.peopleSelection = PeopleListLogic.personItemID("shot:30")
            },
            scrolledPeople("12r2-people-many-passing",
                           "People with sixty people scrolled halfway: rows pass under the column heads, which stay",
                           to: 0.5),
            scrolledPeople("12r3-people-many-end",
                           "People with sixty people scrolled to the end: the last row rests one gap above the bottom edge",
                           to: 1),
            peoplePage("12s-people-search", "People searched for ve: the match tinted in the name and the address and the header counting what the search leaves",
                       content: .rows([person(1, "Avery Quinn", email: "avery@ex.com", contacts: true),
                                       person(2, "Oskar Fenn", email: nil)], unnamed: [])) { fixture in
                fixture.listSearch = "ve"
            },
        ]
    }

    private static func peoplePage(_ name: String, _ state: String, content: PeopleRenderContent? = nil,
                                   hover: String? = nil, focus: String? = nil,
                                   prepare: @escaping (Fixture) -> Void) -> Shot {
        Shot(name: name, state: state, size: operatorWindow, prepare: { fixture in
            // One picture asks for the keyboard ring, and no later one inherits it.
            TranscriberFocusModality.shared.setInput(.pointer)
            fixture.show(.people)
            prepare(fixture)
        }, view: { fixture in
            AnyView(fixture.dashboard
                .environment(\.peopleRenderContent, content)
                .environment(\.peopleInitialHover, hover)
                .environment(\.peopleInitialFocus, focus))
        })
    }

    private static func scrolledPeople(_ name: String, _ state: String, to part: CGFloat) -> Shot {
        var shot = peoplePage(name, state, content: .rows(many, unnamed: [])) { _ in }
        shot.afterLayout = { _, window in scrollList(window, to: part) }
        return shot
    }

    /// The dictionary list over its own sixty words, scrolled by the same helper once the page
    /// has laid out, so the picture shows the real list mid-scroll or at its end.
    private static func scrolledDictionary(_ name: String, _ state: String, to part: CGFloat) -> Shot {
        var shot = dictionaryPage(name, state, words: manyWords)
        shot.afterLayout = { _, window in scrollList(window, to: part) }
        return shot
    }

    /// Moves the list by its own scroll view, the one with the tallest content in the window, so
    /// the sidebar stays put. `part` runs from 0 at the top to 1 at the last row. A lazy stack
    /// only knows its height once its rows are built, so the move repeats until the height stands.
    /// Shared with the dictations shots, which scroll their own list the same way.
    static func scrollList(_ window: NSWindow, to part: CGFloat) {
        func scrolls(_ view: NSView) -> [NSScrollView] {
            ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrolls)
        }
        func height(_ scroll: NSScrollView) -> CGFloat { scroll.documentView?.frame.height ?? 0 }
        guard let content = window.contentView,
              let scroll = scrolls(content).max(by: { height($0) < height($1) }),
              let document = scroll.documentView else { return }
        for _ in 0..<20 {
            let before = document.frame.height
            let end = max(0, before + scroll.contentInsets.bottom - scroll.contentView.bounds.height)
            let y = document.isFlipped ? end * part : end * (1 - part)
            scroll.contentView.scroll(to: NSPoint(x: scroll.contentView.bounds.origin.x, y: y))
            scroll.reflectScrolledClipView(scroll.contentView)
            content.layoutSubtreeIfNeeded()
            if document.frame.height == before { break }
        }
    }

    /// Scrolls so one row stands whole at the top of the list, at every zoom. The row is found by
    /// its words after the list has laid out from its top, so both zooms draw the same row as the
    /// top row. A fraction of the scroll distance lands inside different rows at each zoom, because
    /// the document scales with the zoom and the window does not. `occurrence` counts the rows
    /// that carry the same words, from the top of the list. Shared with the dictations shots.
    static func scrollList(_ window: NSWindow, anchoringRow prefix: String, occurrence: Int = 0) {
        NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
        func scrolls(_ view: NSView) -> [NSScrollView] {
            ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrolls)
        }
        func height(_ scroll: NSScrollView) -> CGFloat { scroll.documentView?.frame.height ?? 0 }
        guard let content = window.contentView,
              let scroll = scrolls(content).max(by: { height($0) < height($1) }),
              let document = scroll.documentView else { return }
        let clip = scroll.contentView
        // From the top, so the rows the occurrence counts are realized at every zoom.
        let top = document.isFlipped ? 0 : max(0, document.frame.height - clip.bounds.height)
        clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: top))
        scroll.reflectScrolledClipView(clip)
        content.layoutSubtreeIfNeeded()
        let matches = RenderedAccessibilityNode.all(content).filter { node in
            node.text.contains { $0.contains(prefix) }
        }
        guard occurrence >= 0, matches.count > occurrence else {
            Issue.record("the list shows no row \(occurrence) carrying the words \(prefix)")
            return
        }
        let onScreen = matches[occurrence].frame
        guard !onScreen.isNull, !onScreen.isEmpty else { return }
        // The element reports its place on the screen, the scroll view works in the window.
        let frame = window.convertFromScreen(onScreen)
        let rect = document.convert(frame, from: nil)
        guard document.frame.intersects(rect) else { return }
        let room = max(0, document.frame.height - clip.bounds.height)
        // The words stand in the middle of their row, so the row starts this much above them.
        let lead = rem(12)
        let y = document.isFlipped
            ? min(max(rect.minY - lead, 0), room)
            : min(max(rect.maxY + lead - clip.bounds.height, 0), room)
        clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: y))
        scroll.reflectScrolledClipView(clip)
    }

    private static func editEmail(_ fixture: Fixture, text: String, error: String? = nil) {
        let person = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID).flatMap { $0 }
        fixture.peopleSelection = person.map(PeopleListLogic.personItemID)
        fixture.peopleEdit = person.map {
            PeopleInitialEdit(personID: $0, original: "", text: text, column: .email, error: error)
        }
    }

    private static func person(_ index: Int, _ name: String, email: String?, contacts: Bool = false) -> PersonWithVoice {
        PersonWithVoice(personID: "shot:\(index)", displayName: name, sampleCount: 1 + index % 3,
                        lastHeardAt: SampleLibrary.base.addingTimeInterval(-Double(index) * 86_400),
                        meetingCount: 1 + index % 9, namedByContacts: contacts, email: email,
                        source: contacts ? .contacts : .local)
    }

    private static let invented = [
        person(1, "Mira Lind", email: "mira@example.com", contacts: true),
        person(2, "Oskar Fenn", email: nil),
        person(3, "Tilda Brook", email: "tilda@example.com"),
    ]

    private static let many: [PersonWithVoice] = {
        let first = ["Mira", "Oskar", "Tilda", "Edda", "Ilse", "Milo"]
        let last = ["Lind", "Fenn", "Brook", "Marlow", "Hale", "Winter", "Ashby", "Corin", "Dray", "Elm"]
        return (0..<60).map { index in
            let name = "\(first[index % 6]) \(last[index / 6])"
            guard index != 30 else {
                return person(index, "Alexandrina Featherstone-Winterbourne of Lower Marlow",
                              email: "alexandrina.featherstone-winterbourne@correspondence.example.com")
            }
            return person(index, name, email: index % 4 == 0 ? nil : "person\(index)@example.com")
        }
    }()

    // MARK: - Dictionary

    private static func dictionary() -> [Shot] {
        [
            dictionaryPage("17j-dictionary-duplicate-new",
                           "Dictionary with a new word that exists: the stacked fields, the reason and Open word in one plate",
                           open: .adding(word: "zorvane", replacement: "")),
            dictionaryPage("17k-dictionary-duplicate-rename",
                           "Dictionary with a word renamed to one that exists: the reason inside the row's own plate",
                           open: .editing(DictionaryCell(row: SampleLibrary.fixedID(3), column: .word), text: "Zorvane")),
            dictionaryPage("17l-dictionary-tags-panel", "Dictionary with the tags panel open under the fifth row's count button",
                           open: .tagsPanel(SampleLibrary.fixedID(2))),
            dictionaryPage("17m-dictionary-match-panel",
                           "Dictionary with the match panel open under its cell: percent, slider and the three presets",
                           open: .matchPanel(SampleLibrary.fixedID(2))),
            dictionaryPage("17n-dictionary-nothing-found",
                           "Dictionary searched for a word it does not hold: no headings, the search named and Clear search",
                           search: "moonlit"),
            dictionaryPage("17n2-dictionary-filter-empty", "Dictionary with filters that leave no word: Clear filters",
                           words: [CustomWord(id: SampleLibrary.fixedID(1), word: "Zorvane", replacement: nil)],
                           filter: .strict),
            dictionaryPage("17o-dictionary-many",
                           "Dictionary with sixty words, a long word, a long replacement and long tags", words: manyWords),
            scrolledDictionary("17o2-dictionary-many-passing",
                               "Dictionary with sixty words scrolled halfway: rows pass under the column heads, which stay",
                               to: 0.5),
            scrolledDictionary("17o3-dictionary-many-end",
                               "Dictionary with sixty words scrolled to the end: the last row rests 12 above the bottom edge",
                               to: 1),
            dictionaryPage("17p-dictionary-suggestions", "Dictionary with two suggestions above the words", suggestions: [
                DictionarySuggestion(id: SampleLibrary.fixedID(901), observed: "brennick", replacement: "Brennix",
                                     appContext: "Mail", occurrenceCount: 3),
                DictionarySuggestion(id: SampleLibrary.fixedID(902), observed: "tello do", replacement: "Telodo",
                                     appContext: "Notes", occurrenceCount: 2),
            ]),
            dictionaryPage("17q-dictionary-hover", "Dictionary with the pointer on a row that is not selected: the add button beside its tags",
                           open: .hovered(SampleLibrary.fixedID(4))),
        ]
    }

    /// The suite's own reset leaves the words and suggestions alone, so each picture sets both.
    private static func dictionaryPage(_ name: String, _ state: String, open: DictionaryOpenState = .none,
                                       words: [CustomWord] = SampleLibrary.dictionaryWords,
                                       suggestions: [DictionarySuggestion] = [], search: String? = nil,
                                       filter: DictionaryThresholdFilter = .all) -> Shot {
        Shot(name: name, state: state, size: operatorWindow, prepare: { fixture in
            TranscriberFocusModality.shared.setInput(.pointer)
            DictionaryBrowserState.shared.openState = open
            DictionaryBrowserState.shared.query.threshold = filter
            fixture.show(.dictionary)
            fixture.listSearch = search
        }, view: { fixture in
            // Words of its own come from a library of its own, so no later picture finds them.
            guard words != SampleLibrary.dictionaryWords || !suggestions.isEmpty, let own = try? Fixture.make() else {
                return fixture.dashboard
            }
            own.controller.updateConfig {
                $0.customWords = words
                $0.dictionarySuggestions = suggestions
            }
            DictionaryBrowserState.shared.openState = open
            DictionaryBrowserState.shared.query.threshold = filter
            own.show(.dictionary)
            return own.dashboard
        })
    }

    private static let manyWords: [CustomWord] = (1...60).map { index in
        let added = SampleLibrary.base.addingTimeInterval(Double(index) * 60)
        guard index != 57 else {
            return CustomWord(id: SampleLibrary.fixedID(100 + index), word: "featherstone winterbourne collaborative",
                              replacement: "Featherstone-Winterbourne Collaborative of Lower Marlow", addedAt: added,
                              tags: ["Long standing partners", "Quarterly planning"])
        }
        return CustomWord(id: SampleLibrary.fixedID(100 + index), word: "Fixture word \(index)",
                          replacement: index % 3 == 0 ? "Fixture Word \(index)" : nil,
                          matchingThreshold: [0.85, 0.92, 0.78][index % 3], addedAt: added,
                          tags: index % 4 == 0 ? ["Product", "Clients"] : [])
    }
}
