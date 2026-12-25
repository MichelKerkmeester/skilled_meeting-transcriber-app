// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Capture Mode Switch
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one control that picks how a meeting listens, Live meeting or In person, with the copy
// rules and metrics of its segments. Its `icon` style is the compact icon segment pair used on
// Today cards and headers. Its `named` style names both modes in the Meeting now overlay so the
// recording source is never left to an icon alone.
import TranscriberCore
import SwiftUI

extension MeetingCaptureMode {
    /// The other mode: the control only ever has two.
    var toggled: MeetingCaptureMode { self == .call ? .inPerson : .call }
}

enum MeetingCaptureModeControl {
    /// Switches the mode of the focused Today card or the live meeting. Free in every menu and
    /// unused by the list and the meeting page; Option-Command-L stays the column toggle.
    static let shortcut = TranscriberShortcut("l", .command)

    /// Segment order, left to right: the call first, as the default for a linked event.
    static let order: [MeetingCaptureMode] = [.call, .inPerson]

    /// People with sound waves for the call the tap records; the same people without waves for
    /// a room the mic alone records.
    static func symbol(for mode: MeetingCaptureMode) -> String {
        switch mode {
        case .call: return "person.2.wave.2"
        case .inPerson: return "person.2"
        }
    }

    /// The Command K title that moves to the other mode.
    static func switchTitle(from current: MeetingCaptureMode) -> String {
        "Switch to \(current.toggled.label)"
    }

    /// "Live meeting: call audio plus your mic, speakers split." for one segment's tooltip.
    static func help(for mode: MeetingCaptureMode) -> String {
        let detail = mode.detail
        guard let first = detail.first else { return mode.label }
        return "\(mode.label): \(first.lowercased())\(detail.dropFirst())"
    }

    /// The tooltip of the whole control: the mode in force and the key that switches it.
    static func controlHelp(current: MeetingCaptureMode, notice: String? = nil) -> String {
        let line = "\(help(for: current)) \(switchTitle(from: current)) with Command-L."
        guard let notice else { return line }
        return "\(notice). \(line)"
    }

    /// What an upcoming event records in, read from the observable choices: the event's own
    /// choice, else the configured default against its meeting link. Matches the controller's
    /// resolution, so the card shows what Join & transcribe will start.
    static func eventMode(
        choices: [String: MeetingCaptureMode],
        eventID: String,
        hasMeetingLink: Bool,
        fallback: MeetingCaptureModeDefault
    ) -> MeetingCaptureMode {
        choices[eventID] ?? fallback.resolve(hasMeetingLink: hasMeetingLink)
    }

    /// The key a choice for this event is kept under: the one the controller resolves when the
    /// recording starts, so the choice is consumed by that recording. Every meeting of a series on
    /// the Mac has the same event id, and each its own key.
    static func choiceKey(for event: UnifiedCalendarEvent) -> String { CalendarAnswers.key(event) }

    /// "Live meeting", "Live meeting, then In person" or "In person, 3 switches": the stored mode
    /// of a meeting for its header line, nil for a meeting recorded before modes existed.
    static func summary(mode: MeetingCaptureMode?, segments: [MeetingCaptureModeSegment]) -> String? {
        let stretches = segments.filter { $0.end > $0.start }
        guard stretches.count > 1, let first = stretches.first else { return mode?.label }
        if stretches.count == 2 { return "\(first.mode.label), then \(stretches[1].mode.label)" }
        return "\(first.mode.label), \(stretches.count - 1) switches"
    }

    /// "Live meeting 0:00 to 12:00, In person 12:00 to 40:00": every stretch for the tooltip.
    static func segmentsHelp(_ segments: [MeetingCaptureModeSegment]) -> String? {
        let stretches = segments.filter { $0.end > $0.start }
        guard stretches.count > 1 else { return nil }
        return stretches.map { "\($0.mode.label) \(clock($0.start)) to \(clock($0.end))" }.joined(separator: ", ")
    }

    /// The copy of the capture mode panel: the pending message, the refusal and the Try again
    /// action, and the recording source line each confirmed mode names.
    static let liveMeetingLabel = "Live meeting"
    static let inPersonLabel = "In person"
    static let liveMeetingExplanation = "Records call audio and your microphone."
    static let inPersonExplanation = "Records your microphone only."
    static let microphoneOnlyExplanation = "Microphone only."
    static let noLinkLabel = "No meeting link"
    /// A named segment beside another control in its line, and one alone in its row, which is
    /// a step taller as every segmented control is. The track with its inset stands at the control
    /// height, so a segment is that height less the two insets.
    static let namedSegmentHeight: CGFloat = TranscriberControlSize.regular.height
        - 2 * MeetingCaptureModeSwitchMetrics.inset
    static let namedAloneSegmentHeight: CGFloat = 30 - 2 * MeetingCaptureModeSwitchMetrics.inset
    static let namedLabelSize: CGFloat = 12

    /// The visible label of a named capture segment.
    static func segmentTitle(for mode: MeetingCaptureMode) -> String {
        mode == .call ? liveMeetingLabel : inPersonLabel
    }

    /// The fixed named segment widths: Live meeting is the wider label.
    static func namedSegmentWidth(for mode: MeetingCaptureMode) -> CGFloat {
        mode == .call ? 132 : 112
    }

    /// What the selected mode records, written under the named switch in the overlay.
    static func sourceExplanation(for mode: MeetingCaptureMode) -> String {
        mode == .call ? liveMeetingExplanation : inPersonExplanation
    }

    /// The explanation for an event that may have no link; without one it records the microphone only.
    static func sourceExplanation(for mode: MeetingCaptureMode?, hasMeetingLink: Bool) -> String {
        guard hasMeetingLink, let mode else { return microphoneOnlyExplanation }
        return sourceExplanation(for: mode)
    }

    /// Whether the whole switch draws the focus ring. The ring stands around the track while a
    /// segment holds keyboard focus or a picture forces focus, and never for a pointer press or
    /// while disabled.
    static func showsGroupFocusRing(isAnySegmentFocused: Bool,
                                    forced: TranscriberForcedInteractionState?,
                                    keyboardNavigation: Bool, isEnabled: Bool) -> Bool {
        TranscriberFocusRingLogic.shows(isFocused: isAnySegmentFocused,
                                        keyboardNavigation: keyboardNavigation,
                                        forced: forced == .focused,
                                        isEnabled: isEnabled && forced != .disabled)
    }

    static let pendingMessage = "Waiting for call audio."
    static let refusalMessage = "Call audio is off."
    static let retryTitle = "Try again"
    static let refusalHelp = "Announce a refusal once. Keep focus on the selector and make Try again the next Tab stop."

    /// The source line under the confirmed mode: Live meeting records call audio plus the mic,
    /// In person records the microphone only.
    static func sourceDetail(for mode: MeetingCaptureMode) -> String {
        mode == .call ? "Microphone and call audio" : "Microphone only"
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let hours = total / 3_600
        let minutes = (total % 3_600) / 60
        let rest = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, rest)
            : String(format: "%d:%02d", minutes, rest)
    }
}

/// Component metrics of the capture mode switch. Lengths stay in points and scale through
/// the live or fixed metrics at the call site.
enum MeetingCaptureModeSwitchMetrics {
    static let inset: CGFloat = 2
    /// Both icon forms stand with their track at the dense control height. The mini form is only
    /// narrower, so a narrow card keeps room for its start time.
    static let iconMiniSegment = CGSize(width: 20, height: TranscriberControlSize.compact.height - 2 * inset)
    static let iconCompactSegment = CGSize(width: 26, height: TranscriberControlSize.compact.height - 2 * inset)
    static let namedSpacing: CGFloat = 6
    /// The least height of the area that takes a click, however low the segment is drawn.
    static let minimumHitHeight: CGFloat = 24
}

struct MeetingCaptureModeSwitch: View {
    /// How the two modes are drawn. `icon` keeps the compact glyph pair. `named` writes the
    /// mode labels beside the glyphs with fixed segment widths.
    enum Style: Equatable {
        case icon
        case named
    }

    enum Size {
        /// The narrow pair, for the time line of a narrow Today card.
        case mini
        /// The wider pair, for a card with room and for a dense header or panel.
        case compact
    }

    let mode: MeetingCaptureMode
    var size: Size = .compact
    var style: Style = .icon
    /// The modes the control offers. A no-link event offers In person alone, never a silent
    /// flip of a hidden Live meeting segment.
    var modes: [MeetingCaptureMode] = MeetingCaptureModeControl.order
    var notice: String? = nil
    /// False where a named switch shares its line with another control.
    var standsAlone = true
    let onSelect: (MeetingCaptureMode) -> Void
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberForcedInteractionState) private var forcedInteraction
    @Environment(\.transcriberZoomExempt) private var exempt
    @FocusState private var focusedSegment: MeetingCaptureMode?
    @State private var focusModality = TranscriberFocusModality.shared
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var inset: CGFloat { m.rem(MeetingCaptureModeSwitchMetrics.inset) }
    private var radius: CGFloat { m.cornerSmall }
    /// Concentric with the track so the ring and the track border share one outline.
    private var trackRadius: CGFloat { radius + inset }

    /// One ring for the whole track while any segment shows focus, after the shared focus rule.
    private var showsGroupFocusRing: Bool {
        MeetingCaptureModeControl.showsGroupFocusRing(
            isAnySegmentFocused: focusedSegment != nil,
            forced: forcedInteraction,
            keyboardNavigation: focusModality.lastInput == .keyboard,
            isEnabled: isEnabled)
    }
    private var namedHeight: CGFloat {
        standsAlone ? MeetingCaptureModeControl.namedAloneSegmentHeight : MeetingCaptureModeControl.namedSegmentHeight
    }
    private var segmentSize: CGSize {
        switch style {
        case .named:
            return m.rem(CGSize(width: MeetingCaptureModeControl.namedSegmentWidth(for: mode), height: namedHeight))
        case .icon:
            return m.rem(size == .mini ? MeetingCaptureModeSwitchMetrics.iconMiniSegment
                                       : MeetingCaptureModeSwitchMetrics.iconCompactSegment)
        }
    }

    var body: some View {
        HStack(spacing: inset) {
            ForEach(modes, id: \.self) { option in
                segment(option)
            }
        }
        .padding(inset)
        .background {
            RoundedRectangle(cornerRadius: trackRadius).fill(TranscriberTheme.surfacePrimary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: trackRadius)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .transcriberFocusRing(RoundedRectangle(cornerRadius: trackRadius), isFocused: showsGroupFocusRing)
        .fixedSize()
        .help(MeetingCaptureModeControl.controlHelp(current: mode, notice: notice))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Capture mode")
        .accessibilityValue(mode.label)
    }

    private func segment(_ option: MeetingCaptureMode) -> some View {
        let isSelected = option == mode
        return MeetingCaptureModeSegmentButton(
            title: MeetingCaptureModeControl.segmentTitle(for: option),
            help: MeetingCaptureModeControl.help(for: option),
            isSelected: isSelected,
            radius: radius,
            hitOutset: hitOutset,
            suppressesFocusRing: showsGroupFocusRing,
            action: {
                guard option != mode else { return }
                onSelect(option)
            },
            label: {
                Group {
                    if style == .named {
                        HStack(spacing: m.rem(MeetingCaptureModeSwitchMetrics.namedSpacing)) {
                            TranscriberStoredIcon(symbol: MeetingCaptureModeControl.symbol(for: option), size: m.glyphSmall)
                            Text(MeetingCaptureModeControl.segmentTitle(for: option))
                                .font(m.font(size: MeetingCaptureModeControl.namedLabelSize, weight: .medium))
                                .lineLimit(1)
                        }
                        .frame(width: namedWidth(for: option), height: segmentSize.height)
                    } else {
                        TranscriberStoredIcon(symbol: MeetingCaptureModeControl.symbol(for: option), size: m.glyphSmall)
                            .frame(width: segmentSize.width, height: segmentSize.height)
                    }
                }
                .foregroundStyle(ink(selected: isSelected))
                .transcriberSelectionOutline(isSelected, radius: radius)
                .contentShape(Rectangle())
            }
        )
        .focused($focusedSegment, equals: option)
    }

    /// How far a segment's click area reaches over and under its drawn height, in plain points.
    private var hitOutset: CGFloat {
        let drawn: CGFloat
        switch (style, size) {
        case (.named, _): drawn = namedHeight
        case (.icon, .mini): drawn = MeetingCaptureModeSwitchMetrics.iconMiniSegment.height
        case (.icon, .compact): drawn = MeetingCaptureModeSwitchMetrics.iconCompactSegment.height
        }
        return max(0, MeetingCaptureModeSwitchMetrics.minimumHitHeight - drawn) / 2
    }

    private func namedWidth(for option: MeetingCaptureMode) -> CGFloat {
        m.rem(MeetingCaptureModeControl.namedSegmentWidth(for: option))
    }

    private func ink(selected: Bool) -> Color {
        guard isEnabled else { return TranscriberTheme.textTertiary }
        return selected ? TranscriberTheme.accentText : TranscriberTheme.textSecondary
    }
}

// MARK: - 5. SEGMENT BUTTON
/// One selectable segment of the capture mode switch. It lives beside the control copy and
/// rules so the icon and named styles share the same button style, tooltip and radio traits.
struct MeetingCaptureModeSegmentButton<Label: View>: View {
    let title: String
    let help: String
    let isSelected: Bool
    let radius: CGFloat
    /// Extra click room over and under the drawn segment, in plain points.
    var hitOutset: CGFloat = 0
    /// True leaves the ring to the switch, which draws one ring around the whole track.
    var suppressesFocusRing = false
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
        }
        .buttonStyle(.transcriber(isSelected ? .tinted : .quiet, shape: .rounded(radius),
                                  usesDefaultHeight: false, verticalHitOutset: hitOutset,
                                  suppressesFocusRing: suppressesFocusRing))
        .help(help)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
