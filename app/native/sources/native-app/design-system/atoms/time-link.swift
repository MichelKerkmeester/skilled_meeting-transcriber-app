// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Time Link
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One source-time control for decisions, chapters, notes and transcript turns. A decision or a
// chapter seeks its source turn, while a transcript time seeks the player in place. The label
// tells which one the control does, so the reader hears what the time will do before pressing it.
import SwiftUI

// MARK: - 1. LABELS

enum TranscriberTimeLinkLogic {
    enum Verb: String, Equatable, Sendable {
        case play
        case seek

        var word: String {
            switch self {
            case .play: return "Play"
            case .seek: return "Seek"
            }
        }
    }

    static func accessibilityLabel(time: String, verb: Verb) -> String {
        "\(verb.word) from \(time)"
    }

    static func help(time: String, verb: Verb) -> String {
        accessibilityLabel(time: time, verb: verb)
    }
}

// MARK: - 2. TIME LINK

/// A time pill with a play glyph, or a wave while its turn sounds. With an action it is a button
/// that answers the pointer, Return and Space. Without one it draws as plain time, which a
/// transcript line with no saved recording keeps. The active style marks the time of the turn being played. Every length is scaled once:
/// a `static let` metric is in plain points and needs `rem(_:)`, a `static var` token is not.
struct TranscriberTimeLink: View {
    typealias Verb = TranscriberTimeLinkLogic.Verb

    let time: String
    var verb: Verb = .play
    var action: (() -> Void)? = nil
    var isActive = false
    var showsGlyph = true
    /// A compact notes chip: 22 points high with a small play glyph and 12 point time.
    var isChip = false

    init(time: String, verb: Verb = .play, isActive: Bool = false, showsGlyph: Bool = true,
         isChip: Bool = false, action: (() -> Void)? = nil) {
        self.time = time
        self.verb = verb
        self.isActive = isActive
        self.showsGlyph = showsGlyph
        self.isChip = isChip
        self.action = action
    }

    var body: some View {
        if let action {
            Button(action: action) {
                pill
            }
            // The quiet style draws the one focus ring, around the pill's own shape.
            .buttonStyle(.transcriber(.quiet, shape: .rounded(corner), extendsHitArea: true))
            .onKeyPress(.return) {
                action()
                return .handled
            }
            .help(TranscriberTimeLinkLogic.help(time: time, verb: verb))
            .accessibilityLabel(TranscriberTimeLinkLogic.accessibilityLabel(time: time, verb: verb))
        } else {
            pill
                .accessibilityLabel(time)
        }
    }

    /// The chip's corner is a plain metric and needs `rem`. The theme token is already scaled.
    private var corner: CGFloat {
        isChip ? rem(NotesEditorMetrics.timestampChipCorner) : TranscriberTheme.cornerSmall
    }

    private var pill: some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            if showsGlyph, action != nil {
                // The wave marks the turn at the playhead, as the chapter at the playhead does.
                TranscriberIcon(isActive ? .waveform : .play, size: rem(isChip ? NotesEditorMetrics.timestampChipGlyphSize : MeetingPageMetrics.timeLinkGlyphSize),
                           weight: isActive ? .line : .state)
                    .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
            }
            Text(time)
                .font(TranscriberTheme.font(size: isChip ? NotesEditorMetrics.timestampChipFontSize : MeetingPageMetrics.timeLinkFontSize,
                                        weight: .medium))
                .monospacedDigit()
                .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, action == nil ? 0 : rem(isChip ? NotesEditorMetrics.timestampChipPaddingX : MeetingPageMetrics.timeLinkPaddingX))
        .padding(.vertical, action == nil || isChip ? 0 : rem(MeetingPageMetrics.timeLinkPaddingY))
        .frame(height: isChip && action != nil ? rem(NotesEditorMetrics.chipHeight) : nil)
        .background(action == nil ? Color.clear : TranscriberTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: corner))
        .contentShape(Rectangle())
    }
}
