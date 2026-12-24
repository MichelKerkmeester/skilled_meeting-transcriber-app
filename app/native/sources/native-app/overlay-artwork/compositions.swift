// ───────────────────────────────────────────────────────────────
// MODULE: Compositions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Compositions/CardParts.swift lines 3-235
// The composition layouts draw on the other Veil composition files:
// Sources/Veil/Compositions/ThemeGrid.swift lines 1-331, ShellLayout.swift lines 4-115,
// EditorialLayout.swift lines 5-191, HorizonLayout.swift lines 5-168, SkyLayout.swift lines 4-73,
// BreathLayout.swift lines 5-85, MissionLayout.swift lines 5-165, NowPlayingLayout.swift lines 4-165,
// PosterLayout.swift lines 5-79, InvitationLayout.swift lines 4-66, ObservatoryLayout.swift lines 4-53,
// ScrollLayout.swift lines 5-99 and GridLayout.swift lines 4-55.
import AppKit
import TranscriberCore
import SwiftUI

/// The overlay card compositions. Classic is our centred card; the named designs keep Veil's
/// arrangements and flows but draw them with the design-system tokens, type ramp and shared
/// controls.
enum OverlayComposition: String, CaseIterable, Identifiable, Sendable {
    case classic
    case shell
    case editorial
    case horizon
    case sky
    case breath
    case mission
    case nowPlaying
    case poster
    case invitation
    case observatory
    case scroll
    case grid

    var id: String { rawValue }

    init(layout: ThemeLayout?) {
        self = layout.flatMap { Self(rawValue: $0.rawValue) } ?? .classic
    }

    var layout: ThemeLayout {
        ThemeLayout(rawValue: rawValue) ?? .classic
    }

    var label: String { layout.label }
}

/// Everything the overlay card draws from: the due meeting, the actions and their callbacks, the
/// platform and capture mode, and the title focus binding VoiceOver moves to on appear.
@MainActor
struct OverlayArtworkContext {
    let candidate: MeetingNowCandidate
    let primaryAction: MeetingJoinDefaultAction
    let alternatives: [MeetingJoinDefaultAction]
    let platformName: String?
    let captureMode: MeetingCaptureMode?
    let captureModeNotice: String?
    let showsCaptureModeSwitch: Bool
    let showsHints: Bool
    let urgency: OverlayUrgency?
    let onAction: (MeetingJoinDefaultAction) -> Void
    let onSelectCaptureMode: (MeetingCaptureMode) -> Void
    let onDismiss: () -> Void
    let onSnooze: () -> Void
    var titleFocus: AccessibilityFocusState<Bool>.Binding? = nil

    var heading: String { candidate.phase == .before ? "Starting soon" : "Meeting now" }
    var title: String { candidate.event.title }
    var timeRange: String {
        MeetingNowLogic.timeRangeLabel(startDate: candidate.event.startDate, endDate: candidate.event.endDate)
    }
    var peopleLine: String? { candidate.peopleLine }
    var otherMeetingCount: Int { candidate.otherMeetingCount }
    var hasLink: Bool { candidate.event.meetingURL != nil }
    var hint: String { hasLink ? "Return to join · Esc to dismiss" : "Esc to dismiss" }
    var startDate: Date { candidate.event.startDate }
    var endDate: Date { candidate.event.endDate }
}

// MARK: - Shared card parts

@MainActor
struct OverlayHeadingText: View {
    let context: OverlayArtworkContext
    var alignment: TextAlignment = .leading

    var body: some View {
        Text(context.heading)
            .font(TranscriberTheme.fixed.sectionHeading())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .multilineTextAlignment(alignment)
            .accessibilityAddTraits(.isHeader)
    }
}

@MainActor
struct OverlayTitleText: View {
    let context: OverlayArtworkContext
    var alignment: TextAlignment = .leading
    var lineLimit = 3
    var usesDisplayFont = false
    var titleFocus: AccessibilityFocusState<Bool>.Binding? = nil

    var body: some View {
        titleView
    }

    @ViewBuilder
    private var titleView: some View {
        let text = Text(context.title)
            .font(usesDisplayFont ? OverlayCompositionMetrics.displayTitle : TranscriberTheme.fixed.title1())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .multilineTextAlignment(alignment)
            .lineLimit(lineLimit)
            .truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: true)
            .help(context.title)
            .accessibilityLabel(context.title)
            .accessibilityAddTraits(.isHeader)
        if let titleFocus {
            text.accessibilityFocused(titleFocus)
        } else {
            text
        }
    }
}

@MainActor
struct OverlayTimeLine: View {
    let context: OverlayArtworkContext

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.fixed.spacing8) {
            Text(context.timeRange)
                .font(TranscriberTheme.fixed.body())
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textSecondary)
            if let platform = context.platformName {
                Text(platform)
                    .font(TranscriberTheme.fixed.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityLabel("On \(platform)")
            }
        }
    }
}

@MainActor
struct OverlayPeopleBlock: View {
    let context: OverlayArtworkContext
    var alignment: HorizontalAlignment = .leading
    var textAlignment: TextAlignment = .leading

    var body: some View {
        if context.peopleLine != nil || context.otherMeetingCount > 0 {
            VStack(alignment: alignment, spacing: TranscriberTheme.fixed.spacing6) {
                if let people = context.peopleLine {
                    Text(people)
                        .font(TranscriberTheme.fixed.body())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .multilineTextAlignment(textAlignment)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if context.otherMeetingCount > 0 {
                    Text(context.otherMeetingCount == 1 ? "1 other meeting now" : "\(context.otherMeetingCount) other meetings now")
                        .font(TranscriberTheme.fixed.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .multilineTextAlignment(textAlignment)
                }
            }
        }
    }
}

@MainActor
struct OverlayDetailLines: View {
    let context: OverlayArtworkContext
    var alignment: TextAlignment = .leading

    var body: some View {
        VStack(alignment: overlayHorizontalAlignment(alignment), spacing: TranscriberTheme.fixed.spacing6) {
            timeLineRow
            if let people = context.peopleLine {
                Text(people)
                    .font(TranscriberTheme.fixed.body())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .multilineTextAlignment(alignment)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if context.otherMeetingCount > 0 {
                Text(context.otherMeetingCount == 1 ? "1 other meeting now" : "\(context.otherMeetingCount) other meetings now")
                    .font(TranscriberTheme.fixed.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .multilineTextAlignment(alignment)
            }
        }
    }

    @ViewBuilder
    private var timeLineRow: some View {
        switch alignment {
        case .center:
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                OverlayTimeLine(context: context)
                Spacer(minLength: 0)
            }
        case .trailing:
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                OverlayTimeLine(context: context)
            }
        default:
            OverlayTimeLine(context: context)
        }
    }
}

@MainActor
struct OverlayHintLine: View {
    let context: OverlayArtworkContext

    var body: some View {
        if context.showsHints {
            Text(context.hint)
                .font(TranscriberTheme.fixed.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
        }
    }
}

/// One accent split action, capture switch, Snooze and Dismiss. The row picks the widest layout
/// that fits: one line, the primary action above the rest, then every control on its own row.
@MainActor
struct OverlayActionRow: View {
    let context: OverlayArtworkContext

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: TranscriberTheme.fixed.spacing12) {
                splitPrimaryButton
                captureControl
                snoozeButton
                dismissButton(leadingAligned: false)
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing12) {
                splitPrimaryButton
                HStack(alignment: .center, spacing: TranscriberTheme.fixed.spacing12) {
                    captureControl
                    snoozeButton
                    dismissButton(leadingAligned: false)
                }
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing8) {
                splitPrimaryButton
                captureControl
                snoozeButton
                dismissButton(leadingAligned: true)
            }
        }
        .padding(.top, TranscriberTheme.fixed.spacing4)
    }

    @ViewBuilder
    private var captureControl: some View {
        if let captureMode = context.captureMode, context.showsCaptureModeSwitch {
            HStack(alignment: .center, spacing: TranscriberTheme.fixed.spacing6) {
                Text("Capture")
                    .font(TranscriberTheme.fixed.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                MeetingCaptureModeSwitch(
                    mode: captureMode,
                    size: .compact,
                    notice: context.captureModeNotice,
                    onSelect: context.onSelectCaptureMode
                )
            }
            .fixedSize()
        }
    }

    private var splitPrimaryButton: some View {
        HStack(spacing: 0) {
            Button {
                context.onAction(context.primaryAction)
            } label: {
                HStack(spacing: TranscriberTheme.fixed.spacing6) {
                    TranscriberStoredIcon(symbol: context.primaryAction.symbolName, size: TranscriberTheme.fixed.glyphMedium)
                    Text(context.primaryAction.buttonLabel)
                        .font(TranscriberTheme.fixed.headline())
                }
                .padding(.horizontal, TranscriberTheme.fixed.spacing16)
                .frame(minHeight: TranscriberTheme.fixed.controlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.primary, shape: .rounded(0)))
            .accessibilityLabel(context.primaryAction.buttonLabel)
            if !context.alternatives.isEmpty {
                Rectangle()
                    .fill(TranscriberTheme.onAccent.opacity(TranscriberTheme.opacityLight))
                    .frame(width: TranscriberTheme.fixed.hairline, height: TranscriberTheme.fixed.controlHeight)
                    .accessibilityHidden(true)
                TranscriberMenuTrigger(itemID: "meeting-now.alternatives", title: "More meeting actions",
                                  sections: [TranscriberActionSection(id: "join-alternatives", actions: context.alternatives.map { action in
                                      TranscriberAction(id: "alternative-\(action.buttonLabel)", title: action.buttonLabel,
                                                   symbol: action.symbolName) { context.onAction(action) }
                                  })],
                                  keepsSectionTitles: true, help: "More meeting actions", variant: .list) {
                    TranscriberTheme.fixed.menuLabelSymbol("chevron.down", ink: TranscriberTheme.onAccent)
                        .foregroundStyle(TranscriberTheme.onAccent)
                        .padding(.horizontal, TranscriberTheme.fixed.spacing8)
                        .frame(minHeight: TranscriberTheme.fixed.controlHeight)
                        .background(TranscriberTheme.accent)
                        .contentShape(Rectangle())
                }
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityLabel("More meeting actions")
            }
        }
        .background(TranscriberTheme.accent)
        .fixedSize()
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerMedium))
    }

    private var snoozeButton: some View {
        Button(action: context.onSnooze) {
            Text("Snooze 1 min")
                .font(TranscriberTheme.fixed.callout())
                .padding(.horizontal, TranscriberTheme.fixed.spacing12)
                .frame(minHeight: TranscriberTheme.fixed.controlHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.secondary, shape: .rounded(TranscriberTheme.fixed.cornerMedium)))
        .fixedSize()
        .accessibilityLabel("Snooze for 1 minute")
    }

    private func dismissButton(leadingAligned: Bool) -> some View {
        Button(action: context.onDismiss) {
            HStack(spacing: TranscriberTheme.fixed.spacing6) {
                Text("Dismiss")
                    .font(TranscriberTheme.fixed.callout())
                TranscriberShortcutHint(shortcut: .escape)
            }
            .padding(.leading, leadingAligned ? 0 : TranscriberTheme.fixed.spacing12)
            .padding(.trailing, TranscriberTheme.fixed.spacing12)
            .frame(minHeight: TranscriberTheme.fixed.controlHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.fixed.cornerMedium)))
        .foregroundStyle(TranscriberTheme.textSecondary)
        .fixedSize()
        .accessibilityLabel("Dismiss")
    }
}

/// A countdown clock in the layout's chosen type, ticking at a quarter second and fixed for
/// renders and tests.
@MainActor
struct OverlayMomentLabel: View {
    let context: OverlayArtworkContext
    var font: Font = TranscriberTheme.fixed.title2()
    var color: Color = TranscriberTheme.textPrimary

    @Environment(\.meetingNowFrozenNow) private var frozenNow

    var body: some View {
        if let frozenNow {
            label(at: frozenNow)
        } else {
            TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
                label(at: timeline.date)
            }
        }
    }

    private func label(at date: Date) -> some View {
        let moment = OverlayMoment(start: context.startDate, now: date, urgency: context.urgency)
        return Text(moment.phase == .go ? "0:00" : moment.clock)
            .font(font)
            .monospacedDigit()
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}

/// Runs a view builder with the current moment every quarter second, or once at a frozen moment.
@MainActor
struct OverlayLiveOverlay<Content: View>: View {
    let context: OverlayArtworkContext
    @ViewBuilder let content: (OverlayMoment, Date) -> Content

    @Environment(\.meetingNowFrozenNow) private var frozenNow

    var body: some View {
        if let frozenNow {
            content(moment(at: frozenNow), frozenNow)
        } else {
            TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
                content(moment(at: timeline.date), timeline.date)
            }
        }
    }

    private func moment(at date: Date) -> OverlayMoment {
        OverlayMoment(start: context.startDate, now: date, urgency: context.urgency)
    }
}

struct OverlayProgressBar: View {
    let fraction: Double
    var width: CGFloat? = nil

    var body: some View {
        Group {
            if let width {
                bar.frame(width: width, height: OverlayCompositionMetrics.progressHeight)
            } else {
                bar.frame(maxWidth: .infinity).frame(height: OverlayCompositionMetrics.progressHeight)
            }
        }
    }

    private var bar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(TranscriberTheme.backgroundHover)
                Capsule()
                    .fill(TranscriberTheme.accent)
                    .frame(width: geometry.size.width * min(max(fraction, 0), 1))
            }
        }
    }
}

// MARK: - Composition view

@MainActor
struct OverlayCompositionView: View {
    let composition: OverlayComposition
    let context: OverlayArtworkContext

    var body: some View {
        Group {
            switch composition {
            case .classic: ClassicOverlayComposition(context: context)
            case .shell: ShellOverlayComposition(context: context)
            case .editorial: EditorialOverlayComposition(context: context)
            case .horizon: HorizonOverlayComposition(context: context)
            case .sky: SkyOverlayComposition(context: context)
            case .breath: BreathOverlayComposition(context: context)
            case .mission: MissionOverlayComposition(context: context)
            case .nowPlaying: NowPlayingOverlayComposition(context: context)
            case .poster: PosterOverlayComposition(context: context)
            case .invitation: InvitationOverlayComposition(context: context)
            case .observatory: ObservatoryOverlayComposition(context: context)
            case .scroll: ScrollOverlayComposition(context: context)
            case .grid: GridOverlayComposition(context: context)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.overlayUrgency, context.urgency)
    }
}

/// The shared centred stack: heading, title, time line, countdown, people and the action row.
@MainActor
struct ClassicOverlayComposition: View {
    let context: OverlayArtworkContext

    @Environment(\.meetingNowFrozenNow) private var frozenNow

    var body: some View {
        TranscriberCard(style: .raised, inset: TranscriberTheme.fixed.spacing32) {
            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing20) {
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing12) {
                    OverlayHeadingText(context: context)
                    OverlayTitleText(context: context, titleFocus: context.titleFocus)
                }
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing12) {
                    OverlayTimeLine(context: context)
                    MeetingNowCountdownText(
                        startDate: context.startDate,
                        endDate: context.endDate,
                        frozenNow: frozenNow
                    )
                    OverlayPeopleBlock(context: context)
                }
                OverlayActionRow(context: context)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: TranscriberTheme.fixed.readingWidth)
        .padding(TranscriberTheme.fixed.spacing24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Designed compositions

/// A terminal session printing the meeting, with a T-minus line and a progress bar that fills
/// toward the start.
@MainActor
struct ShellOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        TranscriberCard(style: .raised, inset: TranscriberTheme.fixed.spacing32) {
            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing12) {
                Text("Last login: this session on transcriber-tty1")
                    .font(OverlayCompositionMetrics.shellLine)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text("$ transcriber next")
                    .font(OverlayCompositionMetrics.shellHeading)
                    .foregroundStyle(TranscriberTheme.accentText)
                Text("  loading calendar ............ ok")
                    .font(OverlayCompositionMetrics.shellLine)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                OverlayTitleText(context: context, lineLimit: 2, titleFocus: context.titleFocus)
                    .padding(.vertical, TranscriberTheme.fixed.spacing16)
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing4) {
                    field("when", context.timeRange)
                    if let people = context.peopleLine { field("with", people) }
                    if let platform = context.platformName { field("on", platform) }
                }
                OverlayLiveOverlay(context: context) { moment, _ in
                    VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing8) {
                        HStack(spacing: TranscriberTheme.fixed.spacing12) {
                            Text(moment.phase == .go ? "connecting" : moment.phase == .late ? "T+\(moment.clock.dropFirst())" : "T-\(moment.clock)")
                                .font(OverlayCompositionMetrics.shellCountdown)
                                .monospacedDigit()
                                .foregroundStyle(moment.phase == .late ? TranscriberTheme.textSecondary : TranscriberTheme.accentText)
                            OverlayProgressBar(fraction: OverlayMomentProgress.fill(for: moment), width: OverlayCompositionMetrics.shellBarWidth)
                        }
                    }
                }
                .padding(.top, TranscriberTheme.fixed.spacing8)
                OverlayActionRow(context: context)
                if context.showsHints {
                    Text("# " + context.hint.lowercased())
                        .font(OverlayCompositionMetrics.shellLine)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .padding(.top, TranscriberTheme.fixed.spacing4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: OverlayCompositionMetrics.shellWidth)
        .padding(.horizontal, OverlayArtworkMetrics.wideInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func field(_ key: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.fixed.spacing8) {
            Text(key)
                .font(OverlayCompositionMetrics.shellLine)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: OverlayCompositionMetrics.shellFieldWidth, alignment: .leading)
            Text(value)
                .font(OverlayCompositionMetrics.shellLine)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
    }
}

/// A printed page: masthead and rules frame a big left-aligned headline, the countdown is written
/// in words, and a red-style accent rule grows over the last minute.
@MainActor
struct EditorialOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            masthead
            Spacer(minLength: TranscriberTheme.fixed.spacing32)
            OverlayLiveOverlay(context: context) { moment, _ in
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing16) {
                    HStack(spacing: TranscriberTheme.fixed.spacing12) {
                        Rectangle()
                            .fill(TranscriberTheme.accent)
                            .frame(width: OverlayCompositionMetrics.spelledRule + OverlayCompositionMetrics.spelledRuleGrowth * moment.level,
                                   height: OverlayCompositionMetrics.ruleThick)
                        Text(OverlaySpelledCountdown.text(for: moment))
                            .font(TranscriberTheme.fixed.title2())
                            .italic()
                            .foregroundStyle(moment.phase == .final || moment.phase == .go ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    }
                    OverlayTitleText(context: context, usesDisplayFont: true, titleFocus: context.titleFocus)
                        .frame(maxWidth: TranscriberTheme.fixed.pageMaxWidth, alignment: .leading)
                }
            }
            Rectangle()
                .fill(TranscriberTheme.textSecondary)
                .frame(height: TranscriberTheme.fixed.hairline)
                .padding(.top, TranscriberTheme.fixed.spacing32)
            HStack(alignment: .bottom, spacing: TranscriberTheme.fixed.spacing32) {
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing12) {
                    fact("Time", context.timeRange)
                    if let people = context.peopleLine { fact("Guests", people) }
                    if let platform = context.platformName { fact("Calendar", platform) }
                }
                Spacer(minLength: TranscriberTheme.fixed.spacing16)
                OverlayActionRow(context: context)
            }
            .padding(.top, TranscriberTheme.fixed.spacing20)
            Spacer(minLength: TranscriberTheme.fixed.spacing24)
            OverlayHintLine(context: context)
        }
        .padding(.horizontal, OverlayArtworkMetrics.wideInset)
        .padding(.vertical, OverlayArtworkMetrics.bottomClearance)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var masthead: some View {
        VStack(spacing: TranscriberTheme.fixed.spacing8) {
            HStack {
                Text(context.startDate.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                Spacer()
                Text("The next meeting")
            }
            .font(TranscriberTheme.fixed.captionMedium())
            .textCase(.uppercase)
            .tracking(OverlayCompositionMetrics.trackingWide)
            .foregroundStyle(TranscriberTheme.textSecondary)
            VStack(spacing: TranscriberTheme.fixed.spacing4) {
                Rectangle().fill(TranscriberTheme.textPrimary).frame(height: OverlayCompositionMetrics.ruleThick)
                Rectangle().fill(TranscriberTheme.surfaceBorder).frame(height: TranscriberTheme.fixed.hairline)
            }
        }
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing4) {
            Text(label)
                .font(TranscriberTheme.fixed.metadata())
                .textCase(.uppercase)
                .tracking(OverlayCompositionMetrics.trackingWide)
                .foregroundStyle(TranscriberTheme.textTertiary)
            Text(value)
                .font(TranscriberTheme.fixed.title2())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
        }
    }
}

/// Countdown digits over the title, sitting above the background so the sun and grid show below.
@MainActor
struct HorizonOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        VStack(spacing: TranscriberTheme.fixed.spacing16) {
            Text("◆  up next  ◆")
                .font(TranscriberTheme.fixed.captionMedium())
                .textCase(.uppercase)
                .tracking(OverlayCompositionMetrics.trackingWider)
                .foregroundStyle(TranscriberTheme.accentText)
            OverlayLiveOverlay(context: context) { moment, _ in
                Text(moment.phase == .go ? "0:00" : moment.clock)
                    .font(OverlayCompositionMetrics.horizonNumber)
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .modifier(OverlayUrgencyGlow(color: TranscriberTheme.accent,
                                                 base: TranscriberTheme.ArtworkTokens.glowRestOpacity,
                                                 radius: TranscriberTheme.ArtworkTokens.glowRadius,
                                                 urgency: context.urgency))
            }
            OverlayTitleText(context: context, alignment: .center, titleFocus: context.titleFocus)
                .frame(maxWidth: TranscriberTheme.fixed.pageWideMaxWidth)
                .modifier(OverlayUrgencyGlow(color: TranscriberTheme.accent,
                                             base: TranscriberTheme.ArtworkTokens.glowRestOpacity * 0.5,
                                             radius: TranscriberTheme.ArtworkTokens.glowRadius,
                                             urgency: context.urgency))
            OverlayDetailLines(context: context, alignment: .center)
            OverlayActionRow(context: context).padding(.top, TranscriberTheme.fixed.spacing8)
            OverlayHintLine(context: context)
        }
        .padding(OverlayArtworkMetrics.wideInset)
        .padding(.bottom, OverlayArtworkMetrics.bottomClearance)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A big title low on the left under open sky, with a small countdown and draining line top-right.
@MainActor
struct SkyOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing16) {
                OverlayLiveOverlay(context: context) { moment, _ in
                    Text(OverlayMomentStatus.caption(for: moment))
                        .font(TranscriberTheme.fixed.captionMedium())
                        .textCase(.uppercase)
                        .tracking(OverlayCompositionMetrics.trackingWider)
                        .foregroundStyle(TranscriberTheme.accentText)
                }
                OverlayTitleText(context: context, alignment: .leading, usesDisplayFont: true, titleFocus: context.titleFocus)
                    .modifier(OverlayUrgencyGlow(color: TranscriberTheme.accent,
                                                 base: TranscriberTheme.ArtworkTokens.glowRestOpacity * 0.6,
                                                 radius: TranscriberTheme.ArtworkTokens.glowRadius,
                                                 urgency: context.urgency))
                    .frame(maxWidth: TranscriberTheme.fixed.pageWideMaxWidth, alignment: .leading)
                OverlayDetailLines(context: context)
                OverlayActionRow(context: context).padding(.top, TranscriberTheme.fixed.spacing8)
                OverlayHintLine(context: context)
            }
            .padding(.horizontal, OverlayArtworkMetrics.wideInset)
            .padding(.bottom, OverlayArtworkMetrics.bottomClearance)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

            VStack(alignment: .trailing, spacing: TranscriberTheme.fixed.spacing8) {
                OverlayLiveOverlay(context: context) { moment, _ in
                    VStack(alignment: .trailing, spacing: TranscriberTheme.fixed.spacing8) {
                        Text(moment.phase == .go ? "now" : moment.clock)
                            .font(TranscriberTheme.fixed.title2())
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textPrimary)
                        OverlayProgressBar(
                            fraction: min(max(moment.remaining / TranscriberTheme.MotionTokens.urgencyWindow, 0), 1),
                            width: OverlayCompositionMetrics.progressWidth
                        )
                        Text(moment.remaining > 0 ? "until start" : "since start")
                            .font(TranscriberTheme.fixed.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
            }
            .padding(.top, OverlayArtworkMetrics.wideInset)
            .padding(.trailing, OverlayArtworkMetrics.wideInset)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
    }
}

/// Very quiet: a ring breathes with the time inside, and the title sits below.
@MainActor
struct BreathOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        VStack(spacing: TranscriberTheme.fixed.spacing20) {
            OverlayLiveOverlay(context: context) { moment, _ in
                OverlayBreathRing(moment: moment)
            }
            .frame(width: OverlayArtworkMetrics.ringDiameter, height: OverlayArtworkMetrics.ringDiameter)
            OverlayTitleText(context: context, alignment: .center, titleFocus: context.titleFocus)
                .frame(maxWidth: TranscriberTheme.fixed.readingWidth)
            OverlayDetailLines(context: context, alignment: .center)
            OverlayActionRow(context: context).padding(.top, TranscriberTheme.fixed.spacing8)
            OverlayHintLine(context: context)
        }
        .padding(OverlayArtworkMetrics.wideInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct OverlayBreathRing: View {
    let moment: OverlayMoment

    var body: some View {
        ZStack {
            Circle().fill(TranscriberTheme.accent.opacity(0.07 * (1 - opening)))
            Circle()
                .strokeBorder(TranscriberTheme.accentText.opacity(0.65 * (1 - 0.85 * opening)),
                              lineWidth: OverlayCompositionMetrics.ringStroke)
            Circle()
                .strokeBorder(TranscriberTheme.accentText.opacity(0.2 * (1 - opening)), lineWidth: TranscriberTheme.fixed.hairline)
                .padding(-TranscriberTheme.fixed.spacing12)
        }
        .scaleEffect(scale)
        .overlay {
            VStack(spacing: TranscriberTheme.fixed.spacing4) {
                Text(moment.phase == .go ? "now" : moment.clock)
                    .font(OverlayCompositionMetrics.breathNumber)
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text(label)
                    .font(TranscriberTheme.fixed.sectionHeading())
                    .textCase(.uppercase)
                    .tracking(OverlayCompositionMetrics.trackingWide)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
    }

    private var opening: Double { moment.go ?? (moment.phase == .late ? 1 : 0) }

    private var scale: CGFloat {
        if moment.phase == .go || moment.phase == .late {
            return 1 + 0.6 * opening
        }
        if moment.phase == .final, moment.remaining < 10 {
            return 1
        }
        return 0.72 + 0.28 * moment.pulse
    }

    private var label: String {
        switch moment.phase {
        case .go: return "begin"
        case .late: return "underway"
        default:
            if moment.phase == .final, moment.remaining < 10 { return "arrive" }
            return moment.pulse > 0.5 ? "breathe in" : "breathe out"
        }
    }
}

/// Mission control: telemetry in the corners inside HUD brackets, with the T-minus status stepping
/// from standby to liftoff.
@MainActor
struct MissionOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        ZStack {
            OverlayHUDCorners(color: TranscriberTheme.surfaceBorder)
                .padding(OverlayArtworkMetrics.sceneInset)
                .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing6) {
                Text("TRANSCRIBER CONTROL")
                    .font(OverlayCompositionMetrics.telemetryLabel)
                    .tracking(OverlayCompositionMetrics.trackingWide)
                    .foregroundStyle(TranscriberTheme.accentText)
                readout("WINDOW", context.timeRange)
            }
            .padding(.horizontal, OverlayArtworkMetrics.wideInset)
            .padding(.vertical, OverlayArtworkMetrics.bottomClearance)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            OverlayLiveOverlay(context: context) { moment, _ in
                VStack(alignment: .trailing, spacing: TranscriberTheme.fixed.spacing4) {
                    Text(moment.remaining > 0 ? "T-MINUS" : "T-PLUS")
                        .font(OverlayCompositionMetrics.telemetryLabel)
                        .tracking(OverlayCompositionMetrics.trackingWide)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Text(OverlayMissionFormatting.clock(moment.remaining))
                        .font(OverlayCompositionMetrics.telemetryNumber)
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text(OverlayMissionFormatting.status(moment))
                        .font(OverlayCompositionMetrics.telemetryLabel)
                        .tracking(OverlayCompositionMetrics.trackingWide)
                        .foregroundStyle(moment.phase == .go || moment.phase == .final ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
            .padding(.horizontal, OverlayArtworkMetrics.wideInset)
            .padding(.vertical, OverlayArtworkMetrics.bottomClearance)

            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing6) {
                readout("WINDOW", context.timeRange)
                if let people = context.peopleLine {
                    readout("CREW", people.replacingOccurrences(of: " people", with: ""))
                }
                if let platform = context.platformName { readout("CHANNEL", platform) }
            }
            .padding(.horizontal, OverlayArtworkMetrics.wideInset)
            .padding(.vertical, OverlayArtworkMetrics.bottomClearance)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

            VStack(spacing: TranscriberTheme.fixed.spacing16) {
                OverlayTitleText(context: context, alignment: .center, titleFocus: context.titleFocus)
                    .frame(maxWidth: TranscriberTheme.fixed.pageMaxWidth)
                    .modifier(OverlayUrgencyGlow(color: TranscriberTheme.accent,
                                                 base: TranscriberTheme.ArtworkTokens.glowRestOpacity * 0.7,
                                                 radius: TranscriberTheme.ArtworkTokens.glowRadius,
                                                 urgency: context.urgency))
                OverlayActionRow(context: context)
            }
            .padding(.horizontal, OverlayArtworkMetrics.wideInset)
            .padding(.vertical, OverlayArtworkMetrics.bottomClearance)

            VStack(alignment: .trailing, spacing: TranscriberTheme.fixed.spacing4) {
                OverlayHintLine(context: context)
            }
            .padding(.horizontal, OverlayArtworkMetrics.wideInset)
            .padding(.vertical, OverlayArtworkMetrics.bottomClearance)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
    }

    private func readout(_ key: String, _ value: String) -> some View {
        Text("\(key)  \(value)")
            .font(OverlayCompositionMetrics.telemetryLabel)
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
    }
}

private struct OverlayHUDCorners: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            let length = OverlayCompositionMetrics.hudCorner
            let tick = OverlayCompositionMetrics.hudTick
            var path = Path()
            let corners: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (0, 0, 1, 1), (size.width, 0, -1, 1),
                (0, size.height, 1, -1), (size.width, size.height, -1, -1),
            ]
            for corner in corners {
                path.move(to: CGPoint(x: corner.0 + corner.2 * length, y: corner.1))
                path.addLine(to: CGPoint(x: corner.0, y: corner.1))
                path.addLine(to: CGPoint(x: corner.0, y: corner.1 + corner.3 * length))
            }
            path.move(to: CGPoint(x: size.width / 2, y: 0))
            path.addLine(to: CGPoint(x: size.width / 2, y: tick))
            path.move(to: CGPoint(x: size.width / 2, y: size.height))
            path.addLine(to: CGPoint(x: size.width / 2, y: size.height - tick))
            path.move(to: CGPoint(x: 0, y: size.height / 2))
            path.addLine(to: CGPoint(x: tick, y: size.height / 2))
            path.move(to: CGPoint(x: size.width, y: size.height / 2))
            path.addLine(to: CGPoint(x: size.width - tick, y: size.height / 2))
            context.stroke(path, with: .color(color), lineWidth: TranscriberTheme.fixed.hairline)
        }
    }
}

/// A now-playing card: the meeting is the track, the countdown is its progress bar, and Join is
/// the primary action.
@MainActor
struct NowPlayingOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing16) {
            TranscriberCard(style: .raised, inset: TranscriberTheme.fixed.spacing24) {
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing20) {
                    HStack(alignment: .center, spacing: TranscriberTheme.fixed.spacing20) {
                        art
                        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing8) {
                            OverlayLiveOverlay(context: context) { moment, _ in
                                Text(moment.phase == .go || moment.phase == .late ? "Now playing" : "Up next")
                                    .font(TranscriberTheme.fixed.sectionHeading())
                                    .textCase(.uppercase)
                                    .tracking(OverlayCompositionMetrics.trackingWide)
                                    .foregroundStyle(TranscriberTheme.accentText)
                            }
                            OverlayTitleText(context: context, alignment: .leading, lineLimit: 2, titleFocus: context.titleFocus)
                            OverlayDetailLines(context: context)
                        }
                    }
                    OverlayLiveOverlay(context: context) { moment, _ in
                        VStack(spacing: TranscriberTheme.fixed.spacing8) {
                            OverlayProgressBar(fraction: OverlayMomentProgress.elapsed(for: moment))
                            HStack {
                                Text(OverlayMissionFormatting.elapsed(moment))
                                Spacer()
                                if moment.remaining > 0 {
                                    Text("-" + moment.clock)
                                } else {
                                    Text("LIVE")
                                        .font(TranscriberTheme.fixed.metadata())
                                        .tracking(OverlayCompositionMetrics.trackingWide)
                                        .padding(.horizontal, TranscriberTheme.fixed.spacing8)
                                        .padding(.vertical, TranscriberTheme.fixed.spacing4)
                                        .background(Capsule().fill(TranscriberTheme.accent))
                                        .foregroundStyle(TranscriberTheme.onAccent)
                                }
                            }
                            .font(TranscriberTheme.fixed.captionMedium())
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                    }
                    OverlayActionRow(context: context)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: OverlayCompositionMetrics.nowPlayingWidth, alignment: .leading)
            OverlayHintLine(context: context).padding(.leading, TranscriberTheme.fixed.spacing8)
        }
        .padding(.horizontal, OverlayArtworkMetrics.wideInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var art: some View {
        RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerLarge, style: .continuous)
            .fill(LinearGradient(colors: [TranscriberTheme.accent, TranscriberTheme.backgroundHover],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: OverlayCompositionMetrics.artTile, height: OverlayCompositionMetrics.artTile)
            .overlay(alignment: .bottom) {
                HStack(alignment: .bottom, spacing: TranscriberTheme.fixed.spacing4) {
                    ForEach(0..<5, id: \.self) { index in
                        Capsule()
                            .fill(TranscriberTheme.onAccent.opacity(TranscriberTheme.opacityHeavy))
                            .frame(width: OverlayCompositionMetrics.equalizerBarWidth,
                                   height: OverlayCompositionMetrics.equalizerHeights[index])
                    }
                }
                .padding(.bottom, TranscriberTheme.fixed.spacing16)
            }
    }
}

/// A poster: a huge faint countdown behind a large title, with the details stacked on the right.
@MainActor
struct PosterOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        ZStack {
            OverlayLiveOverlay(context: context) { moment, _ in
                Text(moment.phase == .go ? "now" : moment.clock)
                    .font(OverlayCompositionMetrics.posterNumber)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .foregroundStyle(TranscriberTheme.textPrimary.opacity(0.10 + 0.10 * moment.level))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.trailing, OverlayArtworkMetrics.wideInset)
                    .padding(.top, TranscriberTheme.fixed.spacing24)
            }
            .allowsHitTesting(false)

            HStack(alignment: .bottom, spacing: TranscriberTheme.fixed.spacing32) {
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing20) {
                    OverlayLiveOverlay(context: context) { moment, _ in
                        HStack(spacing: TranscriberTheme.fixed.spacing8) {
                            Circle()
                                .fill(TranscriberTheme.accent)
                                .frame(width: OverlayCompositionMetrics.statusDot, height: OverlayCompositionMetrics.statusDot)
                            Text(OverlayMomentStatus.poster(for: moment))
                                .font(TranscriberTheme.fixed.body())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                    }
                    OverlayTitleText(context: context, alignment: .leading, usesDisplayFont: true, titleFocus: context.titleFocus)
                        .modifier(OverlayUrgencyGlow(color: TranscriberTheme.accent,
                                                     base: TranscriberTheme.ArtworkTokens.glowRestOpacity * 0.4,
                                                     radius: TranscriberTheme.ArtworkTokens.glowRadius,
                                                     urgency: context.urgency))
                        .frame(maxWidth: TranscriberTheme.fixed.pageMaxWidth, alignment: .leading)
                    OverlayActionRow(context: context)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: TranscriberTheme.fixed.spacing12) {
                    fact("When", context.timeRange)
                    if let people = context.peopleLine { fact("Who", people) }
                    if let platform = context.platformName { fact("Where", platform) }
                    OverlayHintLine(context: context).padding(.top, TranscriberTheme.fixed.spacing8)
                }
            }
            .padding(.horizontal, OverlayArtworkMetrics.wideInset)
            .padding(.bottom, TranscriberTheme.fixed.spacing32)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(alignment: .trailing, spacing: TranscriberTheme.fixed.spacing4) {
            Text(label)
                .font(TranscriberTheme.fixed.sectionHeading())
                .textCase(.uppercase)
                .tracking(OverlayCompositionMetrics.trackingWide)
                .foregroundStyle(TranscriberTheme.accentText)
            Text(value)
                .font(TranscriberTheme.fixed.title2())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }
}

/// A formal invitation card with double rules framing a centred title.
@MainActor
struct InvitationOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        TranscriberCard(style: .raised, inset: TranscriberTheme.fixed.spacing32) {
            VStack(spacing: TranscriberTheme.fixed.spacing16) {
                ornament
                Text("You are expected at")
                    .font(TranscriberTheme.fixed.captionMedium())
                    .textCase(.uppercase)
                    .tracking(OverlayCompositionMetrics.trackingWider)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                OverlayTitleText(context: context, alignment: .center, titleFocus: context.titleFocus)
                    .frame(maxWidth: TranscriberTheme.fixed.readingWidth)
                OverlayDetailLines(context: context, alignment: .center)
                OverlayLiveOverlay(context: context) { moment, _ in
                    Text(OverlaySpelledCountdown.text(for: moment))
                        .font(TranscriberTheme.fixed.body())
                        .textCase(.uppercase)
                        .tracking(OverlayCompositionMetrics.trackingWider)
                        .foregroundStyle(TranscriberTheme.accentText.opacity(0.75 + 0.25 * moment.level))
                }
                OverlayActionRow(context: context).padding(.top, TranscriberTheme.fixed.spacing8)
                ornament
                OverlayHintLine(context: context)
            }
            .frame(maxWidth: .infinity)
        }
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.fixed.cornerLarge)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.fixed.hairline)
                .padding(TranscriberTheme.fixed.spacing8)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: TranscriberTheme.fixed.pageMaxWidth)
        .padding(TranscriberTheme.fixed.spacing24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var ornament: some View {
        HStack(spacing: TranscriberTheme.fixed.spacing12) {
            Rectangle()
                .fill(TranscriberTheme.surfaceBorder)
                .frame(width: OverlayCompositionMetrics.ornamentRule, height: TranscriberTheme.fixed.hairline)
            Text("◆")
                .font(TranscriberTheme.fixed.body())
                .foregroundStyle(TranscriberTheme.accentText)
            Rectangle()
                .fill(TranscriberTheme.surfaceBorder)
                .frame(width: OverlayCompositionMetrics.ornamentRule, height: TranscriberTheme.fixed.hairline)
        }
    }
}

/// Wide-tracked capitals float over giant thin numerals that brighten as the start nears.
@MainActor
struct ObservatoryOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        ZStack {
            OverlayLiveOverlay(context: context) { moment, _ in
                Text(moment.phase == .go ? "0:00" : moment.clock)
                    .font(OverlayCompositionMetrics.observatoryNumber)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .foregroundStyle(TranscriberTheme.textPrimary.opacity(0.05 + 0.07 * moment.level))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .allowsHitTesting(false)

            VStack(spacing: TranscriberTheme.fixed.spacing20) {
                Text("Next observation")
                    .font(TranscriberTheme.fixed.captionMedium())
                    .textCase(.uppercase)
                    .tracking(OverlayCompositionMetrics.trackingWider)
                    .foregroundStyle(TranscriberTheme.accentText)
                OverlayTitleText(context: context, alignment: .center, titleFocus: context.titleFocus)
                    .frame(maxWidth: TranscriberTheme.fixed.pageWideMaxWidth)
                    .modifier(OverlayUrgencyGlow(color: TranscriberTheme.accent,
                                                 base: TranscriberTheme.ArtworkTokens.glowRestOpacity,
                                                 radius: TranscriberTheme.ArtworkTokens.glowRadius,
                                                 urgency: context.urgency))
                OverlayDetailLines(context: context, alignment: .center)
                OverlayActionRow(context: context).padding(.top, TranscriberTheme.fixed.spacing8)
                OverlayHintLine(context: context)
            }
            .padding(OverlayArtworkMetrics.wideInset)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A vertical page: a tall brush stroke beside the title, details hanging below it as a list and
/// six ink dots counting the last minute down.
@MainActor
struct ScrollOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        HStack(alignment: .center, spacing: TranscriberTheme.fixed.spacing32) {
            OverlayBrushStroke()
                .fill(TranscriberTheme.accent.opacity(TranscriberTheme.opacityStrong))
                .frame(width: OverlayCompositionMetrics.brushWidth, height: OverlayCompositionMetrics.brushHeight)
            VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing16) {
                OverlayLiveOverlay(context: context) { moment, _ in
                    HStack(spacing: TranscriberTheme.fixed.spacing12) {
                        HStack(spacing: TranscriberTheme.fixed.spacing8) {
                            ForEach(0..<6, id: \.self) { index in
                                Circle()
                                    .fill(index < OverlayMissionFormatting.dotsLeft(moment)
                                          ? TranscriberTheme.accent
                                          : TranscriberTheme.backgroundHover)
                                    .overlay(Circle().strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.fixed.hairline))
                                    .frame(width: OverlayCompositionMetrics.dotSize, height: OverlayCompositionMetrics.dotSize)
                            }
                        }
                        Text(OverlayMomentStatus.scroll(for: moment))
                            .font(TranscriberTheme.fixed.body())
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                OverlayTitleText(context: context, alignment: .leading, usesDisplayFont: true, titleFocus: context.titleFocus)
                    .frame(maxWidth: TranscriberTheme.fixed.pageMaxWidth, alignment: .leading)
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing6) {
                    item(context.timeRange)
                    if let people = context.peopleLine { item(people) }
                    if let platform = context.platformName { item(platform) }
                }
                OverlayActionRow(context: context).padding(.top, TranscriberTheme.fixed.spacing8)
                OverlayHintLine(context: context)
            }
        }
        .padding(.horizontal, OverlayArtworkMetrics.wideInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func item(_ text: String) -> some View {
        HStack(spacing: TranscriberTheme.fixed.spacing12) {
            Rectangle()
                .fill(TranscriberTheme.textTertiary)
                .frame(width: OverlayCompositionMetrics.itemRule, height: TranscriberTheme.fixed.hairline)
            Text(text)
                .font(TranscriberTheme.fixed.body())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
    }
}

/// A tall, tapered, slightly ragged vertical brush stroke.
struct OverlayBrushStroke: Shape {
    func path(in rect: CGRect) -> Path {
        let steps = 48
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for index in 0...steps {
            let value = Double(index) / Double(steps)
            let landing = pow(min(1, value / 0.08), 0.5)
            let width = rect.width * landing * (1 - 0.82 * pow(value, 1.4))
            let wobble = rect.width * 0.035 * sin(value * 17) + rect.width * 0.02 * sin(value * 53)
            let x = rect.midX + rect.width * 0.12 * sin(value * 2.2 + 0.6) + wobble
            let y = rect.minY + rect.height * value
            left.append(CGPoint(x: x - width / 2, y: y))
            right.append(CGPoint(x: x + width / 2 + rect.width * 0.04 * sin(value * 31) * value, y: y))
        }
        var path = Path()
        path.move(to: left[0])
        for point in left.dropFirst() { path.addLine(to: point) }
        for point in right.reversed() { path.addLine(to: point) }
        path.closeSubpath()
        return path
    }
}

/// Free-form: each part of the card is its own block on the 24 by 16 grid, kept on screen.
@MainActor
struct GridOverlayComposition: View {
    let context: OverlayArtworkContext

    var body: some View {
        OverlayGridPlaceLayout(margin: OverlayArtworkMetrics.gridMargin) {
            ForEach(Array(OverlayCardGrid.starter.enumerated()), id: \.offset) { index, block in
                blockView(block)
                    .frame(maxWidth: .infinity, alignment: block.textAlign.frame)
                    .overlayGridSpot(OverlayGridSpot(col: block.col, row: block.row, anchor: block.anchor,
                                                     span: block.span, scale: block.size))
            }
        }
        .padding(.horizontal, OverlayArtworkMetrics.wideInset)
    }

    @ViewBuilder
    private func blockView(_ block: OverlayCardBlock) -> some View {
        switch block.part {
        case .countdown:
            OverlayLiveOverlay(context: context) { moment, _ in
                Text(moment.phase == .go ? "0:00" : moment.clock)
                    .font(TranscriberTheme.fixed.title2())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
        case .title:
            OverlayTitleText(context: context, alignment: block.textAlign.text, titleFocus: context.titleFocus)
                .modifier(OverlayUrgencyGlow(color: TranscriberTheme.accent,
                                             base: TranscriberTheme.ArtworkTokens.glowRestOpacity,
                                             radius: TranscriberTheme.ArtworkTokens.glowRadius,
                                             urgency: context.urgency))
        case .details:
            OverlayDetailLines(context: context, alignment: block.textAlign.text)
        case .buttons:
            OverlayActionRow(context: context)
        case .stillOn:
            EmptyView()
        case .hints:
            OverlayHintLine(context: context)
        }
    }
}

// MARK: - Grid model

/// The design canvas (1440 by 900) as a 24 by 16 grid of 60 point cells. Layout positions are
/// grid points in columns and rows, so they mean the same place at any window size.
enum OverlayThemeGrid {
    static let cols = 24.0
    static let rows = 16.0

    static func point(col: Double, row: Double, in size: CGSize) -> CGPoint {
        CGPoint(x: col / cols * size.width, y: row / rows * size.height)
    }

    static func snap(_ value: Double, _ range: ClosedRange<Double>) -> Double {
        guard value.isFinite else { return range.lowerBound }
        return min(max((value * 2).rounded() / 2, range.lowerBound), range.upperBound)
    }

    static func columnWidth(in size: CGSize) -> CGFloat { size.width / cols }
}

/// Which point of a block sits on its grid point.
enum OverlayGridAnchor: String, Codable, CaseIterable {
    case topLeading, top, topTrailing, leading, center, trailing, bottomLeading, bottom, bottomTrailing

    var unit: UnitPoint {
        switch self {
        case .topLeading: return .topLeading
        case .top: return .top
        case .topTrailing: return .topTrailing
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        case .bottomLeading: return .bottomLeading
        case .bottom: return .bottom
        case .bottomTrailing: return .bottomTrailing
        }
    }

    var textAlign: OverlayTextAlignment {
        switch self {
        case .topLeading, .leading, .bottomLeading: return .leading
        case .top, .center, .bottom: return .center
        case .topTrailing, .trailing, .bottomTrailing: return .trailing
        }
    }

    var label: String {
        switch self {
        case .topLeading: return "Top left"
        case .top: return "Top"
        case .topTrailing: return "Top right"
        case .leading: return "Left"
        case .center: return "Centre"
        case .trailing: return "Right"
        case .bottomLeading: return "Bottom left"
        case .bottom: return "Bottom"
        case .bottomTrailing: return "Bottom right"
        }
    }
}

enum OverlayTextAlignment: String, Codable, CaseIterable {
    case leading, center, trailing

    var horizontal: HorizontalAlignment {
        switch self {
        case .leading: return .leading
        case .trailing: return .trailing
        case .center: return .center
        }
    }

    var text: TextAlignment {
        switch self {
        case .leading: return .leading
        case .trailing: return .trailing
        case .center: return .center
        }
    }

    var frame: Alignment {
        switch self {
        case .leading: return .leading
        case .trailing: return .trailing
        case .center: return .center
        }
    }

    var label: String {
        switch self {
        case .leading: return "Left"
        case .trailing: return "Right"
        case .center: return "Centre"
        }
    }
}

/// The pieces of the meeting card.
enum OverlayCardPart: String, Codable, CaseIterable {
    case countdown, title, details, buttons, stillOn, hints

    var required: Bool { self == .title || self == .buttons }

    var label: String {
        switch self {
        case .countdown: return "Countdown"
        case .title: return "Title"
        case .details: return "Time and details"
        case .buttons: return "Buttons"
        case .stillOn: return "Still-on line"
        case .hints: return "Keyboard hints"
        }
    }
}

/// The free-form Grid layout: each part of the card placed on its own.
struct OverlayCardGrid: Codable, Equatable {
    var blocks: [OverlayCardBlock] = OverlayCardGrid.starter

    static let maxBlocks = 12

    init() {}

    init(blocks: [OverlayCardBlock]) { self.blocks = blocks }

    /// The classic arrangement as blocks.
    static let starter: [OverlayCardBlock] = [
        OverlayCardBlock(part: .countdown, col: 12, row: 4.5, span: 8, anchor: .bottom),
        OverlayCardBlock(part: .title, col: 12, row: 7.5, span: 18, anchor: .bottom),
        OverlayCardBlock(part: .details, col: 12, row: 8, span: 18, anchor: .top),
        OverlayCardBlock(part: .buttons, col: 12, row: 9.5, span: 18, anchor: .top),
        OverlayCardBlock(part: .stillOn, col: 12, row: 11.5, span: 12, anchor: .top),
        OverlayCardBlock(part: .hints, col: 12, row: 15, span: 12, anchor: .bottom),
    ]

    func sanitised() -> OverlayCardGrid {
        var grid = self
        var seen = Set<OverlayCardPart>()
        grid.blocks = Array(grid.blocks.map { $0.sanitised() }.filter { seen.insert($0.part).inserted }.prefix(Self.maxBlocks))
        for part in [OverlayCardPart.title, .buttons] where !seen.contains(part) {
            if let block = Self.starter.first(where: { $0.part == part }) { grid.blocks.append(block) }
        }
        return grid
    }
}

struct OverlayCardBlock: Codable, Equatable {
    var part = OverlayCardPart.title
    var col: Double = 12
    var row: Double = 8
    var span: Double = 12
    var anchor = OverlayGridAnchor.center
    var align: OverlayTextAlignment? = nil
    var size: Double = 1

    init(part: OverlayCardPart, col: Double, row: Double, span: Double, anchor: OverlayGridAnchor,
         align: OverlayTextAlignment? = nil, size: Double = 1) {
        self.part = part
        self.col = col
        self.row = row
        self.span = span
        self.anchor = anchor
        self.align = align
        self.size = size
    }

    var textAlign: OverlayTextAlignment { align ?? anchor.textAlign }

    func sanitised() -> OverlayCardBlock {
        var block = self
        func clamp(_ value: Double, _ range: ClosedRange<Double>) -> Double {
            value.isFinite ? min(max(value, range.lowerBound), range.upperBound) : range.lowerBound
        }
        block.col = clamp(block.col, 0...OverlayThemeGrid.cols)
        block.row = clamp(block.row, 0...OverlayThemeGrid.rows)
        block.span = clamp(block.span, 2...24)
        block.size = clamp(block.size, 0.6...2)
        return block
    }
}

/// Where one view goes on the grid.
struct OverlayGridSpot: Equatable {
    var col: Double
    var row: Double
    var anchor: OverlayGridAnchor
    var span: Double?
    var scale: Double = 1
}

private struct OverlayGridSpotKey: LayoutValueKey {
    static let defaultValue = OverlayGridSpot(col: 12, row: 8, anchor: .center, span: nil)
}

extension View {
    func overlayGridSpot(_ spot: OverlayGridSpot) -> some View {
        scaleEffect(spot.scale, anchor: .topLeading).layoutValue(key: OverlayGridSpotKey.self, value: spot)
    }
}

/// Puts each view at its grid point, anchored as asked, and keeps it on screen so the actions can
/// always be reached.
struct OverlayGridPlaceLayout: Layout {
    var margin: CGFloat = 16

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 1440, height: 900))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for view in subviews {
            let spot = view[OverlayGridSpotKey.self]
            let scale = max(spot.scale, 0.1)
            let width = spot.span.map { $0 * OverlayThemeGrid.columnWidth(in: bounds.size) / scale }
            let inner = view.sizeThatFits(ProposedViewSize(width: width ?? bounds.width / scale, height: nil))
            let size = CGSize(width: width ?? inner.width, height: inner.height)
            let shown = CGSize(width: size.width * scale, height: size.height * scale)
            let point = OverlayThemeGrid.point(col: spot.col, row: spot.row, in: bounds.size)
            var x = bounds.minX + point.x - spot.anchor.unit.x * shown.width
            var y = bounds.minY + point.y - spot.anchor.unit.y * shown.height
            x = min(max(x, bounds.minX + margin), max(bounds.minX + margin, bounds.maxX - margin - shown.width))
            y = min(max(y, bounds.minY + margin), max(bounds.minY + margin, bounds.maxY - margin - shown.height))
            view.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
        }
    }
}

// MARK: - Formatting and metrics

enum OverlaySpelledCountdown {
    static func text(for moment: OverlayMoment) -> String {
        switch moment.phase {
        case .go:
            return "Starting now"
        case .late:
            let minutes = Int(-moment.remaining / 60)
            return minutes < 1 ? "Began moments ago" : "Began \(phrase(minutes, "minute")) ago"
        case .final:
            return "In \(phrase(max(1, Int(moment.remaining.rounded(.up))), "second"))"
        case .calm, .approach:
            if moment.remaining < 3600 {
                return "In \(phrase(max(1, Int((moment.remaining / 60).rounded(.up))), "minute"))"
            }
            return "Later"
        }
    }

    private static func phrase(_ value: Int, _ unit: String) -> String {
        "\(word(value)) \(unit)\(value == 1 ? "" : "s")"
    }

    static func word(_ value: Int) -> String {
        let ones = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine",
                    "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen",
                    "seventeen", "eighteen", "nineteen"]
        let tens = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
        if value >= 0, value < 20 { return ones[value] }
        if value < 100 {
            let ten = value / 10
            let one = value % 10
            return one == 0 ? tens[ten] : "\(tens[ten])-\(ones[one])"
        }
        return "\(value)"
    }
}

enum OverlayMomentProgress {
    static func fill(for moment: OverlayMoment) -> Double {
        let total = TranscriberTheme.MotionTokens.urgencyWindow
        if moment.remaining <= 0 { return 1 }
        return min(max(1 - moment.remaining / total, 0), 1)
    }

    static func elapsed(for moment: OverlayMoment) -> Double {
        let total = TranscriberTheme.MotionTokens.urgencyWindow
        if moment.remaining <= 0 { return 1 }
        return min(max(1 - moment.remaining / total, 0), 1)
    }
}

enum OverlayMomentStatus {
    static func caption(for moment: OverlayMoment) -> String {
        switch moment.phase {
        case .go: return "Starting"
        case .late: return "Underway"
        default: return "Up next"
        }
    }

    static func poster(for moment: OverlayMoment) -> String {
        switch moment.phase {
        case .go: return "Happening now"
        case .late: return "Started \(moment.clock.dropFirst()) ago"
        default: return "Next up · in \(moment.clock)"
        }
    }

    static func scroll(for moment: OverlayMoment) -> String {
        switch moment.phase {
        case .go: return "Now"
        case .late: return "Begun \(moment.clock.dropFirst()) ago"
        default: return "in \(moment.clock)"
        }
    }
}

enum OverlayMissionFormatting {
    static func clock(_ remaining: TimeInterval) -> String {
        let seconds = Int(abs(remaining).rounded())
        return seconds >= 3600
            ? String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
            : String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    static func elapsed(_ moment: OverlayMoment) -> String {
        let total = TranscriberTheme.MotionTokens.urgencyWindow
        let elapsed = max(0, total - max(moment.remaining, 0))
        let seconds = Int(elapsed.rounded())
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    static func status(_ moment: OverlayMoment) -> String {
        switch moment.phase {
        case .calm: return "STANDBY"
        case .approach: return "GO FOR LAUNCH"
        case .final: return moment.remaining < 10 ? "IGNITION SEQUENCE" : "FINAL COUNT"
        case .go: return "LIFTOFF"
        case .late: return "IN FLIGHT"
        }
    }

    static func dotsLeft(_ moment: OverlayMoment) -> Int {
        guard moment.remaining > 0 else { return 0 }
        return min(6, Int((moment.remaining / 10).rounded(.up)))
    }
}

private func overlayHorizontalAlignment(_ alignment: TextAlignment) -> HorizontalAlignment {
    switch alignment {
    case .center: return .center
    case .trailing: return .trailing
    default: return .leading
    }
}

enum OverlayCompositionMetrics {
    static var displayTitle: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(34), weight: .semibold, design: .default)
    }
    static var shellLine: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(14), weight: .regular, design: .monospaced)
    }
    static var shellHeading: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(18), weight: .semibold, design: .monospaced)
    }
    static var shellCountdown: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(24), weight: .semibold, design: .monospaced)
    }
    static var horizonNumber: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(64), weight: .semibold, design: .default)
    }
    static var posterNumber: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(150), weight: .semibold, design: .default)
    }
    static var observatoryNumber: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(140), weight: .regular, design: .default)
    }
    static var breathNumber: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(28), weight: .medium, design: .default)
    }
    static var telemetryLabel: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(11), weight: .medium, design: .monospaced)
    }
    static var telemetryNumber: Font {
        TranscriberTheme.unscaledFont(size: TranscriberTheme.fixed.rem(28), weight: .medium, design: .monospaced)
    }

    static var shellFieldWidth: CGFloat { TranscriberTheme.fixed.rem(56) }
    static var shellWidth: CGFloat { TranscriberTheme.fixed.rem(700) }
    static var shellBarWidth: CGFloat { TranscriberTheme.fixed.rem(160) }
    static var spelledRule: CGFloat { TranscriberTheme.fixed.rem(44) }
    static var spelledRuleGrowth: CGFloat { TranscriberTheme.fixed.rem(96) }
    static var ruleThick: CGFloat { TranscriberTheme.fixed.rem(2) }
    static var trackingWide: CGFloat { TranscriberTheme.fixed.rem(2.5) }
    static var trackingWider: CGFloat { TranscriberTheme.fixed.rem(4) }
    static var ornamentRule: CGFloat { TranscriberTheme.fixed.rem(80) }
    static var nowPlayingWidth: CGFloat { TranscriberTheme.fixed.rem(640) }
    static var artTile: CGFloat { TranscriberTheme.fixed.rem(104) }
    static var progressWidth: CGFloat { TranscriberTheme.fixed.rem(180) }
    static var progressHeight: CGFloat { TranscriberTheme.fixed.rem(4) }
    static var ringStroke: CGFloat { TranscriberTheme.fixed.rem(2) }
    static var statusDot: CGFloat { TranscriberTheme.fixed.rem(8) }
    static var itemRule: CGFloat { TranscriberTheme.fixed.rem(16) }
    static var dotSize: CGFloat { TranscriberTheme.fixed.rem(12) }
    static var brushWidth: CGFloat { TranscriberTheme.fixed.rem(40) }
    static var brushHeight: CGFloat { TranscriberTheme.fixed.rem(260) }
    static var hudCorner: CGFloat { TranscriberTheme.fixed.rem(32) }
    static var hudTick: CGFloat { TranscriberTheme.fixed.rem(8) }
    static var equalizerBarWidth: CGFloat { TranscriberTheme.fixed.rem(6) }
    static var equalizerHeights: [CGFloat] { [TranscriberTheme.fixed.rem(18), TranscriberTheme.fixed.rem(42), TranscriberTheme.fixed.rem(28), TranscriberTheme.fixed.rem(52), TranscriberTheme.fixed.rem(24)] }
}
