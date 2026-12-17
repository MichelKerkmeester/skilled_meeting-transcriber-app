// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import MuesliCore
import SwiftUI

// MARK: - 2. CAPABILITIES
enum MeetingNowCapabilities {
    /// The capture mode hook is present in this tree, so the overlay can offer the Live meeting
    /// and In person switch beside its actions. Without the hook the flag hides the switch.
    static let hasCaptureModeSwitch = true
}

// MARK: - 3. FROZEN COUNTDOWN MOMENT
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

// MARK: - 4. ESCAPE MONITOR
/// A local key monitor sees every key event in the app, so it only consumes Escape when the
/// event belongs to the window that hosts the overlay. Escape in Settings or a floating panel
/// keeps its own meaning there.
private struct MeetingNowEscapeMonitor: NSViewRepresentable {
    let onEscape: () -> Void

    final class Coordinator {
        var monitor: Any?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        let onEscape = onEscape
        context.coordinator.monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak view] event in
            guard MeetingNowLogic.consumesEscape(
                keyCode: event.keyCode,
                eventWindowNumber: event.window?.windowNumber,
                hostWindowNumber: view?.window?.windowNumber
            ) else { return event }
            onEscape()
            return nil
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

// MARK: - 5. COUNTDOWN
/// The countdown lives in its own leaf so the dashboard list and the sidebar never invalidate
/// when the label ticks once a second.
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
            .font(MuesliTheme.headline())
            .monospacedDigit()
            .foregroundStyle(MuesliTheme.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

// MARK: - 6. OVERLAY
/// The full-window Meeting Now surface. An opaque field covers the dashboard content, the
/// sidebar and the bottom edge, so the meeting card is the only thing in the window. The rest
/// of the Mac stays usable.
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
                .fill(MuesliTheme.backgroundDeep)
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
                .ignoresSafeArea()
            card
                .frame(maxWidth: MuesliTheme.readingWidth)
                .padding(MuesliTheme.spacing24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MeetingNowEscapeMonitor(onEscape: onDismiss))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onAppear {
            isTitleFocused = true
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing20) {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                Text(candidate.phase == .before ? "Starting soon" : "Meeting now")
                    .font(MuesliTheme.sectionHeading())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .accessibilityAddTraits(.isHeader)
                Text(candidate.event.title)
                    .font(MuesliTheme.title1())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(3)
                    .truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: true)
                    .help(candidate.event.title)
                    .accessibilityLabel(candidate.event.title)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
            }
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                timeLine
                MeetingNowCountdownText(
                    startDate: candidate.event.startDate,
                    endDate: candidate.event.endDate,
                    frozenNow: frozenNow
                )
                if candidate.peopleLine != nil || candidate.otherMeetingCount > 0 {
                    VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                        if let people = candidate.peopleLine {
                            Text(people)
                                .font(MuesliTheme.body())
                                .foregroundStyle(MuesliTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if candidate.otherMeetingCount > 0 {
                            Text(candidate.otherMeetingCount == 1 ? "1 other meeting now" : "\(candidate.otherMeetingCount) other meetings now")
                                .font(MuesliTheme.caption())
                                .foregroundStyle(MuesliTheme.textTertiary)
                        }
                    }
                }
            }
            actions
        }
        .padding(MuesliTheme.spacing32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    /// The start and end time, with the platform the join action opens when the link names one.
    private var timeLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing8) {
            Text(MeetingNowLogic.timeRangeLabel(startDate: candidate.event.startDate, endDate: candidate.event.endDate))
                .font(MuesliTheme.body())
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textSecondary)
            if let platformName {
                Text(platformName)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityLabel("On \(platformName)")
            }
        }
    }

    /// Three layouts, widest first: everything in one row; the split button on its own row with
    /// the capture switch, Snooze and Dismiss under it; then every control on its own row.
    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
                splitPrimaryButton
                captureControl
                snoozeButton
                dismissButton(leadingAligned: false)
            }
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                splitPrimaryButton
                HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
                    captureControl
                    snoozeButton
                    dismissButton(leadingAligned: false)
                }
            }
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                splitPrimaryButton
                captureControl
                snoozeButton
                dismissButton(leadingAligned: true)
            }
        }
        .padding(.top, MuesliTheme.spacing4)
    }

    /// The Live meeting and In person switch, named so a first-time viewer sees that it sets how
    /// the recording captures. The switch carries its own accessibility label.
    @ViewBuilder
    private var captureControl: some View {
        if let captureMode, showsCaptureModeSwitch {
            HStack(alignment: .center, spacing: MuesliTheme.spacing6) {
                Text("Capture")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .accessibilityHidden(true)
                MeetingCaptureModeSwitch(
                    mode: captureMode,
                    size: .compact,
                    notice: captureModeNotice,
                    onSelect: onSelectCaptureMode
                )
            }
            .fixedSize()
        }
    }

    /// One accent shape with two halves: the primary action and, when alternatives exist, the
    /// chevron menu, split by a hairline. It follows the Resume split in the meeting header.
    private var splitPrimaryButton: some View {
        HStack(spacing: 0) {
            Button {
                onAction(primaryAction)
            } label: {
                HStack(spacing: MuesliTheme.spacing6) {
                    Image(systemName: primaryAction.symbolName)
                        .font(.system(size: MuesliTheme.iconMedium, weight: .semibold))
                    Text(primaryAction.buttonLabel)
                        .font(MuesliTheme.headline())
                }
                .padding(.horizontal, MuesliTheme.spacing16)
                .frame(minHeight: MuesliTheme.controlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.primary, shape: .rounded(0)))
            .accessibilityLabel(primaryAction.buttonLabel)
            if !alternatives.isEmpty {
                Rectangle()
                    .fill(MuesliTheme.onAccent.opacity(MuesliTheme.opacityLight))
                    .frame(width: MuesliTheme.hairline, height: MuesliTheme.controlHeight)
                    .accessibilityHidden(true)
                Menu {
                    ForEach(alternatives, id: \.self) { action in
                        Button {
                            onAction(action)
                        } label: {
                            Label(action.buttonLabel, systemImage: action.symbolName)
                        }
                    }
                } label: {
                    MuesliTheme.menuLabelSymbol("chevron.down")
                        .font(.system(size: MuesliTheme.iconSmall, weight: .semibold))
                        .foregroundStyle(MuesliTheme.onAccent)
                        .padding(.horizontal, MuesliTheme.spacing8)
                        .frame(minHeight: MuesliTheme.controlHeight)
                        .background(MuesliTheme.accent)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize(horizontal: true, vertical: false)
                .help("More meeting actions")
                .accessibilityLabel("More meeting actions")
            }
        }
        .background(MuesliTheme.accent)
        .fixedSize()
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
    }

    private var snoozeButton: some View {
        Button(action: onSnooze) {
            Text("Snooze 1 min")
                .font(MuesliTheme.callout())
                .padding(.horizontal, MuesliTheme.spacing12)
                .frame(minHeight: MuesliTheme.controlHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.secondary, shape: .rounded(MuesliTheme.cornerMedium)))
        .fixedSize()
        .accessibilityLabel("Snooze for 1 minute")
    }

    /// Dismiss has no resting fill, so on its own row its text starts at the card's left edge
    /// to line up with the bordered buttons above it.
    private func dismissButton(leadingAligned: Bool) -> some View {
        Button(action: onDismiss) {
            HStack(spacing: MuesliTheme.spacing6) {
                Text("Dismiss")
                    .font(MuesliTheme.callout())
                MuesliShortcutHint(shortcut: .escape)
            }
            .padding(.leading, leadingAligned ? 0 : MuesliTheme.spacing12)
            .padding(.trailing, MuesliTheme.spacing12)
            .frame(minHeight: MuesliTheme.controlHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet, shape: .rounded(MuesliTheme.cornerMedium)))
        .foregroundStyle(MuesliTheme.textSecondary)
        .fixedSize()
        .accessibilityLabel("Dismiss")
    }
}
