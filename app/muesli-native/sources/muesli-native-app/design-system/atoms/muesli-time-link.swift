// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Time Link
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One source-time control for decisions, chapters, notes and transcript turns. A decision or a
// chapter seeks its source turn, while a transcript time seeks the player in place. The label
// tells which one the control does, so the reader hears what the time will do before pressing it.
import SwiftUI

// MARK: - 1. LABELS

enum MuesliTimeLinkLogic {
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

/// A time pill with a play glyph. With an action it is a button that answers the pointer, Return
/// and Space. Without one it draws as plain time, which a transcript line with no saved recording
/// keeps. The active style marks the time of the turn being played.
struct MuesliTimeLink: View {
    typealias Verb = MuesliTimeLinkLogic.Verb

    let time: String
    var verb: Verb = .play
    var action: (() -> Void)? = nil
    var isActive = false
    var showsGlyph = true
    /// A compact notes chip: 22 points high with a small play glyph and 12 point time.
    var isChip = false
    @FocusState private var isFocused: Bool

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
            .buttonStyle(.muesli(.quiet))
            .focused($isFocused)
            .overlay {
                if isFocused {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                        .strokeBorder(MuesliTheme.accentText, lineWidth: MuesliTheme.focusRingWidth)
                        .padding(-rem(MuesliTheme.focusRingGap))
                        .allowsHitTesting(false)
                }
            }
            .onKeyPress(.return) {
                action()
                return .handled
            }
            .help(MuesliTimeLinkLogic.help(time: time, verb: verb))
            .accessibilityLabel(MuesliTimeLinkLogic.accessibilityLabel(time: time, verb: verb))
        } else {
            pill
                .accessibilityLabel(time)
        }
    }

    private var pill: some View {
        HStack(spacing: MuesliTheme.spacing4) {
            if showsGlyph, action != nil {
                MuesliIcon(.play, size: rem(isChip ? NotesEditorMetrics.timestampChipGlyphSize : MeetingPageMetrics.timeLinkGlyphSize),
                           weight: .state)
                    .foregroundStyle(isActive ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
            }
            Text(time)
                .font(MuesliTheme.font(size: isChip ? NotesEditorMetrics.timestampChipFontSize : MeetingPageMetrics.timeLinkFontSize,
                                        weight: .medium))
                .monospacedDigit()
                .foregroundStyle(isActive ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, action == nil ? 0 : rem(isChip ? NotesEditorMetrics.timestampChipPaddingX : MeetingPageMetrics.timeLinkPaddingX))
        .padding(.vertical, action == nil || isChip ? 0 : rem(MeetingPageMetrics.timeLinkPaddingY))
        .frame(height: isChip && action != nil ? rem(NotesEditorMetrics.chipHeight) : nil)
        .background(action == nil ? Color.clear : MuesliTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(isChip ? NotesEditorMetrics.timestampChipCorner : MuesliTheme.cornerSmall)))
        .contentShape(Rectangle())
    }
}
