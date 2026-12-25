// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Recording Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The recording state row of a live meeting: coral dot, Recording or Paused, the tabular timer,
// the capture mode, the sound the meeting records, and Mark, Pause and Stop. The row is low and
// its controls are compact, with hit areas as high as a regular control. Stop
// keeps the coral fill because it ends the live state, and a paused meeting turns the dot and word
// amber so the state reads in words.
// Words get the room first and the wave is the only part that flexes, down to its floor. A row
// short of room then closes its gaps and gives up its two ornaments, the divider and the glyph
// beside the mode's word. Only then do words leave: the word of the mode, then the word Mark. The
// state word, the time, Pause and Stop always keep theirs. A page too narrow for that row, such as
// the smallest window at 150 percent, takes two lines: the state, the time and the mode, then
// Mark, Pause and Stop at the right edge. The wave stands between Pause and Stop where it keeps its
// floor there, because a wave squeezed to two bars beside the mode reads as a fault, and else
// stays on the first line. Every control stays, so a running recording can always be stopped.
import SwiftUI

// MARK: - 1. RECORDING BAR RULES

enum TranscriberRecordingBarLogic {
    static let recordingLabel = "Recording"
    static let pausedLabel = "Paused"
    static let pauseTitle = "Pause"
    static let resumeTitle = "Resume"
    static let stopTitle = "Stop"
    static let markTitle = "Mark"
    static let captureModeTitle = "Capture mode"
    static let quietText = "No sound heard"
    static let retryTitle = "Try again"
    /// Invented speech for pictures and previews, newest last: phrases of uneven length and loudness
    /// with pauses between them, long enough to fill the widest wave. A live bar draws what is recorded.
    static let sampleSpeech: [CGFloat] = {
        var seed: UInt64 = 7
        func draw(_ range: ClosedRange<Int>) -> Int {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return range.lowerBound + Int((seed >> 33) % UInt64(range.count))
        }
        // Built from the newest bar backwards, so even a short wave ends in speech after a pause.
        var decibels: [Int] = []
        var phrase = 14
        var pause = 5
        while decibels.count < RecordingLevelHistory.capacity {
            let voice = draw(-36 ... -26)
            for index in 0..<phrase {
                // A phrase starts and ends softer than its middle.
                let edge = max(0, 3 - min(index, phrase - 1 - index)) * 3
                decibels.append(voice + draw(-7 ... 7) - edge)
            }
            decibels += (0..<pause).map { _ in draw(-64 ... -54) }
            phrase = draw(5...24)
            pause = draw(2...11)
        }
        return decibels.prefix(RecordingLevelHistory.capacity).reversed()
            .map { MeetingLevelMeter.amplitude(decibels: Float($0)) }
    }()

    static func stateLabel(isPaused: Bool) -> String {
        isPaused ? pausedLabel : recordingLabel
    }

    static func pauseButtonTitle(isPaused: Bool) -> String {
        isPaused ? resumeTitle : pauseTitle
    }

    static func stateInk(isPaused: Bool) -> Color {
        isPaused ? TranscriberTheme.transcribing : TranscriberTheme.recording
    }

    static func refusalText(_ mode: String) -> String { "Couldn't switch to \(mode)" }

    /// How many whole bars a wave of this width shows.
    static func waveBars(width: CGFloat) -> Int {
        let gap = rem(MeetingPageMetrics.recordingWaveformBarGap)
        return max(Int((width + gap) / (rem(MeetingPageMetrics.recordingWaveformBarWidth) + gap)), 0)
    }
}

/// The last levels of what is recorded, newest last, and how long all of it has been quiet.
struct RecordingLevelHistory: Equatable {
    /// Ten bars a second.
    static let interval: TimeInterval = 0.1
    static let quietSeconds: TimeInterval = 10
    /// Below this power the meter hears a room, not a voice: a quiet room's noise lies under it and
    /// soft speech over it.
    static let quietDecibels: Float = -46
    /// The same threshold as a level. A level under it is kept as silence and draws a dot.
    static let quietLevel = MeetingLevelMeter.amplitude(decibels: quietDecibels)
    static let capacity = 400

    private(set) var levels: [CGFloat] = []
    private var quietCount = 0

    init(levels: [CGFloat] = []) {
        for level in levels { add(level) }
    }

    var isQuiet: Bool { Double(quietCount) * Self.interval >= Self.quietSeconds }

    mutating func add(_ level: CGFloat) {
        let isDot = level < Self.quietLevel
        levels.append(isDot ? 0 : level)
        if levels.count > Self.capacity { levels.removeFirst(levels.count - Self.capacity) }
        quietCount = isDot ? quietCount + 1 : 0
    }

    /// Whether any of the newest `count` bars is more than a dot.
    func hasBars(_ count: Int) -> Bool {
        levels.suffix(max(count, 0)).contains { $0 > 0 }
    }

    /// Whether the wave draws frames between two readings. Nothing moves while it is flat, with
    /// Reduce Motion, or while no reading changes what it shows.
    static func travels(isFlat: Bool, reduceMotion: Bool, arrivedAt: Date?) -> Bool {
        !isFlat && !reduceMotion && arrivedAt != nil
    }

    /// The levels of `count` bars from left to right. New sound enters at the right, and a wave
    /// that is wider than what was heard so far starts flat.
    func bars(_ count: Int) -> [CGFloat] {
        let shown = levels.suffix(max(count, 0))
        return Array(repeating: 0, count: max(count - shown.count, 0)) + shown
    }

    /// How far the wave has moved since its newest bar arrived, from 0 then to 1 when the next is
    /// due. A late reading leaves the bars standing rather than letting them run on.
    static func travel(since arrived: Date?, now: Date) -> CGFloat {
        guard let arrived else { return 1 }
        return CGFloat(min(max(now.timeIntervalSince(arrived) / interval, 0), 1))
    }
}

/// The history the wave draws and the bar asks for silence.
@MainActor
@Observable
final class RecordingLevelRecorder {
    /// Counts the readings that change what the wave shows. Dots moving over dots change nothing, so
    /// those are kept without drawing anything again.
    private(set) var changes = 0
    @ObservationIgnored private var heard: RecordingLevelHistory
    /// How many bars the wave shows, which it reports once it is laid out.
    @ObservationIgnored var shownBars = RecordingLevelHistory.capacity
    /// Apart from the history, so the row is laid out again when it changes and not per bar.
    private(set) var isQuiet: Bool
    /// When the newest bar that changed the wave arrived. Nil while it stands still.
    private(set) var arrivedAt: Date?

    var history: RecordingLevelHistory {
        _ = changes
        return heard
    }

    init(levels: [CGFloat] = []) {
        let history = RecordingLevelHistory(levels: levels)
        heard = history
        isQuiet = history.isQuiet
    }

    /// Ten quiet seconds flatten the wave, so it then shows dots whatever it heard before.
    private var showsBars: Bool { !heard.isQuiet && heard.hasBars(shownBars) }

    func add(_ level: CGFloat, at date: Date = Date()) {
        // The reading that takes the last bar away still counts, so that bar is seen leaving.
        let showed = showsBars
        heard.add(level)
        if showed || showsBars {
            arrivedAt = date
            changes += 1
        } else {
            rest()
        }
        if heard.isQuiet != isQuiet { isQuiet = heard.isQuiet }
    }

    func rest() {
        if arrivedAt != nil { arrivedAt = nil }
    }
}

// MARK: - 2. RECORDING BAR

struct TranscriberRecordingBar: View {
    /// A capture mode the running meeting could not take.
    struct Refusal {
        let mode: String
        let onRetry: () -> Void
    }

    let elapsed: String
    var isPaused = false
    /// The words of the capture mode, "Live meeting" or "In person".
    var captureMode: String = ""
    var captureSymbol = "mic"
    /// The two modes to choose from. Without them the mode is plain text.
    var captureSections: [TranscriberActionSection] = []
    var refusal: Refusal? = nil
    /// The level of what the meeting records. Nil draws a flat wave.
    var meter: MeetingLevelMeter? = nil
    var isEnabled = true
    /// A short page's lower row.
    var isShort = false
    var onMark: (() -> Void)? = nil
    var onTogglePause: () -> Void
    var onStop: () -> Void
    @Environment(\.meetingRecordingRenderLevels) private var renderLevels
    @Environment(\.meetingRecordingRenderRingsMark) private var ringsMark
    @State private var recorder = RecordingLevelRecorder()

    private var stateInk: Color { TranscriberRecordingBarLogic.stateInk(isPaused: isPaused) }
    private static var controlSize: TranscriberControlSize { MeetingPageMetrics.recordingControlSize }
    private static var hitOutset: CGFloat {
        TranscriberButtonStyle.hitOutset(size: controlSize, extendsHitArea: true)
    }

    /// What the row still writes out. Each step is drawn only when the one before it cannot fit.
    private enum Detail: Int, CaseIterable, Comparable {
        case full, tight, modeGlyph, markGlyph

        /// From here the gaps close and the two ornaments leave, so that no word has to.
        var isTight: Bool { self >= .tight }

        static func < (lhs: Detail, rhs: Detail) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    private struct RowForm: Hashable {
        let detail: Detail
        /// Whether the wave keeps its floor beside the words that nothing is heard.
        let keepsWaveFloor: Bool
    }

    private struct LineForm: Hashable {
        let state: Detail
        let showsMarkWords: Bool
        /// Whether the wave stands between Pause and Stop instead of on the first line.
        let waveBelow: Bool
    }

    private var isSilent: Bool { recorder.isQuiet && !isPaused }

    /// A silent row keeps the wave's floor like a heard one, so its flat bars still run to the
    /// buttons and words leave in the same order. Only its last step gives the floor up, so that
    /// the words that nothing is heard do not push a row onto two lines.
    private var forms: [RowForm] {
        let floored = Detail.allCases.map { RowForm(detail: $0, keepsWaveFloor: true) }
        return isSilent ? floored + [RowForm(detail: .markGlyph, keepsWaveFloor: false)] : floored
    }

    /// The two line forms in order of preference. The wave moves down only while Mark keeps its
    /// word, so it never costs a word that the first line form would have kept.
    private var lineForms: [LineForm] {
        func candidates(waveBelow: Bool, showsMarkWords: Bool) -> [LineForm] {
            [Detail.full, .tight, .modeGlyph].map {
                LineForm(state: $0, showsMarkWords: showsMarkWords, waveBelow: waveBelow)
            }
        }
        return candidates(waveBelow: true, showsMarkWords: true)
            + candidates(waveBelow: false, showsMarkWords: true)
            + candidates(waveBelow: false, showsMarkWords: false)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(forms, id: \.self) { form in
                row(form)
                    .frame(height: rem(isShort ? MeetingPageMetrics.recordingBarShortHeight
                                               : MeetingPageMetrics.recordingBarHeight))
            }
            twoLines
                .padding(.vertical, rem(MeetingPageMetrics.recordingLineGap))
        }
        .transcriberPageGutter()
        .frame(maxWidth: .infinity)
        .background(TranscriberTheme.backgroundBase)
        .background { if let meter, renderLevels == nil { RecordingLevelReader(meter: meter, recorder: recorder, isPaused: isPaused) } }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .onAppear { if let renderLevels { recorder = RecordingLevelRecorder(levels: renderLevels) } }
        .accessibilityElement(children: .contain)
    }

    private func gap(_ detail: Detail) -> CGFloat {
        detail.isTight ? TranscriberTheme.spacing8 : rem(MeetingPageMetrics.recordingBarGap)
    }

    private func row(_ form: RowForm) -> some View {
        let detail = form.detail
        return HStack(alignment: .center, spacing: gap(detail)) {
            stateAndTime(detail)
            if !captureMode.isEmpty {
                if !detail.isTight { divider }
                captureControl(detail)
            }
            if let refusal { refusalLine(refusal, showsWords: detail < .markGlyph) }
            sound(keepsFloor: form.keepsWaveFloor)
            if let onMark { markButton(showsWords: detail < .markGlyph, action: onMark) }
            pauseButton
            stopButton
        }
    }

    /// The dot, the state word and the running time.
    private func stateAndTime(_ detail: Detail) -> some View {
        HStack(alignment: .center, spacing: detail.isTight ? TranscriberTheme.spacing6 : gap(detail)) {
            Circle()
                .fill(stateInk)
                .frame(width: rem(MeetingPageMetrics.recordingDotSize),
                       height: rem(MeetingPageMetrics.recordingDotSize))
                .accessibilityHidden(true)
            Text(TranscriberRecordingBarLogic.stateLabel(isPaused: isPaused))
                .font(TranscriberTheme.font(size: MeetingPageMetrics.recordingLabelSize, weight: .semibold))
                .foregroundStyle(stateInk)
                .lineLimit(1)
                .fixedSize()
            if !elapsed.isEmpty {
                Text(elapsed)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.recordingTimerSize, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
    }

    // MARK: - Two lines

    /// The last form. Stop keeps the trailing edge it has on one row, so it is found in the same place.
    private var twoLines: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(lineForms, id: \.self) { lines($0) }
        }
    }

    private func lines(_ form: LineForm) -> some View {
        VStack(alignment: .leading, spacing: rem(MeetingPageMetrics.recordingLineGap)) {
            stateLine(form.state, showsSound: !form.waveBelow)
                // The room around the mode's chip is for the click only, so it adds no height here.
                .padding(.vertical, captureSections.isEmpty ? 0 : -rem(Self.hitOutset))
            controlLine(showsMarkWords: form.showsMarkWords, showsSound: form.waveBelow)
        }
    }

    private func stateLine(_ detail: Detail, showsSound: Bool) -> some View {
        HStack(alignment: .center, spacing: gap(detail)) {
            stateAndTime(detail)
            if !captureMode.isEmpty {
                if !detail.isTight { divider }
                captureControl(detail)
            }
            if let refusal { refusalLine(refusal, showsWords: false) }
            if showsSound { sound(keepsFloor: false) }
        }
    }

    private func controlLine(showsMarkWords: Bool, showsSound: Bool) -> some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
            if let onMark { markButton(showsWords: showsMarkWords, action: onMark) }
            pauseButton
            if showsSound {
                sound(keepsFloor: true)
            } else {
                Spacer(minLength: TranscriberTheme.spacing8)
            }
            stopButton
        }
    }

    // MARK: - Capture mode

    @ViewBuilder
    private func captureControl(_ detail: Detail) -> some View {
        if captureSections.isEmpty {
            captureLabel(detail, showsCaret: false)
                .help(captureMode)
                .accessibilityElement()
                .accessibilityLabel(captureMode)
        } else {
            TranscriberMenuTrigger(itemID: "meeting.captureMode",
                                   title: "\(TranscriberRecordingBarLogic.captureModeTitle), \(captureMode)",
                                   sections: captureSections, help: "\(TranscriberRecordingBarLogic.captureModeTitle): \(captureMode)",
                                   variant: .list) {
                captureLabel(detail, showsCaret: true)
                    .padding(.horizontal, TranscriberTheme.spacing6)
                    .transcriberTriggerChrome(.chip, size: MeetingPageMetrics.recordingControlSize)
                    // The click reaches as high as a regular control around the lower chip.
                    .padding(.vertical, rem(Self.hitOutset))
                    .contentShape(Rectangle())
            }
            .fixedSize()
        }
    }

    /// The mode's word, or its glyph alone once the word has no room.
    private func captureLabel(_ detail: Detail, showsCaret: Bool) -> some View {
        let showsWords = detail < .modeGlyph
        return HStack(spacing: TranscriberTheme.spacing4) {
            if !showsWords || !detail.isTight {
                TranscriberStoredIcon(symbol: captureSymbol, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            if showsWords {
                Text(captureMode)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.recordingModeSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            if showsCaret {
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
        }
    }

    private func refusalLine(_ refusal: Refusal, showsWords: Bool) -> some View {
        let text = TranscriberRecordingBarLogic.refusalText(refusal.mode)
        return HStack(spacing: TranscriberTheme.spacing4) {
            TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state, label: showsWords ? nil : text)
                .foregroundStyle(TranscriberTheme.warningText)
                .help(text)
            if showsWords {
                Text(text)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.warningText)
                    .lineLimit(1)
                    .fixedSize()
            }
            Button(action: refusal.onRetry) {
                TranscriberButtonLabel(TranscriberRecordingBarLogic.retryTitle, size: Self.controlSize)
            }
            .buttonStyle(.transcriber(.quiet, size: Self.controlSize, extendsHitArea: true))
            .fixedSize()
        }
    }

    // MARK: - Buttons

    private func markButton(showsWords: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberIcon(.bookmarkSimple, size: TranscriberTheme.glyphSmall)
                if showsWords {
                    Text(TranscriberRecordingBarLogic.markTitle)
                        .font(Self.controlSize.font())
                        .lineLimit(1)
                }
            }
            .foregroundStyle(TranscriberTheme.textPrimary)
            .padding(.horizontal, rem(Self.controlSize.sidePadding))
        }
        .buttonStyle(.transcriber(.secondary, size: Self.controlSize, extendsHitArea: true))
        .disabled(!isEnabled)
        .help("Mark this moment (\(MeetingDetailShortcuts.mark.label))")
        .accessibilityLabel(TranscriberRecordingBarLogic.markTitle)
        .fixedSize()
        .transcriberPictureState(ringsMark ? .focused : nil)
    }

    private var pauseButton: some View {
        Button(action: onTogglePause) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberIcon(isPaused ? .play : .pause, size: TranscriberTheme.glyphSmall, weight: .state)
                Text(TranscriberRecordingBarLogic.pauseButtonTitle(isPaused: isPaused))
                    .font(Self.controlSize.font())
                    .lineLimit(1)
            }
            .foregroundStyle(TranscriberTheme.textPrimary)
            .padding(.horizontal, rem(Self.controlSize.sidePadding))
        }
        .buttonStyle(.transcriber(.secondary, size: Self.controlSize, extendsHitArea: true))
        .disabled(!isEnabled)
        .help(isPaused ? "Resume recording" : "Pause recording")
        .fixedSize()
    }

    private var stopButton: some View {
        Button(action: onStop) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberIcon(.stop, size: TranscriberTheme.glyphSmall, weight: .state)
                Text(TranscriberRecordingBarLogic.stopTitle)
                    .font(TranscriberTheme.captionSemibold())
                    .lineLimit(1)
            }
            .foregroundStyle(TranscriberTheme.onRecordingFill)
            .padding(.horizontal, rem(Self.controlSize.sidePadding))
        }
        .buttonStyle(.transcriber(.recording, size: Self.controlSize, extendsHitArea: true))
        .disabled(!isEnabled)
        .help("Stop recording")
        .fixedSize()
    }

    private var divider: some View {
        Rectangle()
            .fill(TranscriberTheme.surfaceBorder)
            .frame(width: 1, height: rem(MeetingPageMetrics.recordingDividerHeight))
            .accessibilityHidden(true)
    }

    // MARK: - Sound

    /// The wave, with the words that nothing is heard before flat bars. It fills the room between
    /// the controls.
    private func sound(keepsFloor: Bool) -> some View {
        let floor = keepsFloor ? rem(MeetingPageMetrics.recordingWaveformWidth) : 0
        return HStack(spacing: TranscriberTheme.spacing8) {
            if isSilent {
                Text(TranscriberRecordingBarLogic.quietText)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.warningText)
                    .lineLimit(1)
                    .fixedSize()
            }
            RecordingWave(recorder: recorder, isFlat: isPaused || isSilent, minWidth: floor)
        }
    }
}

// MARK: - 3. PICTURE INPUT

private struct MeetingRecordingRenderRingsMarkKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// A picture of the keyboard ring on Mark alone, which no forced state of the whole page can draw.
    var meetingRecordingRenderRingsMark: Bool {
        get { self[MeetingRecordingRenderRingsMarkKey.self] }
        set { self[MeetingRecordingRenderRingsMarkKey.self] = newValue }
    }
}

// MARK: - 4. WAVE

/// The sound of the last seconds: dots where it was quiet, bars where someone spoke. The smallest
/// view that follows the level, so a new bar or a frame between two bars draws nothing else again.
private struct RecordingWave: View {
    /// Frames between two readings. Enough for the travel to read as smooth.
    private static let frameInterval: TimeInterval = 1.0 / 30

    let recorder: RecordingLevelRecorder
    /// Paused or silent: grey dots that stand still.
    let isFlat: Bool
    /// What the row keeps for the wave before it drops a word.
    let minWidth: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let history = recorder.history
        let arrived = recorder.arrivedAt
        // With Reduce Motion nothing travels: the bars fill from the left as far as the sound is loud.
        let travels = RecordingLevelHistory.travels(isFlat: isFlat, reduceMotion: reduceMotion, arrivedAt: arrived)
        TimelineView(.animation(minimumInterval: Self.frameInterval, paused: !travels)) { timeline in
            let travel = travels ? RecordingLevelHistory.travel(since: arrived, now: timeline.date) : 1
            Canvas { context, size in
                let barWidth = rem(MeetingPageMetrics.recordingWaveformBarWidth)
                let step = barWidth + rem(MeetingPageMetrics.recordingWaveformBarGap)
                // Only whole bars, so a short wave never paints past its own room.
                let count = TranscriberRecordingBarLogic.waveBars(width: size.width)
                let ink = isFlat ? TranscriberTheme.textTertiary : TranscriberTheme.recording
                func draw(x: CGFloat, height: CGFloat, color: Color) {
                    let rect = CGRect(x: x, y: (size.height - height) / 2, width: barWidth, height: height)
                    context.fill(Path(roundedRect: rect, cornerRadius: barWidth / 2), with: .color(color))
                }
                if isFlat {
                    for index in 0..<count { draw(x: CGFloat(index) * step, height: barWidth, color: ink) }
                } else if reduceMotion {
                    let level = history.levels.last ?? 0
                    for index in 0..<count {
                        draw(x: CGFloat(index) * step, height: size.height / 2,
                             color: CGFloat(index) < level * CGFloat(count) ? ink : TranscriberTheme.surfaceBorder)
                    }
                } else {
                    // One bar more than fits: the oldest leaves on the left as the newest comes in on the right.
                    for (index, level) in history.bars(count + 1).enumerated() {
                        draw(x: (CGFloat(index) - travel) * step, height: max(level * size.height, barWidth), color: ink)
                    }
                }
            }
        }
        .frame(height: rem(MeetingPageMetrics.recordingWaveformHeight))
        // The ideal width is the floor the row measures with, so the wave still grows into free room.
        .frame(minWidth: minWidth, idealWidth: minWidth, maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: {
            recorder.shownBars = TranscriberRecordingBarLogic.waveBars(width: $0)
        }
        .accessibilityHidden(true)
    }
}

@MainActor
extension MeetingLevelMeter {
    /// Feeds the wave recorder from the readings, ten bars a second, and rests the wave when the
    /// meter stops reading. Starting the feed starts the count of bars from the next reading, so
    /// the first bar after the bar appears or after a pause lands a tenth of a second later, as
    /// it did when a loop of its own ten readings a second fed the wave.
    func feedBars(recorder: RecordingLevelRecorder, isPaused: Bool) {
        clearBarFeed()
        fedRecorder = recorder
        guard !isPaused else { return }
        barReading = { [weak self, weak recorder] in
            guard let self, let recorder else { return }
            recorder.add(self.level)
        }
        readingStopped = { [weak recorder] in
            recorder?.rest()
        }
    }

    /// Stops feeding this wave. The readings go on without it, and nothing is fed again until a
    /// feed is installed. When one bar replaces another, the new bar can appear before the old one
    /// leaves, so a wave that no longer holds the feed ends nothing.
    func stopFeedingBars(recorder: RecordingLevelRecorder) {
        guard fedRecorder === recorder else { return }
        clearBarFeed()
    }

    private func clearBarFeed() {
        fedRecorder = nil
        barReading = nil
        readingStopped = nil
        readingsSinceBar = 0
    }
}

/// Takes its bars from the meter while the bar is on screen. While the meter does not read the
/// window is covered or gone, so nothing feeds the wave and nothing counts as silence. When the
/// meter reads again the next bars come from its readings by themselves.
private struct RecordingLevelReader: View {
    let meter: MeetingLevelMeter
    let recorder: RecordingLevelRecorder
    let isPaused: Bool

    var body: some View {
        Color.clear
            .readsMeetingLevel(meter)
            .onChange(of: isPaused, initial: true) { _, paused in
                meter.feedBars(recorder: recorder, isPaused: paused)
            }
            .onDisappear { meter.stopFeedingBars(recorder: recorder) }
            .accessibilityHidden(true)
    }
}
