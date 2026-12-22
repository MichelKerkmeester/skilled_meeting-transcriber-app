// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Person Card
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The people parts of the meetings browser: the avatar stack on a meeting row, the person chip
// in the preview pane and the person card both open on hover. The card rides the shared Menu
// panel, so it anchors, dismisses and walks the keyboard the way every other panel does.
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. PERSON CARD
/// The card's header part: who the person is and what they share with the library. The actions
/// below it are ordinary Menu panel rows, so the keyboard and VoiceOver walk them as any menu.
struct TranscriberPersonCard: View {
    let name: String
    let count: Int
    let last: Date?
    /// Folder paths with their meeting counts, most shared first.
    let folders: [String]

    /// How many shared folders the card lists before it counts the rest.
    static let folderLimit = 3

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberAvatar(name: name, size: TranscriberBrowserMetrics.place, fontSize: 12)
                VStack(alignment: .leading, spacing: 0) {
                    Text(name).font(TranscriberTheme.headline()).foregroundStyle(TranscriberTheme.textPrimary)
                    Text("\(FolderBrowserLogic.countLabel(count)) together")
                }
            }
            if let last {
                Text("Last meeting · \(last.formatted(date: .abbreviated, time: .shortened))")
            }
            Text("Shared folders").font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textTertiary)
            if folders.isEmpty { Text("None") }
            ForEach(folders.prefix(Self.folderLimit), id: \.self) { folder in
                HStack(spacing: TranscriberTheme.spacing8) {
                    TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphSmall)
                    Text(folder).lineLimit(1).truncationMode(.middle)
                }
            }
            if folders.count > Self.folderLimit { Text("+\(folders.count - Self.folderLimit) more") }
        }
        .font(TranscriberTheme.caption())
        .foregroundStyle(TranscriberTheme.textSecondary)
        .padding(TranscriberTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One person as the browser links them: the card to show and the three ways out of it. The
/// browser builds these from the shared people model, so a rename made from the card is the
/// same speaker rename the People page runs.
struct TranscriberPersonLink {
    let person: MeetingParticipantDraft
    let card: () -> TranscriberPersonCard
    let open: () -> Void
    let filter: () -> Void
    let rename: () -> Void

    var actions: [TranscriberActionSection] {
        [TranscriberActionSection(id: "person", actions: [
            TranscriberAction(id: "open", title: "Open in People", symbol: "person.2", shortcut: .returnKey, perform: open),
            TranscriberAction(id: "with", title: "Meetings with \(person.displayName)", symbol: "calendar", perform: filter),
            TranscriberAction(id: "rename", title: "Rename speaker…", symbol: "pencil", perform: rename)
        ])]
    }
}

// MARK: - 3. AVATAR STACK
/// Up to three overlapping initials avatars and a +N count. Each avatar is its own person
/// trigger, so the card belongs to the face under the pointer. The decorative reading variant
/// is the shared `TranscriberDecorativeAvatarStack` part on the same metrics. Under width pressure
/// the stack collapses through `ViewThatFits` to the count alone, so the faces yield before a
/// row title truncates.
struct TranscriberAvatarStack: View {
    let links: [TranscriberPersonLink]
    let meetingID: Int64

    /// How many people the +N count stands for beyond the visible faces.
    static func overflow(_ count: Int) -> Int { max(0, count - TranscriberBrowserMetrics.avatarLimit) }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            expanded
            countOnly
        }
    }

    private var expanded: some View {
        HStack(spacing: -rem(TranscriberBrowserMetrics.overlap)) {
            ForEach(Array(links.prefix(TranscriberBrowserMetrics.avatarLimit).enumerated()),
                    id: \.element.person.participantIdentifier) { index, link in
                TranscriberPersonTrigger(link: link, triggerID: Self.triggerID(meetingID: meetingID, index: index))
            }
            let extra = Self.overflow(links.count)
            if extra > 0 {
                countBadge(text: "+\(extra)", label: "\(extra) more people",
                           help: links.dropFirst(TranscriberBrowserMetrics.avatarLimit).map { $0.person.displayName }.joined(separator: ", "))
            }
        }
    }

    /// The count-only stack: one 24 point count naming every person, since no face is left to
    /// carry a hover card.
    private var countOnly: some View {
        countBadge(text: "+\(links.count)",
                   label: links.count == 1 ? "1 person" : "\(links.count) people",
                   help: links.map { $0.person.displayName }.joined(separator: ", "))
    }

    private func countBadge(text: String, label: String, help: String) -> some View {
        Text(text).font(TranscriberTheme.metadata())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .frame(width: rem(TranscriberBrowserMetrics.avatar), height: rem(TranscriberBrowserMetrics.avatar))
            .background(TranscriberTheme.backgroundRaised, in: Circle())
            .accessibilityLabel(label)
            .help(help)
    }

    /// The menu trigger id of one avatar; the row's person key opens the first one.
    static func triggerID(meetingID: Int64, index: Int) -> String { "avatar-\(meetingID)-\(index)" }
}

/// How a person trigger draws: a bare avatar in a row's stack, or an avatar and name as a chip in
/// the preview pane, where there is room to read the name.
enum TranscriberPersonTriggerStyle: Hashable, Sendable {
    case avatar
    case chip
}

/// An avatar, or in the preview pane an avatar with the name as a chip. A click opens the person
/// on the People page, a hover for the hover delay opens the card, and VoiceOver reaches the card
/// through a named action since it cannot hover.
struct TranscriberPersonTrigger: View {
    let link: TranscriberPersonLink
    let triggerID: String
    var style: TranscriberPersonTriggerStyle = .avatar
    @State private var anchor = TranscriberMenuAnchorModel()
    @State private var hovering = false
    @State private var presented = false

    private var ringInk: Color {
        if presented { return TranscriberTheme.accentText }
        return hovering ? TranscriberTheme.borderStrong : TranscriberTheme.backgroundBase
    }

    var body: some View {
        let name = link.person.displayName
        let chip = style == .chip
        Button {
            if presented { TranscriberMenuPanelHost.shared.close(notify: true) }
            link.open()
        } label: {
            HStack(spacing: rem(TranscriberBrowserMetrics.overlap)) {
                TranscriberAvatar(name: name, size: chip ? TranscriberBrowserMetrics.chip : TranscriberBrowserMetrics.avatar)
                    .overlay(Circle().strokeBorder(ringInk, lineWidth: presented ? rem(TranscriberTheme.focusRingWidth) : TranscriberListMetrics.actionPanelHairline))
                if chip {
                    Text(name).font(TranscriberTheme.metadata()).lineLimit(1)
                        .foregroundStyle(TranscriberTheme.textPrimary).padding(.trailing, TranscriberTheme.spacing8)
                }
            }
            .frame(maxWidth: chip ? .infinity : nil, alignment: .leading)
            .background(chip ? TranscriberTheme.backgroundRaised : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .background(TranscriberMenuAnchorReader(model: anchor, triggerItemID: triggerID, onOpen: present))
        .onHover { hovering = $0 }
        .task(id: hovering) {
            guard hovering else { return }
            try? await Task.sleep(for: TranscriberBrowserMetrics.hoverDelay)
            // Another open panel keeps its place: a hover never steals focus from a menu in use.
            if !Task.isCancelled && !TranscriberMenuPanelHost.shared.isOpen { present() }
        }
        .accessibilityLabel("Open \(name) in People")
        .accessibilityAction(named: "Show person card", present)
    }

    private func present() {
        guard let window = anchor.window else { return }
        presented = true
        let request = TranscriberMenuPanelRequest(title: link.person.displayName, sections: link.actions,
                                             variant: .list, width: TranscriberBrowserMetrics.card,
                                             header: AnyView(link.card()), onClose: { presented = false })
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
    }
}
