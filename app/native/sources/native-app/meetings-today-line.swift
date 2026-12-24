// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Today Line
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The Up next line, which names the next meeting while the Today band is folded.
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. NEXT MEETING
/// The Up next line, which stands in the place of the folded Today band: the time range, the
/// event title, the capture mode trigger, the join action and the fold caret on one row while
/// they fit. The row shortens in one order: the count of further meetings reads +N, the time
/// range shows its start only, then the time alone, then the title truncates, then the model's
/// name is shortened and the row's own gap narrows. A title cut to a few letters names no
/// meeting, so a row that still cannot give it its least width becomes two lines: the meeting on
/// the first, its controls on the second. The model control keeps a name at every width, since
/// its glyph alone says nothing about which model the meeting gets.
/// While another meeting is recording a sentence under them says why joining opens the call
/// without transcribing.
struct FolderBrowserTodayLine: View {
    let card: TodayCard
    let more: Int
    let action: String
    let onJoinNext: () -> Void
    /// The sentence shown under the Join action when joining will not transcribe.
    var explanation: String? = nil
    /// The next event's capture mode, when the card offers its choices.
    var captureMode: MeetingCaptureMode? = nil
    var onSelectCaptureMode: ((MeetingCaptureMode) -> Void)? = nil
    /// The next event's transcription models, when the card offers them.
    var models: MeetingModelMenu? = nil
    /// The band's fold caret, which the line places so that it stays beside the join action.
    @Environment(\.todayFoldControl) private var foldControl

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            // Each form keeps capture mode, Join and the fold caret and gives up one thing more
            // than the one before it, in this order.
            ViewThatFits(in: .horizontal) {
                oneRow(moreForm: .words, timeForm: .range, truncatesTitle: false)
                oneRow(moreForm: .plus, timeForm: .range, truncatesTitle: false)
                oneRow(moreForm: .plus, timeForm: .start, truncatesTitle: false)
                oneRow(moreForm: .plus, timeForm: .clock, truncatesTitle: false)
                oneRow(moreForm: .plus, timeForm: .clock, truncatesTitle: true)
                oneRow(moreForm: .plus, timeForm: .clock, truncatesTitle: true, modelSize: .crowded)
                oneRow(moreForm: .plus, timeForm: .clock, truncatesTitle: true, modelSize: .crowded,
                       spacing: TranscriberTheme.spacing8)
                twoLines
            }
            if let explanation, !explanation.isEmpty {
                Text(explanation)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(TranscriberTheme.textPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// How the count of further meetings reads: the full words, or the short mark.
    private enum MoreForm { case words, plus }
    /// How the time range reads: start and end, the start only, or the start without its words.
    private enum TimeForm { case range, start, clock }

    private func oneRow(moreForm: MoreForm, timeForm: TimeForm, truncatesTitle: Bool,
                        modelSize: MeetingModelControl.Size = .compact,
                        spacing: CGFloat = TranscriberTheme.spacing10) -> some View {
        HStack(spacing: spacing) {
            HStack(spacing: TranscriberTheme.spacing8) {
                timeRange(form: timeForm)
                title(truncates: truncatesTitle)
                // A truncating title already takes the free room, and a spacer beside it would
                // only add a second gap.
                if !truncatesTitle { Spacer(minLength: TranscriberTheme.spacing8) }
                if more > 0 { moreToday(form: moreForm) }
                controls(modelSize: modelSize)
            }
            if let foldControl { foldControl }
        }
    }

    /// The meeting on the first line and its controls on the second, both ending on one edge.
    private var twoLines: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            HStack(spacing: TranscriberTheme.spacing8) {
                timeRange(form: .range)
                title(truncates: true)
                if more > 0 { moreToday(form: .plus) }
            }
            HStack(spacing: TranscriberTheme.spacing10) {
                Spacer(minLength: 0)
                HStack(spacing: TranscriberTheme.spacing8) { controls(modelSize: .compact) }
                if let foldControl { foldControl }
            }
        }
    }

    @ViewBuilder
    private func controls(modelSize: MeetingModelControl.Size) -> some View {
        if let models { modelControl(models, size: modelSize) }
        captureControl
        joinButton
    }

    private func modelControl(_ models: MeetingModelMenu, size: MeetingModelControl.Size) -> some View {
        MeetingModelControl(itemID: "folder-today-models", final: models.final, live: models.live,
                            sections: models.sections, size: size)
            .fixedSize()
    }

    private func timeRange(form: TimeForm) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.calendarBlank, size: TranscriberTheme.glyphMedium)
                .accessibilityHidden(true)
            let start = card.start.formatted(date: .omitted, time: .shortened)
            let text = switch form {
            case .range: "Up next · \(start) to \(card.end.formatted(date: .omitted, time: .shortened))"
            case .start: "Up next · \(start)"
            case .clock: start
            }
            Text(text)
                .font(TranscriberTheme.metadata())
                .lineLimit(1)
        }
        .foregroundStyle(TranscriberTheme.textSecondary)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Up next, \(card.start.formatted(date: .omitted, time: .shortened))")
    }

    @ViewBuilder
    private func title(truncates: Bool) -> some View {
        let text = Text(card.title)
            .font(TranscriberTheme.headline())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
            .truncationMode(.tail)
        if truncates {
            // Asks for its least readable width alone, so the row is measured with that, and
            // then takes what the other parts leave, never less than that width.
            text.frame(minWidth: rem(Self.titleFloor), idealWidth: rem(Self.titleFloor), maxWidth: .infinity,
                       alignment: .leading)
                .layoutPriority(1)
        } else {
            text.fixedSize(horizontal: true, vertical: false)
        }
    }

    /// The least of the title that still says which meeting it is.
    static let titleFloor = TranscriberListMetrics.leastTitleWidth

    private func moreToday(form: MoreForm) -> some View {
        Text(form == .words ? "\(more) more today" : "+\(more)")
            .font(TranscriberTheme.metadata())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .fixedSize()
    }

    private var joinButton: some View {
        Button(action: onJoinNext) {
            HStack(spacing: 0) {
                TranscriberButtonLabel(action)
                TranscriberShortcutHint(shortcut: MeetingsBottomEdge.todayShortcut)
                    .padding(.trailing, TranscriberTheme.spacing8)
            }
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
        .fixedSize()
        .help(explanation ?? "\(action) (\(MeetingsBottomEdge.todayShortcut.label))")
        .accessibilityHint(explanation ?? "")
    }

    @ViewBuilder
    private var captureControl: some View {
        if let captureMode, let onSelectCaptureMode {
            if Self.offersCaptureChoice(card) {
                captureTrigger(captureMode, select: onSelectCaptureMode).fixedSize()
            } else {
                captureLabel(captureMode, showsCaret: false)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Self.captureTitle(captureMode))
            }
        }
    }

    /// An event without a call to join is recorded in the room, so there is nothing to choose.
    static func offersCaptureChoice(_ card: TodayCard) -> Bool {
        card.event.map { $0.meetingURL != nil } ?? true
    }

    /// What VoiceOver reads for the mode: "Capture mode, Live meeting".
    static func captureTitle(_ mode: MeetingCaptureMode) -> String { "Capture mode, \(mode.label)" }

    private func captureLabel(_ mode: MeetingCaptureMode, showsCaret: Bool) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            TranscriberStoredIcon(symbol: MeetingCaptureModeControl.symbol(for: mode), size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            Text(mode.label)
                .font(TranscriberTheme.captionMedium())
                .lineLimit(1)
            if showsCaret {
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
    }

    /// The Capture mode choices in the shared action panel, both modes listed with the current
    /// one checked so the next event's recording mode is inspectable before it starts.
    static func captureSections(current: MeetingCaptureMode,
                                select: @escaping (MeetingCaptureMode) -> Void) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "capture-mode", title: "Capture mode", actions: MeetingCaptureMode.allCases.map { mode in
            TranscriberAction(id: "capture-mode-\(mode.rawValue)", title: mode.label,
                         symbol: MeetingCaptureModeControl.symbol(for: mode), subtitle: mode.detail,
                         mark: mode == current ? .on : .off) {
                select(mode)
            }
        }, kind: .radio)]
    }

    /// The Capture mode trigger names the mode it is set to. Its panel lists both modes with the
    /// current one checked, so the next event's recording mode is read without a click.
    private func captureTrigger(_ current: MeetingCaptureMode,
                                select: @escaping (MeetingCaptureMode) -> Void) -> some View {
        TranscriberMenuTrigger(itemID: "folder-today-capture-mode", title: Self.captureTitle(current),
                               sections: Self.captureSections(current: current, select: select),
                               keepsSectionTitles: true,
                               help: "Choose how the next meeting is captured") {
            captureLabel(current, showsCaret: true)
                .foregroundStyle(TranscriberTheme.textPrimary)
                .padding(.horizontal, TranscriberTheme.spacing8)
                .transcriberTriggerChrome(.chip)
        }
    }
}

// MARK: - 3. FOLD CONTROL
private struct TodayFoldControlKey: EnvironmentKey {
    static var defaultValue: AnyView? { nil }
}

extension EnvironmentValues {
    /// The fold caret of the Today band while the Up next line stands in its place.
    var todayFoldControl: AnyView? {
        get { self[TodayFoldControlKey.self] }
        set { self[TodayFoldControlKey.self] = newValue }
    }
}
