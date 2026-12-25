// ───────────────────────────────────────────────────────────────
// MODULE: Menus State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of menus and pickers, for the screenshot reference. Every
// name, title and address in them is invented.
import SwiftUI
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum MenusStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] { [] }

    static func components() -> [Shot] {
        [
            gallery("menu-lists", "Hosted menus at rest: a pop-up of languages opened on its ticked row far down the list, the Move to page through the one host with its back row, its field and long folder names whole on one line, a described choice with a dimmed row that says why, and people with their initials", width: 1_520) {
                AnyView(lists)
            },
            gallery("menu-keyboard", "A menu while a filter is typed with the matches marked, the page a row opened with its own name once, and an empty search", width: 1_320) {
                AnyView(keyboard)
            },
            gallery("page-menu", "A menu inside its page: under a row near the top, over a row near the lower edge, scrolling on the larger side of a low page, and at the right edge of a narrow one. The outlined row is the one that opened it and stays free", width: 1_000) {
                AnyView(pages)
            },
            gallery("menu-columns", "The insert menu of two columns in a low window: whole rows at rest over the fade, with More below under them and no title cut at the edge", width: 560) {
                AnyView(columns)
            },
            floatingMenu,
            gallery("date-field-states", "The date field too narrow for the long date, which writes a shorter one, then focused with its ring outside the edge, with a wrong date and with both, where the coral edge stays under the ring", width: 420) {
                AnyView(dateFields)
            },
        ]
    }

    // MARK: - 1. SHOT BUILDERS

    private static func gallery(_ name: String, _ state: String, width: CGFloat, _ view: @escaping () -> AnyView) -> Shot {
        var shot = Shot(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(view().padding(TranscriberTheme.spacing20).frame(maxWidth: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        })
        shot.terms.density = pixelsPerPoint
        return shot
    }

    /// Every picture here is drawn at one density, so a pair of zooms measures its true ratio in
    /// pixels whichever screen the drawing Mac has.
    static let pixelsPerPoint = 2

    /// The menu of a floating surface. A run at another zoom fails when a byte of it changes.
    private static var floatingMenu: Shot {
        let shot = Shot(name: "menu-actual-size", state: "The menu of a floating card at any zoom of the window: rows, words and corners of 100 percent", fitWidth: 360, view: { _ in
            AnyView(hosted(joinOptions, variant: .list, width: 220, actualSize: true)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        })
        var floating = shot.atActualSize()
        floating.terms.density = pixelsPerPoint
        return floating
    }

    private static func caption(_ words: String) -> some View {
        Text(words)
            .font(TranscriberTheme.metadataMonospaced())
            .foregroundStyle(TranscriberTheme.textTertiary)
    }

    private static func cell(_ name: String, gap: CGFloat = 0, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: gap) {
            caption(name)
            content()
        }
    }

    /// A menu as the floating host draws it, with the rim its shadow needs.
    private static func hosted(_ sections: [TranscriberActionSection], variant: TranscriberMenuPanelVariant,
                               selected: String? = nil, width: CGFloat? = nil, actualSize: Bool = false,
                               query: String = "") -> some View {
        let model = TranscriberMenuPanelModel(request: TranscriberMenuPanelRequest(
            title: "Options", sections: sections, variant: variant, selectedID: selected, width: width,
            staysActualSize: actualSize))
        model.open()
        if !query.isEmpty { model.setQuery(query) }
        return TranscriberMenuPanelHostedView(model: model).fixedSize()
    }

    private static var dateFields: some View {
        let date = Date(timeIntervalSince1970: 1_760_000_000)
        func field(_ id: String, width: CGFloat, marksInvalid: Bool = false) -> TranscriberDateField {
            TranscriberDateField(itemID: id, label: "Start date", selection: .constant(date), width: width,
                                 display: .weekday, marksInvalid: marksInvalid,
                                 locale: Locale(identifier: "en_150"), now: { date })
        }
        // The ring of a focused field stands outside it, so the caption keeps that much further off.
        let gap = TranscriberTheme.spacing4 + TranscriberTheme.focusRingGap + TranscriberTheme.focusRingWidth
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            cell("too narrow for the long date", gap: gap) { field("narrow", width: 150) }
            cell("focused", gap: gap) { field("focused", width: 220).transcriberPictureState(.focused) }
            cell("wrong date", gap: gap) { field("invalid", width: 220, marksInvalid: true) }
            cell("wrong date, focused", gap: gap) {
                field("invalid-focused", width: 220, marksInvalid: true).transcriberPictureState(.focused)
            }
        }
    }

    // MARK: - 2. LISTS

    private static var lists: some View {
        HStack(alignment: .top, spacing: 0) {
            cell("opened on Swedish") { hosted(languages, variant: .list) }
            cell("long names") {
                page(width: 480, height: 300, row: CGRect(x: 40, y: 60, width: 380, height: 28),
                     sections: moveToParent, pageAction: moveToFolders,
                     panelWidth: TranscriberMenuPanelLayout.listNameMaxWidth)
            }
            cell("described") { hosted(described, variant: .list) }
            cell("people") { hosted(people, variant: .list) }
        }
    }

    private static let languages: [TranscriberActionSection] = {
        let names = ["Automatic", "Bulgarian", "Croatian", "Czech", "Danish", "Dutch", "English", "Estonian", "Finnish",
                     "French", "German", "Greek", "Hungarian", "Italian", "Latvian", "Lithuanian", "Maltese", "Polish",
                     "Portuguese", "Romanian", "Slovak", "Slovenian", "Spanish", "Swedish", "Turkish", "Ukrainian"]
        return [TranscriberActionSection(id: "languages", actions: names.map { name in
            TranscriberAction(id: name, title: name, symbol: "", mark: name == "Swedish" ? .on : .off)
        }, kind: .radio)]
    }()

    /// The folder page as the app builds its pickers: a radio list whose ticked row is the current
    /// folder, searchable from the start, so the page opens on the ticked row with its field on.
    private static let folders = [TranscriberActionSection(id: "folders", title: "Move to", actions: [
        TranscriberAction(id: "f1", title: "Clients / Halvik / Northern region pilot group", symbol: "folder", mark: .off),
        TranscriberAction(id: "f2", title: "Clients / Telodo", symbol: "folder", mark: .off),
        TranscriberAction(id: "f3", title: "Hiring", symbol: "folder", mark: .on),
    ], kind: .radio, isSearchable: true)]

    /// The row that opens the folder page, so every gallery draws the page as a drilled page
    /// through the one host instead of as a root list with a section header.
    private static let moveToFolders = TranscriberAction(id: "move", title: "Move to…", symbol: "folder", children: folders)
    private static let moveToParent = [TranscriberActionSection(id: "meeting", actions: [moveToFolders])]

    /// The person the described menu names, so its rows carry the app's own strings.
    private static let describedPerson = PersonWithVoice(personID: "person-avery", displayName: "Avery Quinn",
                                                         sampleCount: 2, lastHeardAt: Date(timeIntervalSinceReferenceDate: 0))

    /// Rows as the People item menu builds them, with their keys and the caret of a row that opens
    /// a page. A title that draws that caret carries no ellipsis.
    private static let described = [TranscriberActionSection(id: "person", title: "Avery Quinn", actions: [
        TranscriberAction(id: "rename", title: "Rename", symbol: "pencil", shortcut: PeopleShortcuts.rename,
                          subtitle: PeopleTable.renameSubtitle(for: describedPerson)),
        TranscriberAction(id: "email", title: PeopleTable.editEmailTitle, symbol: "envelope",
                          subtitle: PeopleTable.editEmailSubtitle),
        TranscriberAction(id: "merge", title: "Merge with", symbol: "person.2", shortcut: PeopleShortcuts.merge,
                          isEnabled: false, children: [TranscriberActionSection(id: "merge-options", actions: [])],
                          subtitle: PeopleTable.mergeDisabledReason(candidateCount: 0)),
        TranscriberAction(id: "forget", title: PeopleTable.forgetVoiceTitle, symbol: "trash",
                          shortcut: PeopleShortcuts.forget, role: .destructive),
    ])]

    private static let people = [TranscriberActionSection(id: "people", title: "4 people", actions:
        ["Avery Quinn", "Jordan Vale", "Sam Ortega", "Riley Marsh"].map {
            TranscriberAction(id: $0, title: $0, symbol: "person", avatarName: $0)
        } + [TranscriberAction(id: "edit", title: "Edit people", symbol: "pencil")])]

    // MARK: - 3. KEYBOARD

    private static let moveTo = TranscriberAction(id: "move", title: "Move to…", symbol: "folder", children: [
        TranscriberActionSection(id: "targets", title: "Move to", actions: (1...12).map {
            TranscriberAction(id: "t\($0)", title: "Folder \($0)", symbol: "folder", highlightsQuery: true)
        }),
    ])

    private static let commands = [TranscriberActionSection(id: "meeting", title: "Meeting", actions: [
        TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square", shortcut: .returnKey, highlightsQuery: true),
        TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil", shortcut: MeetingsBottomEdge.renameShortcut,
                          subtitle: "Changes the title, not the calendar event.", highlightsQuery: true),
        moveTo,
        TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash", shortcut: MeetingsBottomEdge.deleteShortcut,
                          role: .destructive, highlightsQuery: true),
    ])]

    private static var keyboard: some View {
        HStack(alignment: .top, spacing: 0) {
            cell("meet is typed") { hosted(commands, variant: .context, query: "meet") }
            cell("the page of Move to") {
                page(width: 460, height: 520, row: CGRect(x: 40, y: 60, width: 380, height: 28),
                     sections: commands, pageAction: moveTo,
                     panelWidth: TranscriberListMetrics.actionPanelWidth)
            }
            cell("nothing found") { hosted(commands, variant: .context, query: "zeppelin") }
        }
    }

    // MARK: - 4. PAGE MENU

    private static var pages: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
            HStack(alignment: .top, spacing: TranscriberTheme.spacing20) {
                cell("below its row") { page(width: 460, height: 520, row: CGRect(x: 40, y: 60, width: 380, height: 28)) }
                cell("above its row") { page(width: 460, height: 520, row: CGRect(x: 40, y: 440, width: 380, height: 28)) }
            }
            HStack(alignment: .top, spacing: TranscriberTheme.spacing20) {
                cell("a low page") { page(width: 460, height: 340, row: CGRect(x: 40, y: 60, width: 380, height: 28)) }
                cell("at the right edge") {
                    page(width: 460, height: 340, row: CGRect(x: 360, y: 20, width: 80, height: 22),
                         sections: moveToParent, pageAction: moveToFolders,
                         panelWidth: TranscriberMenuPanelLayout.listNameMaxWidth)
                }
            }
        }
    }

    private static func page(width: CGFloat, height: CGFloat, row: CGRect,
                             sections: [TranscriberActionSection]? = nil, pageAction: TranscriberAction? = nil,
                             panelWidth: CGFloat = TranscriberBlockActionMenu.width) -> some View {
        var state = TranscriberActionPanelState()
        state.open()
        // A drilled page opens through the row that owns it, so the host draws its back row and,
        // while the page filters, its field, and the page names itself once.
        if let pageAction { _ = state.run(pageAction) }
        let frame = CGRect(x: rem(row.minX), y: rem(row.minY), width: rem(row.width), height: rem(row.height))
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                .fill(TranscriberTheme.surfaceSelected)
                .frame(width: frame.width, height: frame.height)
                .offset(x: frame.minX, y: frame.minY)
            TranscriberPageMenu(anchor: frame, sections: sections ?? TranscriberBlockActionMenu.rootSections(),
                                state: .constant(state), width: panelWidth)
        }
        .frame(width: rem(width), height: rem(height), alignment: .topLeading)
        .overlay { Rectangle().strokeBorder(TranscriberTheme.listHairline, lineWidth: TranscriberTheme.hairline) }
    }

    // MARK: - 5. TWO COLUMNS

    /// The insert menu of a template layout in a low window, through the panel the editor draws.
    /// The list keeps 298 points there, so the columns end over whole rows with the fade and the
    /// More below line under them.
    private static var columns: some View {
        TranscriberActionPanel(
            sections: [],
            selectedID: nil,
            query: .constant(""),
            placeholder: TranscriberSlashInserterModel.searchPlaceholder,
            width: TranscriberSlashInserterModel.width,
            queryLabel: "Search blocks",
            emptyMessage: "No matching blocks",
            focusesFilterField: false,
            columnSections: TemplateLayoutText.slashColumns(query: ""),
            maximumHeight: TranscriberListMetrics.actionPanelSearchHeight
                + TranscriberListMetrics.actionPanelHairline + 298,
            onRun: { _ in })
    }

    // MARK: - 6. FLOATING MENU

    /// The chevron's menu as the controller builds it: the join alternatives under the gallery's
    /// own invented labels, then the capture modes as a radio group with their subtitles and the
    /// mode in force checked. One builder makes these rows, the same one the card's menu uses,
    /// so the picture cannot drift from the app's symbols, words and marks.
    private static var joinOptions: [TranscriberActionSection] {
        MeetingNotificationController.chevronMenuSections(
            alternatives: [.joinOnly, .recordOnly],
            labels: [.joinOnly: "Join only", .recordOnly: "Transcribe only"],
            current: .call,
            onAction: { _ in }, onMode: { _ in })
    }
}
