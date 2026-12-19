// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Mode Control
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one control that picks how a meeting listens, Live meeting or In person, on a Today card,
// on the live meeting page and in the floating live transcript. It is two icon segments in a
// track, one click from either state, with the mode named in its tooltip and to VoiceOver.
// MARK: - 1. IMPORTS
import MuesliCore
import SwiftUI

// MARK: - 2. COPY AND RULES
extension MeetingCaptureMode {
    /// The other mode: the control only ever has two.
    var toggled: MeetingCaptureMode { self == .call ? .inPerson : .call }
}

enum MeetingCaptureModeControl {
    /// Switches the mode of the focused Today card or the live meeting. Free in every menu and
    /// unused by the list and the meeting page; Option-Command-L stays the column toggle.
    static let shortcut = MuesliShortcut("l", .command)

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

    /// The key a choice for this event is kept under: the id the controller resolves when the
    /// recording starts, so the choice is consumed by that recording.
    static func choiceKey(for event: UnifiedCalendarEvent) -> String {
        event.resolvedCalendarOccurrence.eventID
    }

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

    /// The copy of the capture mode panel: the pending message, the refusal and the Retry
    /// action, and the recording source line each confirmed mode names.
    static let liveMeetingLabel = "Live meeting"
    static let inPersonLabel = "In person"
    static let liveMeetingExplanation = "Records call audio and your microphone."
    static let inPersonExplanation = "Records your microphone only."
    static let microphoneOnlyExplanation = "Microphone only."
    static let noLinkLabel = "No meeting link"
    static let namedSegmentHeight: CGFloat = 26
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

    static let pendingMessage = "Waiting for call audio."
    static let refusalMessage = "Call audio is off."
    static let retryTitle = "Retry"
    static let refusalHelp = "Announce a refusal once. Keep focus on the selector and make Retry the next Tab stop."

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

// MARK: - 3. LIVE SWITCH STATE
/// A switch of the live meeting, between the click and the engine's answer. The engine applies
/// a switch asynchronously and may refuse it, for example when call audio cannot start; a
/// refusal leaves the meeting in its old mode, and this state names that so the control can say
/// it. The mode itself always comes from the engine, so a refused switch reads back the old one.
struct MeetingCaptureModeSwitchState: Equatable {
    /// The mode asked for while the engine works on it.
    private(set) var pending: MeetingCaptureMode?
    /// The mode the engine last refused, shown until the next request or until it times out.
    private(set) var refused: MeetingCaptureMode?

    var isSwitching: Bool { pending != nil }

    /// What the control shows: the confirmed mode the engine reports. A pending request is
    /// named by the notice instead, so the selector keeps reading the actual recording source
    /// until the switch succeeds.
    func displayed(active: MeetingCaptureMode?) -> MeetingCaptureMode? {
        active
    }

    /// Starts a switch. False when nothing records, a switch is already running or the meeting
    /// already records in that mode, so the caller sends nothing to the engine.
    mutating func request(_ mode: MeetingCaptureMode, active: MeetingCaptureMode?) -> Bool {
        guard let active, pending == nil, mode != active else { return false }
        pending = mode
        refused = nil
        return true
    }

    /// The engine's answer. A refusal keeps the asked-for mode as the notice.
    mutating func finish(applied: Bool) {
        if !applied { refused = pending }
        pending = nil
    }

    mutating func clearNotice() {
        refused = nil
    }

    /// Retry repeats the failed request once, clearing the notice and asking for the mode that
    /// was refused. Returns false when there is nothing to retry or nothing records.
    mutating func retry(active: MeetingCaptureMode?) -> Bool {
        guard let target = refused else { return false }
        refused = nil
        return request(target, active: active)
    }

    /// "Couldn't switch to Live meeting" after a refusal, nil otherwise.
    var notice: String? {
        refused.map { "Couldn't switch to \($0.label)" }
    }

    func presentation(active: MeetingCaptureMode?) -> MeetingCaptureModePresentation {
        let shown = displayed(active: active)
        return MeetingCaptureModePresentation(
            mode: shown, isSwitching: isSwitching, notice: active == nil ? nil : notice,
            requestedMode: pending, trailingDetail: shown.map(MeetingCaptureModeControl.sourceDetail(for:)),
            retryMode: active == nil ? nil : refused)
    }
}

/// What the live surfaces draw: the confirmed mode, whether a switch is in flight, the refusal
/// notice and the Retry path beside the source line the mode records.
struct MeetingCaptureModePresentation: Equatable {
    var mode: MeetingCaptureMode?
    var isSwitching = false
    var notice: String?
    var requestedMode: MeetingCaptureMode? = nil
    var trailingDetail: String? = nil
    var retryMode: MeetingCaptureMode? = nil

    /// The title of the pending progress notice: "Switching to Live meeting…".
    var pendingTitle: String {
        "Switching to \(requestedMode?.label ?? mode?.toggled.label ?? MeetingCaptureMode.call.label)…"
    }

    /// The message under the pending title: "Waiting for call audio.".
    var pendingMessage: String { MeetingCaptureModeControl.pendingMessage }

    /// The refusal message under the failed request title: "Call audio is off.".
    var refusalMessage: String? { notice == nil ? nil : MeetingCaptureModeControl.refusalMessage }

    /// Whether a Retry action is offered for this refusal.
    var canRetry: Bool { notice != nil && retryMode != nil }
}

// MARK: - 5. SEGMENT BUTTON
/// One selectable segment of the capture mode switch. It lives beside the control copy and
/// rules so the icon and named styles share the same button style, tooltip and radio traits.
struct MeetingCaptureModeSegmentButton<Label: View>: View {
    let title: String
    let help: String
    let isSelected: Bool
    let radius: CGFloat
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
        }
        .buttonStyle(.muesli(isSelected ? .tinted : .quiet, shape: .rounded(radius)))
        .help(help)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
