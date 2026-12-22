// ───────────────────────────────────────────────────────────────
// MODULE: Live Transcript View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Purpose: Scrolling live transcript view with auto-scroll during active meetings
// Created: 2026-05-22

// MARK: - 1. IMPORTS
import AppKit
import TranscriberCore
import Observation
import SwiftUI

// MARK: - 2. LIVE TRANSCRIPT COPY CONTENT
enum LiveTranscriptCopyContent {
    static func text(transcript: String, partialYou: String, partialOthers: String) -> String {
        var sections: [String] = []
        let committed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        if !committed.isEmpty {
            sections.append(committed)
        }
        let others = partialOthers.trimmingCharacters(in: .whitespacesAndNewlines)
        if !others.isEmpty {
            sections.append("Others: \(others)")
        }
        let you = partialYou.trimmingCharacters(in: .whitespacesAndNewlines)
        if !you.isEmpty {
            sections.append("You: \(you)")
        }
        return sections.joined(separator: "\n")
    }
}

// MARK: - 3. LIVE TRANSCRIPT BUBBLE
/// The item menu of one transcript bubble: headed by who spoke and when, which is what tells two
/// bubbles apart, and registered under a key that never carries the spoken words.
@MainActor
enum TranscriptBubbleMenu {
    static func title(speaker: String?, timestamp: String?) -> String {
        let name = speaker?.trimmingCharacters(in: .whitespacesAndNewlines)
        let who = (name?.isEmpty == false ? name : nil) ?? MeetingSpeakerChip.unknownSpeaker
        guard let time = timestamp?.trimmingCharacters(in: .whitespacesAndNewlines), !time.isEmpty else { return who }
        return "\(who), \(time)"
    }

    static func liveItemID(key: String) -> String {
        "live-bubble-\(key)"
    }
}

struct LiveTranscriptBubble: View {
    let speaker: String?
    let timestamp: String?
    let lines: [String]
    let isUser: Bool
    let isPartial: Bool
    /// A stable key for the menu registry: the message index, or the partial's side.
    var itemKey: String? = nil
    var provisionalName: String? = nil
    var onOpen: (() -> Void)? = nil
    @State private var isHovered = false
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in the floating transcript panel; the main window zoom in the meeting view.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        HStack(alignment: .bottom, spacing: m.rem(6)) {
            if isUser { Spacer(minLength: TranscriptBubbleStyle.gutter(m)) }
            if isUser { copyButton }
            VStack(alignment: .leading, spacing: m.rem(2)) {
                if let speaker {
                    Text((provisionalName.map { "\($0) (provisional)" } ?? speaker) + (timestamp.map { "  \($0)" } ?? ""))
                        .font(m.font(size: 11, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .help(provisionalName == nil ? "" : "Live guess. The saved transcript is named after the meeting ends.")
                }
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(m.font(size: 13))
                        .italic(isPartial)
                        .foregroundStyle(isPartial ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .transcriptBubbleSurface(isUser: isUser, isPartial: isPartial, metrics: m)
            .contentShape(Rectangle())
            .onTapGesture { onOpen?() }
            .transcriberItemContextMenu(
                itemID: bubbleItemID,
                title: menuTitle,
                sections: [TranscriberActionSection(id: "bubble", title: menuTitle, actions: [
                    TranscriberAction(id: "copy", title: "Copy", symbol: "doc.on.doc") {
                        let trimmed = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(trimmed, forType: .string)
                    },
                ])]
            )
            if !isUser { copyButton }
            if !isUser { Spacer(minLength: TranscriptBubbleStyle.gutter(m)) }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
        .onHover { isHovered = $0 }
    }

    private var copyButton: some View {
        TranscriptBubbleCopyButton(text: lines.joined(separator: "\n"), isVisible: isHovered, metrics: m)
    }

    private var menuTitle: String {
        TranscriptBubbleMenu.title(speaker: provisionalName ?? speaker, timestamp: timestamp)
    }

    /// Keyed by position, not text, so a partial that grows keeps its one registration.
    private var bubbleItemID: String {
        TranscriptBubbleMenu.liveItemID(key: itemKey ?? "\(speaker ?? "unknown")-\(timestamp ?? "")")
    }
}

// MARK: - 4. LIVE TRANSCRIPT PRESENTATION MODEL
@MainActor
@Observable
final class LiveTranscriptPresentationModel {
    var transcript = ""
    var partialYou = ""
    var partialOthers = ""
    var messages: [TranscriptChatMessage] = []

    func update(transcript: String, partialYou: String, partialOthers: String) {
        guard self.transcript != transcript ||
                self.partialYou != partialYou ||
                self.partialOthers != partialOthers else { return }

        if transcript != self.transcript {
            if transcript.hasPrefix(self.transcript) {
                let appended = String(transcript.dropFirst(self.transcript.count))
                messages.append(contentsOf: TranscriptChatMessage.messages(
                    from: appended,
                    startingAt: messages.count
                ))
            } else {
                messages = TranscriptChatMessage.messages(from: transcript)
            }
            self.transcript = transcript
        }
        self.partialYou = partialYou
        self.partialOthers = partialOthers
    }

    func reset() {
        transcript = ""
        partialYou = ""
        partialOthers = ""
        messages = []
    }
}

// MARK: - 5. LIVE TRANSCRIPT FEED VIEW
struct LiveTranscriptFeedView: View {
    static let bottomAnchorID = "liveTranscriptBottom"

    let messages: [TranscriptChatMessage]
    let partialYou: String
    let partialOthers: String
    var horizontalPadding: CGFloat
    var topPadding: CGFloat
    var bottomPadding: CGFloat
    var onOpen: (() -> Void)? = nil
    var newestFirst = false
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in the floating transcript panel; the main window zoom in the meeting view.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var trimmedPartialYou: String {
        partialYou.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedPartialOthers: String {
        partialOthers.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: m.rem(6)) {
            if messages.isEmpty && trimmedPartialYou.isEmpty && trimmedPartialOthers.isEmpty {
                Text("Waiting for speech…")
                    .font(m.body())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, m.spacing8)
            } else {
                if newestFirst { partials }
                ForEach(newestFirst ? Array(messages.reversed()) : messages) { message in
                    LiveTranscriptBubble(
                        speaker: message.speaker,
                        timestamp: message.timestamp,
                        lines: [message.text],
                        isUser: message.isUser,
                        isPartial: false,
                        itemKey: "message-\(message.id)",
                        provisionalName: LiveProvisionalSpeakerNames.shared.name(for: message),
                        onOpen: onOpen
                    )
                }
                if !newestFirst { partials }
                Color.clear
                    .frame(height: 1)
                    .id(Self.bottomAnchorID)
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, topPadding)
        .padding(.bottom, bottomPadding)
    }
    @ViewBuilder
    private var partials: some View {
        if !trimmedPartialOthers.isEmpty {
            LiveTranscriptBubble(speaker: "Others", timestamp: nil,
                lines: [trimmedPartialOthers], isUser: false, isPartial: true, itemKey: "partial-others", onOpen: onOpen)
        }
        if !trimmedPartialYou.isEmpty {
            LiveTranscriptBubble(speaker: "You", timestamp: nil,
                lines: [trimmedPartialYou], isUser: true, isPartial: true, itemKey: "partial-you", onOpen: onOpen)
        }
    }

}

// MARK: - 6. LIVE TRANSCRIPT VIEW
struct LiveTranscriptView: View {
    let transcript: String
    /// Provisional streaming tails render above committed captions and remain
    /// outside the durable transcript until their chunk is committed.
    var partialYou: String = ""
    var partialOthers: String = ""
    @State var presentation = LiveTranscriptPresentationModel()
    @State private var didCopy = false
    @State private var follow = LiveTranscriptFollowState()
    private let topID = "liveTranscriptTop"
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var input: LiveTranscriptInput {
        .init(transcript: transcript, partialYou: partialYou, partialOthers: partialOthers)
    }

    private func refreshPresentation() {
        presentation.update(transcript: transcript, partialYou: partialYou, partialOthers: partialOthers)
    }

    private var copyText: String {
        LiveTranscriptCopyContent.text(
            transcript: transcript,
            partialYou: partialYou,
            partialOthers: partialOthers
        )
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        Color.clear.frame(height: 1).id(topID)
                        LiveTranscriptFeedView(
                            messages: presentation.messages,
                            partialYou: presentation.partialYou,
                            partialOthers: presentation.partialOthers,
                            horizontalPadding: m.spacing16,
                            topPadding: m.rem(44),
                            bottomPadding: m.spacing8,
                            newestFirst: true
                        )
                    }
                    .background {
                        LiveTranscriptScrollObserver { top in
                            var next = follow
                            let shouldRefresh = next.updateTop(top)
                            if next != follow { follow = next }
                            if shouldRefresh { refreshPresentation() }
                        }
                    }
                    .textSelection(.enabled)
                }
                .onChange(of: input) { _, _ in
                    if follow.receiveUpdate() { refreshPresentation() }
                }
                .onAppear {
                    follow.showLatest()
                    refreshPresentation()
                    proxy.scrollTo(topID, anchor: .top)
                }
                .overlay(alignment: .top) {
                    if follow.hasPendingUpdates {
                        Button {
                            follow.showLatest()
                            refreshPresentation()
                            proxy.scrollTo(topID, anchor: .top)
                        } label: {
                            Label { Text("New messages") } icon: { TranscriberIcon(.arrowUp, size: TranscriberTheme.glyphMedium) }
                                .font(m.callout())
                                .padding(.horizontal, m.spacing12)
                                .frame(minHeight: m.rem(28))
                        }
                        .buttonStyle(.transcriber(.secondary))
                        .padding(.top, m.spacing8)
                    }
                }
            }

            Button(action: copyTranscript) {
                HStack(spacing: m.rem(6)) {
                    TranscriberIcon((didCopy) ? .check : .copy, size: TranscriberTheme.glyphSmall)
                    Text(didCopy ? "Copied" : "Copy")
                        .font(m.font(size: 12, weight: .semibold))
                }
                .foregroundStyle(didCopy ? TranscriberTheme.successText : TranscriberTheme.textPrimary)
                .padding(.horizontal, m.spacing12)
                .frame(height: m.rem(30))
                .background(TranscriberTheme.surfacePrimary)
                .clipShape(RoundedRectangle(cornerRadius: m.cornerSmall))
                .overlay {
                    RoundedRectangle(cornerRadius: m.cornerSmall)
                        .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .disabled(copyText.isEmpty)
            .padding(.top, m.spacing8)
            .padding(.trailing, m.spacing16)
        }
    }

    private func copyTranscript() {
        guard !copyText.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(copyText, forType: .string)
        didCopy = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            didCopy = false
        }
    }
}

// MARK: - 7. LIVE TRANSCRIPT INPUT
private struct LiveTranscriptInput: Equatable {
    let transcript: String
    let partialYou: String
    let partialOthers: String
}

// MARK: - 8. LIVE TRANSCRIPT SCROLL OBSERVER
/// Observe the actual clip view: SwiftUI geometry preferences on macOS do not
/// reliably update when the native scroll view moves its content.
private struct LiveTranscriptScrollObserver: NSViewRepresentable {
    var onTopChanged: (CGFloat) -> Void

    func makeNSView(context: Context) -> ObserverView { ObserverView() }
    func updateNSView(_ view: ObserverView, context: Context) {
        view.onTopChanged = onTopChanged
        view.attach()
    }

    final class ObserverView: NSView {
        var onTopChanged: ((CGFloat) -> Void)?
        private weak var clip: NSClipView?
        private var observation: NSObjectProtocol?

        override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); attach() }
        override func viewDidMoveToSuperview() { super.viewDidMoveToSuperview(); attach() }

        func attach() {
            let next = window == nil ? nil : enclosingScrollView?.contentView
            guard next !== clip else { return }
            if let observation { NotificationCenter.default.removeObserver(observation) }
            observation = nil
            clip = next
            guard let next else { return }
            next.postsBoundsChangedNotifications = true
            observation = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: next, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.report() }
            }
            report()
        }

        private func report() {
            // Deliver outside SwiftUI layout/update callbacks.
            DispatchQueue.main.async { [weak self] in
                guard let self, let clip = self.clip else { return }
                self.onTopChanged?(-clip.bounds.minY)
            }
        }

        deinit {
            if let observation { NotificationCenter.default.removeObserver(observation) }
        }
    }
}

// MARK: - 9. LIVE TRANSCRIPT FOLLOW STATE
/// Hold the visible snapshot while reading history. Prepending captions or
/// growing partials cannot shift that snapshot; pending updates appear on return.
struct LiveTranscriptFollowState: Equatable {
    private(set) var isFollowing = true
    private(set) var hasPendingUpdates = false

    mutating func updateTop(_ minY: CGFloat) -> Bool {
        // A scroll tolerance in clip view points, not a drawn length, so it stays unscaled.
        isFollowing = minY >= -24
        guard isFollowing, hasPendingUpdates else { return false }
        hasPendingUpdates = false
        return true
    }

    mutating func receiveUpdate() -> Bool {
        if !isFollowing { hasPendingUpdates = true }
        return isFollowing
    }

    mutating func showLatest() {
        isFollowing = true
        hasPendingUpdates = false
    }
}

// MARK: - 10. LIVE PROVISIONAL SPEAKER NAMES
/// Provisional names for remote live lines. They sit beside the transcript text and never inside it, so a
/// copy, a checkpoint or the saved meeting keeps its `Others` label. The controller fills the map while a
/// meeting runs and clears it with the live transcript.
@MainActor
@Observable
final class LiveProvisionalSpeakerNames {
    static let shared = LiveProvisionalSpeakerNames()

    private(set) var namesByLine: [String: String] = [:]

    static func key(timestamp: String?, text: String) -> String {
        "\(timestamp ?? "")\u{1F}\(text)"
    }

    /// Keys each segment the way the live views parse its line, so a name finds its row whichever of
    /// the two arrives first.
    func record(segments: [SpeechSegment], meetingStart: Date, customWords: [CustomWord], name: String) {
        let calendar = Calendar(identifier: .gregorian)
        for segment in segments {
            let text = segment.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let components = calendar.dateComponents([.hour, .minute, .second], from: meetingStart.addingTimeInterval(segment.start))
            let timestamp = String(format: "%02d:%02d:%02d", components.hour ?? 0, components.minute ?? 0, components.second ?? 0)
            let line = MeetingVocabulary.liveLine(timestampLabel: timestamp, speaker: "Others", text: text, customWords: customWords)
            for message in TranscriptChatMessage.messages(from: line) {
                namesByLine[Self.key(timestamp: message.timestamp, text: message.text)] = name
            }
        }
    }

    func name(for message: TranscriptChatMessage) -> String? {
        guard message.speaker?.localizedCaseInsensitiveCompare("Others") == .orderedSame else { return nil }
        return namesByLine[Self.key(timestamp: message.timestamp, text: message.text)]
    }

    func clear() {
        guard !namesByLine.isEmpty else { return }
        namesByLine = [:]
    }
}
