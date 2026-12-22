// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Transcript Turn
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One speaker turn of a saved or a live transcript. The saved layout gives every turn the same
// left edge: a time gutter, a fixed speaker column and the message text. The live layout puts
// the avatar, name and time above an indented message so a streaming tail can end in coral dots.
// Search matches come only from the shared highlight, while the playing row and a citation keep
// their own surface states.
import SwiftUI

// MARK: - 1. TRANSCRIPT TURN

struct TranscriberTranscriptTurn: View {
    enum Layout: Equatable, Sendable {
        case gutter
        case live
    }

    let speaker: String
    let text: String
    var time: String? = nil
    var avatarName: String? = nil
    var layout: Layout = .gutter
    var highlightTerms: [String] = []
    var isActive = false
    var isCited = false
    var isPartial = false
    var timeVerb: TranscriberTimeLink.Verb = .play
    var timeAction: (() -> Void)? = nil
    var timeLink: AnyView? = nil

    init(time: String? = nil, speaker: String, text: String, avatarName: String? = nil,
         layout: Layout = .gutter, highlightTerms: [String] = [], isActive: Bool = false,
         isCited: Bool = false, isPartial: Bool = false, timeVerb: TranscriberTimeLink.Verb = .play,
         timeAction: (() -> Void)? = nil, timeLink: AnyView? = nil) {
        self.time = time
        self.speaker = speaker
        self.text = text
        self.avatarName = avatarName
        self.layout = layout
        self.highlightTerms = highlightTerms
        self.isActive = isActive
        self.isCited = isCited
        self.isPartial = isPartial
        self.timeVerb = timeVerb
        self.timeAction = timeAction
        self.timeLink = timeLink
    }

    private var resolvedAvatarName: String {
        avatarName ?? speaker
    }

    private var highlightedText: AttributedString {
        TranscriberSearchHighlightLogic.highlighted(AttributedString(text), terms: highlightTerms)
    }

    var body: some View {
        switch layout {
        case .gutter:
            gutter
        case .live:
            live
        }
    }

    // MARK: - 2. SAVED GUTTER

    private var gutter: some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
            timeGutter
            speakerColumn
            messageText
                .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptMessageSize))
                .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .lineSpacing(rem(MeetingPageMetrics.transcriptMessageLineSpacing))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, rem(MeetingPageMetrics.transcriptRowPadding))
        .padding(.vertical, rem(MeetingPageMetrics.transcriptRowTopPadding))
        .background {
            if isActive {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .fill(TranscriberTheme.backgroundRaised)
            } else if isCited {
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
        .frame(width: rem(MeetingPageMetrics.transcriptTimeGutterWidth), alignment: .leading)
    }

    private var speakerColumn: some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
            TranscriberAvatar(name: resolvedAvatarName, size: MeetingPageMetrics.transcriptSpeakerAvatarSize,
                         fontSize: MeetingPageMetrics.transcriptSpeakerAvatarFontSize)
            Text(speaker)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptSpeakerNameSize, weight: .semibold))
                .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: rem(MeetingPageMetrics.transcriptSpeakerColumnWidth), alignment: .leading)
    }

    private var messageText: some View {
        Text(highlightedText)
    }

    // MARK: - 3. LIVE TURN

    private var live: some View {
        VStack(alignment: .leading, spacing: rem(MeetingPageMetrics.liveRowGap)) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                TranscriberAvatar(name: resolvedAvatarName, size: MeetingPageMetrics.liveAvatarSize,
                             fontSize: MeetingPageMetrics.liveAvatarFontSize)
                Text(speaker)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.liveNameSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                if let time, !time.isEmpty {
                    Text(time)
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.liveTimeSize, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing4) {
                liveMessageText
                if isPartial {
                    Text("\u{2022}\u{2022}\u{2022}")
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.liveMessageSize, weight: .semibold))
                        .foregroundStyle(TranscriberTheme.destructiveText)
                        .accessibilityLabel("Still speaking")
                }
            }
            .padding(.leading, rem(MeetingPageMetrics.liveMessageIndent))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var liveMessageText: some View {
        Text(highlightedText)
            .font(TranscriberTheme.font(size: MeetingPageMetrics.liveMessageSize))
            .foregroundStyle(isPartial ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
            .lineSpacing(rem(MeetingPageMetrics.liveMessageLineSpacing))
            .fixedSize(horizontal: false, vertical: true)
    }
}
