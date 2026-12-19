// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Person Card
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The people parts of the meetings browser: the avatar stack on a meeting row, the person chip
// in the preview pane and the person card both open on hover. The card rides the shared Menu
// panel, so it anchors, dismisses and walks the keyboard the way every other panel does.
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. BROWSER METRICS
/// The merged browser's sizes in unzoomed points; callers pass them through `rem()`. The column
/// minimum also drives the default view: below two columns' width the browser falls back to List.
enum MuesliBrowserMetrics {
    static let column: CGFloat = 220
    static let preview: CGFloat = 344
    static let compactPreview: CGFloat = 284
    static let header: CGFloat = 40
    static let place: CGFloat = 36
    static let meeting: CGFloat = 44
    static let next: CGFloat = 56
    static let avatar: CGFloat = 24
    static let chip: CGFloat = 20
    static let overlap: CGFloat = 4
    static let card: CGFloat = 300
    /// Three faces read at a glance; more turn into a +N count.
    static let avatarLimit = 3
    /// Long enough that a pointer crossing a row does not open a card, short enough to feel
    /// direct. Radix HoverCard opens at 700 ms, which is slow for a dense list.
    static let hoverDelay: Duration = .milliseconds(500)
}

// MARK: - 3. PERSON CARD
/// The card's header part: who the person is and what they share with the library. The actions
/// below it are ordinary Menu panel rows, so the keyboard and VoiceOver walk them as any menu.
struct MuesliPersonCard: View {
    let name: String
    let count: Int
    let last: Date?
    /// Folder paths with their meeting counts, most shared first.
    let folders: [String]

    /// How many shared folders the card lists before it counts the rest.
    static let folderLimit = 3

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            HStack(spacing: MuesliTheme.spacing8) {
                MuesliAvatar(name: name, size: MuesliBrowserMetrics.place, fontSize: 12)
                VStack(alignment: .leading, spacing: 0) {
                    Text(name).font(MuesliTheme.headline()).foregroundStyle(MuesliTheme.textPrimary)
                    Text("\(FolderBrowserLogic.countLabel(count)) together")
                }
            }
            if let last {
                Text("Last meeting · \(last.formatted(date: .abbreviated, time: .shortened))")
            }
            Text("Shared folders").font(MuesliTheme.metadata()).foregroundStyle(MuesliTheme.textTertiary)
            if folders.isEmpty { Text("None") }
            ForEach(folders.prefix(Self.folderLimit), id: \.self) { folder in
                HStack(spacing: MuesliTheme.spacing8) {
                    MuesliIcon(.folderSimple, size: MuesliTheme.glyphSmall)
                    Text(folder).lineLimit(1).truncationMode(.middle)
                }
            }
            if folders.count > Self.folderLimit { Text("+\(folders.count - Self.folderLimit) more") }
        }
        .font(MuesliTheme.caption())
        .foregroundStyle(MuesliTheme.textSecondary)
        .padding(MuesliTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliListMetrics.actionPanelHairline)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One person as the browser links them: the card to show and the three ways out of it. The
/// browser builds these from the shared people model, so a rename made from the card is the
/// same speaker rename the People page runs.
struct MuesliPersonLink {
    let person: MeetingParticipantDraft
    let card: () -> MuesliPersonCard
    let open: () -> Void
    let filter: () -> Void
    let rename: () -> Void

    var actions: [MuesliActionSection] {
        [MuesliActionSection(id: "person", actions: [
            MuesliAction(id: "open", title: "Open in People", symbol: "person.2", shortcut: .returnKey, perform: open),
            MuesliAction(id: "with", title: "Meetings with \(person.displayName)", symbol: "calendar", perform: filter),
            MuesliAction(id: "rename", title: "Rename speaker…", symbol: "pencil", perform: rename)
        ])]
    }
}

// MARK: - 4. AVATAR STACK
/// Up to three overlapping initials avatars and a +N count. Each avatar is its own person
/// trigger, so the card belongs to the face under the pointer. The decorative reading variant
/// draws the same overlapping initials on the shared metrics without triggers or a count.
struct MuesliAvatarStack: View {
    private enum People {
        case links([MuesliPersonLink], meetingID: Int64)
        case decorative([String])
    }

    private let people: People

    init(links: [MuesliPersonLink], meetingID: Int64) {
        people = .links(links, meetingID: meetingID)
    }

    init(decorativeNames: [String]) {
        people = .decorative(decorativeNames)
    }

    /// How many people the +N count stands for.
    static func overflow(_ count: Int) -> Int { max(0, count - MuesliBrowserMetrics.avatarLimit) }

    var body: some View {
        HStack(spacing: -rem(MuesliBrowserMetrics.overlap)) {
            switch people {
            case .links(let links, let meetingID):
                ForEach(Array(links.prefix(MuesliBrowserMetrics.avatarLimit).enumerated()),
                        id: \.element.person.participantIdentifier) { index, link in
                    MuesliPersonTrigger(link: link, triggerID: Self.triggerID(meetingID: meetingID, index: index))
                }
                let extra = Self.overflow(links.count)
                if extra > 0 {
                    Text("+\(extra)").font(MuesliTheme.metadata())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .frame(width: rem(MuesliBrowserMetrics.avatar), height: rem(MuesliBrowserMetrics.avatar))
                        .background(MuesliTheme.backgroundRaised, in: Circle())
                        .accessibilityLabel("\(extra) more people")
                        .help(links.dropFirst(MuesliBrowserMetrics.avatarLimit).map { $0.person.displayName }.joined(separator: ", "))
                }
            case .decorative(let names):
                ForEach(Array(names.prefix(MuesliBrowserMetrics.avatarLimit).enumerated()), id: \.offset) { _, name in
                    MuesliAvatar(name: name, size: MuesliBrowserMetrics.avatar)
                        .overlay {
                            Circle().strokeBorder(MuesliTheme.backgroundRaised,
                                                  lineWidth: MuesliListMetrics.actionPanelHairline)
                        }
                }
                .accessibilityHidden(true)
            }
        }
    }

    /// The menu trigger id of one avatar; the row's person key opens the first one.
    static func triggerID(meetingID: Int64, index: Int) -> String { "avatar-\(meetingID)-\(index)" }
}

/// How a person trigger draws: a bare avatar in a row's stack, or an avatar and name as a chip in
/// the preview pane, where there is room to read the name.
enum MuesliPersonTriggerStyle: Hashable, Sendable {
    case avatar
    case chip
}

/// An avatar, or in the preview pane an avatar with the name as a chip. A click opens the person
/// on the People page, a hover for the hover delay opens the card, and VoiceOver reaches the card
/// through a named action since it cannot hover.
struct MuesliPersonTrigger: View {
    let link: MuesliPersonLink
    let triggerID: String
    var style: MuesliPersonTriggerStyle = .avatar
    @State private var anchor = MuesliMenuAnchorModel()
    @State private var hovering = false
    @State private var presented = false

    var body: some View {
        let name = link.person.displayName
        let chip = style == .chip
        Button {
            if presented { MuesliMenuPanelHost.shared.close(notify: true) }
            link.open()
        } label: {
            HStack(spacing: rem(MuesliBrowserMetrics.overlap)) {
                MuesliAvatar(name: name, size: chip ? MuesliBrowserMetrics.chip : MuesliBrowserMetrics.avatar)
                    .overlay(Circle().strokeBorder(hovering || presented ? MuesliTheme.borderStrong : MuesliTheme.backgroundBase,
                                                   lineWidth: MuesliListMetrics.actionPanelHairline))
                if chip {
                    Text(name).font(MuesliTheme.metadata()).lineLimit(1)
                        .foregroundStyle(MuesliTheme.textPrimary).padding(.trailing, MuesliTheme.spacing8)
                }
            }
            .frame(maxWidth: chip ? .infinity : nil, alignment: .leading)
            .background(chip ? MuesliTheme.backgroundRaised : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .background(MuesliMenuAnchorReader(model: anchor, triggerItemID: triggerID, onOpen: present))
        .onHover { hovering = $0 }
        .task(id: hovering) {
            guard hovering else { return }
            try? await Task.sleep(for: MuesliBrowserMetrics.hoverDelay)
            // Another open panel keeps its place: a hover never steals focus from a menu in use.
            if !Task.isCancelled && !MuesliMenuPanelHost.shared.isOpen { present() }
        }
        .accessibilityLabel("Open \(name) in People")
        .accessibilityAction(named: "Show person card", present)
    }

    private func present() {
        guard let window = anchor.window else { return }
        presented = true
        let request = MuesliMenuPanelRequest(title: link.person.displayName, sections: link.actions,
                                             variant: .list, width: MuesliBrowserMetrics.card,
                                             header: AnyView(link.card()), onClose: { presented = false })
        MuesliMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
    }
}
