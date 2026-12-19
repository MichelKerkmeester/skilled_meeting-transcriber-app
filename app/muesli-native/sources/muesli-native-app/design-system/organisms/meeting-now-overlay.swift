// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The approved Meeting now card: one stable status line with the time range on the right, the
// 24 point title, the platform row, the attendee stack and names, then the named Capture block
// and its source explanation above the action group. The capture choice always sits above the
// join decision and the action slots never move across the start boundary.
import AppKit
import MuesliCore
import SwiftUI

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

    private var hasLink: Bool {
        MeetingNowLogic.hasMeetingLink(for: candidate)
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
                .frame(width: MeetingNowMetrics.cardWidth)
                .padding(MeetingNowMetrics.outerClearance)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MeetingNowEscapeMonitor(
            panelIsOpen: { MuesliMenuPanelHost.shared.isOpen },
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
            MuesliMenuPanelHost.shared.close(notify: true)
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
                .fill(MuesliTheme.backgroundRaised)
        }
        .overlay {
            RoundedRectangle(cornerRadius: MeetingNowMetrics.cornerRadius)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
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
            MuesliDivider()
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
    /// when there is no link, and the time range at the right. The old repeated heading and
    /// separate countdown are gone.
    private var statusRow: some View {
        HStack(spacing: MuesliTheme.spacing6) {
            MuesliStoredIcon(symbol: "clock", size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityHidden(true)
            MeetingNowStatusClock(candidate: candidate, frozenNow: frozenNow)
            if let badge = MeetingNowLogic.noLinkBadge(for: candidate) {
                Text(badge)
                    .font(MuesliTheme.captionMedium())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: MuesliTheme.spacing8)
            Text(MeetingNowLogic.timeRangeLabel(startDate: candidate.event.startDate, endDate: candidate.event.endDate))
                .font(MuesliTheme.body())
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
        }
        .frame(height: MeetingNowMetrics.statusRowHeight)
    }

    private var titleBlock: some View {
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

    private func platformRow(_ name: String) -> some View {
        HStack(spacing: MuesliTheme.spacing6) {
            MuesliStoredIcon(symbol: "video", size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityHidden(true)
            Text(name)
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityLabel("On \(name)")
        }
    }

    private var peopleBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
            if let people = candidate.peopleLine {
                HStack(spacing: MuesliTheme.spacing8) {
                    attendeeStack
                    Text(people)
                        .font(MuesliTheme.body())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if candidate.otherMeetingCount > 0 {
                Text(candidate.otherMeetingCount == 1 ? "1 other meeting now" : "\(candidate.otherMeetingCount) other meetings now")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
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
                MuesliAvatar(name: name, size: MeetingNowMetrics.avatarSize, fontSize: MeetingNowMetrics.avatarFontSize)
                    .overlay {
                        Circle().strokeBorder(MuesliTheme.backgroundRaised, lineWidth: 1)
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
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
                Text("Capture")
                    .font(MuesliTheme.headline())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .accessibilityHidden(true)
                Spacer(minLength: MuesliTheme.spacing8)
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
            HStack(spacing: MuesliTheme.spacing6) {
                MuesliStoredIcon(symbol: "mic", size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .accessibilityHidden(true)
                Text(MeetingNowLogic.sourceExplanation(for: candidate, captureMode: captureMode))
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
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
            .font(MuesliTheme.body())
            .monospacedDigit()
            .foregroundStyle(MuesliTheme.textSecondary)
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
