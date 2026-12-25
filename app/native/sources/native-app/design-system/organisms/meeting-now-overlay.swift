// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The approved Meeting now card and its behaviour model: one stable status line with the time
// range on the right, the 24 point title, the platform row, the attendee stack and names, then
// the named Capture block and its source explanation above the action group. The capture choice
// always sits above the join decision and the action slots never move across the start boundary.
// The whole card grows with the main window zoom by one factor: every length and type size on it
// comes from one `TranscriberMetrics`. A display too small for the grown card keeps actual size.
import AppKit
import AVFoundation
import Foundation
import TranscriberCore
import SwiftUI

// MARK: - 1. LEAD TIME
/// How far before a meeting starts the overlay appears. The default is one minute.
enum MeetingNowLeadTime: String, Codable, CaseIterable, Sendable {
    case atStart = "at_start"
    case oneMinute = "one_minute"
    case threeMinutes = "three_minutes"
    case fiveMinutes = "five_minutes"

    static let standard: MeetingNowLeadTime = .oneMinute

    var seconds: TimeInterval {
        switch self {
        case .atStart: return 0
        case .oneMinute: return 60
        case .threeMinutes: return 3 * 60
        case .fiveMinutes: return 5 * 60
        }
    }

    var label: String {
        switch self {
        case .atStart: return "At start"
        case .oneMinute: return "1 minute before"
        case .threeMinutes: return "3 minutes before"
        case .fiveMinutes: return "5 minutes before"
        }
    }
}

// MARK: - 2. PHASE
/// Where a calendar event sits relative to the moment the policy is evaluated.
enum MeetingNowPhase: String, Equatable, Sendable {
    case before
    case started
    case ended
}

// MARK: - 3. CANDIDATE
/// One due meeting and the lines the overlay draws from it.
struct MeetingNowCandidate: Equatable, Sendable {
    let event: UnifiedCalendarEvent
    let phase: MeetingNowPhase
    let occurrenceKey: String
    let peopleLine: String?
    let timeLabel: String
    let otherMeetingCount: Int
    /// The next meeting that is due at the same time, so the card can name what it left out.
    var alsoNowTitle: String? = nil
    var alsoNowStart: Date? = nil

    /// The action the configured default resolves to for this event. An event without a link
    /// resolves to Transcribe only through the same default-action rules as the notification panel.
    func primaryAction(for defaultAction: MeetingJoinDefaultAction) -> MeetingJoinDefaultAction {
        let hasLink = event.meetingURL != nil
        return defaultAction.resolved(hasJoinAndRecord: hasLink, hasJoinOnly: hasLink)
    }

    /// The actions beside the primary button; empty for an event without a link.
    func alternativeActions(for defaultAction: MeetingJoinDefaultAction) -> [MeetingJoinDefaultAction] {
        let hasLink = event.meetingURL != nil
        return defaultAction.availableAlternatives(hasJoinAndRecord: hasLink, hasJoinOnly: hasLink)
    }
}

// MARK: - 4. INTENTS
enum MeetingNowIntent: Equatable, Sendable {
    case escape
    case dismiss
    case snooze
    case joinAndRecord
    case joinOnly
    case recordOnly
}

/// What an overlay intent does. There is no stop-recording case, so Escape and Dismiss can never
/// end an established recording.
enum MeetingNowOverlayAction: Equatable, CaseIterable, Sendable {
    case dismissOverlay
    case snoozeOverlay
    case joinAndRecord
    case joinOnly
    case recordOnly
}

// MARK: - 5. POLICY
enum MeetingNowLogic {
    static let snoozeDuration: TimeInterval = 60

    /// The same id plus start epoch key the notification path uses for dedup and suppression.
    static func occurrenceKey(id: String, startDate: Date) -> String {
        "\(id)|\(Int(startDate.timeIntervalSince1970))"
    }

    /// The overlay maps every intent to an overlay action. Escape and Dismiss share the
    /// dismiss-only result whether or not a recording runs, so neither reaches the capture engine.
    static func action(for intent: MeetingNowIntent, isRecording: Bool) -> MeetingNowOverlayAction {
        switch intent {
        case .escape, .dismiss: return .dismissOverlay
        case .snooze: return .snoozeOverlay
        case .joinAndRecord: return .joinAndRecord
        case .joinOnly: return .joinOnly
        case .recordOnly: return .recordOnly
        }
    }

    static func phase(for event: UnifiedCalendarEvent, at now: Date) -> MeetingNowPhase {
        if now < event.startDate { return .before }
        if now < event.endDate { return .started }
        return .ended
    }

    /// The countdown before the start, "Starting now" through the first minute, then the time
    /// the meeting started. It stands on its own line, so it starts with a capital.
    static func timeLabel(startDate: Date, endDate: Date, now: Date) -> String {
        if now < startDate {
            let remaining = startDate.timeIntervalSince(now)
            if remaining >= 60 {
                return "Starts in \(Int(ceil(remaining / 60))) min"
            }
            return "Starts in \(max(1, Int(ceil(remaining)))) sec"
        }
        if now < endDate {
            let elapsed = now.timeIntervalSince(startDate)
            if elapsed < 60 { return "Starting now" }
            return "Started \(Int(elapsed / 60)) min ago"
        }
        return "Ended"
    }

    /// The longest line `timeLabel` can show for this event at every stage. The card picks its
    /// layout from these instead of the running line, so a tick never moves the buttons.
    /// Figures are tabular, so only the number of digits counts.
    static func widestTimeLabels(startDate: Date, endDate: Date) -> [String] {
        let lastMinute = max(1, Int(ceil(endDate.timeIntervalSince(startDate) / 60)) - 1)
        return ["Starts in 59 sec", "Starting now", "Started \(lastMinute) min ago"]
    }

    /// The platform a meeting link opens, so the card says where Join goes. A link on a host
    /// Transcriber does not recognize names nothing rather than guessing.
    static func platformName(for url: URL?) -> String? {
        guard let url, let platform = MeetingPlatform.detect(from: url) else { return nil }
        switch platform {
        case .zoom: return "Zoom"
        case .googleMeet: return "Google Meet"
        case .teams: return "Teams"
        case .slack: return "Slack"
        case .webex: return "Webex"
        case .facetime: return "FaceTime"
        }
    }

    /// Escape dismisses the overlay only when the key event belongs to the window that hosts it.
    /// The key monitor is app-wide, and Escape in another window keeps its own meaning there.
    static func consumesEscape(keyCode: UInt16, eventWindowNumber: Int?, hostWindowNumber: Int?) -> Bool {
        guard keyCode == 53, let eventWindowNumber, let hostWindowNumber else { return false }
        return eventWindowNumber == hostWindowNumber
    }

    static func timeRangeLabel(startDate: Date, endDate: Date) -> String {
        let start = startDate.formatted(date: .omitted, time: .shortened)
        let end = endDate.formatted(date: .omitted, time: .shortened)
        return "\(start) to \(end)"
    }

    /// The people line: attendee names, capped at four shown names plus a count. Email addresses
    /// are never drawn, even when a calendar supplies one as the display name.
    static func peopleLine(attendees: [CalendarAttendee], maximum: Int = 4) -> String? {
        guard maximum > 0 else { return nil }
        var names: [String] = []
        var seen = Set<String>()
        for attendee in attendees {
            let name = attendee.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, !name.contains("@") else { continue }
            guard seen.insert(name.lowercased()).inserted else { continue }
            names.append(name)
        }
        guard !names.isEmpty else { return nil }
        let shown = Array(names.prefix(maximum))
        let remaining = names.count - shown.count
        let joined = shown.joined(separator: ", ")
        // The count joins its names with non-breaking spaces, so a narrow card wraps "+ 2 more"
        // whole to the next line instead of orphaning the plus at the end of the first.
        return remaining > 0 ? "\(joined) +\u{00A0}\(remaining)\u{00A0}more" : joined
    }

    static func isEligible(
        _ event: UnifiedCalendarEvent,
        hiddenEventIDs: Set<String>,
        meetingLinksOnly: Bool,
        autoRecordMeetings: Bool
    ) -> Bool {
        if event.isAllDay { return false }
        if hiddenEventIDs.contains(event.id) { return false }
        if meetingLinksOnly && event.meetingURL == nil { return false }
        // Auto-record owns linked events and keeps its own prompt, so the overlay stays out.
        if autoRecordMeetings && event.meetingURL != nil { return false }
        return true
    }

    static func candidate(
        events: [UnifiedCalendarEvent],
        now: Date,
        leadTime: TimeInterval,
        hiddenEventIDs: Set<String> = [],
        dismissedKeys: Set<String> = [],
        snoozedUntil: [String: Date] = [:],
        isRecording: Bool = false,
        isStarting: Bool = false,
        meetingLinksOnly: Bool = false,
        autoRecordMeetings: Bool = false
    ) -> MeetingNowCandidate? {
        guard !isRecording, !isStarting else { return nil }
        let due = events.filter { event in
            guard isEligible(
                event,
                hiddenEventIDs: hiddenEventIDs,
                meetingLinksOnly: meetingLinksOnly,
                autoRecordMeetings: autoRecordMeetings
            ), event.endDate > now else { return false }
            let leadBoundary = event.startDate.addingTimeInterval(-leadTime)
            guard now >= leadBoundary else { return false }
            let key = occurrenceKey(id: event.id, startDate: event.startDate)
            if dismissedKeys.contains(key) { return false }
            if let until = snoozedUntil[key], until > now { return false }
            return true
        }
        guard !due.isEmpty else { return nil }
        // One overlay at a time: the earliest start first, and for a tie the one that ends first.
        let ordered = due.sorted { lhs, rhs in
            if lhs.startDate != rhs.startDate { return lhs.startDate < rhs.startDate }
            if lhs.endDate != rhs.endDate { return lhs.endDate < rhs.endDate }
            return lhs.id < rhs.id
        }
        let event = ordered[0]
        let eventPhase = phase(for: event, at: now)
        guard eventPhase != .ended else { return nil }
        return MeetingNowCandidate(
            event: event,
            phase: eventPhase,
            occurrenceKey: occurrenceKey(id: event.id, startDate: event.startDate),
            peopleLine: peopleLine(attendees: event.attendees),
            timeLabel: timeLabel(startDate: event.startDate, endDate: event.endDate, now: now),
            otherMeetingCount: ordered.count - 1,
            alsoNowTitle: ordered.dropFirst().first?.title,
            alsoNowStart: ordered.dropFirst().first?.startDate
        )
    }

    /// "Also now: Budget review", nil without a second meeting or when it has no title.
    static func alsoNowLine(for candidate: MeetingNowCandidate) -> String? {
        guard candidate.otherMeetingCount > 0,
              let title = candidate.alsoNowTitle?.trimmingCharacters(in: .whitespacesAndNewlines),
              !title.isEmpty else { return nil }
        return "Also now: \(title)"
    }

    /// "+ 1 more" for the meetings after the named one. Without a name every other meeting counts.
    static func otherMeetingsLine(for candidate: MeetingNowCandidate) -> String? {
        let count = candidate.otherMeetingCount
        guard alsoNowLine(for: candidate) != nil else {
            guard count > 0 else { return nil }
            return count == 1 ? "1 other meeting now" : "\(count) other meetings now"
        }
        return count > 1 ? "+ \(count - 1) more" : nil
    }

    /// The full title of the second meeting and its start, for the tooltip of the cut line.
    static func alsoNowHelp(for candidate: MeetingNowCandidate) -> String {
        guard let title = candidate.alsoNowTitle else { return "" }
        guard let start = candidate.alsoNowStart else { return title }
        return "\(title), \(start.formatted(date: .omitted, time: .shortened))"
    }

    /// Whether the overlay owns this occurrence for the scheduled-meeting panel. A due event, a
    /// dismissed occurrence and an active snooze all belong to the overlay while the overlay is on.
    static func ownsOccurrence(
        _ event: UnifiedCalendarEvent,
        now: Date,
        leadTime: TimeInterval,
        hiddenEventIDs: Set<String>,
        dismissedKeys: Set<String>,
        snoozedUntil: [String: Date],
        isRecording: Bool,
        isStarting: Bool,
        meetingLinksOnly: Bool,
        autoRecordMeetings: Bool,
        overlayEnabled: Bool
    ) -> Bool {
        guard overlayEnabled, !isRecording, !isStarting else { return false }
        guard isEligible(
            event,
            hiddenEventIDs: hiddenEventIDs,
            meetingLinksOnly: meetingLinksOnly,
            autoRecordMeetings: autoRecordMeetings
        ), event.endDate > now else { return false }
        let key = occurrenceKey(id: event.id, startDate: event.startDate)
        if dismissedKeys.contains(key) { return true }
        if let until = snoozedUntil[key], until > now { return true }
        return now >= event.startDate.addingTimeInterval(-leadTime)
    }

    /// The next future instant a timer must wake at: a lead boundary, a start, an end or a snooze
    /// expiry. It never returns a date in the past and returns nil when no boundary is pending.
    static func nextBoundary(
        events: [UnifiedCalendarEvent],
        now: Date,
        leadTime: TimeInterval,
        hiddenEventIDs: Set<String> = [],
        dismissedKeys: Set<String> = [],
        snoozedUntil: [String: Date] = [:],
        meetingLinksOnly: Bool = false,
        autoRecordMeetings: Bool = false
    ) -> Date? {
        var boundaries: [Date] = []
        for event in events {
            guard isEligible(
                event,
                hiddenEventIDs: hiddenEventIDs,
                meetingLinksOnly: meetingLinksOnly,
                autoRecordMeetings: autoRecordMeetings
            ), event.endDate > now else { continue }
            let key = occurrenceKey(id: event.id, startDate: event.startDate)
            if dismissedKeys.contains(key) { continue }
            if let until = snoozedUntil[key], until > now {
                if until < event.endDate { boundaries.append(until) }
                continue
            }
            let lead = event.startDate.addingTimeInterval(-leadTime)
            for boundary in [lead, event.startDate, event.endDate] where boundary > now {
                boundaries.append(boundary)
            }
        }
        return boundaries.min()
    }

    // MARK: - 6. CAPTURE, STATUS AND NO-LINK COPY

    /// The notice and its recovery action when macOS denies the microphone.
    static let microphoneBlockedMessage = "Microphone access is off."
    static let reviewAccessTitle = "Review access"

    /// The primary action when the microphone is blocked: joining still works, recording does not.
    /// An event without a link has nothing left to start, so it offers no primary action.
    static func blockedPrimaryAction(for candidate: MeetingNowCandidate) -> MeetingJoinDefaultAction? {
        hasMeetingLink(for: candidate) ? .joinOnly : nil
    }

    /// "No meeting link", shown beside the time on an event that has no join link.
    static let noLinkLabel = "No meeting link"

    /// Whether the event carries a join link. Without one the overlay draws the no-link variant.
    static func hasMeetingLink(for candidate: MeetingNowCandidate) -> Bool {
        candidate.event.meetingURL != nil
    }

    /// The line under the capture switch while the microphone is off. Joining still works then,
    /// so nothing on the card may say that something is recorded.
    static let blockedExplanation = "Nothing is recorded until access is on."

    /// The input sources the selected mode records, written under the named capture switch.
    static func sourceExplanation(for candidate: MeetingNowCandidate, captureMode: MeetingCaptureMode?,
                                  microphoneBlocked: Bool = false) -> String {
        guard !microphoneBlocked else { return blockedExplanation }
        guard hasMeetingLink(for: candidate) else { return MeetingCaptureModeControl.microphoneOnlyExplanation }
        return MeetingCaptureModeControl.sourceExplanation(for: captureMode ?? .call)
    }

    /// The capture modes the overlay offers. An event without a link offers In person alone,
    /// with "Microphone only." as its consequence.
    static func captureModes(for candidate: MeetingNowCandidate) -> [MeetingCaptureMode] {
        hasMeetingLink(for: candidate) ? MeetingCaptureModeControl.order : [.inPerson]
    }

    /// The row that names the platform a join link opens, absent for a no-link event.
    static func showsPlatformRow(for candidate: MeetingNowCandidate) -> Bool {
        hasMeetingLink(for: candidate) && platformName(for: candidate.event.meetingURL) != nil
    }

    /// The single status line: the time label at the left and the event range at the right.
    static func statusLine(candidate: MeetingNowCandidate, now: Date) -> String {
        timeLabel(startDate: candidate.event.startDate, endDate: candidate.event.endDate, now: now)
    }

    /// A no-link badge beside the time, nil when the event has a link.
    static func noLinkBadge(for candidate: MeetingNowCandidate) -> String? {
        hasMeetingLink(for: candidate) ? nil : noLinkLabel
    }

    // MARK: - 7. STABLE SLOTS

    /// The ordered blocks of the card. The capture block always comes before the actions, so at
    /// narrow width the named modes and their consequence still precede the join decision.
    enum OverlayBlock: Hashable, Sendable {
        case status
        case title
        case platform
        case attendees
        case divider
        case capture
        case actions
    }

    /// The single ordered block list of the card. The capture block always precedes the
    /// actions at every width, so the named modes and their consequence still precede the
    /// join decision.
    static let blockOrder: [OverlayBlock] = [
        .status, .title, .platform, .attendees, .divider, .capture, .actions,
    ]

    // MARK: - 8. ESCAPE LAYERING AND ANNOUNCEMENTS

    enum EscapeOutcome: Equatable, Sendable {
        case closePanel
        case dismissOverlay
        case passThrough
        /// The key stops at the veil and does nothing.
        case hold
    }

    /// Escape closes an open action panel first, then dismisses the overlay only for the window
    /// that hosts it. A key event in another window keeps its own meaning, and any key other
    /// than Escape passes through to the focused control.
    static func escapeOutcome(keyCode: UInt16, eventWindowNumber: Int?, hostWindowNumber: Int?,
                              panelOpen: Bool) -> EscapeOutcome {
        guard consumesEscape(keyCode: keyCode, eventWindowNumber: eventWindowNumber,
                             hostWindowNumber: hostWindowNumber) else { return .passThrough }
        return panelOpen ? .closePanel : .dismissOverlay
    }

    /// The three moments the status line distinguishes. Only a change between them is
    /// announced, so the once-a-second tick never reads every number aloud.
    enum StatusUrgency: Equatable, Sendable {
        case upcoming
        case finalSeconds
        case started
    }

    /// The last seconds before the start in which the status line turns amber.
    static let finalSecondsWindow: TimeInterval = 3

    static func statusUrgency(startDate: Date, now: Date) -> StatusUrgency {
        let remaining = startDate.timeIntervalSince(now)
        if remaining <= 0 { return .started }
        return remaining <= finalSecondsWindow ? .finalSeconds : .upcoming
    }

    /// What the veil says when it stops a key.
    static let keyboardHint = "Press Tab to use the keyboard"

    /// The text to announce for a status line, or nil when the line has not changed, so a
    /// once-a-second tick never repeats the same announcement.
    static func announcement(previous: String?, current: String) -> String? {
        previous == current ? nil : current
    }
}

/// The geometry of the approved Meeting board: a 472 point raised card with a 28 point inset,
/// a 20 point corner radius and 24 points of outer clearance.
enum MeetingNowMetrics {
    static let optionsWidth: CGFloat = 200
    static let optionsHang: CGFloat = 46
    static let cardWidth: CGFloat = 472
    static let inset: CGFloat = 28
    static let cornerRadius: CGFloat = 20
    static let outerClearance: CGFloat = 24
    static let avatarSize: CGFloat = 22
    static let avatarFontSize: CGFloat = 8
    static let avatarOverlap: CGFloat = 6
    static let dividerBlockSpacing: CGFloat = 20
    static let gap8: CGFloat = 8
    static let gap12: CGFloat = 12
    static let gap20: CGFloat = 20
    static let statusRowHeight: CGFloat = 18
    static let peopleRowHeight: CGFloat = 22
    static let badgeHeight: CGFloat = 26
    static let keyboardHintHeight: CGFloat = 30

    /// Whether a display this wide holds the card grown by the window zoom with its clearance.
    /// A zoom under 100 percent leaves the card at actual size.
    static func growsAcross(width: CGFloat, factor: CGFloat) -> Bool {
        factor > 1 && width >= factor * (cardWidth + 2 * outerClearance)
    }
}

// MARK: - 9. CAPABILITIES
enum MeetingNowCapabilities {
    /// The capture mode hook is present in this tree, so the overlay can offer the Live meeting
    /// and In person switch beside its actions. Without the hook the flag hides the switch.
    static let hasCaptureModeSwitch = true
}

// MARK: - 10. FROZEN COUNTDOWN MOMENT
private struct MeetingNowFrozenNowKey: EnvironmentKey {
    static let defaultValue: Date? = nil
}

extension EnvironmentValues {
    /// A fixed moment for the overlay countdown, so a render draws the same second on every run.
    var meetingNowFrozenNow: Date? {
        get { self[MeetingNowFrozenNowKey.self] }
        set { self[MeetingNowFrozenNowKey.self] = newValue }
    }

    /// True for a picture that lays the veil over a drawn desktop, as the live veil lies over the real one.
    @Entry var meetingNowRenderCoversDesktop = false
}

// MARK: - 11. ESCAPE MONITOR
/// A local key monitor sees every key event dispatched to the app. The veil panel is key while
/// it is up, so its keys arrive here even when another app was active. The monitor acts only on
/// events that belong to the window that hosts the overlay, so a key in Settings or a floating
/// panel keeps its own meaning there.
struct MeetingNowEscapeMonitor: NSViewRepresentable {
    let panelIsOpen: () -> Bool
    let onEscape: (MeetingNowLogic.EscapeOutcome) -> Void
    /// Runs for every key the veil stops, so the card can say how to reach its buttons.
    var onHold: () -> Void = {}
    /// Runs when Tab enters the card.
    var onEnter: () -> Void = {}

    /// The window a key event targets, read from the event itself so a synthetic event in a test
    /// routes exactly like a dispatched one. Window number zero means the event has no window.
    static func eventWindowNumber(of event: NSEvent) -> Int? {
        let number = event.window?.windowNumber ?? event.windowNumber
        return number > 0 ? number : nil
    }

    /// The routing the monitor applies to one key event. The veil takes the keyboard from an app
    /// someone may be typing in, and macOS can focus the first control by itself, so a leftover
    /// Return or Space could join and record. Until Tab enters the card, every key but Escape
    /// stops here. After that, keys reach the focused control as in any window.
    static func route(_ event: NSEvent, hostWindowNumber: Int?, panelOpen: Bool,
                      keyboardEntered: Bool) -> MeetingNowLogic.EscapeOutcome {
        let number = eventWindowNumber(of: event)
        let outcome = MeetingNowLogic.escapeOutcome(
            keyCode: event.keyCode,
            eventWindowNumber: number,
            hostWindowNumber: hostWindowNumber,
            panelOpen: panelOpen
        )
        guard outcome == .passThrough, let number, number == hostWindowNumber,
              !keyboardEntered, !entersKeyboard(event) else { return outcome }
        return .hold
    }

    /// Tab, forwards or backwards, is the deliberate step onto the card's controls.
    static func entersKeyboard(_ event: NSEvent) -> Bool {
        event.keyCode == 48
            && event.modifierFlags.isDisjoint(with: [.command, .control, .option])
    }

    /// The view in the veil's window whose monitor decides on each key.
    final class KeyGate: NSView {
        var panelIsOpen: () -> Bool = { false }
        var onEscape: (MeetingNowLogic.EscapeOutcome) -> Void = { _ in }
        var onHold: () -> Void = {}
        var onEnter: () -> Void = {}
        private var monitor: Any?
        private var keyboardEntered = false

        /// Decides on one key event and runs Escape. False means the event stops here.
        func admits(_ event: NSEvent) -> Bool {
            let host = window?.windowNumber
            let outcome = MeetingNowEscapeMonitor.route(event, hostWindowNumber: host, panelOpen: panelIsOpen(),
                                                        keyboardEntered: keyboardEntered)
            switch outcome {
            case .passThrough:
                if MeetingNowEscapeMonitor.entersKeyboard(event),
                   MeetingNowEscapeMonitor.eventWindowNumber(of: event) == host {
                    keyboardEntered = true
                    onEnter()
                }
                return true
            case .hold:
                onHold()
                return false
            case .closePanel, .dismissOverlay:
                onEscape(outcome)
                return false
            }
        }

        /// Keys typed after the veil lost and retook the keyboard are leftover typing again, even
        /// when Tab had already entered the card.
        func waitForTab() { keyboardEntered = false }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            (window as? MeetingDisplayPanel)?.keyGate = self
        }

        func startMonitoring() {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                return MainActor.assumeIsolated { self.admits(event) } ? event : nil
            }
        }

        func stopMonitoring() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }
    }

    func makeNSView(context: Context) -> KeyGate {
        let gate = KeyGate()
        gate.panelIsOpen = panelIsOpen
        gate.onEscape = onEscape
        gate.onHold = onHold
        gate.onEnter = onEnter
        gate.startMonitoring()
        return gate
    }

    func updateNSView(_ gate: KeyGate, context: Context) {}

    static func dismantleNSView(_ gate: KeyGate, coordinator: Void) {
        gate.stopMonitoring()
    }
}

// MARK: - 12. SPLIT BUTTON
/// One face with two halves: the primary action and, when there is more to choose, the caret menu,
/// split by a hairline. The Meeting now card draws it filled and the floating notices draw it
/// neutral. The face draws the resting look and each half only its own shade and ring. The halves are
/// square where they meet, so the seam reads as one straight line, and nothing clips them, so a focus
/// ring is never cut.
struct TranscriberSplitButton: View {
    /// The accent fill, or the raised neutral face of a secondary button.
    enum Face: Equatable { case accent, neutral }

    let title: String
    var symbol: String? = nil
    var sections: [TranscriberActionSection] = []
    let menuID: String
    let menuTitle: String
    var help: String? = nil
    var menuWidth: CGFloat? = nil
    var spansRow = false
    /// Draws the caret without its menu, for a picture that cannot host the AppKit anchor.
    var drawsStaticCaret = false
    var face: Face = .accent
    var size: TranscriberControlSize = .regular
    /// A mark before the title in its own colours, in place of the symbol. A template image, or one
    /// asked to be tinted, takes the ink of the title.
    var image: NSImage? = nil
    var tintsImage = false
    let action: () -> Void
    @Environment(\.transcriberZoomExempt) private var exempt
    @Environment(\.colorSchemeContrast) private var contrast
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var height: CGFloat { m.rem(size.height) }
    private var ink: Color { face == .accent ? TranscriberTheme.onAccent : TranscriberTheme.textPrimary }

    private var leadingShape: UnevenRoundedRectangle {
        let trailing = sections.isEmpty ? m.cornerSmall : 0
        return UnevenRoundedRectangle(topLeadingRadius: m.cornerSmall, bottomLeadingRadius: m.cornerSmall,
                                      bottomTrailingRadius: trailing, topTrailingRadius: trailing)
    }

    private var trailingShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(bottomTrailingRadius: m.cornerSmall, topTrailingRadius: m.cornerSmall)
    }

    var body: some View {
        HStack(spacing: 0) {
            Button(action: action) {
                HStack(spacing: size == .large ? m.spacing8 : m.spacing6) {
                    mark
                    Text(title)
                        .font(size.font(m))
                        .lineLimit(1)
                }
                .frame(maxWidth: spansRow ? .infinity : nil)
                .padding(.horizontal, m.rem(size.sidePadding))
                .frame(minHeight: height)
            }
            .buttonStyle(SplitHalfStyle(shape: leadingShape, face: face, ink: ink))
            .accessibilityLabel(title)
            if !sections.isEmpty {
                Rectangle()
                    .fill(face == .accent ? TranscriberTheme.onAccent.opacity(TranscriberTheme.opacityLight)
                                          : TranscriberTheme.surfaceBorder)
                    .frame(width: m.hairline, height: height)
                    .accessibilityHidden(true)
                if drawsStaticCaret {
                    caret
                } else {
                    TranscriberMenuTrigger(itemID: menuID, title: menuTitle, sections: sections,
                                           keepsSectionTitles: true, width: menuWidth, help: help ?? menuTitle,
                                           variant: .list) {
                        caret.modifier(SplitHalfChrome(shape: trailingShape, face: face, ink: ink))
                    }
                    // The chevron keeps the card's scale, but a menu that opens from this floating
                    // surface keeps 100 percent, so the trigger reads actual size for its request.
                    .environment(\.transcriberZoomExempt, true)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityLabel(menuTitle)
                }
            }
        }
        .background { plate }
        .fixedSize(horizontal: !spansRow, vertical: true)
    }

    @ViewBuilder private var mark: some View {
        if let image {
            Image(nsImage: image)
                .renderingMode(tintsImage || image.isTemplate ? .template : .original)
                .resizable()
                .scaledToFit()
                .frame(width: m.glyphMedium, height: m.glyphMedium)
                .accessibilityHidden(true)
        } else if let symbol {
            TranscriberStoredIcon(symbol: symbol, size: m.glyphMedium)
        }
    }

    /// Each face stands up the way its button does: the accent one with a darker lower lip and a
    /// rim, the neutral one with a light line along its top and a fine edge all round.
    @ViewBuilder private var plate: some View {
        let shape = RoundedRectangle(cornerRadius: m.cornerSmall)
        let increasedContrast = contrast == .increased
        switch face {
        case .accent:
            ZStack {
                shape.fill(TranscriberTheme.accent)
                shape.fill(TranscriberTheme.shadow.opacity(
                    TranscriberControlDepth.lipOpacity(.lifted, increasedContrast: increasedContrast)))
                shape.fill(TranscriberTheme.accent)
                    .offset(y: -TranscriberControlDepth.lipHeight)
                    .clipShape(shape)
                shape.strokeBorder(TranscriberTheme.accentStateShade.opacity(
                    TranscriberControlDepth.rimOpacity(.lifted, increasedContrast: increasedContrast)),
                    lineWidth: m.hairline)
            }
        case .neutral:
            ZStack {
                shape.fill(TranscriberTheme.textPrimary.opacity(
                    TranscriberControlDepth.highlightOpacity(.edge, increasedContrast: increasedContrast)))
                shape.fill(TranscriberTheme.surfacePrimary)
                    .padding(.top, TranscriberControlDepth.lipHeight)
                shape.strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: m.hairline)
            }
        }
    }

    private var caret: some View {
        m.menuLabelSymbol("chevron.down", ink: ink)
            .foregroundStyle(ink)
            .padding(.horizontal, size == .large ? m.spacing8 : m.spacing6)
            .frame(minHeight: height)
    }
}

/// What one half of the split button draws over the shared face: the hover and press shade and the
/// keyboard ring, both in the half's own shape, which is square where the halves meet.
private struct SplitHalfChrome: ViewModifier {
    let shape: UnevenRoundedRectangle
    let face: TranscriberSplitButton.Face
    let ink: Color
    var isPressed = false
    @TranscriberKeyboardFocus private var showsFocus
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberForcedInteractionState) private var forced
    /// An open menu holds its trigger in the pressed shade.
    @Environment(\.transcriberTriggerIsOpen) private var isOpen
    @State private var isHovered = false

    private var interaction: TranscriberInteraction {
        TranscriberInteraction(isHovered: isHovered, isPressed: isPressed || isOpen, isFocused: showsFocus,
                               isEnabled: isEnabled, forced: forced)
    }

    /// An accent face shades away from its label, a neutral one towards it, as their buttons do.
    private var shade: Color {
        let base = face == .accent ? TranscriberTheme.shadow : TranscriberTheme.textPrimary
        switch interaction.state {
        case .pressed: return base.opacity(TranscriberTheme.stateOverlayPressed)
        case .highlighted: return base.opacity(TranscriberTheme.stateOverlayHover)
        case .rest, .disabled: return .clear
        }
    }

    func body(content: Content) -> some View {
        content
            .foregroundStyle(interaction.looksEnabled ? ink : TranscriberTheme.textTertiary)
            .background { shape.fill(shade) }
            .transcriberFocusRing(shape, isFocused: showsFocus)
            .modifier(TranscriberPressCompression(isPressed: interaction.state == .pressed))
            .contentShape(shape)
            .onHover { isHovered = $0 }
    }
}

private struct SplitHalfStyle: ButtonStyle {
    let shape: UnevenRoundedRectangle
    let face: TranscriberSplitButton.Face
    let ink: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(SplitHalfChrome(shape: shape, face: face, ink: ink,
                                                     isPressed: configuration.isPressed))
    }
}

// MARK: - 13. ACTION GROUP
/// The Join split action, Snooze 1 min and Dismiss with its Escape cap, grouped together and
/// regrouped when the card cannot hold them in one row. Every action is a visible native button,
/// and the split chevron opens the app's Menu panel only when the event has a link and
/// alternative join actions.
struct MeetingNowActionGroup: View {
    var previewOptions = false
    var showsPrimary = true
    var drawsStaticCaret = false
    let primaryAction: MeetingJoinDefaultAction
    let alternatives: [MeetingJoinDefaultAction]
    let onAction: (MeetingJoinDefaultAction) -> Void
    let onSnooze: () -> Void
    let onDismiss: () -> Void
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    /// One row stops fitting on a display narrower than the card. The compact grouping takes over
    /// there.
    var body: some View {
        ViewThatFits(in: .horizontal) {
            singleRow
            compactRows
        }
    }

    private var singleRow: some View {
        HStack(spacing: 0) {
            if showsPrimary {
                splitPrimaryButton(spansRow: false)
            }
            // Snooze and Dismiss end at the trailing edge with or without a main action, so a
            // learned click lands on the same button.
            Spacer(minLength: m.spacing8)
            secondary
        }
    }

    private var compactRows: some View {
        VStack(alignment: .leading, spacing: m.spacing8) {
            if showsPrimary { splitPrimaryButton(spansRow: true) }
            secondary
        }
    }

    private var secondary: some View {
        HStack(spacing: m.spacing8) {
            snoozeButton
            dismissButton
        }
    }

    private var sections: [TranscriberActionSection] {
        [TranscriberActionSection(id: "join-alternatives", actions: alternatives.map { action in
            TranscriberAction(id: "alternative-\(action.buttonLabel)", title: action.buttonLabel,
                              symbol: action.symbolName) { onAction(action) }
        })]
    }

    private func splitPrimaryButton(spansRow: Bool) -> some View {
        TranscriberSplitButton(title: primaryAction.buttonLabel, symbol: primaryAction.symbolName,
                               sections: alternatives.isEmpty ? [] : sections,
                               menuID: "meeting-now.alternatives", menuTitle: "More meeting actions",
                               spansRow: spansRow, drawsStaticCaret: drawsStaticCaret) {
            onAction(primaryAction)
        }
        // A render cannot click the chevron, so the open Options state draws the same panel the
        // chevron opens, hanging below the split button over the background as the Meeting-Options
        // board draws: its top one spacing below the button's bottom edge and its leading edge one
        // options hang inside the button's trailing edge. It draws behind the button, so its
        // shadow never dims the button's labels.
        .background(alignment: .topTrailing) {
            if previewOptions && !alternatives.isEmpty {
                TranscriberActionPanel(sections: sections, selectedID: sections.first?.actions.first?.id,
                                       query: .constant(""), width: MeetingNowMetrics.optionsWidth,
                                       showsFilterField: false, onRun: { _ in })
                    .fixedSize()
                    .offset(x: m.rem(MeetingNowMetrics.optionsWidth - MeetingNowMetrics.optionsHang),
                            y: m.controlHeight + m.spacing4)
            }
        }
    }

    private var snoozeButton: some View {
        Button(action: onSnooze) {
            Text("Snooze 1 min")
                .font(m.captionMedium())
                .padding(.horizontal, m.spacing10)
                .frame(minHeight: m.controlHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.secondary))
        .fixedSize()
        .accessibilityLabel("Snooze for 1 minute")
    }

    /// Dismiss has no resting fill, so its label carries the same inset as the bordered actions.
    private var dismissButton: some View {
        Button(action: onDismiss) {
            HStack(spacing: m.spacing6) {
                Text("Dismiss")
                    .font(m.captionMedium())
                TranscriberShortcutHint(shortcut: .escape)
            }
            .padding(.horizontal, m.spacing10)
            .frame(minHeight: m.controlHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .foregroundStyle(TranscriberTheme.textSecondary)
        .fixedSize()
        .accessibilityLabel("Dismiss")
    }
}

struct MeetingNowOverlay: View {
    let candidate: MeetingNowCandidate
    let defaultAction: MeetingJoinDefaultAction
    let captureMode: MeetingCaptureMode?
    var microphoneBlocked = false
    var previewOptions = false
    /// Draws the held-key explanation at rest, for a render that cannot press a key.
    var previewKeyboardHint = false
    var onReview: () -> Void = {}
    var captureModeNotice: String? = nil
    var showsCaptureModeSwitch: Bool = MeetingNowCapabilities.hasCaptureModeSwitch
    let onAction: (MeetingJoinDefaultAction) -> Void
    let onSelectCaptureMode: (MeetingCaptureMode) -> Void
    let onDismiss: () -> Void
    let onSnooze: () -> Void
    /// Draws the card alone at actual size, without the veil, its key monitor or an AppKit view,
    /// for the theme preview picture.
    var drawsCardOnly = false
    /// The one scale of the card. The body sets it on the copy that may grow with the window.
    var m = TranscriberMetrics.fixed

    @Environment(\.meetingNowFrozenNow) private var frozenNow
    @Environment(\.meetingNowRenderCoversDesktop) private var renderCoversDesktop
    @Environment(\.overlayArtworkThemeOverride) private var themeOverride
    @Environment(\.overlayArtworkQualityOverride) private var qualityOverride
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // Only VoiceOver focus moves in on appear. The veil takes the keyboard without activating the
    // app, so a key pressed while another app was active stops at the veil instead of reaching
    // the covered app. The key monitor holds it there until Tab, so it cannot join or record.
    @AccessibilityFocusState private var isTitleFocused: Bool
    @State private var appeared = false
    @State private var keyboardHintShown = false
    @State private var announcedKeyboardHint = false

    private var primaryAction: MeetingJoinDefaultAction {
        microphoneBlocked ? .joinOnly : candidate.primaryAction(for: defaultAction)
    }

    private var alternatives: [MeetingJoinDefaultAction] {
        microphoneBlocked ? [] : candidate.alternativeActions(for: defaultAction)
    }

    private var platformName: String? {
        MeetingNowLogic.platformName(for: candidate.event.meetingURL)
    }

    private var theme: OverlayTheme {
        themeOverride ?? OverlayThemeCatalog.selectedTheme()
    }

    private var qualityTier: OverlayArtworkQuality {
        qualityOverride ?? OverlayArtworkQuality.resolved()
    }

    private var usesReducedMotion: Bool {
        reduceMotion || OverlayMotion.systemReduced
    }

    private var urgency: OverlayUrgency? {
        OverlayUrgency.forOverlay(
            start: candidate.event.startDate,
            reactive: theme.style.reactive,
            reduceMotion: usesReducedMotion
        )
    }

    var body: some View {
        if drawsCardOnly {
            card(width: MeetingNowMetrics.cardWidth)
                .environment(\.transcriberZoomExempt, true)
        } else {
            veil
        }
    }

    @ViewBuilder private var veil: some View {
        let currentTheme = theme
        let currentQuality = qualityTier
        let entranceShown = appeared || frozenNow != nil || usesReducedMotion
        ZStack {
            OverlayBackgroundView(
                theme: currentTheme,
                quality: currentQuality,
                animate: frozenNow == nil,
                urgency: urgency,
                now: frozenNow,
                coversDesktop: frozenNow == nil || renderCoversDesktop
            )
            .contentShape(Rectangle())
            .onTapGesture {}
            .accessibilityHidden(true)
            .ignoresSafeArea()

            GeometryReader { proxy in
                let factor = TranscriberTheme.zoom.factor
                let grows = MeetingNowMetrics.growsAcross(width: proxy.size.width, factor: factor)
                // The card grows as one where the display holds all of it, and keeps actual
                // size where it does not.
                ViewThatFits(in: .vertical) {
                    if grows { sizedCard(.live, across: proxy.size.width) }
                    sizedCard(.fixed, across: proxy.size.width)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .modifier(OverlayEntranceEffect(
                    style: currentTheme.style.entrance,
                    shown: entranceShown,
                    reduceMotion: usesReducedMotion
                ))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.overlayArtworkQualityOverride, currentQuality)
        .background(MeetingNowEscapeMonitor(
            panelIsOpen: { TranscriberMenuPanelHost.shared.isOpen },
            onEscape: handleEscape,
            onHold: explainHeldKey,
            onEnter: { showKeyboardHint(false) }
        ))
        // The artwork behind the card stays at actual size. The card sets its own scale.
        .environment(\.transcriberZoomExempt, true)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onAppear {
            isTitleFocused = true
            if frozenNow == nil {
                OverlaySoundSession.shared.overlayDidOpen(
                    occurrenceKey: candidate.occurrenceKey,
                    theme: currentTheme,
                    meetingStart: candidate.event.startDate
                )
            }
            guard frozenNow == nil, !usesReducedMotion else {
                appeared = true
                return
            }
            withAnimation(OverlayMotion.entranceAnimation(currentTheme.style.entrance, reduceMotion: false)) {
                appeared = true
            }
        }
        .onChange(of: candidate.occurrenceKey) { _, key in
            guard frozenNow == nil else { return }
            OverlaySoundSession.shared.overlayDidOpen(
                occurrenceKey: key,
                theme: currentTheme,
                meetingStart: candidate.event.startDate
            )
        }
        .onDisappear {
            guard frozenNow == nil else { return }
            OverlaySoundSession.shared.overlayDidClose()
        }
    }

    /// The card with its clearance at one scale. It keeps its width while the display has room and
    /// shrinks on a narrower one, so it never overflows the display.
    private func sizedCard(_ metrics: TranscriberMetrics, across display: CGFloat) -> some View {
        var scaled = self
        scaled.m = metrics
        let clearance = metrics.rem(MeetingNowMetrics.outerClearance)
        let width = max(0, min(metrics.rem(MeetingNowMetrics.cardWidth), display - 2 * clearance))
        return scaled.card(width: width)
            .padding(clearance)
            .environment(\.transcriberZoomExempt, metrics == .fixed)
    }

    /// Escape closes an open action panel first, then dismisses only the overlay window.
    private func handleEscape(_ outcome: MeetingNowLogic.EscapeOutcome) {
        switch outcome {
        case .closePanel:
            TranscriberMenuPanelHost.shared.close(notify: true)
        case .dismissOverlay:
            onDismiss()
        case .passThrough, .hold:
            break
        }
    }

    /// The veil stops every key until Tab, so the first stopped key gets an explanation. VoiceOver
    /// hears it once for each card.
    private func explainHeldKey() {
        showKeyboardHint(true)
        guard !announcedKeyboardHint else { return }
        announcedKeyboardHint = true
        AccessibilityNotification.Announcement(MeetingNowLogic.keyboardHint).post()
    }

    private func showKeyboardHint(_ shown: Bool) {
        guard keyboardHintShown != shown else { return }
        withAnimation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: usesReducedMotion)) {
            keyboardHintShown = shown
        }
    }

    /// "Press Tab to use the keyboard" in a capsule under the card. It hangs outside the card's
    /// layout, so no button moves when it comes or goes.
    @ViewBuilder private var keyboardHint: some View {
        if keyboardHintShown || previewKeyboardHint {
            HStack(spacing: m.spacing6) {
                Text("Press")
                TranscriberKeyCap(glyph: "Tab")
                Text("to use the keyboard")
            }
            .font(m.callout())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, m.spacing12)
            .frame(minHeight: m.rem(MeetingNowMetrics.keyboardHintHeight))
            .background(TranscriberTheme.backgroundRaised, in: Capsule(style: .circular))
            .overlay {
                Capsule(style: .circular).strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: m.hairline)
            }
            .fixedSize()
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(MeetingNowLogic.keyboardHint)
            .padding(.top, m.rem(MeetingNowMetrics.gap12))
            .transition(.opacity)
        }
    }

    private func card(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(MeetingNowLogic.blockOrder, id: \.self) { block in
                cardBlock(block, cardWidth: width)
            }
        }
        .padding(m.rem(MeetingNowMetrics.inset))
        .frame(width: width, alignment: .leading)
        // The edge belongs to the card's back, so an open Options panel that crosses it covers it.
        .background {
            RoundedRectangle(cornerRadius: m.rem(MeetingNowMetrics.cornerRadius))
                .fill(TranscriberTheme.backgroundRaised)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: m.hairline)
        }
        // The line hangs from the card's bottom edge. An alignment guide on it would be ignored,
        // because the line is conditional.
        .overlay(alignment: .bottom) {
            Color.clear
                .frame(height: 0)
                .overlay(alignment: .top) { keyboardHint }
        }
    }

    /// Draws one block of the single ordered card layout, so the visual order and the tested
    /// block order can never drift apart.
    @ViewBuilder
    private func cardBlock(_ block: MeetingNowLogic.OverlayBlock, cardWidth: CGFloat) -> some View {
        switch block {
        case .status:
            statusRow(cardWidth: cardWidth)
        case .title:
            titleBlock
                .padding(.top, m.rem(MeetingNowMetrics.gap12))
        case .platform:
            if MeetingNowLogic.showsPlatformRow(for: candidate), let platformName {
                platformRow(platformName)
                    .padding(.top, m.rem(MeetingNowMetrics.gap8))
            }
        case .attendees:
            if candidate.peopleLine != nil || candidate.otherMeetingCount > 0 {
                peopleBlock
                    .padding(.top, m.rem(MeetingNowMetrics.gap12))
            }
        case .divider:
            TranscriberDivider()
                .padding(.vertical, m.rem(MeetingNowMetrics.dividerBlockSpacing))
        case .capture:
            if showsCaptureBlock {
                captureBlock
            }
        case .actions:
            if microphoneBlocked {
                // Recording cannot start without the microphone, so the recovery sits right above
                // the actions it unblocks and Join only stays available.
                TranscriberNotice(style: .warning, message: MeetingNowLogic.microphoneBlockedMessage,
                                  actionTitle: MeetingNowLogic.reviewAccessTitle, action: onReview)
                    .padding(.top, m.rem(MeetingNowMetrics.gap12))
            }
            MeetingNowActionGroup(
                previewOptions: previewOptions,
                showsPrimary: !microphoneBlocked || MeetingNowLogic.blockedPrimaryAction(for: candidate) != nil,
                drawsStaticCaret: drawsCardOnly,
                primaryAction: primaryAction,
                alternatives: alternatives,
                onAction: onAction,
                onSnooze: onSnooze,
                onDismiss: onDismiss
            )
            .padding(.top, m.rem(MeetingNowMetrics.gap20))
        }
    }

    /// The status of the event: the countdown or elapsed label at the left, the no-link badge
    /// when there is no link, and the time range at the right. A card that a narrow display holds
    /// below its full width gives the range and the badge their own lines. A full card does so only
    /// where a line would cut the time short.
    @ViewBuilder
    private func statusRow(cardWidth: CGFloat) -> some View {
        if cardWidth < m.rem(MeetingNowMetrics.cardWidth) {
            steadyStatus(.stacked)
        } else {
            ViewThatFits(in: .horizontal) {
                steadyStatus(.oneLine)
                steadyStatus(.badgeBelow)
                steadyStatus(.stacked)
            }
        }
    }

    private enum StatusLayout { case oneLine, badgeBelow, stacked }

    /// A hidden copy with the longest lines this event can show takes the space and decides
    /// whether the layout fits. The running line draws over it, so the layout chosen when the
    /// card appears holds until the event ends.
    private func steadyStatus(_ layout: StatusLayout) -> some View {
        statusLayout(layout) {
            ZStack(alignment: .leading) {
                ForEach(MeetingNowLogic.widestTimeLabels(startDate: candidate.event.startDate,
                                                         endDate: candidate.event.endDate), id: \.self) {
                    MeetingNowStatusLabel(text: $0)
                }
            }
        }
        .hidden()
        .accessibilityHidden(true)
        .overlay(alignment: .topLeading) {
            statusLayout(layout) { MeetingNowStatusClock(candidate: candidate, frozenNow: frozenNow) }
        }
    }

    @ViewBuilder
    private func statusLayout(_ layout: StatusLayout, @ViewBuilder clock: () -> some View) -> some View {
        switch layout {
        case .oneLine:
            HStack(spacing: m.spacing8) {
                clock()
                noLinkBadge
                Spacer(minLength: m.spacing8)
                timeRange
            }
            .frame(minHeight: m.rem(MeetingNowMetrics.statusRowHeight))
        case .badgeBelow:
            VStack(alignment: .leading, spacing: m.spacing8) {
                HStack(spacing: m.spacing8) {
                    clock()
                    Spacer(minLength: m.spacing8)
                    timeRange
                }
                noLinkBadge
            }
        case .stacked:
            VStack(alignment: .leading, spacing: m.spacing8) {
                clock()
                timeRange
                noLinkBadge
            }
        }
    }

    private var timeRange: some View {
        Text(MeetingNowLogic.timeRangeLabel(startDate: candidate.event.startDate, endDate: candidate.event.endDate))
            .font(m.body())
            .monospacedDigit()
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
    }

    @ViewBuilder
    private var noLinkBadge: some View {
        if let badge = MeetingNowLogic.noLinkBadge(for: candidate) {
            Text(badge)
                .font(m.captionMedium())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .padding(.horizontal, m.spacing8)
                .frame(minHeight: m.rem(MeetingNowMetrics.badgeHeight))
                .overlay {
                    RoundedRectangle(cornerRadius: m.cornerSmall)
                        .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: m.hairline)
                }
                .fixedSize()
        }
    }

    private var titleBlock: some View {
        Text(candidate.event.title)
            .font(m.title1())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(3)
            .truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: true)
            .help(candidate.event.title)
            .accessibilityLabel(candidate.event.title)
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($isTitleFocused)
    }

    private func platformRow(_ name: String) -> some View {
        HStack(spacing: m.spacing6) {
            TranscriberStoredIcon(symbol: "video", size: m.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            Text(name)
                .font(m.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityLabel("On \(name)")
        }
    }

    private var peopleBlock: some View {
        VStack(alignment: .leading, spacing: m.spacing6) {
            if let people = candidate.peopleLine {
                // The avatars stand level with the first line of names, and a second line starts
                // under the first name.
                HStack(alignment: .top, spacing: m.spacing8) {
                    attendeeStack
                    Text(people)
                        .font(m.body())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, m.spacing2)
                }
            }
            if candidate.otherMeetingCount > 0 {
                HStack(spacing: m.spacing4) {
                    if let line = MeetingNowLogic.alsoNowLine(for: candidate) {
                        Text(line)
                            .truncationMode(.tail)
                            .help(MeetingNowLogic.alsoNowHelp(for: candidate))
                    }
                    if let others = MeetingNowLogic.otherMeetingsLine(for: candidate) {
                        Text(others).fixedSize()
                    }
                }
                .font(m.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// Up to three overlapping initials circles, matching the names beside them.
    private var attendeeStack: some View {
        let names = candidate.event.attendees
            .map { $0.displayName.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.contains("@") }
        let shown = Array(names.prefix(3))
        return HStack(spacing: -m.rem(MeetingNowMetrics.avatarOverlap)) {
            ForEach(Array(shown.enumerated()), id: \.offset) { index, name in
                TranscriberAvatar(name: name, size: MeetingNowMetrics.avatarSize, fontSize: MeetingNowMetrics.avatarFontSize)
                    .overlay {
                        Circle().strokeBorder(TranscriberTheme.backgroundRaised, lineWidth: 1)
                    }
                    .zIndex(Double(shown.count - index))
            }
        }
        .accessibilityHidden(true)
        .frame(height: m.rem(MeetingNowMetrics.peopleRowHeight))
    }

    private var showsCaptureBlock: Bool {
        showsCaptureModeSwitch && captureMode != nil
    }

    /// The named Live meeting and In person switch with its source explanation, always above
    /// the action group so the choice and its consequence precede the join decision. The label
    /// takes its own line above the switch, so the switch can never squeeze it to one letter wide.
    /// An event without a link has nothing to choose, so it names In person on the label's line.
    private var captureBlock: some View {
        VStack(alignment: .leading, spacing: m.spacing8) {
            if MeetingNowLogic.hasMeetingLink(for: candidate) {
                captureLabel
                if let captureMode {
                    MeetingCaptureModeSwitch(
                        mode: captureMode,
                        style: .named,
                        modes: MeetingNowLogic.captureModes(for: candidate),
                        notice: captureModeNotice,
                        onSelect: onSelectCaptureMode
                    )
                }
            } else {
                HStack(spacing: m.spacing8) {
                    captureLabel
                    Spacer(minLength: m.spacing8)
                    Text(MeetingCaptureMode.inPerson.label)
                        .font(m.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize()
                }
            }
            Text(sourceExplanation)
                .font(m.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .onChange(of: microphoneBlocked) {
                    AccessibilityNotification.Announcement(sourceExplanation).post()
                }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private var sourceExplanation: String {
        MeetingNowLogic.sourceExplanation(for: candidate, captureMode: captureMode,
                                          microphoneBlocked: microphoneBlocked)
    }

    private var captureLabel: some View {
        Text("Capture")
            .font(m.headline())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize()
            .accessibilityHidden(true)
    }
}

/// The countdown leaf used by the themed compositions, so the dashboard list and the sidebar
/// never invalidate when the label ticks once a second.
struct MeetingNowCountdownText: View {
    let startDate: Date
    let endDate: Date
    let frozenNow: Date?

    var body: some View {
        Group {
            if let frozenNow {
                label(now: frozenNow)
            } else {
                TimelineView(.periodic(from: Date.now, by: 1)) { context in
                    label(now: context.date)
                }
            }
        }
    }

    private func label(now: Date) -> some View {
        Text(MeetingNowLogic.timeLabel(startDate: startDate, endDate: endDate, now: now))
            .font(TranscriberTheme.fixed.headline())
            .monospacedDigit()
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

/// The clock mark with one status line, shared by the running label and the hidden copies that
/// reserve its space, so both always measure the same.
private struct MeetingNowStatusLabel: View {
    let text: String
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        HStack(spacing: m.spacing8) {
            TranscriberStoredIcon(symbol: "clock", size: m.glyphMedium)
                .accessibilityHidden(true)
            Text(text)
                .font(m.body())
                .monospacedDigit()
                .lineLimit(1)
        }
        .fixedSize()
    }
}

/// The ticking status label of the overlay. It lives in its own leaf so the dashboard list and
/// the sidebar never invalidate when the label ticks once a second, and it announces only when
/// the line changes so a tick never repeats the same announcement.
private struct MeetingNowStatusClock: View {
    let candidate: MeetingNowCandidate
    let frozenNow: Date?
    @State private var lastAnnouncement: String?

    var body: some View {
        Group {
            if let frozenNow {
                label(now: frozenNow)
            } else {
                TimelineView(.periodic(from: Date.now, by: 1)) { context in
                    label(now: context.date)
                }
            }
        }
    }

    /// The clock mark and the line share one ink, so the final seconds read amber as a unit
    /// while the words stay in place for anyone who cannot rely on the colour.
    private func label(now: Date) -> some View {
        let text = MeetingNowLogic.statusLine(candidate: candidate, now: now)
        let urgency = MeetingNowLogic.statusUrgency(startDate: candidate.event.startDate, now: now)
        let ink = urgency == .finalSeconds ? TranscriberTheme.warningText : TranscriberTheme.textPrimary
        return MeetingNowStatusLabel(text: text)
            .foregroundStyle(ink)
            .onChange(of: urgency) { _, _ in announce(text) }
    }

    private func announce(_ text: String) {
        if let next = MeetingNowLogic.announcement(previous: lastAnnouncement, current: text) {
            AccessibilityNotification.Announcement(next).post()
            lastAnnouncement = next
        }
    }
}

// MARK: - 15. DISPLAY PRESENTATION

/// The Meeting now veil: one borderless panel that covers the whole active display above every
/// app and the menu bar, so the decision cannot hide behind another window. It sits below the
/// pop-up menu level, so the Join options panel still opens above it. It is a floating panel, so
/// it can become key without activating the app: Escape and every key reach the veil while
/// another app is active, the same way the opaque background already keeps every click there,
/// and the app the person was using stays frontmost behind the veil. When another app or window
/// takes the keyboard while the veil covers it, the veil takes it back, so the covered app never
/// receives keys nobody can see arrive. A window on another display stays in plain sight, so it
/// keeps the keyboard it was given.
class MeetingDisplayPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    static let veilLevel = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 1)
    static let veilBehavior: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary,
                                                            .stationary, .ignoresCycle]

    /// An app that comes forward makes its own window key a moment later, so the veil waits for
    /// that to settle before it takes the keyboard back.
    static let reclaimDelay: TimeInterval = 0.2

    /// macOS does not say when an app moves its own keyboard from an uncovered window to a covered
    /// one, so the veil looks again at this pace while a window on another display has it.
    static let uncoveredRecheckDelay: TimeInterval = 1

    /// The macOS password and login prompts, which draw above the veil and need the keyboard.
    static let systemPromptBundleIDs: Set<String> = [
        "com.apple.SecurityAgent", "com.apple.loginwindow", "com.apple.LocalAuthentication.UIAgent",
    ]

    /// The gate that holds stray keys, registered by the hosted card.
    weak var keyGate: MeetingNowEscapeMonitor.KeyGate?
    /// Runs when an app alert opened over the veil. The veil draws above the alert and an alert
    /// blocks every other window, so neither could be answered until the veil steps aside.
    var onAlert: (() -> Void)?
    /// Runs each time the veil looked where the keyboard is, because a window may have moved.
    var onKeyboardCheck: (() -> Void)?
    private var outsideClick: VeilOutsideClick?
    private var clickMonitor: Any?
    private let focusWorker = LiveDictationAXWorker()
    private var reclaimPending = false
    private var recheckPending = false

    static var activeDisplay: NSScreen? {
        NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
    }

    /// The panel production presents: the whole active display hosting the live overlay content,
    /// refitted when the display configuration changes.
    convenience init(screen: NSScreen, appState: AppState, controller: TranscriberController) {
        self.init(frame: screen.frame,
                  content: MeetingDisplayContent(appState: appState, controller: controller))
        NotificationCenter.default.addObserver(self, selector: #selector(refit),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    /// The panel at an explicit frame. Tests and renders draw the veil at a fixture size through
    /// the same window class production presents, so the key routing and the narrow card are
    /// exercised on the real path.
    init(frame: CGRect, content: some View) {
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        setFrame(frame, display: false)
        // Only a floating panel of an inactive app can become key, which is how the veil takes
        // the keyboard without activating the app.
        isFloatingPanel = true
        level = Self.veilLevel
        collectionBehavior = Self.veilBehavior
        hidesOnDeactivate = false
        hasShadow = false
        isReleasedWhenClosed = false
        // A window that calls itself opaque hides the desktop from the blur of the ground.
        isOpaque = false
        backgroundColor = .clear
        let host = NSHostingView(rootView: content)
        host.sizingOptions = []
        contentView = host
        // An app can come forward while a menu of the veil holds the keyboard, and a system
        // prompt gives it to the next app when it closes. Neither resigns the veil's own key.
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(applicationActivated),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }

    /// Mouse presses in other apps are the one sign, without any permission, that the keyboard went
    /// to the desktop or to a floating window. The veil listens only while it is up.
    override func makeKeyAndOrderFront(_ sender: Any?) {
        super.makeKeyAndOrderFront(sender)
        guard clickMonitor == nil else { return }
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            let point = NSEvent.mouseLocation
            MainActor.assumeIsolated { self?.noteOutsideClick(VeilKeyboardReader.click(at: point)) }
        }
    }

    override func orderOut(_ sender: Any?) {
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
        outsideClick = nil
        super.orderOut(sender)
    }

    override func becomeKey() {
        super.becomeKey()
        outsideClick = nil
    }

    func noteOutsideClick(_ reading: VeilClickReading) {
        if case .replaces(let click) = reading { outsideClick = click }
        scheduleReclaim()
    }

    /// An app switch moves the keyboard away from where the last click put it, unless the click
    /// itself brought that app forward.
    @objc func applicationActivated(_ notification: Notification) {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if app?.processIdentifier != outsideClick?.app { outsideClick = nil }
        scheduleReclaim()
    }

    override func resignKey() {
        super.resignKey()
        scheduleReclaim()
    }

    private func scheduleReclaim() {
        guard !reclaimPending else { return }
        reclaimPending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.reclaimDelay) { [weak self] in
            self?.reclaimPending = false
            self?.reclaimKeyboard()
        }
    }

    private func reclaimKeyboard() {
        if isVisible, contentView != nil, alertIsRunning {
            onAlert?()
            return
        }
        guard mayReclaim else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            let window = await self.keyboardWindowFrame(after: self.outsideClick)
            // The veil may have closed or taken the keyboard while another app answered.
            if self.mayReclaim { self.settleKeyboard(at: window) }
        }
    }

    private var mayReclaim: Bool {
        Self.reclaims(isPresented: isVisible && contentView != nil, isKey: isKeyWindow,
                      menuIsOpen: childWindows?.contains { $0.isVisible } == true,
                      alertIsRunning: alertIsRunning,
                      frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
    }

    private func settleKeyboard(at window: CGRect?) {
        onKeyboardCheck?()
        guard !Self.covers(window, veil: frame) else {
            keyGate?.waitForTab()
            makeKey()
            return
        }
        // This wait has its own mark, so an app switch in between is still handled at once.
        guard !recheckPending else { return }
        recheckPending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.uncoveredRecheckDelay) { [weak self] in
            self?.recheckPending = false
            self?.reclaimKeyboard()
        }
    }

    /// Whether the veil may take the keyboard back. Its own open menu, an app alert and a system
    /// prompt keep it.
    static func reclaims(isPresented: Bool, isKey: Bool, menuIsOpen: Bool, alertIsRunning: Bool,
                         frontmostBundleID: String?) -> Bool {
        isPresented && !isKey && !menuIsOpen && !alertIsRunning
            && !systemPromptBundleIDs.contains(frontmostBundleID ?? "")
    }

    /// Whether the veil hides a window, judged by the window's middle, so one that straddles two
    /// displays belongs to the display that shows most of it. An unknown window counts as hidden.
    static func covers(_ window: CGRect?, veil: CGRect) -> Bool {
        guard let window else { return true }
        return veil.contains(CGPoint(x: window.midX, y: window.midY))
    }

    var alertIsRunning: Bool { NSApplication.shared.modalWindow != nil }

    /// The frame of the window that most likely has the keyboard: this app's key window, or else
    /// the best sign another app gives.
    func keyboardWindowFrame(after click: VeilOutsideClick?) async -> CGRect? {
        if let own = NSApplication.shared.keyWindow, own !== self { return own.frame }
        let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let focus = await VeilKeyboardReader.focus(front: front, worker: focusWorker)
        return VeilKeyboardRule.frame(focus: focus, click: click, front: front,
                                      windows: VeilKeyboardReader.windows(), veil: frame)
    }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    @objc private func refit() {
        if let display = screen ?? Self.activeDisplay { setFrame(display.frame, display: true) }
    }
}

struct MeetingDisplayContent: View {
    let appState: AppState
    weak var controller: TranscriberController?
    var blocked: Bool?
    var previewOptions = false
    var previewKeyboardHint = false
    var previewMode: MeetingCaptureMode?
    @State private var microphoneDenied = Self.readsMicrophoneDenied()

    /// How often an open card looks whether access came back.
    private static let accessCheck = Duration.seconds(1)

    private static func readsMicrophoneDenied() -> Bool {
        let access = AVCaptureDevice.authorizationStatus(for: .audio)
        return access == .denied || access == .restricted
    }

    var body: some View {
        if let candidate = appState.meetingNowOverlay {
            MeetingNowOverlay(
                candidate: candidate,
                defaultAction: appState.config.meetingJoinDefaultAction,
                captureMode: previewMode ?? MeetingCaptureModeControl.eventMode(
                    choices: appState.eventCaptureModes,
                    eventID: MeetingCaptureModeControl.choiceKey(for: candidate.event),
                    hasMeetingLink: candidate.event.meetingURL != nil,
                    fallback: appState.config.meetingCaptureModeDefault
                ),
                microphoneBlocked: blocked ?? microphoneDenied,
                previewOptions: previewOptions,
                previewKeyboardHint: previewKeyboardHint,
                onReview: {
                    controller?.dismissMeetingNowOverlay()
                    FeaturePermission.microphone.openSettings()
                },
                onAction: { action in controller?.meetingNowOverlayDidAct(action) },
                onSelectCaptureMode: { mode in
                    controller?.setCaptureMode(
                        mode,
                        forEventID: MeetingCaptureModeControl.choiceKey(for: candidate.event)
                    )
                },
                onDismiss: { controller?.dismissMeetingNowOverlay() },
                onSnooze: { controller?.snoozeMeetingNowOverlay() }
            )
            .id(candidate.occurrenceKey)
            .onAppear {
                guard blocked == nil else { return }
                microphoneDenied = Self.readsMicrophoneDenied()
            }
            // macOS sends no notice when the person turns access on in System Settings, so a
            // blocked card looks again until it may record.
            .task(id: microphoneDenied) {
                guard blocked == nil else { return }
                while microphoneDenied, !Task.isCancelled {
                    try? await Task.sleep(for: Self.accessCheck)
                    guard !Task.isCancelled else { return }
                    microphoneDenied = Self.readsMicrophoneDenied()
                }
            }
        }
    }
}
