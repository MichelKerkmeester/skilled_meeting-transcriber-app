// ───────────────────────────────────────────────────────────────
// MODULE: Notch State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the notch, the island and the Quill panels, for the screenshot reference. Every
// name, title and address in them is invented.
import SwiftUI
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum NotchStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] { [] }

    static func components() -> [Shot] {
        [
            Shot(name: "island-paused-clock",
                 state: "The paused recording island: the amber word Paused beside the standing recorded time, the flat grey line and Resume, floating with 04:12 and beside the camera housing with 1:02:04",
                 size: nil, fitWidth: 720) { _ in
                AnyView(
                    pausedIslandRows
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .background(TranscriberTheme.backgroundBase)
                )
            }.atActualSize(),
            Shot(name: "question-panel",
                 state: "The question panel under the notch and floating: two short answers, a typed answer and four long ones",
                 size: nil, fitWidth: 940) { _ in AnyView(questionPanels) },
            Shot(name: "notch-bar-with-panel",
                 state: "The notch bar with an open panel under it as one black shape: the working instruction, the Quill answer, the question panel, the status line and the transcript panel, each centered under the bar, with no line between bar and panel and only the panel's bottom corners round",
                 size: nil, fitWidth: 640) { _ in
                AnyView(
                    barWithPanelRows
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .background(TranscriberTheme.backgroundBase)
                )
            },
        ]
    }

    private static var pausedIslandRows: some View {
        let floating = NotchIndicatorGeometry.presentation(
            screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 954), topInset: 0, left: nil, right: nil)
        return VStack(alignment: .leading, spacing: 20) {
            row("paused") { pausedIsland(floating, clock: "04:12", elapsed: 252) }
            row("paused, housing") { pausedIsland(geometry, clock: "1:02:04", elapsed: 3_724) }
        }
    }

    /// The island as the controller lays it out for a pause, with the recorded time standing still.
    private static func pausedIsland(_ bar: NotchIndicatorGeometry, clock: String, elapsed: TimeInterval) -> some View {
        let icon = MenuBarIconRenderer.make(choice: AppConfig().menuBarIcon)
            ?? TranscriberGlyphImage.image(.waveform, size: 18, badge: .microphone)
        icon.isTemplate = true
        let start = SampleLibrary.base
        var recorded = MeetingRecordedTime(startedAt: start)
        recorded.setPaused(true, at: start.addingTimeInterval(elapsed))
        return RecordingIslandView(
            geometry: bar.recordingIsland(in: screen, pause: (word: "Paused", clock: clock)),
            title: "Paused", meetingStatus: nil, icon: icon, accent: NSColor(TranscriberTheme.recording),
            paused: true, power: { -30 }, recordedTime: { recorded },
            onCancel: {}, onOpenHome: {}, onTogglePause: {}, onStop: {})
    }

    /// The bar with each open panel under it, placed by the notch geometry, so bar and panel read
    /// as one black shape with no line between them.
    private static var barWithPanelRows: some View {
        VStack(alignment: .leading, spacing: 24) {
            row("instruction") {
                barWithPanel { width in
                    let request = "Make this shorter and more conversational."
                    let results = [NotchToolResult(ComputerUseTraceEvent(
                        kind: "tool_result", title: "Tool result", body: "Opened Calendar (already running)",
                        compactSummary: "Opened app", status: "executed"))].compactMap { $0 }
                    let panel = NotchLiveInstructionView(
                        instruction: request, status: "Working", appName: "Calendar", appIcon: nil,
                        accent: TranscriberTheme.accent, toolResults: results, onCollapse: {}, onCancel: {})
                    return (panel, width, NotchInstructionLayout.workingHeight(instruction: request, toolResults: results, width: width))
                }
            }
            row("Quill answer") {
                barWithPanel { _ in
                    // The controller gives the answer the bar's width, not the instruction's.
                    let width = min(geometry.frame().width, screen.width)
                    let answer = "We would move the beta to Friday and keep the old export path until the migration finishes."
                    let question = "What did we decide about the beta?"
                    let natural = QuillAssistantLayout.contentHeight(answer: answer, question: question, width: width)
                    let height = QuillAssistantLayout.height(contentHeight: natural)
                    let panel = QuillAssistantView(answer: answer, question: question,
                                                   contentHeight: max(1, height - QuillAssistantLayout.chromeHeight),
                                                   onFollowUp: {}, onDismiss: {})
                    return (panel, width, height)
                }
            }
            row("question") {
                barWithPanel { width in
                    let session = ComputerUseQuestionSession(question: short) { _ in }
                    let size = ComputerUseQuestionLayout.size(for: short,
                                                              in: CGRect(x: 0, y: 0, width: width, height: 982))
                    let panel = ComputerUseQuestionView(session: session, notch: true, onCollapse: {},
                                                        accent: TranscriberTheme.accent)
                    return (panel, size.width, size.height)
                }
            }
            row("status line") {
                barWithPanel { _ in
                    // The controller hangs the status line under the cutout, 380 points wide and 64 high.
                    let panel = NotchStatusView(message: "Opening Calendar")
                    return (panel, 380, 64)
                }
            }
            row("transcript") {
                barWithPanel { _ in
                    let model = FloatingMeetingTranscriptModel()
                    model.isPresented = true
                    model.captureMode = MeetingCaptureModePresentation(mode: .call)
                    // The recorded time stands still from the pause on, so every run draws the same time.
                    let start = SampleLibrary.base
                    var recorded = MeetingRecordedTime(startedAt: start)
                    recorded.setPaused(true, at: start.addingTimeInterval(1_458))
                    model.timeline = { LiveTranscriptTimeline(meetingStart: start, recorded: recorded) }
                    model.update(transcript: SampleLibrary.liveTranscript, partialYou: "",
                                 partialOthers: "And the release note goes out")
                    let size = FloatingMeetingTranscriptLayout.panelSize()
                    // The controller gives the transcript the bar's width, not its own 360 points.
                    let width = max(size.width, min(geometry.frame().width, screen.width))
                    let panel = FloatingMeetingTranscriptPanelView(model: model, usesNotchBackground: true,
                                                                   width: width,
                                                                   onHoverChanged: { _ in }, onOpenNotes: {},
                                                                   onDismiss: {}, onTogglePause: {},
                                                                   onSetCaptureMode: { _ in })
                    return (panel, width, size.height)
                }
            }
        }
        // The gallery declares its state: every control rests, so a desk hover during the render
        // cannot light one while the others stay dark.
        .transcriberPictureState(.rest)
    }

    private static func row(_ label: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .center, spacing: 16) {
            Text(label)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: 130, alignment: .leading)
            content()
        }
    }

    private static let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)

    /// The wings come from the rule the app uses beside a camera housing of 180 points.
    private static var geometry: NotchIndicatorGeometry {
        let cutout = CGRect(x: screen.midX - 90, y: screen.maxY - 32, width: 180, height: 32)
        return NotchIndicatorGeometry.resolve(
            screen: screen, topInset: cutout.height,
            left: CGRect(x: screen.minX, y: cutout.minY, width: cutout.minX - screen.minX, height: cutout.height),
            right: CGRect(x: cutout.maxX, y: cutout.minY, width: screen.maxX - cutout.maxX, height: cutout.height))
            ?? NotchIndicatorGeometry(cutout: cutout, wingWidth: 110)
    }

    /// The notch bar with one open panel under it, placed by the notch geometry as the controller
    /// places them: the bar from the geometry's frame at the screen's top edge, the panel centered
    /// on the bar under the cutout. The closure gets the instruction panel's width and returns the
    /// panel with its fitted width and height.
    private static func barWithPanel<Panel: View>(_ panel: (CGFloat) -> (Panel, CGFloat, CGFloat)) -> some View {
        let barFrame = geometry.frame()
        let (content, panelWidth, panelHeight) = panel(geometry.instructionWidth(in: screen))
        let panelOriginX = geometry.expandedOriginX(width: panelWidth, in: screen)
        let originX = min(barFrame.minX, panelOriginX)
        let width = max(barFrame.maxX, panelOriginX + panelWidth) - originX
        return ZStack(alignment: .topLeading) {
            notchBar(geometry: geometry)
                .offset(x: barFrame.minX - originX)
            content
                .frame(width: panelWidth, height: panelHeight)
                .offset(x: panelOriginX - originX, y: barFrame.height)
        }
        .frame(width: width, height: barFrame.height + panelHeight, alignment: .topLeading)
        .environment(\.transcriberZoomExempt, true)
    }

    /// The notch bar as the controller draws it for a working dictation with an open panel: the
    /// left wing with the menu bar icon, the title and the collapse caret, the black camera
    /// cutout, and the right wing with the working spinner and the cancel control, on the one
    /// hardware black with square bottom corners while the panel hangs under it.
    private static func notchBar(geometry: NotchIndicatorGeometry) -> some View {
        let icon = MenuBarIconRenderer.make(choice: "transcriber")
            ?? TranscriberGlyphImage.image(.waveform, size: 18, badge: .microphone)
        icon.isTemplate = true
        return HStack(spacing: 0) {
            HStack(spacing: TranscriberTheme.fixed.spacing4) {
                HStack(spacing: TranscriberTheme.fixed.spacing6) {
                    Image(nsImage: icon).resizable().scaledToFit()
                        .frame(width: TranscriberTheme.fixed.glyphMedium, height: TranscriberTheme.fixed.glyphMedium)
                    Text("Dictation")
                        .font(TranscriberTheme.fixed.font(size: RecordingIslandLayout.titleSize, weight: .semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                }
                .frame(maxWidth: .infinity, minHeight: TranscriberTheme.fixed.compactControlHeight, alignment: .leading)
                TranscriberIcon(.caretUp, size: TranscriberTheme.fixed.glyphSmall)
                    .frame(width: TranscriberTheme.fixed.compactControlHeight,
                           height: TranscriberTheme.fixed.compactControlHeight)
            }
            .padding(.horizontal, TranscriberTheme.fixed.spacing8)
            .frame(width: geometry.wingWidth)

            // The physical camera region stays black and noninteractive.
            TranscriberTheme.hardwareBlack.frame(width: geometry.cutout.width)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            HStack(spacing: TranscriberTheme.fixed.spacing4) {
                ProgressView().transcriberSpinner().tint(TranscriberTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                TranscriberIcon(.x, size: TranscriberTheme.fixed.glyphSmall)
                    .frame(width: TranscriberTheme.fixed.compactControlHeight,
                           height: TranscriberTheme.fixed.compactControlHeight)
                    .background {
                        Circle().fill(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacitySubtle))
                    }
                    .overlay {
                        Circle().strokeBorder(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacitySubtle),
                                              lineWidth: TranscriberTheme.fixed.hairline)
                    }
            }
            .padding(.horizontal, TranscriberTheme.fixed.spacing4)
            .frame(width: geometry.rightWingWidth)
        }
        .environment(\.transcriberZoomExempt, true)
        .foregroundStyle(TranscriberTheme.textPrimary)
        .frame(width: geometry.frame().width, height: geometry.frame().height)
        .background(TranscriberTheme.hardwareBlack)
        // The resting edge light keeps its bottom line pushed past the clip while a panel is open,
        // so no light line stands between the bar and the panel.
        .overlay {
            UnevenRoundedRectangle(bottomLeadingRadius: 0, bottomTrailingRadius: 0)
                .strokeBorder(
                    LinearGradient(colors: [TranscriberTheme.accent.opacity(0.18),
                                            TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacityFaint),
                                            TranscriberTheme.accent.opacity(0.18 * 0.6)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: NotchInstructionMetrics.accentBorderWidth)
                .padding(.bottom, -TranscriberTheme.fixed.spacing2)
                .allowsHitTesting(false)
        }
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 0, bottomTrailingRadius: 0))
        .preferredColorScheme(.dark)
    }

    private static let short = ComputerUseQuestion(question: "Which calendar should the review go into?",
                                                   options: ["Work", "Home"])
    private static let long = ComputerUseQuestion(
        question: "The invite has no time yet. When should the review start?",
        options: ["Tomorrow at ten, before the planning call, with half an hour for open points",
                  "Thursday afternoon, after the pilot group has sent the rest of its feedback",
                  "Next Monday, so everyone can read the notes first", "Ask me again later"])

    private static var questionPanels: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(spacing: 20) {
                panel(short, notch: true)
                panel(short, notch: false, text: "The shared one")
            }
            VStack(spacing: 20) {
                panel(long, notch: true)
                panel(long, notch: false)
            }
        }
        .padding(20)
        // The gallery declares its state: every answer row rests, so a desk hover during the
        // render cannot light one row while the others stay dark.
        .transcriberPictureState(.rest)
    }

    private static func panel(_ question: ComputerUseQuestion, notch: Bool, text: String = "") -> some View {
        let session = ComputerUseQuestionSession(question: question) { _ in }
        session.text = text
        let size = ComputerUseQuestionLayout.size(for: question, in: CGRect(x: 0, y: 0, width: 1512, height: 944))
        return ComputerUseQuestionView(session: session, notch: notch, onCollapse: notch ? {} : nil,
                                       accent: TranscriberTheme.accent)
            .frame(width: size.width, height: size.height)
    }
}
