// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Person Card
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The people parts of the meetings browser: the avatar stack on a meeting row, the person chip
// in the preview pane and the person card both open on hover, and a row too narrow for faces
// opens the card from its count. The card rides the shared Menu
// panel, so it anchors, dismisses and walks the keyboard the way every other panel does.
// MARK: - 1. IMPORTS
import AppKit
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
/// Up to three overlapping initials avatars and a +N count. The faces are one view with one hover
/// and one click area that finds the person by position, so a long list builds no button, card or
/// anchor per face, and the card still belongs to the face under the pointer. The decorative reading variant
/// is the shared `TranscriberDecorativeAvatarStack` part on the same metrics. Under width pressure
/// the stack collapses through `ViewThatFits` to the count alone, so the faces yield before a
/// row title truncates. The lone count is a button, so every person stays reachable.
struct TranscriberAvatarStack: View {
    let links: [TranscriberPersonLink]
    let meetingID: Int64
    /// The faces every row of one list shows, so the form does not change from row to row. Nil
    /// lets this row decide from its own room.
    var faces: Int? = nil

    /// The faces of a list by its width in unzoomed points: three from 480, two from 400, and
    /// nil below, where each row collapses to its count under pressure.
    static func listFaces(width: CGFloat) -> Int? {
        if width >= 480 { return TranscriberBrowserMetrics.avatarLimit }
        return width >= 400 ? 2 : nil
    }

    /// How many people the +N count stands for beyond the visible faces.
    static func overflow(_ count: Int, shown: Int = TranscriberBrowserMetrics.avatarLimit) -> Int { max(0, count - shown) }

    private var shown: Int { faces ?? TranscriberBrowserMetrics.avatarLimit }

    var body: some View {
        if faces != nil {
            expanded
        } else {
            ViewThatFits(in: .horizontal) {
                expanded
                countOnly
            }
        }
    }

    private var expanded: some View {
        HStack(spacing: -rem(TranscriberBrowserMetrics.overlap)) {
            if !links.isEmpty {
                TranscriberAvatarFaces(links: Array(links.prefix(shown)),
                                       triggerID: Self.triggerID(meetingID: meetingID, index: 0))
            }
            let extra = Self.overflow(links.count, shown: shown)
            if extra > 0 {
                countBadge(text: "+\(extra)")
                    .accessibilityLabel("\(extra) more people")
                    .help(links.dropFirst(shown).map { $0.person.displayName }.joined(separator: ", "))
            }
        }
    }

    /// The count-only stack: one 24 point count naming every person. No face is left to hover or
    /// press, so the count itself asks which person and shows that person's card.
    private var countOnly: some View {
        TranscriberAvatarCount(links: links, triggerID: Self.triggerID(meetingID: meetingID, index: 0),
                               label: links.count == 1 ? "1 person" : "\(links.count) people",
                               help: links.map { $0.person.displayName }.joined(separator: ", "),
                               badge: countBadge(text: "+\(links.count)"))
    }

    private func countBadge(text: String) -> some View {
        Text(text).font(TranscriberTheme.metadata())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .frame(width: rem(TranscriberBrowserMetrics.avatar), height: rem(TranscriberBrowserMetrics.avatar))
            .background(TranscriberTheme.backgroundRaised, in: Circle())
    }

    /// The menu trigger id of one avatar. Only the first is registered, for the row's person key,
    /// by the faces or by the lone count, whichever the row draws.
    static func triggerID(meetingID: Int64, index: Int) -> String { "avatar-\(meetingID)-\(index)" }
}

// MARK: - 4. FACES
/// The pure rules of the one-view faces: which person a point belongs to, what a press does, and
/// the words VoiceOver and the keyboard chooser read.
enum TranscriberAvatarStackLogic {
    enum Activation: Equatable {
        case open(Int)
        /// A press with no pointer position and several faces: the person is asked for.
        case choose
    }

    /// The face at a horizontal offset from the first face's leading edge. A later face is drawn
    /// over the one before it, so the shared strip belongs to the later face.
    static func face(at x: CGFloat, face: CGFloat, overlap: CGFloat, count: Int) -> Int? {
        let step = face - overlap
        guard count > 0, step > 0, x >= 0, x <= face + step * CGFloat(count - 1) else { return nil }
        return min(Int(x / step), count - 1)
    }

    /// A click opens the face under it. The keyboard and a press without a point open the only
    /// face, or ask which of several, so each shown person stays reachable without a pointer.
    static func activation(pointerX: CGFloat?, face size: CGFloat, overlap: CGFloat, count: Int) -> Activation {
        if let pointerX, let index = face(at: pointerX, face: size, overlap: overlap, count: count) {
            return .open(index)
        }
        return count > 1 ? .choose : .open(0)
    }

    /// The frame of one face inside the frame of all faces, which its card hangs from.
    static func faceFrame(_ index: Int, in faces: CGRect, face: CGFloat, overlap: CGFloat) -> CGRect {
        CGRect(x: faces.minX + CGFloat(index) * (face - overlap), y: faces.minY, width: face, height: faces.height)
    }

    static func openLabel(_ name: String) -> String { "Open \(name) in People" }
    static let cardActionName = "Show person card"

    /// The rows behind a lone count. No face stands for anyone there, so a row is the person and
    /// leads to the card, which holds the way to their page.
    static func countSections(_ links: [TranscriberPersonLink],
                              pick: @escaping (TranscriberPersonLink) -> Void) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "people", actions: links.map { link in
            TranscriberAction(id: "person-\(link.person.participantIdentifier)", title: link.person.displayName,
                              symbol: "person.crop.circle", avatarName: link.person.displayName,
                              perform: { pick(link) })
        })]
    }

    static func chooserSections(_ links: [TranscriberPersonLink]) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "faces", actions: links.map { link in
            TranscriberAction(id: "face-\(link.person.participantIdentifier)", title: openLabel(link.person.displayName),
                              symbol: "person", perform: link.open)
        })]
    }
}

/// The shown faces of one stack as a single control. It draws initials and rings, and builds a
/// person's card only when the pointer rests on a face or the row's person key asks for it.
struct TranscriberAvatarFaces: View {
    let links: [TranscriberPersonLink]
    let triggerID: String
    @State private var anchor = TranscriberMenuAnchorModel()
    @State private var hovered: Int?
    @State private var presented: Int?
    @FocusState private var isFocused: Bool

    private var face: CGFloat { rem(TranscriberBrowserMetrics.avatar) }
    private var overlap: CGFloat { rem(TranscriberBrowserMetrics.overlap) }

    var body: some View {
        transcriberPersonHitArea(Button(action: activate) { faces })
            .focused($isFocused)
            .transcriberFocusRing(TranscriberControlShape.capsule, isFocused: isFocused)
            .background(TranscriberMenuAnchorReader(model: anchor, triggerItemID: triggerID, onOpen: { present(0) }))
            .onContinuousHover { phase in
                switch phase {
                case .active(let point):
                    hovered = TranscriberAvatarStackLogic.face(at: point.x, face: face, overlap: overlap, count: links.count)
                case .ended:
                    hovered = nil
                }
            }
            .task(id: hovered) {
                guard let index = hovered else { return }
                try? await Task.sleep(for: TranscriberBrowserMetrics.hoverDelay)
                // Another open panel keeps its place: a hover never steals focus from a menu in use.
                if !Task.isCancelled && !TranscriberMenuPanelHost.shared.isOpen { present(index) }
            }
            // VoiceOver reads one button per person, as when each face was its own control.
            .accessibilityRepresentation { spokenFaces }
    }

    private var faces: some View {
        HStack(spacing: -overlap) {
            ForEach(Array(links.enumerated()), id: \.element.person.participantIdentifier) { index, link in
                TranscriberAvatar(name: link.person.displayName, size: TranscriberBrowserMetrics.avatar)
                    .overlay(transcriberFaceRing(ringInk(index), isOpen: presented == index))
            }
        }
    }

    private var spokenFaces: some View {
        HStack {
            ForEach(Array(links.enumerated()), id: \.element.person.participantIdentifier) { index, link in
                Button(TranscriberAvatarStackLogic.openLabel(link.person.displayName)) { open(index) }
                    .accessibilityAction(named: TranscriberAvatarStackLogic.cardActionName) { present(index) }
            }
        }
    }

    private func ringInk(_ index: Int) -> Color {
        if presented == index { return TranscriberTheme.accentText }
        return hovered == index ? TranscriberTheme.borderStrong : TranscriberTheme.backgroundBase
    }

    /// The click's offset from the first face, or nil for a press from the keyboard.
    private var clickX: CGFloat? {
        guard let event = NSApp.currentEvent, event.type == .leftMouseUp,
              let window = anchor.window, event.window === window else { return nil }
        return window.convertPoint(toScreen: event.locationInWindow).x - anchor.screenFrame.minX
    }

    private func activate() {
        switch TranscriberAvatarStackLogic.activation(pointerX: clickX, face: face, overlap: overlap, count: links.count) {
        case .open(let index): open(index)
        case .choose: choose()
        }
    }

    private func open(_ index: Int) {
        guard links.indices.contains(index) else { return }
        if presented != nil { TranscriberMenuPanelHost.shared.close(notify: true) }
        links[index].open()
    }

    private func choose() {
        guard let window = anchor.window else { return }
        let request = TranscriberMenuPanelRequest(title: "People", sections: TranscriberAvatarStackLogic.chooserSections(links),
                                             variant: .list, width: TranscriberBrowserMetrics.card)
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
    }

    private func present(_ index: Int) {
        guard links.indices.contains(index), let window = anchor.window else { return }
        let link = links[index]
        let request = TranscriberMenuPanelRequest(title: link.person.displayName, sections: link.actions,
                                             variant: .list, width: TranscriberBrowserMetrics.card,
                                             header: AnyView(link.card()), onClose: { presented = nil })
        let trigger = TranscriberAvatarStackLogic.faceFrame(index, in: anchor.screenFrame, face: face, overlap: overlap)
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: trigger), parent: window)
        // After the call: presenting first closes the open panel, whose close clears this mark.
        presented = index
    }
}

/// The count of a row with no room for faces, as a button: the chooser of its people, then the
/// card of the one chosen. One person needs no chooser.
private struct TranscriberAvatarCount<Badge: View>: View {
    let links: [TranscriberPersonLink]
    let triggerID: String
    let label: String
    let help: String
    let badge: Badge
    @State private var anchor = TranscriberMenuAnchorModel()
    @FocusState private var isFocused: Bool

    var body: some View {
        transcriberPersonHitArea(Button(action: activate) { badge.contentShape(Circle()) })
            .accessibilityLabel(label)
            .help(help)
            .focused($isFocused)
            .transcriberFocusRing(Circle(), isFocused: isFocused)
            .background(TranscriberMenuAnchorReader(model: anchor, triggerItemID: triggerID, onOpen: activate))
            .modifier(TranscriberCountPointer())
    }

    private func activate() {
        guard let first = links.first else { return }
        if links.count == 1 {
            showCard(first)
        } else {
            choose()
        }
    }

    private func choose() {
        guard let window = anchor.window else { return }
        let sections = TranscriberAvatarStackLogic.countSections(links) { link in
            // The chooser closes before the card takes its place on the same anchor.
            DispatchQueue.main.async { showCard(link) }
        }
        let request = TranscriberMenuPanelRequest(title: "People", sections: sections,
                                             variant: .list, width: TranscriberBrowserMetrics.card)
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
    }

    private func showCard(_ link: TranscriberPersonLink) {
        guard let window = anchor.window else { return }
        let request = TranscriberMenuPanelRequest(title: link.person.displayName, sections: link.actions,
                                             variant: .list, width: TranscriberBrowserMetrics.card,
                                             header: AnyView(link.card()))
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
    }
}

/// The pointing hand over the count, which a bare number does not otherwise promise.
private struct TranscriberCountPointer: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) {
            content.pointerStyle(.link)
        } else {
            content.onContinuousHover { phase in
                switch phase {
                case .active: NSCursor.pointingHand.set()
                case .ended: NSCursor.arrow.set()
                }
            }
        }
    }
}

/// The person controls draw their own hover, open and focus marks, so they share one chromeless
/// style and no system focus effect doubles the shared ring.
@MainActor
private func transcriberPersonHitArea(_ button: some View) -> some View {
    button.buttonStyle(.plain).focusEffectDisabled()
}

/// The edge of a face: a hairline, or the heavier mark while that person's card is open.
@MainActor
private func transcriberFaceRing(_ ink: Color, isOpen: Bool) -> some View {
    Circle().strokeBorder(ink, lineWidth: isOpen ? TranscriberTheme.focusRingWidth : TranscriberListMetrics.actionPanelHairline)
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
    @FocusState private var isFocused: Bool

    private var ringInk: Color {
        if presented { return TranscriberTheme.accentText }
        return hovering ? TranscriberTheme.borderStrong : TranscriberTheme.backgroundBase
    }

    var body: some View {
        let name = link.person.displayName
        let chip = style == .chip
        transcriberPersonHitArea(Button {
            if presented { TranscriberMenuPanelHost.shared.close(notify: true) }
            link.open()
        } label: {
            HStack(spacing: rem(TranscriberBrowserMetrics.overlap)) {
                TranscriberAvatar(name: name, size: chip ? TranscriberBrowserMetrics.chip : TranscriberBrowserMetrics.avatar)
                    .overlay(transcriberFaceRing(ringInk, isOpen: presented))
                if chip {
                    Text(name).font(TranscriberTheme.metadata()).lineLimit(1)
                        .foregroundStyle(TranscriberTheme.textPrimary).padding(.trailing, TranscriberTheme.spacing8)
                }
            }
            .frame(maxWidth: chip ? .infinity : nil, alignment: .leading)
            .background(chip ? TranscriberTheme.backgroundRaised : Color.clear, in: Capsule())
        })
        .focused($isFocused)
        .transcriberFocusRing(TranscriberControlShape.capsule, isFocused: isFocused)
        .background(TranscriberMenuAnchorReader(model: anchor, triggerItemID: triggerID, onOpen: present))
        .onHover { hovering = $0 }
        .task(id: hovering) {
            guard hovering else { return }
            try? await Task.sleep(for: TranscriberBrowserMetrics.hoverDelay)
            // Another open panel keeps its place: a hover never steals focus from a menu in use.
            if !Task.isCancelled && !TranscriberMenuPanelHost.shared.isOpen { present() }
        }
        .accessibilityLabel(TranscriberAvatarStackLogic.openLabel(name))
        .accessibilityAction(named: TranscriberAvatarStackLogic.cardActionName, present)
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
