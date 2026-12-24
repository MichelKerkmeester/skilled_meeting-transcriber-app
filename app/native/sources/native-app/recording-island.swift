// ───────────────────────────────────────────────────────────────
// MODULE: Recording Island
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `TranscriberTheme.fixed`, like the rest of the notch.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. LAYOUT
/// The recording island's fixed slots. The eye measures between what is drawn, and a bare control's
/// glyph is smaller than its click target, while Stop draws a plate out to the edge of its own. So
/// every gap is set between what is drawn: one even `gap` between discard, the label, the waveform,
/// pause and Stop's plate, and the same at each end. The slots are fixed, so the pill never grows or
/// shrinks while the level moves. Only a notice or the standing clock of a pause widens the label,
/// and it grows the pill to the left, so the waveform, pause and stop never move.
enum RecordingIslandLayout {
    /// The space the eye sees between two neighbours and at each end.
    static let gap = TranscriberTheme.fixed.spacing12
    static let control = TranscriberTheme.fixed.compactControlHeight
    /// The width a discard, pause or stop glyph draws, centred in its control.
    static let controlInk = TranscriberTheme.fixed.spacing10
    /// The empty edge a control already carries on each side of its glyph.
    static let controlMargin = (control - controlInk) / 2
    /// Slot spacing beside one control, whose own margin is part of the gap.
    static let controlGap = gap - controlMargin
    /// Slot spacing between a bare control and a plated one, where only the glyph carries a margin.
    static let controlPairGap = controlGap
    static let labelWidth: CGFloat = 70
    /// The widest label a notice may take before it shrinks and then truncates.
    static let noticeWidth: CGFloat = 400
    static let iconGap = TranscriberTheme.fixed.spacing6
    /// The space between the word of a pause and the clock that stands beside it.
    static let clockGap = TranscriberTheme.fixed.spacing6
    static let iconSize = TranscriberTheme.fixed.glyphMedium
    static let lineSize: CGFloat = 12
    static let titleSize: CGFloat = 11
    static let statusSize: CGFloat = 11
    static let barCount = 9
    static let barWidth = TranscriberTheme.fixed.spacing2
    static let barSpacing = TranscriberTheme.fixed.spacing3
    static let barMinimumHeight = TranscriberTheme.fixed.spacing3
    static let barMaximumHeight = TranscriberTheme.fixed.spacing16
    /// The space between a floating island and the screen's top edge.
    static let edgeClearance = TranscriberTheme.fixed.spacing3

    /// The word a paused island draws and the recorded time that stands beside it.
    typealias Pause = (word: String, clock: String)

    static var waveformWidth: CGFloat {
        CGFloat(barCount) * barWidth + CGFloat(barCount - 1) * barSpacing
    }

    /// The label slot a notice needs to read in full. The app writes notices as whole sentences,
    /// which the Meeting slot would cut after a few letters. The line that names the meeting under
    /// a short notice has to fit as well. Without a notice, a pause needs room for its word and clock.
    static func labelWidth(notice: String?, floating: Bool, status: String? = nil, pause: Pause? = nil) -> CGFloat {
        guard let notice else { return pause.map(pausedLabelWidth) ?? labelWidth }
        let second = RecordingIslandCopy.status(status, title: notice, floating: floating)
        let font = TranscriberTheme.nativeFont(size: second == nil ? lineSize : titleSize, weight: .semibold, scale: 1)
        var text = (notice as NSString).size(withAttributes: [.font: font]).width
        if let second {
            let secondFont = TranscriberTheme.nativeFont(size: statusSize, weight: .regular, scale: 1)
            text = max(text, (second as NSString).size(withAttributes: [.font: secondFont]).width)
        }
        return min(noticeWidth, max(labelWidth, iconSize + iconGap + ceil(text) + 1))
    }

    private static func pausedLabelWidth(_ pause: Pause) -> CGFloat {
        let font = TranscriberTheme.nativeFont(size: lineSize, weight: .semibold, scale: 1)
        func width(_ text: String) -> CGFloat { ceil((text as NSString).size(withAttributes: [.font: font]).width) }
        return max(labelWidth, iconSize + iconGap + width(pause.word) + clockGap + width(pause.clock) + 1)
    }

    /// Discard, the label and the waveform, with the gap before discard.
    static var leadingWidth: CGFloat {
        controlGap + control + controlGap + labelWidth + gap + waveformWidth
    }

    /// The leading parts beside a camera housing.
    static var leftWingWidth: CGFloat { leadingWidth + gap }

    /// Pause and stop, which fit inside the 78 point clearance the menu bar's privacy item needs.
    static var rightWingWidth: CGFloat {
        controlGap + control + controlPairGap + control + gap
    }

    /// All five parts in one row, for a display without a camera housing.
    static var floatingWidth: CGFloat {
        leadingWidth + rightWingWidth
    }

    /// The floating capsule sits inside the menu bar with clearance above and below it, and
    /// never gets shorter than a control plus a hairline of air.
    static func floatingHeight(menuBarHeight: CGFloat) -> CGFloat {
        max(control + 2, menuBarHeight - 2 * edgeClearance)
    }

    /// How many steps a bar sits from the centre, so the newest level shows in the middle and
    /// older levels travel outwards.
    static func rippleDistance(index: Int, count: Int) -> Int {
        abs(index - (count - 1) / 2)
    }

    /// One solid bar, centred vertically and never shorter than the visible minimum.
    static func barFrame(index: Int, amplitude: CGFloat, bounds: CGRect) -> CGRect {
        let level = max(0, min(1, amplitude))
        let tallest = max(barMinimumHeight, min(barMaximumHeight, bounds.height))
        let height = barMinimumHeight + (tallest - barMinimumHeight) * level
        let originX = bounds.midX - waveformWidth / 2 + CGFloat(index) * (barWidth + barSpacing)
        return CGRect(x: originX, y: bounds.midY - height / 2, width: barWidth, height: height)
    }
}

// MARK: - 3. VIEW
/// The pill beside the camera housing while a meeting records: discard, the recorded time, the
/// live waveform, pause and stop. A paused meeting says Paused beside its standing clock and a
/// notice takes the time's place. Beside a housing the camera region stays black between the
/// wings. Without one the island floats as a capsule just below the screen edge.
struct RecordingIslandView: View {
    let geometry: NotchIndicatorGeometry
    let title: String
    let meetingStatus: String?
    let icon: NSImage
    let accent: NSColor
    let paused: Bool
    var activationID = 0
    let power: () -> Float
    var frozenLevels: [CGFloat]? = nil
    /// The recorded time of the meeting. Nil keeps the title in the label slot.
    var recordedTime: () -> MeetingRecordedTime? = { nil }
    /// A fixed moment for a render, so the time draws the same second on every run.
    var frozenNow: Date? = nil
    let onCancel: () -> Void
    let onOpenHome: () -> Void
    let onTogglePause: () -> Void
    let onStop: () -> Void
    var onHover: (Bool) -> Void = { _ in }
    /// True while a panel hangs under the island, which then takes square bottom corners and no
    /// bottom line, so the two read as one black shape.
    var panelOpen = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private typealias Layout = RecordingIslandLayout

    private var labelWidth: CGFloat { Layout.labelWidth + geometry.islandNoticeWidth }

    private var floating: Bool { geometry.cutout.width == 0 }

    private var shape: UnevenRoundedRectangle {
        let height = geometry.frame().height
        if floating {
            return UnevenRoundedRectangle(cornerRadii: .init(
                topLeading: height / 2, bottomLeading: panelOpen ? 0 : height / 2,
                bottomTrailing: panelOpen ? 0 : height / 2, topTrailing: height / 2))
        }
        // The housed island continues the camera housing, whose corner the panel corner token draws.
        let corner = panelOpen ? 0 : TranscriberTheme.fixed.cornerPanel
        return UnevenRoundedRectangle(bottomLeadingRadius: corner, bottomTrailingRadius: corner)
    }

    var body: some View {
        let frame = geometry.frame()
        HStack(spacing: 0) {
            if floating {
                HStack(spacing: 0) {
                    leading
                    trailing
                }
                .frame(width: frame.width)
            } else {
                leading
                    .padding(.trailing, Layout.gap)
                    .frame(width: geometry.wingWidth, alignment: .trailing)

                // The physical camera region must stay black and noninteractive.
                TranscriberTheme.hardwareBlack.frame(width: geometry.cutout.width).allowsHitTesting(false)
                    .accessibilityHidden(true)

                trailing
                    .frame(width: geometry.rightWingWidth, alignment: .leading)
            }
        }
        // The quiet style draws nothing at rest and adds the shared hover, press and focus feedback.
        .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
        .environment(\.transcriberZoomExempt, true)
        .foregroundStyle(TranscriberTheme.textPrimary)
        .frame(width: frame.width, height: frame.height)
        // The island continues the camera housing, which is hardware black on every display.
        .background(TranscriberTheme.hardwareBlack)
        .overlay {
            shape.strokeBorder(
                LinearGradient(colors: [Color(nsColor: accent).opacity(TranscriberTheme.opacityMedium),
                                        TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacitySubtle),
                                        Color(nsColor: accent).opacity(TranscriberTheme.opacityLight)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: TranscriberTheme.fixed.hairline
            )
            // Pushed past the clip while a panel is open, which drops the bottom line.
            .padding(.bottom, panelOpen ? -TranscriberTheme.fixed.spacing2 : 0)
            .allowsHitTesting(false)
        }
        .clipShape(shape)
        .onHover(perform: onHover)
        .preferredColorScheme(.dark)
        .ignoresSafeArea()
    }

    private var leading: some View {
        HStack(spacing: 0) {
            discardButton
                .padding(.horizontal, Layout.controlGap)
            label
                .padding(.trailing, Layout.gap)
            waveform
        }
        .frame(width: Layout.leadingWidth + geometry.islandNoticeWidth, alignment: .leading)
    }

    private var trailing: some View {
        HStack(spacing: Layout.controlPairGap) {
            pauseButton
            stopButton
        }
        .padding(.leading, Layout.controlGap)
        // Stop's plate is drawn to the edge of its slot, so the end takes the whole gap.
        .padding(.trailing, Layout.gap)
    }

    /// The trash glyph the app's menus give the same action, so the control never reads as Hide.
    private var discardButton: some View {
        Button(action: onCancel) {
            TranscriberStoredIcon(symbol: MeetingDiscardCopy.symbol, size: TranscriberTheme.fixed.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: Layout.control, height: Layout.control)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(MeetingDiscardCopy.accessibilityLabel)
        .help(MeetingDiscardCopy.help)
    }

    /// A pause that no notice has taken over.
    private var showsPause: Bool { paused && meetingStatus == nil }

    private var status: String? {
        RecordingIslandCopy.status(meetingStatus, title: title, floating: floating)
    }

    /// The time stands in the label slot while the meeting records without a notice. It ticks in
    /// its own timeline, so the waveform and the controls never redraw with it. The clock of a
    /// pause stands still and needs no timeline.
    @ViewBuilder private var label: some View {
        if meetingStatus != nil {
            labelButton(time: nil, now: .now)
        } else if paused {
            labelButton(time: recordedTime(), now: frozenNow ?? .now)
        } else if let frozenNow {
            labelButton(time: recordedTime(), now: frozenNow)
        } else {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                labelButton(time: recordedTime(), now: context.date)
            }
        }
    }

    private func labelButton(time: MeetingRecordedTime?, now: Date) -> some View {
        let clock = time?.clock(at: now)
        return Button(action: onOpenHome) {
            HStack(spacing: Layout.iconGap) {
                Image(nsImage: icon).resizable().scaledToFit()
                    .frame(width: Layout.iconSize, height: Layout.iconSize)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: Layout.clockGap) {
                        // The running time takes the title's place. A pause keeps its word, amber
                        // beside flat grey bars, and stands the white clock next to it.
                        Text(paused ? title : clock ?? title)
                            .monospacedDigit()
                            .foregroundStyle(showsPause ? TranscriberTheme.warningText : TranscriberTheme.textPrimary)
                        if paused, let clock {
                            Text(clock)
                                .monospacedDigit()
                                .foregroundStyle(TranscriberTheme.textPrimary)
                        }
                    }
                    .font(TranscriberTheme.fixed.font(size: status == nil ? Layout.lineSize : Layout.titleSize,
                                                      weight: .semibold))
                    if let status {
                        Text(status)
                            .font(TranscriberTheme.fixed.font(size: Layout.statusSize))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.9)
                // Two lines are a little taller than a control. Their own height keeps the text at
                // its size, which only a missing width may shrink.
                .fixedSize(horizontal: false, vertical: true)
                // Letters that hang below the second line would leave it less air than the first
                // line has above, so two lines stand a point higher.
                .offset(y: status == nil ? 0 : -1)
            }
            // The paused label hugs its text and the flat line beside it takes up what is left of
            // the slot, so the gap stays even.
            .frame(width: showsPause ? nil : labelWidth, height: Layout.control, alignment: .leading)
            .frame(maxWidth: labelWidth, alignment: .leading)
            .fixedSize(horizontal: showsPause, vertical: false)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(title). \(meetingStatus.map { $0 + ". " } ?? "")Open \(AppIdentity.displayName) home")
        // VoiceOver reads the time when it lands here and is told not to follow every second.
        .accessibilityValue(time.map { RecordingIslandCopy.spokenTime($0.seconds(at: now)) } ?? "")
        .accessibilityAddTraits(time == nil || paused ? [] : .updatesFrequently)
        .help(meetingStatus == nil ? "Open \(AppIdentity.displayName) home" : title)
    }

    /// The bars hold their slot while paused, so pausing never shifts the controls beside them.
    private var waveform: some View {
        Group {
            if paused {
                Capsule()
                    .fill(TranscriberTheme.textTertiary)
                    .frame(height: Layout.barMinimumHeight)
            } else {
                NotchWaveform(power: power, scrolling: false, reduceMotion: reduceMotion, accent: accent,
                              style: .island, frozenLevels: frozenLevels)
            }
        }
        .frame(minWidth: Layout.waveformWidth, maxWidth: paused ? .infinity : Layout.waveformWidth)
        .frame(height: Layout.barMaximumHeight)
        .accessibilityHidden(true)
    }

    private var pauseButton: some View {
        Button(action: onTogglePause) {
            TranscriberIcon(paused ? .play : .pause, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                .frame(width: Layout.control, height: Layout.control)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(paused ? "Resume meeting" : "Pause meeting")
        .help(paused ? "Resume meeting" : "Pause meeting")
    }

    /// Stop is a coral glyph on the shared secondary plate everywhere but the recording bar, so
    /// the island never draws the filled recording style. The explicit foreground keeps the
    /// glyph accent against the plate's primary ink.
    private var stopButton: some View {
        Button(action: onStop) {
            TranscriberIcon(.stop, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                .foregroundStyle(Color(nsColor: accent))
                .frame(width: Layout.control, height: Layout.control)
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.secondary, size: .compact, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
        .accessibilityLabel("Stop meeting recording")
        .help("Stop and save meeting")
    }
}

// MARK: - 4. COPY
enum RecordingIslandCopy {
    /// The second label line, which names the meeting while the title shows a short notice. The
    /// title already says Meeting or Paused by itself, and the floating capsule is only as tall
    /// as one line with air around it, so neither draws a second one.
    static func status(_ meetingStatus: String?, title: String, floating: Bool) -> String? {
        guard !floating, let meetingStatus else { return nil }
        return meetingStatus == title ? nil : meetingStatus
    }

    /// The recorded time in words, such as "4 minutes, 12 seconds".
    static func spokenTime(_ seconds: TimeInterval) -> String {
        Duration.seconds(max(0, seconds.rounded(.down)))
            .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
    }
}
