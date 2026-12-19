// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Supporting views of the Meeting now overlay: the capability flag, the frozen countdown
// moment, the window-local Escape monitor and the action group that wraps by measured width.
// The approved card itself is `MeetingNowOverlay` in the design system.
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
struct MeetingNowEscapeMonitor: NSViewRepresentable {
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
/// The status label lives in its own leaf so the dashboard list and the sidebar never invalidate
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

// MARK: - 6. ACTION GROUP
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
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
                splitPrimaryButton
                snoozeButton
                dismissButton(leadingAligned: false)
            }
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                splitPrimaryButton
                HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
                    snoozeButton
                    dismissButton(leadingAligned: false)
                }
            }
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                splitPrimaryButton
                snoozeButton
                dismissButton(leadingAligned: true)
            }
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
                    MuesliStoredIcon(symbol: primaryAction.symbolName, size: MuesliTheme.glyphMedium)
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
                MuesliMenuTrigger(itemID: "meeting-now.alternatives", title: "More meeting actions",
                                  sections: [MuesliActionSection(id: "join-alternatives", actions: alternatives.map { action in
                                      MuesliAction(id: "alternative-\(action.buttonLabel)", title: action.buttonLabel,
                                                   symbol: action.symbolName) { onAction(action) }
                                  })],
                                  keepsSectionTitles: true, help: "More meeting actions", variant: .list) {
                    MuesliTheme.menuLabelSymbol("chevron.down", ink: MuesliTheme.onAccent)
                        .foregroundStyle(MuesliTheme.onAccent)
                        .padding(.horizontal, MuesliTheme.spacing8)
                        .frame(minHeight: MuesliTheme.controlHeight)
                        .background(MuesliTheme.accent)
                        .contentShape(Rectangle())
                }
                .fixedSize(horizontal: true, vertical: false)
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
