// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Transcript Turn
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One speaker turn of a saved or a live transcript. The saved layout gives every turn the same
// left edge: a time gutter, a fixed speaker column and the message text. A narrow column draws both
// fixed columns narrower, so time, avatar, name and first line stay on one centre line. Only a
// column too narrow for that stacks the speaker above the message. The live layout puts the avatar, name and time above an
// indented message so a streaming tail can end in coral dots.
// Search matches come only from the shared highlight, while the playing row, the current match and
// a citation keep their own surface states.
import SwiftUI

// MARK: - 1. TRANSCRIPT TURN

struct TranscriberTranscriptTurn: View {
    enum Layout: Equatable, Sendable {
        case gutter
        /// The saved row with narrower time and speaker columns, for a narrow page.
        case compactGutter
        /// The saved row where the column is too narrow for three columns.
        case stacked
        case live
    }

    let speaker: String
    let text: String
    var time: String? = nil
    var avatarName: String? = nil
    var layout: Layout = .gutter
    var highlightTerms: [String] = []
    var isActive = false
    /// The match the find bar stands on, drawn apart from the playing row's raised plate.
    var isCurrentMatch = false
    var isCited = false
    var isPartial = false
    var timeVerb: TranscriberTimeLink.Verb = .play
    var timeAction: (() -> Void)? = nil
    var timeLink: AnyView? = nil
    /// Wraps the avatar and name in a control, such as the people picker trigger a page builds,
    /// so the turn stays a molecule and the page owns the panel.
    var speakerTrigger: ((AnyView) -> AnyView)? = nil
    /// Explains the shown name, such as a live guess that is not final.
    var speakerHelp: String? = nil
    /// Puts this turn in the notes. The button shows on hover and while the keyboard holds it.
    var onAddToNotes: (() -> Void)? = nil
    @State private var isHovered = false
    @FocusState private var addIsFocused: Bool

    static let addToNotesTitle = "Add to notes"

    /// The compact columns: the time column still holds "1:02:03" with its play glyph, and the
    /// speaker column a two word name beside the avatar.
    private static let compactTimeGutterWidth: CGFloat = 72
    private static let compactSpeakerColumnWidth: CGFloat = 104

    init(time: String? = nil, speaker: String, text: String, avatarName: String? = nil,
         layout: Layout = .gutter, highlightTerms: [String] = [], isActive: Bool = false,
         isCurrentMatch: Bool = false, isCited: Bool = false, isPartial: Bool = false, timeVerb: TranscriberTimeLink.Verb = .play,
         timeAction: (() -> Void)? = nil, timeLink: AnyView? = nil, speakerTrigger: ((AnyView) -> AnyView)? = nil,
         speakerHelp: String? = nil, onAddToNotes: (() -> Void)? = nil) {
        self.time = time
        self.speaker = speaker
        self.text = text
        self.avatarName = avatarName
        self.layout = layout
        self.highlightTerms = highlightTerms
        self.isActive = isActive
        self.isCurrentMatch = isCurrentMatch
        self.isCited = isCited
        self.isPartial = isPartial
        self.timeVerb = timeVerb
        self.timeAction = timeAction
        self.timeLink = timeLink
        self.speakerTrigger = speakerTrigger
        self.speakerHelp = speakerHelp
        self.onAddToNotes = onAddToNotes
    }

    /// The avatar and name, inside the page's trigger when the row offers one.
    @ViewBuilder
    private func speakerIdentity<Identity: View>(@ViewBuilder _ makeIdentity: () -> Identity) -> some View {
        let identity = makeIdentity()
        if let speakerTrigger {
            speakerTrigger(AnyView(identity.contentShape(Rectangle())))
        } else {
            identity
        }
    }

    private var resolvedAvatarName: String {
        avatarName ?? speaker
    }

    private var highlightedText: AttributedString {
        TranscriberSearchHighlightLogic.highlighted(AttributedString(text), terms: highlightTerms)
    }

    var body: some View {
        switch layout {
        case .gutter, .compactGutter:
            savedRow {
                speakerIdentity { speakerNameRow }
                    .frame(width: rem(layout == .compactGutter ? Self.compactSpeakerColumnWidth
                        : MeetingPageMetrics.transcriptSpeakerColumnWidth), alignment: .leading)
                savedMessage
            }
        case .stacked:
            savedRow {
                VStack(alignment: .leading, spacing: 0) {
                    speakerIdentity { speakerNameRow }
                    savedMessage
                        .padding(.leading, rem(MeetingPageMetrics.liveMessageIndent))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .live:
            live
        }
    }

    // MARK: - 2. SAVED ROW

    private var savedMessage: some View {
        onFirstLine(TranscriberTheme.font(size: MeetingPageMetrics.transcriptMessageSize)) {
            messageText
                .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptMessageSize))
                .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .lineSpacing(rem(MeetingPageMetrics.transcriptMessageLineSpacing))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(isCurrentMatch ? .isSelected : [])
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The time gutter and the row's states, the same around both saved forms.
    private func savedRow<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
            timeGutter
                .frame(height: firstLineHeight)
            content()
        }
        .padding(.horizontal, rem(MeetingPageMetrics.transcriptRowPadding))
        .padding(.vertical, rem(MeetingPageMetrics.transcriptRowTopPadding))
        .background {
            if isActive {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .fill(TranscriberTheme.backgroundRaised)
            } else if isCurrentMatch || isCited {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .fill(TranscriberTheme.surfaceSelected)
            }
        }
        .overlay {
            if isActive {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topTrailing) { addToNotesButton }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }

    /// The box of a saved row's first line. Time, avatar, name and words share its centre line.
    private var firstLineHeight: CGFloat { rem(MeetingPageMetrics.transcriptTimePillHeight) }

    /// Centres the first line of a text in the first line box. Later lines hang below it. A blank
    /// reference in the same font gives the baseline, so no line height is measured.
    private func onFirstLine<Content: View>(_ font: Font, @ViewBuilder _ content: () -> Content) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text("\u{200B}")
                .font(font)
                .frame(height: firstLineHeight)
                .accessibilityHidden(true)
            content()
        }
    }

    /// Stands over the end of the first line, so a hover never rewraps the words. It stays in the
    /// key order while it is not drawn, so Tab reaches it.
    @ViewBuilder
    private var addToNotesButton: some View {
        if let onAddToNotes {
            let shows = isHovered || addIsFocused
            Button(action: onAddToNotes) {
                TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
            }
            .buttonStyle(.transcriberIcon(size: .regular))
            .focused($addIsFocused)
            .background(shows ? TranscriberTheme.backgroundRaised : Color.clear,
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .opacity(shows ? 1 : 0)
            // Centred on the first line: the row's top inset and half its box, less half the button.
            .padding(.top, TranscriberTheme.spacing10)
            .padding(.trailing, TranscriberTheme.spacing6)
            .help(Self.addToNotesTitle)
            .accessibilityLabel(Self.addToNotesTitle)
        }
    }

    @ViewBuilder
    private var timeGutter: some View {
        let trimmed = time?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        Group {
            if let timeLink {
                timeLink
            } else if trimmed.isEmpty {
                Color.clear
            } else if let timeAction {
                TranscriberTimeLink(time: trimmed, verb: timeVerb, isActive: isActive, action: timeAction)
            } else {
                TranscriberTimeLink(time: trimmed, verb: timeVerb, isActive: isActive, showsGlyph: false)
            }
        }
        // A time without a button keeps the pill's side room, so its digits end under the others.
        .padding(.trailing, timeAction == nil ? rem(MeetingPageMetrics.timeLinkPaddingX) : 0)
        // Times end on one line, so their digits stand in columns whatever their length.
        .frame(width: rem(layout == .compactGutter ? Self.compactTimeGutterWidth
            : MeetingPageMetrics.transcriptTimeGutterWidth), alignment: .trailing)
    }

    private var speakerNameRow: some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
            TranscriberAvatar(name: resolvedAvatarName, size: MeetingPageMetrics.transcriptSpeakerAvatarSize,
                         fontSize: MeetingPageMetrics.transcriptSpeakerAvatarFontSize)
                .frame(height: firstLineHeight)
            onFirstLine(speakerFont) {
                Text(speaker)
                    .font(speakerFont)
                    .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    // The name wraps whole, never cut mid-word: its first line stays in the
                    // first-line box with the avatar and the time, and any further line hangs
                    // below without moving them.
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var speakerFont: Font {
        TranscriberTheme.font(size: MeetingPageMetrics.transcriptSpeakerNameSize, weight: .semibold)
    }

    private var messageText: some View {
        Text(highlightedText)
    }

    // MARK: - 3. LIVE TURN

    private var live: some View {
        VStack(alignment: .leading, spacing: rem(MeetingPageMetrics.liveRowGap)) {
            // Avatar, name, time and wave share the first line. A long name wraps below it.
            HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
                speakerIdentity {
                    HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
                        TranscriberAvatar(name: resolvedAvatarName, size: MeetingPageMetrics.liveAvatarSize,
                                     fontSize: MeetingPageMetrics.liveAvatarFontSize)
                            .frame(height: firstLineHeight)
                        onFirstLine(liveNameFont) {
                            Text(speaker)
                                .font(liveNameFont)
                                .foregroundStyle(TranscriberTheme.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                                .help(speakerHelp ?? "")
                        }
                    }
                }
                if let time, !time.isEmpty {
                    onFirstLine(liveTimeFont) {
                        Text(time)
                            .font(liveTimeFont)
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .fixedSize()
                    }
                    .fixedSize()
                }
                if isPartial {
                    TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.destructiveText)
                        .frame(height: firstLineHeight)
                        .accessibilityHidden(true)
                }
            }
            liveMessageText
                .padding(.leading, rem(MeetingPageMetrics.liveMessageIndent))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var liveNameFont: Font {
        TranscriberTheme.font(size: MeetingPageMetrics.liveNameSize, weight: .semibold)
    }

    private var liveTimeFont: Font {
        TranscriberTheme.font(size: MeetingPageMetrics.liveTimeSize, weight: .medium)
    }

    /// The words, with the dots of a turn still being spoken behind the last word. A no-break
    /// space keeps the dots from wrapping alone.
    private var liveWords: Text {
        guard isPartial else { return Text(highlightedText) }
        let dots = Text("\u{2022}\u{2022}\u{2022}")
            .fontWeight(.semibold)
            .foregroundStyle(TranscriberTheme.destructiveText)
        return Text("\(Text(highlightedText))\u{00A0}\(dots)")
    }

    private var liveMessageText: some View {
        liveWords
            .accessibilityLabel(isPartial ? "\(text), still speaking" : text)
            .font(TranscriberTheme.font(size: MeetingPageMetrics.liveMessageSize))
            .foregroundStyle(isPartial ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
            .lineSpacing(rem(MeetingPageMetrics.liveMessageLineSpacing))
            .fixedSize(horizontal: false, vertical: true)
    }
}
