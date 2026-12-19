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

// MARK: - 5. ACTION GROUP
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
        MeetingNowActionRowsLayout(spacing: MuesliTheme.spacing8, rowSpacing: MuesliTheme.spacing12) {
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
                HStack(spacing: MuesliTheme.spacing6) {
                    MuesliStoredIcon(symbol: primaryAction.symbolName, size: MuesliTheme.glyphMedium)
                    Text(primaryAction.buttonLabel)
                        .font(MuesliTheme.headline())
                }
                .padding(.horizontal, MuesliTheme.spacing12)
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
                        .padding(.horizontal, MuesliTheme.spacing6)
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

    /// Dismiss has no resting fill, so its label carries the same inset as the bordered actions.
    private var dismissButton: some View {
        Button(action: onDismiss) {
            HStack(spacing: MuesliTheme.spacing6) {
                Text("Dismiss")
                    .font(MuesliTheme.callout())
                MuesliShortcutHint(shortcut: .escape)
            }
            .padding(.leading, MuesliTheme.spacing8)
            .padding(.trailing, MuesliTheme.spacing8)
            .frame(minHeight: MuesliTheme.controlHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet, shape: .rounded(MuesliTheme.cornerMedium)))
        .foregroundStyle(MuesliTheme.textSecondary)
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
