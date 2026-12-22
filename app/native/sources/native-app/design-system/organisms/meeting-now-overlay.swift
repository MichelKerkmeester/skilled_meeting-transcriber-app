// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The approved Meeting now card and its behaviour model: one stable status line with the time
// range on the right, the 24 point title, the platform row, the attendee stack and names, then
// the named Capture block and its source explanation above the action group. The capture choice
// always sits above the join decision and the action slots never move across the start boundary.
import AppKit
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
        return remaining > 0 ? "\(joined) + \(remaining) more" : joined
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
            otherMeetingCount: ordered.count - 1
        )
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

    /// "No meeting link", shown beside the time on an event that has no join link.
    static let noLinkLabel = "No meeting link"

    /// Whether the event carries a join link. Without one the overlay draws the no-link variant.
    static func hasMeetingLink(for candidate: MeetingNowCandidate) -> Bool {
        candidate.event.meetingURL != nil
    }

    /// The input sources the selected mode records, written under the named capture switch.
    static func sourceExplanation(for candidate: MeetingNowCandidate, captureMode: MeetingCaptureMode?) -> String {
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

    // MARK: - 7. ACTION WRAPPING AND STABLE SLOTS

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

    /// Which row each action lands on when the available width cannot hold them all. Actions
    /// keep their order and wrap by measured width, so no action is squeezed or scrolled.
    static func actionRows(availableWidth: CGFloat, widths: [CGFloat], spacing: CGFloat) -> [[Int]] {
        var rows: [[Int]] = []
        var current: [Int] = []
        var used: CGFloat = 0
        for (index, width) in widths.enumerated() {
            let needed = current.isEmpty ? width : width + spacing
            if !current.isEmpty && used + needed > availableWidth {
                rows.append(current)
                current = [index]
                used = width
            } else {
                current.append(index)
                used += needed
            }
        }
        if !current.isEmpty { rows.append(current) }
        return rows
    }

    // MARK: - 8. ESCAPE LAYERING AND ANNOUNCEMENTS

    enum EscapeOutcome: Equatable, Sendable {
        case closePanel
        case dismissOverlay
        case passThrough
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

    /// The text to announce for a status line, or nil when the line has not changed, so a
    /// once-a-second tick never repeats the same announcement.
    static func announcement(previous: String?, current: String) -> String? {
        previous == current ? nil : current
    }
}

/// The geometry of the approved Meeting board: a 472 point raised card with a 28 point inset,
/// a 20 point corner radius and 24 points of outer clearance, inside a 520 point minimum window.
enum MeetingNowMetrics {
    static let cardWidth: CGFloat = 472
    static let inset: CGFloat = 28
    static let cornerRadius: CGFloat = 20
    static let outerClearance: CGFloat = 24
    static let minimumWindowWidth: CGFloat = 520
    static let avatarSize: CGFloat = 22
    static let avatarFontSize: CGFloat = 8
    static let avatarOverlap: CGFloat = 6
    static let dividerBlockSpacing: CGFloat = 20
    static let gap8: CGFloat = 8
    static let gap12: CGFloat = 12
    static let gap20: CGFloat = 20
    static let statusRowHeight: CGFloat = 18
    static let peopleRowHeight: CGFloat = 22
    static let captureBlockHeight: CGFloat = 52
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
}

// MARK: - 11. ESCAPE MONITOR
/// A local key monitor sees every key event in the app, so it only consumes Escape when the
/// event belongs to the window that hosts the overlay. Escape in Settings or a floating panel
/// keeps its own meaning there.
struct MeetingNowEscapeMonitor: NSViewRepresentable {
    let panelIsOpen: () -> Bool
    let onEscape: (MeetingNowLogic.EscapeOutcome) -> Void

    final class Coordinator {
        var monitor: Any?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        let panelIsOpen = panelIsOpen
        let onEscape = onEscape
        context.coordinator.monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak view] event in
            guard let view else { return event }
            let outcome = MainActor.assumeIsolated {
                MeetingNowLogic.escapeOutcome(
                    keyCode: event.keyCode,
                    eventWindowNumber: event.window?.windowNumber,
                    hostWindowNumber: view.window?.windowNumber,
                    panelOpen: panelIsOpen()
                )
            }
            switch outcome {
            case .passThrough:
                return event
            case .closePanel, .dismissOverlay:
                onEscape(outcome)
                return nil
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        if let monitor = coordinator.monitor {
            NSEvent.removeMonitor(monitor)
            coordinator.monitor = nil
        }
    }
}

// MARK: - 12. ACTION GROUP
/// The Join split action, Snooze 1 min and Dismiss with its Escape cap, grouped together and
/// wrapped by measured width. Every action is a visible native button, and the split chevron
/// opens the app's Menu panel only when the event has a link and alternative join actions.
struct MeetingNowActionGroup: View {
    let primaryAction: MeetingJoinDefaultAction
    let alternatives: [MeetingJoinDefaultAction]
    let onAction: (MeetingJoinDefaultAction) -> Void
    let onSnooze: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        MeetingNowActionRowsLayout(spacing: TranscriberTheme.spacing8, rowSpacing: TranscriberTheme.spacing12) {
            splitPrimaryButton
            snoozeButton
            dismissButton
        }
    }

    /// One accent shape with two halves: the primary action and, when alternatives exist, the
    /// chevron menu, split by a hairline. It follows the Resume split in the meeting header.
    private var splitPrimaryButton: some View {
        HStack(spacing: 0) {
            Button {
                onAction(primaryAction)
            } label: {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberStoredIcon(symbol: primaryAction.symbolName, size: TranscriberTheme.glyphMedium)
                    Text(primaryAction.buttonLabel)
                        .font(TranscriberTheme.headline())
                }
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(minHeight: TranscriberTheme.controlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.primary, shape: .rounded(0)))
            .accessibilityLabel(primaryAction.buttonLabel)
            if !alternatives.isEmpty {
                Rectangle()
                    .fill(TranscriberTheme.onAccent.opacity(TranscriberTheme.opacityLight))
                    .frame(width: TranscriberTheme.hairline, height: TranscriberTheme.controlHeight)
                    .accessibilityHidden(true)
                TranscriberMenuTrigger(itemID: "meeting-now.alternatives", title: "More meeting actions",
                                  sections: [TranscriberActionSection(id: "join-alternatives", actions: alternatives.map { action in
                                      TranscriberAction(id: "alternative-\(action.buttonLabel)", title: action.buttonLabel,
                                                   symbol: action.symbolName) { onAction(action) }
                                  })],
                                  keepsSectionTitles: true, help: "More meeting actions", variant: .list) {
                    TranscriberTheme.menuLabelSymbol("chevron.down", ink: TranscriberTheme.onAccent)
                        .foregroundStyle(TranscriberTheme.onAccent)
                        .padding(.horizontal, TranscriberTheme.spacing6)
                        .frame(minHeight: TranscriberTheme.controlHeight)
                        .background(TranscriberTheme.accent)
                        .contentShape(Rectangle())
                }
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityLabel("More meeting actions")
            }
        }
        .background(TranscriberTheme.accent)
        .fixedSize()
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }

    private var snoozeButton: some View {
        Button(action: onSnooze) {
            Text("Snooze 1 min")
                .font(TranscriberTheme.callout())
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(minHeight: TranscriberTheme.controlHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.secondary, shape: .rounded(TranscriberTheme.cornerMedium)))
        .fixedSize()
        .accessibilityLabel("Snooze for 1 minute")
    }

    /// Dismiss has no resting fill, so its label carries the same inset as the bordered actions.
    private var dismissButton: some View {
        Button(action: onDismiss) {
            HStack(spacing: TranscriberTheme.spacing6) {
                Text("Dismiss")
                    .font(TranscriberTheme.callout())
                TranscriberShortcutHint(shortcut: .escape)
            }
            .padding(.leading, TranscriberTheme.spacing8)
            .padding(.trailing, TranscriberTheme.spacing8)
            .frame(minHeight: TranscriberTheme.controlHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerMedium)))
        .foregroundStyle(TranscriberTheme.textSecondary)
        .fixedSize()
        .accessibilityLabel("Dismiss")
    }
}

/// Places the action buttons in rows by measured width through the same wrapping rule the
/// overlay logic model tests, so the rendered grouping and the model can never drift apart.
private struct MeetingNowActionRowsLayout: Layout {
    let spacing: CGFloat
    let rowSpacing: CGFloat

    struct Cache {
        var sizes: [CGSize] = []
        var rows: [[Int]] = []
    }

    func makeCache(subviews: Subviews) -> Cache { Cache() }

    private func measure(proposalWidth: CGFloat?, subviews: Subviews, spacing: CGFloat) -> (sizes: [CGSize], rows: [[Int]]) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let rows = MeetingNowLogic.actionRows(
            availableWidth: proposalWidth ?? .infinity,
            widths: sizes.map(\.width),
            spacing: spacing
        )
        return (sizes, rows)
    }

    private func rowWidth(_ row: [Int], sizes: [CGSize]) -> CGFloat {
        let items = row.reduce(CGFloat.zero) { $0 + sizes[$1].width }
        return items + CGFloat(max(0, row.count - 1)) * spacing
    }

    private func rowHeight(_ row: [Int], sizes: [CGSize]) -> CGFloat {
        row.map { sizes[$0].height }.max() ?? 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let (sizes, rows) = measure(proposalWidth: proposal.width, subviews: subviews, spacing: spacing)
        cache.sizes = sizes
        cache.rows = rows
        let width = rows.map { rowWidth($0, sizes: sizes) }.max() ?? 0
        let height = rows.map { rowHeight($0, sizes: sizes) }.reduce(CGFloat.zero, +)
            + CGFloat(max(0, rows.count - 1)) * rowSpacing
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let sizes = cache.sizes.isEmpty ? subviews.map { $0.sizeThatFits(.unspecified) } : cache.sizes
        let rows = cache.rows.isEmpty
            ? MeetingNowLogic.actionRows(availableWidth: proposal.width ?? bounds.width,
                                         widths: sizes.map(\.width), spacing: spacing)
            : cache.rows
        var y = bounds.minY
        for row in rows {
            let height = rowHeight(row, sizes: sizes)
            var x = bounds.minX
            for index in row {
                let size = sizes[index]
                subviews[index].place(
                    at: CGPoint(x: x, y: y + (height - size.height) / 2),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(size)
                )
                x += size.width + spacing
            }
            y += height + rowSpacing
        }
    }
}

struct MeetingNowOverlay: View {
    let candidate: MeetingNowCandidate
    let defaultAction: MeetingJoinDefaultAction
    let captureMode: MeetingCaptureMode?
    var captureModeNotice: String? = nil
    var showsCaptureModeSwitch: Bool = MeetingNowCapabilities.hasCaptureModeSwitch
    let onAction: (MeetingJoinDefaultAction) -> Void
    let onSelectCaptureMode: (MeetingCaptureMode) -> Void
    let onDismiss: () -> Void
    let onSnooze: () -> Void

    @Environment(\.meetingNowFrozenNow) private var frozenNow
    // Only VoiceOver focus moves in on appear. The overlay can reveal while the person types in
    // another app, so keyboard focus never lands on an action that joins or records.
    @AccessibilityFocusState private var isTitleFocused: Bool

    private var primaryAction: MeetingJoinDefaultAction {
        candidate.primaryAction(for: defaultAction)
    }

    private var alternatives: [MeetingJoinDefaultAction] {
        candidate.alternativeActions(for: defaultAction)
    }

    private var platformName: String? {
        MeetingNowLogic.platformName(for: candidate.event.meetingURL)
    }

    var body: some View {
        ZStack {
            Rectangle()
                .fill(TranscriberTheme.backgroundDeep)
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
                .ignoresSafeArea()
            card
                .frame(width: MeetingNowMetrics.cardWidth)
                .padding(MeetingNowMetrics.outerClearance)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MeetingNowEscapeMonitor(
            panelIsOpen: { TranscriberMenuPanelHost.shared.isOpen },
            onEscape: handleEscape
        ))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onAppear {
            isTitleFocused = true
        }
    }

    /// Escape closes an open action panel first, then dismisses only the overlay window.
    private func handleEscape(_ outcome: MeetingNowLogic.EscapeOutcome) {
        switch outcome {
        case .closePanel:
            TranscriberMenuPanelHost.shared.close(notify: true)
        case .dismissOverlay:
            onDismiss()
        case .passThrough:
            break
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(MeetingNowLogic.blockOrder, id: \.self) { block in
                cardBlock(block)
            }
        }
        .padding(MeetingNowMetrics.inset)
        .frame(width: MeetingNowMetrics.cardWidth, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: MeetingNowMetrics.cornerRadius)
                .fill(TranscriberTheme.backgroundRaised)
        }
        .overlay {
            RoundedRectangle(cornerRadius: MeetingNowMetrics.cornerRadius)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    /// Draws one block of the single ordered card layout, so the visual order and the tested
    /// block order can never drift apart.
    @ViewBuilder
    private func cardBlock(_ block: MeetingNowLogic.OverlayBlock) -> some View {
        switch block {
        case .status:
            statusRow
        case .title:
            titleBlock
                .padding(.top, MeetingNowMetrics.gap12)
        case .platform:
            if MeetingNowLogic.showsPlatformRow(for: candidate), let platformName {
                platformRow(platformName)
                    .padding(.top, MeetingNowMetrics.gap8)
            }
        case .attendees:
            if candidate.peopleLine != nil || candidate.otherMeetingCount > 0 {
                peopleBlock
                    .padding(.top, MeetingNowMetrics.gap12)
            }
        case .divider:
            TranscriberDivider()
                .padding(.vertical, MeetingNowMetrics.dividerBlockSpacing)
        case .capture:
            if showsCaptureBlock {
                captureBlock
            }
        case .actions:
            MeetingNowActionGroup(
                primaryAction: primaryAction,
                alternatives: alternatives,
                onAction: onAction,
                onSnooze: onSnooze,
                onDismiss: onDismiss
            )
            .padding(.top, MeetingNowMetrics.gap20)
        }
    }

    /// One stable status line: the countdown or elapsed label at the left, the no-link badge
    /// when there is no link, and the time range at the right.
    private var statusRow: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberStoredIcon(symbol: "clock", size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            MeetingNowStatusClock(candidate: candidate, frozenNow: frozenNow)
            if let badge = MeetingNowLogic.noLinkBadge(for: candidate) {
                Text(badge)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            Text(MeetingNowLogic.timeRangeLabel(startDate: candidate.event.startDate, endDate: candidate.event.endDate))
                .font(TranscriberTheme.body())
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
        .frame(height: MeetingNowMetrics.statusRowHeight)
    }

    private var titleBlock: some View {
        Text(candidate.event.title)
            .font(TranscriberTheme.title1())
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
        HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberStoredIcon(symbol: "video", size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            Text(name)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityLabel("On \(name)")
        }
    }

    private var peopleBlock: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            if let people = candidate.peopleLine {
                HStack(spacing: TranscriberTheme.spacing8) {
                    attendeeStack
                    Text(people)
                        .font(TranscriberTheme.body())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if candidate.otherMeetingCount > 0 {
                Text(candidate.otherMeetingCount == 1 ? "1 other meeting now" : "\(candidate.otherMeetingCount) other meetings now")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
        }
    }

    /// Up to three overlapping initials circles, matching the names beside them.
    private var attendeeStack: some View {
        let names = candidate.event.attendees
            .map { $0.displayName.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.contains("@") }
        let shown = Array(names.prefix(3))
        return HStack(spacing: -MeetingNowMetrics.avatarOverlap) {
            ForEach(Array(shown.enumerated()), id: \.offset) { index, name in
                TranscriberAvatar(name: name, size: MeetingNowMetrics.avatarSize, fontSize: MeetingNowMetrics.avatarFontSize)
                    .overlay {
                        Circle().strokeBorder(TranscriberTheme.backgroundRaised, lineWidth: 1)
                    }
                    .zIndex(Double(shown.count - index))
            }
        }
        .accessibilityHidden(true)
        .frame(height: MeetingNowMetrics.peopleRowHeight)
    }

    private var showsCaptureBlock: Bool {
        showsCaptureModeSwitch && captureMode != nil
    }

    /// The named Live meeting and In person switch with its source explanation, always above
    /// the action group so the choice and its consequence precede the join decision.
    private var captureBlock: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                Text("Capture")
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .accessibilityHidden(true)
                Spacer(minLength: TranscriberTheme.spacing8)
                if let captureMode {
                    MeetingCaptureModeSwitch(
                        mode: captureMode,
                        style: .named,
                        modes: MeetingNowLogic.captureModes(for: candidate),
                        notice: captureModeNotice,
                        onSelect: onSelectCaptureMode
                    )
                }
            }
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberStoredIcon(symbol: "mic", size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                Text(MeetingNowLogic.sourceExplanation(for: candidate, captureMode: captureMode))
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(minHeight: MeetingNowMetrics.captureBlockHeight, alignment: .top)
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

    private func label(now: Date) -> some View {
        let text = MeetingNowLogic.statusLine(candidate: candidate, now: now)
        return Text(text)
            .font(TranscriberTheme.body())
            .monospacedDigit()
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
            .onAppear { announce(text) }
            .onChange(of: text) { _, newValue in announce(newValue) }
    }

    private func announce(_ text: String) {
        if let next = MeetingNowLogic.announcement(previous: lastAnnouncement, current: text) {
            AccessibilityNotification.Announcement(next).post()
            lastAnnouncement = next
        }
    }
}
