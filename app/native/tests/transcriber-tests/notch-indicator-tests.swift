// ───────────────────────────────────────────────────────────────
// MODULE: Notch Indicator Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import SwiftUI
import TranscriberCore
@testable import TranscriberApp

@Suite("Notch indicator geometry")
struct NotchIndicatorTests {
    @Test("repeated meeting notices each retain their dismissal deadline")
    @MainActor
    func repeatedMeetingNotice() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        var dismissals: [DispatchWorkItem] = []
        let indicator = FloatingIndicatorController(
            configStore: ConfigStore(supportDirectory: directory),
            scheduleMeetingFeedbackDismissal: { _, item in dismissals.append(item) }
        )
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        indicator.presentsWindows = false
        indicator.setMeetingRecording(true, config: AppConfig())
        indicator.showWarning("Model preparation failed. Try again.")
        indicator.showWarning("Model preparation failed. Try again.")
        #expect(dismissals.count == 2)
        guard dismissals.count == 2 else { return }
        dismissals[0].perform()
        #expect(indicator.meetingFeedbackMessage == "Model preparation failed. Try again.")
        dismissals[1].perform()
        #expect(indicator.meetingFeedbackMessage == nil)
    }

    @MainActor
    private func makeNotch(pointerLocation: @escaping () -> NSPoint = { NSEvent.mouseLocation }) -> NotchIndicatorController {
        NotchIndicatorController(resolveGeometry: { screen in
            NotchIndicatorGeometry(cutout: CGRect(x: screen.frame.midX - 90,
                y: screen.frame.maxY - 32, width: 180, height: 32), wingWidth: 110)
        }, pointerLocation: pointerLocation)
    }

    @Test("overlap state retains the surviving activity and routes Finish and Cancel to dictation")
    @MainActor
    func dictationOverlap() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = ConfigStore(supportDirectory: directory), notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        let config = AppConfig()
        indicator.presentsWindows = false
        var cancelled = 0, finished = 0, stoppedMeeting = 0
        var meetingPauses = 0, meetingDiscards = 0
        indicator.onCancelDictation = { cancelled += 1 }
        indicator.onStopToggleDictation = { finished += 1 }
        indicator.onStopMeeting = { stoppedMeeting += 1 }
        indicator.onToggleMeetingPause = { meetingPauses += 1 }
        indicator.onDiscardMeeting = { meetingDiscards += 1 }
        indicator.setMeetingRecording(true, config: config)
        indicator.showLoading("Owned warmup")
        #expect(indicator.meetingFeedbackMessage == "Owned warmup" && indicator.isShowingLoading)
        #expect(indicator.overlapMeetingStatus == "Meeting recording")
        indicator.cancelNotchActivity()
        #expect(meetingDiscards == 1 && cancelled == 0)
        indicator.hideLoading()
        #expect(indicator.meetingFeedbackMessage == nil && !indicator.isShowingLoading)
        #expect(indicator.state == .recording && indicator.overlapMeetingStatus == nil)
        indicator.toggleNotchMeetingPause()
        indicator.stopNotchMeeting()
        #expect(meetingPauses == 1 && stoppedMeeting == 1)
        for ending in ["end", "hide", "pause", "resume", "dictation", "meeting", "notice"] {
            indicator.setMeetingRecordingPaused(ending == "resume", config: config)
            indicator.pointerInteractionBegan()
            indicator.showLoading("First progress")
            indicator.showLoading("Latest progress")
            #expect(indicator.meetingFeedbackMessage == nil && !indicator.isShowingLoading,
                "Loading must remain deferred throughout a drag")
            switch ending {
            case "hide": indicator.hideLoading()
            case "pause": indicator.setMeetingRecordingPaused(true, config: config)
            case "resume": indicator.setMeetingRecordingPaused(false, config: config)
            case "dictation":
                indicator.setDictationState(.preparing, config: config)
                indicator.setDictationState(.idle, config: config)
            case "meeting":
                indicator.setMeetingRecording(false, config: config)
                indicator.setMeetingRecording(true, config: config)
            case "notice": indicator.showWarning("Newer notice")
            default: break
            }
            indicator.pointerInteractionEnded()
            #expect(indicator.meetingFeedbackMessage == (ending == "end" ? "Latest progress" : (ending == "notice" ? "Newer notice" : nil)))
            #expect(indicator.isShowingLoading == (ending == "end"))
            indicator.hideLoading()
        }
        indicator.setMeetingRecordingPaused(false, config: config)
        // No panel is created: exercise the production redraw decision with an
        // existing floating panel as input, separately from loading ownership.
        for loading in [false, true] {
            for paused in [true, false] {
                #expect(!indicator.shouldRefreshMeetingPausePresentation(paused: paused, hasPanel: true, config: config))
                if loading { indicator.showLoading("Preparing dictation") }
                else { indicator.showWarning("Try dictation again") }
                #expect(indicator.isShowingLoading == loading)
                #expect(!indicator.shouldRefreshMeetingPausePresentation(paused: !paused, hasPanel: true, config: config))
                #expect(indicator.shouldRefreshMeetingPausePresentation(paused: paused, hasPanel: true, config: config),
                    "A pause transition must redraw retired feedback on an existing floating panel")
                indicator.setMeetingRecordingPaused(paused, config: config)
                #expect(indicator.meetingFeedbackMessage == nil)
                #expect(!indicator.isShowingLoading, "Retired loading must not keep meeting hover controls disabled")
                #expect(!indicator.shouldRefreshMeetingPausePresentation(paused: paused, hasPanel: true, config: config))
            }
        }
        for takeover in [false, true] {
            indicator.showLoading("Preparing dictation")
            #expect(indicator.meetingFeedbackMessage != nil && indicator.isShowingLoading)
            if takeover { indicator.setDictationState(.preparing, config: config) }
            else { indicator.setMeetingRecording(false, config: config) }
            #expect(indicator.state == (takeover ? .preparing : .idle))
            #expect(indicator.meetingFeedbackMessage == nil && !indicator.isShowingLoading)
            indicator.setDictationState(.idle, config: config)
            indicator.setMeetingRecording(true, config: config)
        }
        indicator.setMeetingRecording(false, config: config)
        indicator.showLoading("Unrelated background loading")
        indicator.setDictationState(.idle, config: config)
        indicator.setMeetingRecording(false, config: config)
        #expect(indicator.meetingFeedbackMessage == nil && indicator.isShowingLoading)
        indicator.hideLoading()
        indicator.setMeetingRecording(true, config: config)
        for target: DictationState in [.idle, .recording] {
            indicator.setDictationState(.preparing, config: config)
            indicator.setPreparingWaveformWaiting(config: config)
            #expect(indicator.recordingWaveformMode == .waiting)
            indicator.setDictationState(.preparing, config: config)
            #expect(indicator.recordingWaveformMode == .waiting, "Same-state refresh preserves intentional waiting")
            for state: DictationState in [.preparing, .recording, .transcribing] {
                for paused in [false, true] {
                    for reason: BufferedDictationInsertionStopReason? in [nil, .cursorOwnershipLost, .transcriptionFailed] {
                        let text = FloatingIndicatorController.dictationOverlapText(state: state, insertionStopReason: reason)
                        let size = FloatingIndicatorController.dictationOverlapSize(for: text)
                        #expect(size.height == 28)
                        #expect(ceil(text.size().width) + 8 <= size.width - 116)
                        let label = MeetingOverlapTitleView(frame: NSRect(x: 8, y: 0, width: size.width - 116, height: size.height))
                        label.attributedText = text
                        let status = NSRect(x: size.width - 107, y: (size.height - 14) / 2, width: 14, height: 14)
                        #expect(label.frame.maxX <= status.minX, "Text must not overlap the meeting indicator")
                        #expect(label.frame.minY >= 0 && label.frame.maxY <= size.height, "Text must fit within the pill")
                        let bars = (0..<5).map { IndicatorWaveformDynamics.standingBarFrame(index: $0, amplitude: 1, bounds: CGRect(origin: .zero, size: size), overlapsMeeting: true) }
                        #expect(bars.allSatisfy { $0.minX >= status.maxX && $0.maxX <= size.width - 58 }, "Waveform must stay between the meeting status and finish control")
                        if state == .recording && reason == nil {
                            #expect(text.string.hasPrefix("Dictating"))
                            #expect(size.width * size.height < 220 * 40, "The overlap pill should remain compact")
                        }
                    }
                }
            }
            indicator.setDictationState(target, config: config)
            #expect(indicator.state == .recording && indicator.recordingWaveformMode == .level)
            indicator.setDictationState(.idle, config: config)
        }
        indicator.setMeetingRecordingPaused(true, config: config)
        for state: DictationState in [.preparing, .recording, .transcribing] {
            indicator.setDictationState(state, config: config)
            #expect(indicator.overlapMeetingStatus == "Meeting paused")
            notch.onCancel?()
            if state == .recording { notch.onStopRecording?() }
            indicator.stopNotchMeeting()
        }
        #expect(cancelled == 3 && finished == 1 && stoppedMeeting == 1)
        indicator.setDictationState(.idle, config: config)
        #expect(indicator.overlapMeetingStatus == nil)
        indicator.stopNotchMeeting()
        #expect(stoppedMeeting == 2)
        indicator.setDictationState(.recording, config: config)
        #expect(indicator.overlapMeetingStatus == "Meeting paused")
        indicator.setRecordingWaveformWaiting(config: config)
        indicator.setMeetingRecording(false, config: config)
        #expect(indicator.state == .recording && indicator.recordingWaveformMode == .level)
        #expect(indicator.overlapMeetingStatus == nil)
        let ordinary = CGRect(x: 0, y: 0, width: 76, height: 22)
        #expect(indicator.standingWaveformFrame(index: 0, amplitude: 0, bounds: ordinary) ==
            IndicatorWaveformDynamics.standingBarFrame(index: 0, amplitude: 0, bounds: ordinary))
        indicator.cancelNotchActivity()
        #expect(cancelled == 4)

        var transcriptVisible = true, geometry = "expanded"
        var effects: [String] = []
        var compactWrites: [() -> Void] = [], completions: [() -> Void] = []
        let applyGeometry: (Bool, @escaping () -> Void) -> Void = { animated, completion in
            let compact = { geometry = "compact"; effects.append("compact") }
            if animated { compactWrites.append(compact) } else { compact() }
            effects.append("layout")
            completions.append { effects.append("completion"); completion() }
        }
        let restore = { transcriptVisible = true; geometry = "expanded"; effects.append("restore") }
        for _ in 0..<2 {
            let restores = transcriptVisible
            // The renderer normalizes expanded content before compact layout.
            transcriptVisible = false
            effects.removeAll()
            FloatingIndicatorController.applyTransitionGeometry(restoresTranscript: restores, geometry: applyGeometry, restore: restore)
            #expect(transcriptVisible && geometry == "expanded", "Each refresh must restore before returning")
            #expect(effects == ["compact", "layout", "restore"])
            #expect(compactWrites.isEmpty, "Restoring refreshes cannot leave a deferred compact frame")
        }
        transcriptVisible = false
        // Collapse before ordinary animation completions are delivered.
        geometry = "compact"
        compactWrites.forEach { $0() }
        completions.forEach { $0() }
        #expect(!transcriptVisible && geometry == "compact", "A stale completion cannot reopen a collapsed transcript")
        compactWrites.removeAll()
        completions.removeAll()
        effects.removeAll()
        FloatingIndicatorController.applyTransitionGeometry(restoresTranscript: false, geometry: applyGeometry, restore: restore)
        #expect(effects == ["layout"] && compactWrites.count == 1 && completions.count == 1)
        compactWrites.forEach { $0() }
        completions.forEach { $0() }
        #expect(!transcriptVisible && geometry == "compact" && effects == ["layout", "compact", "completion"])
        compactWrites.removeAll()
        completions.removeAll()
        var reconciledGeometry: String?
        FloatingIndicatorController.applyTransitionGeometry(restoresTranscript: false, geometry: applyGeometry,
            restore: restore, onCompletion: { reconciledGeometry = geometry })
        #expect(reconciledGeometry == nil, "Reconciliation must wait for geometry completion")
        compactWrites.forEach { $0() }
        completions.forEach { $0() }
        #expect(reconciledGeometry == "compact")
    }

    @Test("meeting status draws an unclipped recording dot")
    @MainActor
    func meetingStatusDotRendering() throws {
        let view = MeetingOverlapStatusView(frame: NSRect(x: 0, y: 0, width: 14, height: 14))
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 14, pixelsHigh: 14,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        view.draw(view.bounds)
        NSGraphicsContext.restoreGraphicsState()
        #expect((bitmap.colorAt(x: 4, y: 7)?.alphaComponent ?? 0) > 0.5)
        #expect((bitmap.colorAt(x: 9, y: 7)?.alphaComponent ?? 0) > 0.5)
        #expect((bitmap.colorAt(x: 0, y: 7)?.alphaComponent ?? 1) == 0)
        #expect((bitmap.colorAt(x: 13, y: 7)?.alphaComponent ?? 1) == 0)
    }

    @Test("overlap text and recording dot render on the same center line")
    @MainActor
    func overlapTextAndDotAlignment() throws {
        for state: DictationState in [.recording, .transcribing] {
            let text = FloatingIndicatorController.dictationOverlapText(state: state, insertionStopReason: nil)
            let size = FloatingIndicatorController.dictationOverlapSize(for: text)
            let label = MeetingOverlapTitleView(frame: NSRect(x: 8, y: 0, width: size.width - 116, height: size.height))
            label.attributedText = text
            let status = MeetingOverlapStatusView(frame: NSRect(x: size.width - 107, y: 7, width: 14, height: 14))
            let scale: CGFloat = 2
            let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
            let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            context.cgContext.clear(CGRect(x: 0, y: 0, width: bitmap.pixelsWide, height: bitmap.pixelsHigh))
            context.cgContext.scaleBy(x: scale, y: scale)
            context.cgContext.saveGState()
            context.cgContext.translateBy(x: label.frame.minX, y: label.frame.minY)
            label.draw(label.bounds)
            context.cgContext.restoreGState()
            context.cgContext.saveGState()
            context.cgContext.translateBy(x: status.frame.minX, y: status.frame.minY)
            status.draw(status.bounds)
            context.cgContext.restoreGState()
            NSGraphicsContext.restoreGraphicsState()
            var textRows: [Int] = [], dotRows: [Int] = []
            for y in 0..<bitmap.pixelsHigh {
                for x in 0..<bitmap.pixelsWide {
                    guard let color = bitmap.colorAt(x: x, y: y), color.alphaComponent > 0.5 else { continue }
                    if CGFloat(x) / scale < label.frame.maxX { textRows.append(y) }
                    if CGFloat(x) / scale >= status.frame.minX && CGFloat(x) / scale < status.frame.maxX { dotRows.append(y) }
                }
            }
            let textMin = try #require(textRows.min()), textMax = try #require(textRows.max())
            let dotMin = try #require(dotRows.min()), dotMax = try #require(dotRows.max())
            #expect(abs(CGFloat(textMin + textMax - dotMin - dotMax) / 2) <= 2 * scale,
                "Text and recording dot should share a visual center line")
        }
    }

    @Test("overlap control symbols move closer without shrinking their targets")
    @MainActor
    func overlapControlSymbolOffsets() throws {
        _ = NSApplication.shared
        let cell = FloatingIndicatorButtonCell()
        cell.image = try #require(NSImage(systemSymbolName: "stop.fill", accessibilityDescription: nil))
        cell.imagePosition = .imageOnly
        let bounds = NSRect(x: 0, y: 0, width: 28, height: 28)
        let original = cell.imageRect(forBounds: bounds)
        cell.imageHorizontalOffset = 3
        #expect(cell.imageRect(forBounds: bounds).midX == original.midX + 3)
        cell.imageHorizontalOffset = -3
        #expect(cell.imageRect(forBounds: bounds).midX == original.midX - 3)

        func renderedCenter(offset: CGFloat) throws -> CGFloat {
            let button = NSButton(frame: bounds)
            let renderedCell = FloatingIndicatorButtonCell()
            renderedCell.imageHorizontalOffset = offset
            button.cell = renderedCell
            button.title = ""
            button.imagePosition = .imageOnly
            button.image = NSImage(systemSymbolName: "stop.fill", accessibilityDescription: nil)
            button.isBordered = false
            button.contentTintColor = .white
            let bitmap = try #require(button.bitmapImageRepForCachingDisplay(in: bounds))
            button.cacheDisplay(in: bounds, to: bitmap)
            var columns: [Int] = []
            for y in 0..<bitmap.pixelsHigh {
                for x in 0..<bitmap.pixelsWide where (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 {
                    columns.append(x)
                }
            }
            let minimum = try #require(columns.min()), maximum = try #require(columns.max())
            return CGFloat(minimum + maximum) / 2
        }
        let left = try renderedCenter(offset: -3)
        let right = try renderedCenter(offset: 3)
        #expect(right > left, "The rendered icon should move inside the unchanged button target")
    }

    @Test("Quill processing labels the assistant, not the foreground app")
    @MainActor
    func quillHeaderDoesNotImpersonateProvider() throws {
        _ = NSApplication.shared
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: makeTestConfigStore(supportDirectory: directory), notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .custom
        indicator.updateInstructionApp(name: "ChatGPT", bundleID: "com.apple.finder")
        indicator.instructionMode = .quill
        indicator.isToggleDictation = true
        var stops = 0
        indicator.onStopToggleDictation = { stops += 1 }
        indicator.setState(.recording, config: config)
        #expect(indicator.notchInstruction == nil)
        notch.onStopRecording?()
        #expect(stops == 1)
        indicator.showQuilInstruction("A question", config: config)
        #expect(indicator.notchInstruction == "A question")
        #expect(notch.appName == "Quill")
        #expect(notch.appIcon == nil)
        indicator.updateInstructionApp(name: "Another app", bundleID: "com.apple.TextEdit")
        #expect(notch.appName == "Quill")
        #expect(notch.appIcon == nil)
    }

    @Test("Quill answers persist across idle callbacks and collapse, then yield to recording")
    @MainActor
    func quillResponseLifecycle() throws {
        _ = NSApplication.shared
        let screen = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .custom
        indicator.showQuilInstruction("A question", config: config)
        let processingFrame = try #require(notch.screenFrame)
        #expect(notch.expandedPanelFrame != nil)
        // Complete directly from processing, before the controller's idle callback.
        indicator.showQuillAnswer("An answer", question: "A question", config: config, onDismiss: {}, onFollowUp: {})
        #expect(notch.screenFrame == processingFrame)
        indicator.setState(.idle, config: config)
        #expect(notch.quillAnswer == "An answer")
        #expect(notch.quillQuestion == "A question")
        #expect(try #require(notch.expandedPanelFrame).height < 180)
        #expect(notch.expandedPanelFrame != nil)
        #expect(notch.expandedPanelFrame?.width == notch.screenFrame?.width)
        #expect(notch.expandedPanelFrame?.minX == notch.screenFrame?.minX)
        notch.toggleInstructionExpansion()
        #expect(notch.expandedPanelFrame == nil)
        indicator.setState(.idle, config: config)
        indicator.showLoading("Late model preparation")
        indicator.hideLoading()
        #expect(notch.quillAnswer == "An answer")
        #expect(notch.refreshOutcomePlacement(on: screen))
        #expect(notch.expandedPanelFrame == nil)
        notch.toggleInstructionExpansion()
        #expect(notch.expandedPanelFrame != nil)
        indicator.instructionMode = .quill
        indicator.setState(.recording, config: config)
        #expect(notch.quillAnswer == nil)
        #expect(notch.isVisible)
    }

    @Test("Short Quill answers fit their content and long answers have a bounded viewport")
    @MainActor
    func answerSizing() {
        let short = QuillAssistantLayout.contentHeight(answer: "The capital of Azerbaijan is Baku.", question: nil, width: 420)
        let long = QuillAssistantLayout.contentHeight(answer: String(repeating: "A longer explanation with multiple paragraphs.\n\n", count: 40), question: nil, width: 420)
        if let path = ProcessInfo.processInfo.environment["TRANSCRIBER_QUILL_SNAPSHOT"] {
            let height = QuillAssistantLayout.height(contentHeight: short, maximumHeight: 420)
            let view = NSHostingView(rootView: QuillAssistantView(
                answer: "The capital of Azerbaijan is Baku.", question: nil,
                contentHeight: height - QuillAssistantLayout.chromeHeight, onFollowUp: {}, onDismiss: {}))
            view.frame = CGRect(x: 0, y: 0, width: 420, height: height)
            view.layoutSubtreeIfNeeded()
            if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: bitmap)
                try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
        }
        #expect(short > 0)
        #expect(QuillAssistantLayout.height(contentHeight: short, maximumHeight: 420) < 150)
        #expect(long > 420)
        #expect(QuillAssistantLayout.height(contentHeight: long, maximumHeight: 420) == 420)
    }

    @Test("Insertion-stop notice persists during recording and resets before the next session", arguments: [false, true], [false, true])
    @MainActor
    func cursorStopNoticeLifecycle(useNotch: Bool, decoderFailed: Bool) throws {
        _ = NSApplication.shared
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        if useNotch { config.indicatorAnchor = .notch }
        store.save(config)
        indicator.setToggleDictation(true, config: config)
        indicator.setCursorInsertionStopped(true, config: config)
        if decoderFailed {
            indicator.setLiveTranscriptionFailed(config: config)
            // Late cursor loss cannot hide the failure or promise a full result.
            indicator.setCursorInsertionStopped(true, config: config)
            #expect(indicator.insertionStopReason == .transcriptionFailed)
            #expect(indicator.insertionStoppedDetail.contains("available transcript"))
            #expect(indicator.insertionStoppedDetail.contains("recovery when you stop"))
            #expect(!indicator.insertionStoppedDetail.contains("final dictation"))
        } else {
            #expect(indicator.insertionStopReason == .cursorOwnershipLost)
        }
        indicator.setState(.recording, config: config)
        #expect(indicator.cursorInsertionStopped)
        #expect(notch.cursorInsertionStopped == useNotch)
        var stops = 0
        indicator.onStopToggleDictation = { stops += 1 }
        // The warning must not take ownership away from recording controls.
        indicator.handleClick()
        #expect(stops == 1)
        indicator.setState(.transcribing, config: config)
        #expect(!indicator.cursorInsertionStopped)
        #expect(!notch.cursorInsertionStopped)
        indicator.setState(.idle, config: config)
        indicator.setToggleDictation(true, config: config)
        #expect(!indicator.cursorInsertionStopped)
    }

    @Test("Idle feedback uses the selected notch and retains its message",
          arguments: [NotchStatus.loading, .warning, .success, .cursor])
    @MainActor
    func statusRouting(kind: NotchStatus) throws {
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .notch
        store.save(config)
        let message = "Preparing the selected model"
        switch kind {
        case .loading: indicator.showLoading(message)
        case .warning: indicator.showWarning(message)
        case .success: indicator.showSuccess(message)
        case .cursor: indicator.showComputerUseCursor(at: .zero, label: message)
        }
        #expect(notch.isVisible)
        #expect(notch.status == kind)
        #expect(notch.statusMessage == message)
        #expect(notch.expandedPanelFrame != nil)
        indicator.setState(.recording, config: config)
        #expect(notch.status == nil)
        indicator.hideLoading()
        indicator.hideComputerUseCursor()
        #expect(notch.isVisible)
    }

    @Test("Quill warmup and ready feedback stay in the notch with a floating dictation preference")
    @MainActor
    func quillPreparationFeedbackUsesNotch() throws {
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .custom
        store.save(config)
        indicator.showLoading("Preparing models… Mic off", preferNotch: true)
        #expect(notch.status == .loading)
        #expect(notch.isVisible)
        indicator.hideLoading(restoreIdlePresentation: false)
        #expect(!indicator.isShowingLoading)
        indicator.showSuccess("Ready to record", preferNotch: true)
        #expect(notch.status == .success)
        #expect(notch.isVisible)
        indicator.showWarning("Model preparation failed", preferNotch: true)
        #expect(notch.status == .warning)
        indicator.instructionMode = .quill
        indicator.setState(.preparing, config: config)
        #expect(notch.status == nil)
        #expect(notch.isVisible)
        indicator.setState(.recording, config: config)
        indicator.hideLoading(restoreIdlePresentation: false)
        #expect(notch.isVisible)
        #expect(store.load().indicatorAnchor == .custom)
    }

    @Test("Changing progress preserves collapsed disclosure", arguments: [NotchStatus.loading, .cursor])
    @MainActor
    func progressPreservesDisclosure(kind: NotchStatus) throws {
        let screen = try #require(NSScreen.main)
        let notch = makeNotch()
        defer { notch.hide() }
        #expect(notch.showStatus(on: screen, kind: kind, message: "10%"))
        notch.toggleInstructionExpansion()
        #expect(notch.expandedPanelFrame == nil)
        #expect(notch.showStatus(on: screen, kind: kind, message: "20%"))
        #expect(notch.expandedPanelFrame == nil)
        #expect(notch.statusMessage == "20%")
        #expect(notch.showStatus(on: screen, kind: .success, message: "Done", duration: 1))
        #expect(notch.expandedPanelFrame != nil)
    }

    @Test("Existing statuses transfer to the pill when notch geometry disappears",
          arguments: [NotchStatus.loading, .cursor, .warning, .success])
    @MainActor
    func statusDisplayFallback(kind: NotchStatus) throws {
        _ = try #require(NSScreen.main)
        var supported = true
        let notch = NotchIndicatorController(resolveGeometry: { screen in
            supported ? NotchIndicatorGeometry(cutout: CGRect(x: screen.frame.midX - 90,
                y: screen.frame.maxY - 32, width: 180, height: 32), wingWidth: 110) : nil
        })
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .notch
        store.save(config)
        switch kind {
        case .loading: indicator.showLoading("Preparing")
        case .cursor: indicator.showComputerUseCursor(at: .zero, label: "Click")
        case .warning: indicator.showWarning("Notice")
        case .success: indicator.showSuccess("Done")
        }
        #expect(notch.isVisible)
        supported = false
        #expect(indicator.refreshNotchFeedbackPlacement())
        #expect(!notch.isVisible)
        #expect(indicator.currentFrame != nil)
    }

    @Test("Identical loading update rejects unsupported notch geometry")
    @MainActor
    func repeatedProgressFallback() throws {
        let screen = try #require(NSScreen.main)
        var supported = true
        let notch = NotchIndicatorController(resolveGeometry: { screen in
            supported ? NotchIndicatorGeometry(cutout: CGRect(x: screen.frame.midX - 90,
                y: screen.frame.maxY - 32, width: 180, height: 32), wingWidth: 110) : nil
        })
        defer { notch.hide() }
        #expect(notch.showStatus(on: screen, kind: .loading, message: "Preparing"))
        supported = false
        #expect(!notch.showStatus(on: screen, kind: .loading, message: "Preparing"))
        #expect(!notch.isVisible)
    }

    @Test("Progress reuses config and follows settings changes while idle UI is hidden")
    @MainActor
    func progressConfigurationCache() throws {
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        var config = AppConfig()
        config.indicatorAnchor = .notch
        config.showFloatingIndicator = false
        var loads = 0
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch,
            loadFeedbackConfiguration: { loads += 1; return config })
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        indicator.showLoading("Preparing")
        for _ in 0..<10 { indicator.showLoading("Preparing") }
        indicator.showLoading("Downloading 50%")
        #expect(loads == 1)
        #expect(notch.isVisible)
        config.indicatorAnchor = .bottomCenter
        // This is the settings refresh entry point even when showFloatingIndicator is off.
        indicator.refreshMeetingTranscriptPreference(config: config)
        indicator.showLoading("Downloading 50%")
        #expect(!notch.isVisible)
        for _ in 0..<10 { indicator.showLoading("Downloading 50%") }
        #expect(loads == 1)
        config.indicatorAnchor = .notch
        indicator.refreshMeetingTranscriptPreference(config: config)
        indicator.showLoading("Downloading 50%")
        #expect(notch.isVisible)
        #expect(loads == 1)
    }

    @Test("Notices release loading ownership before external-display fallback", arguments: [true, false])
    @MainActor
    func noticeReleasesLoading(success: Bool) throws {
        _ = try #require(NSScreen.main)
        var supported = true
        let notch = NotchIndicatorController(resolveGeometry: { screen in
            supported ? NotchIndicatorGeometry(cutout: CGRect(x: screen.frame.midX - 90,
                y: screen.frame.maxY - 32, width: 180, height: 32), wingWidth: 110) : nil
        })
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .notch
        store.save(config)
        indicator.showLoading("Preparing")
        #expect(indicator.isShowingLoading)
        if success { indicator.showSuccess("Done") } else { indicator.showWarning("Failed") }
        #expect(!indicator.isShowingLoading)
        supported = false
        #expect(indicator.refreshNotchFeedbackPlacement())
        let frame = indicator.currentFrame
        indicator.hideLoading()
        #expect(!indicator.isShowingLoading)
        #expect(indicator.currentFrame == frame)
        #expect(!notch.isVisible)
    }

    @Test("Late loading completion cannot hide a success notice")
    @MainActor
    func loadingCompletionPreservesNotice() throws {
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .notch
        store.save(config)
        indicator.showLoading("Preparing")
        indicator.showSuccess("Ready")
        indicator.hideLoading()
        indicator.refreshIcon()
        #expect(notch.status == .success)
        #expect(notch.statusMessage == "Ready")
    }

    @Test("Feedback falls back to the pill on displays without a notch")
    @MainActor
    func statusFallback() throws {
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let notch = NotchIndicatorController(resolveGeometry: { _ in nil })
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .notch
        store.save(config)
        indicator.showLoading("Preparing")
        #expect(!notch.isVisible)
        #expect(indicator.currentFrame != nil)
        indicator.hideLoading()
        indicator.showSuccess("Done")
        #expect(!notch.isVisible)
        #expect(indicator.currentFrame != nil)
    }

    @Test("Notice dismissal cannot hide a newer recording")
    @MainActor
    func statusDeadline() async throws {
        let screen = try #require(NSScreen.main)
        let notch = makeNotch()
        defer { notch.hide() }
        #expect(notch.showStatus(on: screen, kind: .warning, message: "Notice", duration: 0.05))
        #expect(notch.show(on: screen, title: "Recording", detail: "", recording: true,
            paused: false, meeting: false, handsFree: false, active: true, icon: NSImage(), accent: .red))
        try await Task.sleep(for: .milliseconds(150))
        #expect(notch.isVisible)
        #expect(notch.status == nil)
    }

    @Test("Dismissing transcript restores instructions and preference changes allow reopening")
    @MainActor
    func transcriptRestoresInstruction() throws {
        let screen = try #require(NSScreen.main)
        let notch = makeNotch()
        defer { notch.hide() }
        notch.meetingTranscriptEnabled = true
        _ = notch.show(on: screen, title: "Meeting", detail: "", recording: true,
            paused: false, meeting: true, handsFree: true, active: true, icon: NSImage(),
            accent: .red, instruction: "Review the current action")
        let instructionFrame = try #require(notch.expandedPanelFrame)
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame != nil)
        notch.dismissMeetingTranscript()
        #expect(notch.meetingTranscriptFrame == nil)
        #expect(notch.expandedPanelFrame == instructionFrame)
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame == nil)
        notch.meetingTranscriptEnabled = false
        notch.meetingTranscriptEnabled = true
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame != nil)
        notch.hide()
        #expect(notch.expandedPanelFrame == nil)
    }

    @Test("Moving into the transcript retains it; leaving both surfaces collapses it")
    @MainActor
    func meetingTranscriptPointerTransition() async throws {
        let screen = try #require(NSScreen.main)
        var pointer = NSPoint(x: -10000, y: -10000)
        let notch = makeNotch(pointerLocation: { pointer })
        defer { notch.hide() }
        notch.meetingTranscriptEnabled = true
        _ = notch.show(on: screen, title: "Meeting", detail: "", recording: true,
            paused: false, meeting: true, handsFree: true, active: true, icon: NSImage(), accent: .red)
        notch.setMeetingTranscriptHovered(true)
        let frame = try #require(notch.meetingTranscriptFrame)
        pointer = NSPoint(x: frame.midX, y: frame.midY)
        notch.setMeetingTranscriptHovered(false)
        try await Task.sleep(for: .milliseconds(300))
        #expect(notch.meetingTranscriptFrame == frame)
        pointer = NSPoint(x: -10000, y: -10000)
        notch.setMeetingTranscriptHovered(false)
        try await Task.sleep(for: .milliseconds(300))
        #expect(notch.meetingTranscriptFrame == nil)
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame != nil)
    }

    @Test("A menu opened elsewhere in the app does not hold the transcript open")
    @MainActor
    func meetingTranscriptUnrelatedMenu() async throws {
        let screen = try #require(NSScreen.main)
        var pointer = NSPoint(x: -10000, y: -10000)
        let notch = makeNotch(pointerLocation: { pointer })
        defer {
            notch.hide()
            TranscriberMenuPanelHost.shared.close(notify: false)
        }
        notch.meetingTranscriptEnabled = true
        _ = notch.show(on: screen, title: "Meeting", detail: "", recording: true,
            paused: false, meeting: true, handsFree: true, active: true, icon: NSImage(), accent: .red)
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame != nil)
        let request = TranscriberMenuPanelRequest(title: "Unrelated", sections: [], variant: .list)
        TranscriberMenuPanelHost.shared.present(request, anchor: .pointer(CGPoint(x: 160, y: 160)))
        pointer = NSPoint(x: -10000, y: -10000)
        notch.setMeetingTranscriptHovered(false)
        try await Task.sleep(for: .milliseconds(300))
        #expect(notch.meetingTranscriptFrame == nil)
    }

    @Test("A hide held back by the transcript's own menu is asked again when that menu closes")
    @MainActor
    func meetingTranscriptOwnMenuRecheck() async throws {
        let screen = try #require(NSScreen.main)
        var pointer = NSPoint(x: -10000, y: -10000)
        let notch = makeNotch(pointerLocation: { pointer })
        defer {
            notch.hide()
            TranscriberMenuPanelHost.shared.close(notify: false)
        }
        notch.meetingTranscriptEnabled = true
        _ = notch.show(on: screen, title: "Meeting", detail: "", recording: true,
            paused: false, meeting: true, handsFree: true, active: true, icon: NSImage(), accent: .red)
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame != nil)
        // The panel's own model menu, marked the way its own trigger marks it.
        let request = TranscriberMenuPanelRequest(title: "Models", sections: [], variant: .list)
        TranscriberMenuPanelHost.shared.present(request, anchor: .pointer(CGPoint(x: 160, y: 160)))
        notch.transcriptMenuRequestID = request.id
        pointer = NSPoint(x: -10000, y: -10000)
        notch.setMeetingTranscriptHovered(false)
        try await Task.sleep(for: .milliseconds(300))
        // The open own menu still holds the transcript while the pointer is outside its frame.
        #expect(notch.meetingTranscriptFrame != nil)
        // A close that skips the request's callback still re-asks the held-back hide.
        TranscriberMenuPanelHost.shared.close(notify: false)
        try await Task.sleep(for: .milliseconds(300))
        #expect(notch.meetingTranscriptFrame == nil)
    }

    @Test("Meeting transcript expands beneath the notch and survives pause", arguments: [false, true])
    @MainActor
    func meetingTranscriptExpansion(paused: Bool) throws {
        let screen = try #require(NSScreen.main)
        let notch = makeNotch()
        defer { notch.hide() }
        notch.meetingTranscriptEnabled = true
        notch.updateMeetingTranscript(transcript: "You: A meeting row", partialYou: "Next", partialOthers: "")
        func show(_ paused: Bool) {
            _ = notch.show(on: screen, title: "Meeting", detail: "Meeting", recording: true,
                paused: paused, meeting: true, handsFree: true, active: true,
                icon: NSImage(), accent: .red)
        }
        show(paused)
        #expect(notch.meetingTranscriptFrame == nil)
        notch.setMeetingTranscriptHovered(true)
        let frame = try #require(notch.meetingTranscriptFrame)
        #expect(frame.height == FloatingMeetingTranscriptPlacement.panelSize.height)
        // It hangs from the whole bar, whose cutout and two wings are 400 points here, so no ledge
        // stands beside it, and it stays inside the screen.
        #expect(frame.width >= 400 && frame.width <= screen.frame.width, "the transcript is \(frame.width) points wide")
        #expect(frame.maxY == screen.frame.maxY - 32)
        show(!paused)
        #expect(notch.meetingTranscriptFrame == frame)
        notch.meetingTranscriptEnabled = false
        #expect(notch.meetingTranscriptFrame == nil)
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame == nil)
        notch.meetingTranscriptEnabled = true
        notch.setMeetingTranscriptHovered(true)
        #expect(notch.meetingTranscriptFrame != nil)
        notch.hide()
        #expect(notch.meetingTranscriptFrame == nil)
    }

    @Test("Cursor feedback must not hide the active computer-use notch")
    @MainActor
    func cursorPreservesNotch() throws {
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: makeTestConfigStore(supportDirectory: directory), notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .notch
        indicator.setComputerUseCancellationAvailable(true)
        indicator.showComputerUseTranscript("Open Calendar", config: config)
        let frame = try #require(notch.screenFrame)
        indicator.showComputerUseCursor(at: CGPoint(x: 100, y: 100), label: "Calendar")
        #expect(notch.isVisible)
        #expect(notch.screenFrame == frame)
        indicator.hideComputerUseCursor()
        #expect(notch.isVisible)
    }

    @Test("Loading callbacks cannot retire an active notch", arguments: [DictationState.preparing, .recording, .transcribing])
    @MainActor
    func loadingPreservesNotch(state: DictationState) throws {
        _ = try #require(NSScreen.main)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = makeTestConfigStore(supportDirectory: directory)
        let notch = makeNotch()
        let indicator = FloatingIndicatorController(configStore: store, notchIndicator: notch)
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.indicatorAnchor = .notch
        store.save(config)
        indicator.showLoading("Warming up")
        indicator.setState(state, config: config)
        #expect(notch.isVisible)
        // Completion from the loading task that preceded this session.
        indicator.hideLoading()
        #expect(notch.isVisible)
        var cancellations = 0
        indicator.onCancelDictation = { cancellations += 1 }
        indicator.cancelNotchActivity()
        // Preparing must not have been reset to idle.
        #expect(cancellations == 1)
        indicator.showLoading("Late loading progress")
        #expect(notch.isVisible)
        indicator.hideLoading()
        #expect(notch.isVisible)
        indicator.showComputerUseCursor(at: CGPoint(x: 100, y: 100), label: "Late cursor feedback")
        #expect(notch.isVisible)
        indicator.hideComputerUseCursor()
        #expect(notch.isVisible)
    }

    @Test("Notch can recreate its content across repeated sessions")
    @MainActor
    func repeatedPresentation() throws {
        let screen = try #require(NSScreen.main)
        let notch = makeNotch()
        defer { notch.hide() }
        for _ in 0..<10 {
            #expect(notch.show(on: screen, title: "Listening", detail: "", recording: true,
                paused: false, meeting: false, handsFree: false, active: true, icon: NSImage(), accent: .systemBlue))
            #expect(notch.isVisible)
            #expect(notch.screenFrame?.height == 32)
            notch.hide()
            #expect(!notch.isVisible)
        }
    }

    @MainActor
    @Test("Placement refresh does not extend success dismissal")
    func outcomeDeadline() throws {
        let screen = try #require(NSScreen.main)
        var scheduled: [(TimeInterval, DispatchWorkItem)] = []
        let controller = NotchIndicatorController(resolveGeometry: { screen in
            NotchIndicatorGeometry(cutout: CGRect(x: screen.frame.midX - 90,
                y: screen.frame.maxY - 32, width: 180, height: 32), wingWidth: 110)
        }, scheduleOutcomeDismissal: { duration, work in scheduled.append((duration, work)) })
        defer { controller.hide() }
        #expect(controller.showOutcome(on: screen, outcome: .success,
            instruction: nil, message: "Done", icon: NSImage()))
        #expect(scheduled.count == 1)
        let original = try #require(scheduled.first)
        #expect(original.0 == NotchOutcome.success.duration)
        #expect(controller.refreshOutcomePlacement(on: screen))
        #expect(scheduled.count == 1)
        #expect(!original.1.isCancelled)
        #expect(controller.outcome == .success)
        original.1.perform()
        #expect(controller.outcome == nil)
        #expect(!controller.isVisible)
    }

    @MainActor
    @Test("Display refresh retains pending outcome, including non-notch fallback")
    func outcomeRefresh() throws {
        let screen = try #require(NSScreen.main)
        var supported = true
        let controller = NotchIndicatorController(resolveGeometry: { screen in
            supported ? NotchIndicatorGeometry(cutout: CGRect(x: screen.frame.midX - 90,
                y: screen.frame.maxY - 32, width: 180, height: 32), wingWidth: 110) : nil
        })
        defer { controller.hide() }
        #expect(controller.showOutcome(on: screen, outcome: .needsInput,
            instruction: "Open Calendar", message: "Please review", icon: NSImage()))
        #expect(controller.refreshOutcomePlacement(on: screen))
        #expect(controller.outcome == .needsInput)
        supported = false
        #expect(controller.refreshOutcomePlacement(on: screen))
        #expect(controller.outcome == .needsInput)
        #expect(controller.isVisible)
        #expect(controller.screenFrame?.midX == screen.visibleFrame.midX)
        #expect(controller.refreshOutcomePlacement(on: nil))
        #expect(controller.outcome == .needsInput)
        controller.hide()
        #expect(!controller.refreshOutcomePlacement(on: screen))
    }

    @MainActor
    @Test("A review outcome hands its own message to the panel and sizes the panel to it")
    func reviewOutcomeKeepsItsReason() throws {
        let screen = try #require(NSScreen.main)
        let notch = makeNotch()
        defer { notch.hide() }
        let reason = "Place the cursor in a text field or highlight text before starting Quill."
        #expect(notch.showOutcome(on: screen, outcome: .needsInput, instruction: "Make this shorter",
                                  message: reason, icon: NSImage()))
        #expect(notch.instructionStatus == reason)
        let width = try #require(notch.expandedPanelFrame).width
        #expect(notch.expandedPanelFrame?.height
            == NotchInstructionLayout.reviewHeight(instruction: "Make this shorter", status: reason, width: width))
        #expect(NotchInstructionLogic.reviewReason(status: notch.instructionStatus, instruction: "Make this shorter") == reason)
    }

    @MainActor
    @Test("New conversation ends the answer and hands over, while close only ends it")
    func newQuillConversation() throws {
        let screen = try #require(NSScreen.main)
        let notch = makeNotch()
        defer { notch.hide() }
        var events: [String] = []
        func show() {
            #expect(notch.showQuillAnswer("An answer", on: screen, onDismiss: { events.append("dismiss") },
                                          onNewConversation: { events.append("new") }, onFollowUp: { events.append("follow up") }))
        }
        show()
        notch.startNewQuillConversation()
        #expect(events == ["new"])
        #expect(notch.quillAnswer == nil)
        #expect(!notch.isVisible)
        // Without an answer on screen the button has nothing to end.
        notch.startNewQuillConversation()
        #expect(events == ["new"])
    }

    @Test("The island slot holds the line that names the meeting under a short notice")
    func islandSlotFitsTheStatusLine() {
        let alone = RecordingIslandLayout.labelWidth(notice: "Done", floating: false)
        let named = RecordingIslandLayout.labelWidth(notice: "Done", floating: false, status: "Meeting recording")
        #expect(named > alone)
        // The floating capsule draws one line, so the status takes no room there.
        #expect(RecordingIslandLayout.labelWidth(notice: "Done", floating: true, status: "Meeting recording")
            == RecordingIslandLayout.labelWidth(notice: "Done", floating: true))
    }

    @Test("A dictation beside a meeting widens the notch bar to the left only")
    func widenedBarKeepsItsRightWing() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let bar = NotchIndicatorGeometry(cutout: CGRect(x: 666, y: 950, width: 180, height: 32), wingWidth: 110)
        let wide = bar.widenedLeft(for: "Meeting recording", hasDisclosure: true, in: screen)
        #expect(wide.wingWidth > bar.wingWidth)
        #expect(wide.rightWingWidth == bar.rightWingWidth)
        #expect(wide.frame().maxX == bar.frame().maxX)
        #expect(wide.expandedOriginX(width: 440, in: screen) == bar.expandedOriginX(width: 440, in: screen))
    }

    @Test("The island speaks its time in words")
    func islandSpokenTime() {
        #expect(RecordingIslandCopy.spokenTime(252.9) == "4 minutes, 12 seconds")
        #expect(RecordingIslandCopy.spokenTime(3_724).hasPrefix("1 hour"))
        #expect(RecordingIslandCopy.spokenTime(-3) == RecordingIslandCopy.spokenTime(0))
    }

    @MainActor
    @Test("The island draws the recorded time while it records or stands paused, and only the title under a notice")
    func islandShowsTheRecordedTime() throws {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        let time = MeetingRecordedTime(startedAt: start)
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let bar = NotchIndicatorGeometry.presentation(screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 954),
                                                      topInset: 0, left: nil, right: nil)
        func texts(title: String, paused: Bool = false, notice: Bool = false, elapsed: TimeInterval) -> [String] {
            let geometry = bar.recordingIsland(in: screen, notice: notice ? title : nil,
                                               status: notice ? "Meeting recording" : nil,
                                               pause: paused ? (word: title, clock: "04:12") : nil)
            let host = NSHostingView(rootView: RecordingIslandView(
                geometry: geometry, title: title, meetingStatus: notice ? "Meeting recording" : nil, icon: NSImage(),
                accent: .white, paused: paused, power: { -160 }, frozenLevels: [0.5], recordedTime: { time },
                frozenNow: start.addingTimeInterval(elapsed), onCancel: {}, onOpenHome: {}, onTogglePause: {}, onStop: {}))
            host.frame = CGRect(origin: .zero, size: geometry.frame().size)
            host.layoutSubtreeIfNeeded()
            return renderedText(host)
        }
        let spoken = "4 minutes, 12 seconds"
        #expect(texts(title: "Meeting", elapsed: 252).contains { $0.contains(spoken) })
        #expect(texts(title: "Paused", paused: true, elapsed: 252).contains { $0.contains(spoken) })
        #expect(!texts(title: "Dictation wasn't pasted.", notice: true, elapsed: 252).contains { $0.contains(spoken) })
        // The longest usual clock fits the label slot.
        let clock = time.clock(at: start.addingTimeInterval(3_724))
        #expect(clock == "1:02:04")
        let font = NSFont.monospacedDigitSystemFont(ofSize: RecordingIslandLayout.lineSize, weight: .semibold)
        let slot = RecordingIslandLayout.labelWidth - RecordingIslandLayout.iconSize - RecordingIslandLayout.iconGap
        #expect((clock as NSString).size(withAttributes: [.font: font]).width * 0.9 <= slot)
    }

    @Test("Outcome colors distinguish completion, attention, and failure")
    func outcomes() {
        #expect(NotchOutcome.computerUse(.done) == .success)
        #expect(NotchOutcome.computerUse(.needsConfirmation) == .needsInput)
        #expect(NotchOutcome.computerUse(.failed) == .failure)
        #expect(NotchOutcome.computerUse(.timedOut) == .failure)
        #expect(NotchOutcome.computerUse(.cancelled) == nil)
        #expect(NotchOutcome.quillFailure(QuilTransformationError.selectionChanged) == .needsInput)
        #expect(NotchOutcome.quillFailure(QuilTransformationError.accessibilityPermissionRequired) == .needsInput)
        #expect(NotchOutcome.quillFailure(QuilTransformationError.emptyResponse) == .failure)
        #expect(NotchOutcome.success.color == NSColor.transcriberHex(TranscriberTheme.successTextHex))
        #expect(NotchOutcome.needsInput.color == NSColor.transcriberHex(TranscriberTheme.warningTextHex))
        #expect(NotchOutcome.failure.title == "Failed")
        let failureColor = NotchOutcome.failure.color.usingColorSpace(.sRGB)!
        #expect(failureColor.redComponent > failureColor.greenComponent)
        #expect(failureColor.redComponent > failureColor.blueComponent)
        let failureHex = (Int((failureColor.redComponent * 255).rounded()) << 16)
            | (Int((failureColor.greenComponent * 255).rounded()) << 8)
            | Int((failureColor.blueComponent * 255).rounded())
        #expect(NotchOutcome.failure.color == NSColor.transcriberHex(TranscriberTheme.recordingFillHex))
        #expect(TranscriberContrast.ratio(TranscriberTheme.darkInkHex, failureHex) >= 4.5)
        #expect(NotchOutcome.success.duration == 2)
        #expect(NotchOutcome.needsInput.duration == nil)
        #expect(NotchOutcome.failure.duration == 5)
    }

    @Test("the recording island keeps the camera gap, fits pause and stop in the right clearance and spaces every slot evenly")
    func recordingIslandBesideHousing() {
        let screen = CGRect(x: 1000, y: 0, width: 1512, height: 982)
        let housing = NotchIndicatorGeometry(cutout: CGRect(x: 1666, y: 950, width: 180, height: 32), wingWidth: 110)
        let island = housing.recordingIsland(in: screen)
        let layout = RecordingIslandLayout.self
        #expect(island.cutout == housing.cutout)
        #expect(island.rightWingWidth <= 78)
        #expect(island.rightWingWidth == layout.rightWingWidth)
        #expect(island.wingWidth == layout.leftWingWidth)
        #expect(island.frame().minX == housing.cutout.minX - layout.leftWingWidth)
        #expect(island.frame().maxX == housing.cutout.maxX + island.rightWingWidth)
        // The plain notch keeps its own wings.
        #expect(housing.rightWingWidth == 78)
    }

    @Test("without a camera housing the island floats as a capsule clear of the screen edge")
    func recordingIslandFloats() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let bar = NotchIndicatorGeometry.presentation(screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1920, height: 1052),
                                                      topInset: 0, left: nil, right: nil)
        let island = bar.recordingIsland(in: screen)
        let layout = RecordingIslandLayout.self
        #expect(island.frame().width == layout.floatingWidth)
        #expect(island.frame().midX == screen.midX)
        #expect(island.frame().maxY == screen.maxY - layout.edgeClearance)
        #expect(island.frame().height == layout.floatingHeight(menuBarHeight: bar.cutout.height))
        #expect(island.frame().height >= layout.control)
        #expect(island.frame().minY >= bar.cutout.minY)
    }

    @Test("a notice widens the island to the left until it reads in full and leaves pause, stop and open panels in place",
          arguments: [true, false])
    func recordingIslandNotice(housed: Bool) {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let bar = housed
            ? NotchIndicatorGeometry(cutout: CGRect(x: 666, y: 950, width: 180, height: 32), wingWidth: 110)
            : NotchIndicatorGeometry.presentation(screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 954),
                                                  topInset: 0, left: nil, right: nil)
        let layout = RecordingIslandLayout.self
        let plain = bar.recordingIsland(in: screen)
        let font = AppFonts.font(size: housed ? layout.titleSize : layout.lineSize, weight: .semibold)
        for notice in ["Dictation wasn't pasted. Find it in Dictations.", "Dictation wasn't pasted. Privacy mode kept it out of Dictations.",
                       "Live insertion stopped; dictation saved in history", "Model preparation failed. Try again.", "Done"] {
            let island = bar.recordingIsland(in: screen, notice: notice)
            let text = (notice as NSString).size(withAttributes: [.font: font]).width
            let room = layout.labelWidth + island.islandNoticeWidth - layout.iconSize - layout.iconGap
            // The label may draw at 90 percent before it loses a letter.
            #expect(room >= text * 0.9, "\(notice): \(room) of \(text)")
            #expect(island.frame().maxX == plain.frame().maxX)
            #expect(island.rightWingWidth == plain.rightWingWidth)
            #expect(island.cutout == plain.cutout)
            #expect(island.expandedOriginX(width: 440, in: screen) == plain.expandedOriginX(width: 440, in: screen))
        }
        // Without room at the left the notice gives way, never the controls.
        let tight = CGRect(x: bar.cutout.midX - 260, y: 0, width: 520, height: 982)
        #expect(bar.recordingIsland(in: tight, notice: String(repeating: "Notice ", count: 20)).frame().minX >= tight.minX)
    }

    @Test("the clock of a pause widens the island to the left and leaves pause, stop and open panels in place",
          arguments: [true, false])
    func recordingIslandPause(housed: Bool) {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let bar = housed
            ? NotchIndicatorGeometry(cutout: CGRect(x: 666, y: 950, width: 180, height: 32), wingWidth: 110)
            : NotchIndicatorGeometry.presentation(screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 954),
                                                  topInset: 0, left: nil, right: nil)
        let layout = RecordingIslandLayout.self
        let pause: RecordingIslandLayout.Pause = (word: "Paused", clock: "1:02:04")
        let plain = bar.recordingIsland(in: screen)
        let island = bar.recordingIsland(in: screen, pause: pause)
        let font = AppFonts.font(size: layout.lineSize, weight: .semibold)
        let text = [pause.word, pause.clock].map { ($0 as NSString).size(withAttributes: [.font: font]).width }
            .reduce(layout.clockGap, +)
        #expect(layout.labelWidth + island.islandNoticeWidth - layout.iconSize - layout.iconGap >= text)
        #expect(island.frame().minX < plain.frame().minX)
        #expect(island.frame().maxX == plain.frame().maxX)
        #expect(island.rightWingWidth == plain.rightWingWidth)
        #expect(island.cutout == plain.cutout)
        #expect(island.expandedOriginX(width: 440, in: screen) == plain.expandedOriginX(width: 440, in: screen))
        // A notice has the slot to itself.
        #expect(bar.recordingIsland(in: screen, notice: "Done", pause: pause)
            == bar.recordingIsland(in: screen, notice: "Done"))
    }

    @Test("the classic meeting pill grows with its notice and keeps room for stop and discard")
    @MainActor
    func meetingFeedbackPillSize() {
        #expect(FloatingIndicatorController.meetingFeedbackSize(for: "Done", screenWidth: 1512) == NSSize(width: 220, height: 40))
        let notice = "Dictation wasn't pasted. Find it in Dictations."
        let text = (notice as NSString).size(withAttributes: [.font: AppFonts.font(size: 11, weight: .semibold)]).width
        #expect(FloatingIndicatorController.meetingFeedbackSize(for: notice, screenWidth: 1512).width >= text + 98 + 4)
        #expect(FloatingIndicatorController.meetingFeedbackSize(for: notice, screenWidth: 200).width == 200)
    }

    @Test("a pill dragged to a screen edge returns to its place after a wide notice, and a drag moves that place")
    @MainActor
    func customPillReturnsAfterANotice() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = makeTestConfigStore(supportDirectory: directory)
        let screen = try #require(NSScreen.main?.visibleFrame)
        var config = AppConfig()
        config.indicatorAnchor = .custom
        config.indicatorOrigin = CGPointCodable(x: screen.maxX - 40, y: screen.midY)
        store.save(config)
        var pill: OffscreenPillPanel?
        let indicator = FloatingIndicatorController(configStore: store, makePanel: { frame in
            let panel = OffscreenPillPanel(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: true)
            panel.isReleasedWhenClosed = false
            pill = panel
            return panel
        })
        defer { indicator.close() }
        func settles(_ matches: (NSRect) -> Bool) async throws -> NSRect {
            for _ in 0..<100 where !(indicator.currentFrame.map(matches) ?? false) {
                try await Task.sleep(for: .milliseconds(50))
            }
            let frame = try #require(indicator.currentFrame)
            #expect(matches(frame), "\(frame)")
            return frame
        }
        func showNotice() async throws {
            indicator.showWarning("Dictation wasn't pasted. Find it in Dictations.", duration: 60)
            let wide = FloatingIndicatorController.meetingFeedbackSize(
                for: "Dictation wasn't pasted. Find it in Dictations.", screenWidth: screen.width).width
            _ = try await settles { $0.width == wide && $0.maxX <= screen.maxX }
        }
        indicator.setMeetingRecording(true, config: config)
        indicator.setState(.recording, config: config)
        let before = try await settles { $0.size == NSSize(width: 76, height: 22) && abs($0.midX - (screen.maxX - 40)) <= 1 }
        for _ in 0..<2 {
            try await showNotice()
            indicator.hideLoading()
            // The first frame is read while the pill may still move its last fraction of a point.
            _ = try await settles { $0.size == before.size && abs($0.minX - before.minX) <= 1 && abs($0.minY - before.minY) <= 1 }
        }
        // A pill dragged away stays where it was dropped.
        _ = indicator.pointerDragBegan()
        let panel = try #require(pill)
        panel.setFrameOrigin(NSPoint(x: screen.midX, y: before.minY))
        let dropped = try #require(indicator.currentFrame)
        try await showNotice()
        indicator.hideLoading()
        _ = try await settles { abs($0.minX - dropped.minX) <= 1 && $0.size == before.size }
    }

    @Test("island bars never fall below the visible minimum and ripple outwards from the centre")
    func recordingIslandBars() {
        let bounds = CGRect(x: 0, y: 0, width: RecordingIslandLayout.waveformWidth, height: 16)
        let silent = RecordingIslandLayout.barFrame(index: 0, amplitude: 0, bounds: bounds)
        let loud = RecordingIslandLayout.barFrame(index: 0, amplitude: 1, bounds: bounds)
        #expect(silent.height == RecordingIslandLayout.barMinimumHeight)
        #expect(loud.height == 16)
        #expect(silent.midY == bounds.midY)
        let last = RecordingIslandLayout.barFrame(index: RecordingIslandLayout.barCount - 1, amplitude: 0.5, bounds: bounds)
        #expect(silent.minX == bounds.minX)
        #expect(abs(last.maxX - bounds.maxX) < 0.001)
        #expect(RecordingIslandLayout.rippleDistance(index: 4, count: 9) == 0)
        #expect(RecordingIslandLayout.rippleDistance(index: 0, count: 9) == 4)
        #expect(RecordingIslandLayout.rippleDistance(index: 8, count: 9) == 4)
    }

    @Test("a short notice names the meeting on a second line only beside a camera housing")
    func recordingIslandStatusLine() {
        #expect(RecordingIslandCopy.status("Meeting recording", title: "Moment marked", floating: false) == "Meeting recording")
        #expect(RecordingIslandCopy.status("Meeting paused", title: "Moment marked", floating: false) == "Meeting paused")
        #expect(RecordingIslandCopy.status("Meeting recording", title: "Moment marked", floating: true) == nil)
        #expect(RecordingIslandCopy.status(nil, title: "Paused", floating: false) == nil)
    }

    @MainActor
    @Test("the drawn island leaves air above and below its label and one even gap between its parts",
          arguments: ["Meeting", "Paused", "Dictation wasn't pasted. Find it in Dictations."], [false, true])
    func recordingIslandDrawsEvenGaps(title: String, housed: Bool) throws {
        _ = NSApplication.shared
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let paused = title == "Paused"
        let notice = title.count > 7 ? title : nil
        let bar = housed
            ? NotchIndicatorGeometry(cutout: CGRect(x: 870, y: 1048, width: 180, height: 32), wingWidth: 110)
            : NotchIndicatorGeometry.presentation(screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1920, height: 1056),
                                                  topInset: 0, left: nil, right: nil)
        let island = bar.recordingIsland(in: screen, notice: notice, status: notice == nil ? nil : "Meeting recording",
                                         pause: paused ? (word: title, clock: "1:02:04") : nil)
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        // A solid square stands in for the menu bar mark, so the measured gap is the layout's own.
        let icon = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            NSColor.white.setFill()
            rect.fill()
            return true
        }
        let size = island.frame().size
        let host = NSHostingView(rootView: RecordingIslandView(
            geometry: island, title: title, meetingStatus: notice == nil ? nil : "Meeting recording", icon: icon,
            accent: .white, paused: paused, power: { -30 }, frozenLevels: [1],
            recordedTime: { paused ? MeetingRecordedTime(startedAt: start) : nil },
            frozenNow: start.addingTimeInterval(3_724),
            onCancel: {}, onOpenHome: {}, onTogglePause: {}, onStop: {}))
        let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -10000, y: -10000), size: size),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.contentView = nil; window.close() }
        host.layoutSubtreeIfNeeded()
        let scale = 2
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = size
        host.cacheDisplay(in: host.bounds, to: bitmap)
        func inked(_ x: Int, _ y: Int) -> Bool {
            guard let color = bitmap.colorAt(x: x, y: y) else { return false }
            return max(color.redComponent, color.greenComponent, color.blueComponent) > 0.35
        }
        // The capsule's round border reaches in at the corners, so parts are read from the middle.
        // The plate of the stop button is taller than its glyph, so pause and stop are read from
        // the band the glyphs stand in. A label of two lines leaves that band empty. The plate is
        // too dim to count as ink, so Stop is read by its glyph.
        let columns = (4 * scale)..<(bitmap.pixelsWide - 4 * scale)
        let rows = scale..<(bitmap.pixelsHigh - scale)
        let middle = (7 * scale)..<(bitmap.pixelsHigh - 7 * scale)
        let glyphs = (bitmap.pixelsHigh / 2 - 5 * scale)..<(bitmap.pixelsHigh / 2 + 5 * scale)
        let controls = bitmap.pixelsWide - Int(RecordingIslandLayout.rightWingWidth) * scale
        let ink = columns.filter { x in (x < controls ? middle : glyphs).contains { inked(x, $0) } }
        // Glyphs, letters and bars of one part sit closer than any two parts do, the word and clock
        // of a pause included. The empty side of its digit adds to their gap.
        var parts: [(start: Int, end: Int)] = []
        for x in ink {
            if let last = parts.last, x - last.end <= 10 * scale { parts[parts.count - 1].end = x }
            else { parts.append((x, x)) }
        }
        try #require(parts.count == 5, "parts \(parts)")
        var gaps = zip(parts, parts.dropFirst()).map { CGFloat($1.start - $0.end - 1) / CGFloat(scale) }
        // The camera sits between the waveform and pause and carries both of their gaps.
        if housed { gaps[2] = (gaps[2] - island.cutout.width) / 2 }
        var ends = [CGFloat(parts[0].start) / CGFloat(scale), size.width - CGFloat(parts[4].end + 1) / CGFloat(scale)]
        // The eye measures to Stop's plate, which reaches the margin of its glyph on both sides.
        gaps[3] -= RecordingIslandLayout.controlMargin
        ends[1] -= RecordingIslandLayout.controlMargin
        #expect((gaps + ends).allSatisfy { abs($0 - RecordingIslandLayout.gap) <= 2.5 }, "gaps \(gaps) ends \(ends)")
        let label = rows.filter { y in (parts[1].start + 20 * scale..<parts[1].end + 1).contains { inked($0, y) } }
        // Two lines beside the housing fill more of its height than one, with even air around them.
        let air = (housed && notice != nil ? 3 : 4) * scale
        #expect(try #require(label.first) >= air)
        #expect(bitmap.pixelsHigh - 1 - (try #require(label.last)) >= air, "label \(label) of \(bitmap.pixelsHigh)")
    }

    @Test("Expanded instruction panel aligns with the asymmetric bar on offset screens")
    func instructionPanelGeometry() {
        let geometry = NotchIndicatorGeometry(cutout: CGRect(x: 1500, y: 900, width: 180, height: 32), wingWidth: 110)
        let frame = geometry.instructionFrame(in: CGRect(x: 1000, y: 0, width: 1200, height: 900))
        #expect(frame.midX == geometry.frame().midX)
        #expect(frame.midX == geometry.cutout.midX - 16)
        #expect(frame.maxY == geometry.cutout.minY)
        #expect(frame.width == 440)
        #expect(frame.height == 100)
        let progress = geometry.instructionFrame(in: CGRect(x: 1000, y: 0, width: 1200, height: 900), resultCount: 99)
        #expect(progress.height == 202)
        #expect(progress.maxY == geometry.cutout.minY)
        let narrow = CGRect(x: 1500, y: 0, width: 300, height: 900)
        #expect(geometry.instructionFrame(in: narrow).minX == narrow.minX)
        #expect(geometry.instructionFrame(in: narrow).maxX == narrow.maxX)
        #expect(geometry.expandedOriginX(width: 500, in: CGRect(x: 1000, y: 0, width: 1200, height: 900)) + 250 == geometry.frame().midX)
        let review = geometry.instructionFrame(in: CGRect(x: 1000, y: 0, width: 1200, height: 900), requiresReview: true)
        #expect(review.height == 180)
        let fitted = geometry.instructionFrame(in: CGRect(x: 1000, y: 0, width: 1200, height: 900),
                                               requiresReview: true, fittedHeight: 150)
        #expect(fitted.height == 150)
        #expect(fitted.maxY == geometry.cutout.minY)
        #expect(review.maxY == geometry.cutout.minY)
    }

    @MainActor
    @Test("Compact tool responses are bounded, deduplicated, and cleared between commands")
    func toolResultLifecycle() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let indicator = FloatingIndicatorController(configStore: makeTestConfigStore(supportDirectory: directory))
        defer { indicator.close() }
        var config = AppConfig()
        config.showFloatingIndicator = false
        indicator.showComputerUseTranscript("Open Calendar", config: config)
        let observation = ComputerUseTraceEvent(kind: "observation", title: "Observation", body: "Raw screen state")
        indicator.recordComputerUseToolResult(observation, config: config)
        #expect(indicator.notchToolResults.isEmpty)
        for step in 1...4 {
            let event = ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Full tool response", compactSummary: "Opened\n app \(step)", status: "executed", step: step)
            indicator.recordComputerUseToolResult(event, config: config)
            indicator.recordComputerUseToolResult(event, config: config)
        }
        #expect(indicator.notchToolResults.map(\.message) == ["Opened app 2", "Opened app 3", "Opened app 4"])
        indicator.setTranscribingTitle("Reading screen", config: config)
        #expect(indicator.notchToolResults.count == 3)
        let long = try #require(NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Full tool response", compactSummary: String(repeating: "x", count: 300), status: "failed")))
        #expect(long.message.count == 180)
        #expect(long.message.hasSuffix("…"))
        #expect(long.failed)
        indicator.showComputerUseTranscript("Open Calendar", config: config)
        #expect(indicator.notchToolResults.isEmpty)
        indicator.recordComputerUseToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Full tool response", compactSummary: "Opened Calendar"), config: config)
        indicator.setState(.idle, config: config)
        #expect(indicator.notchToolResults.isEmpty)
        indicator.recordComputerUseToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Full tool response", compactSummary: "Late result"), config: config)
        #expect(indicator.notchToolResults.isEmpty)
    }

    @MainActor
    @Test("Live instruction survives status updates and clears at session end")
    func instructionLifecycle() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let indicator = FloatingIndicatorController(configStore: makeTestConfigStore(supportDirectory: directory))
        defer { indicator.close() }
        var config = AppConfig()
        config.showFloatingIndicator = false
        indicator.showQuilInstruction("Rewrite this paragraph", config: config)
        #expect(indicator.instructionMode == .quill)
        indicator.setTranscribingTitle("Applying changes", config: config)
        #expect(indicator.notchInstruction == "Rewrite this paragraph")
        indicator.setState(.idle, config: config)
        #expect(indicator.instructionMode == nil)
        #expect(indicator.notchInstruction == nil)
        indicator.showComputerUseTranscript("Open Calendar", config: config)
        indicator.setTranscribingTitle("Reading screen", config: config)
        #expect(indicator.instructionMode == .computerUse)
        #expect(indicator.notchInstruction == "Open Calendar")
        indicator.setState(.idle, config: config)
        #expect(indicator.notchInstruction == nil)
    }

    @Test("Compositor sweep offsets its endpoints to preserve a visible segment")
    func compositorSweepTiming() throws {
        let start = NotchCompletionTiming.sweep(keyPath: "strokeStart")
        let end = NotchCompletionTiming.sweep(keyPath: "strokeEnd")
        #expect(start.duration == 0.65)
        #expect(end.duration == 0.65)
        #expect(start.calculationMode == .linear)
        let startTimes = try #require(start.keyTimes)
        let endTimes = try #require(end.keyTimes)
        #expect(abs(startTimes[1].doubleValue - 0.35 / 1.35) < 0.0001)
        #expect(abs(endTimes[1].doubleValue - 1 / 1.35) < 0.0001)
        #expect((start.values as? [Int]) == [0, 0, 1])
        #expect((end.values as? [Int]) == [0, 1, 1])
    }

    @Test("Completion sweep draws visible pixels throughout interpolated animation", arguments: [0.1, 0.25, 0.5, 0.75, 0.9])
    func completionSweep(fraction: Double) throws {
        var shape = NotchCompletionOutline(progress: 0)
        // Interpolate actual production animatableData, not the constructor's
        // progress expression: this catches the original zero-length trim bug.
        shape.animatableData += (NotchCompletionOutline(progress: 1.35).animatableData - shape.animatableData) * fraction
        let bounds = CGRect(x: 0, y: 0, width: 412, height: 32)
        let path = shape.path(in: bounds)
        #expect(!path.isEmpty)
        #expect(bounds.contains(path.boundingRect))
        let context = try #require(CGContext(data: nil, width: 824, height: 64,
            bitsPerComponent: 8, bytesPerRow: 824 * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.scaleBy(x: 2, y: 2)
        context.setStrokeColor(CGColor(red: 1, green: 0.5, blue: 0, alpha: 1))
        context.setLineWidth(2)
        context.addPath(path.cgPath)
        context.strokePath()
        let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        let visiblePixels = (0..<(824 * 64)).filter { pixels[$0 * 4 + 3] > 0 }.count
        #expect(visiblePixels > 100)
    }

    @Test("Reduced motion completion uses a stationary full outline")
    func reducedMotionCompletion() {
        let bounds = CGRect(x: 0, y: 0, width: 412, height: 32)
        let start = NotchCompletionOutline(progress: 0, reduceMotion: true).path(in: bounds)
        let end = NotchCompletionOutline(progress: 1.35, reduceMotion: true).path(in: bounds)
        #expect(!start.isEmpty)
        #expect(start == end)
        #expect(bounds.contains(start.boundingRect))
    }

    @Test("Standing waveform preserves the floating pill envelope and smoothing")
    func sharedWaveformDynamics() {
        let expected: [CGFloat] = [0.6, 0.85, 1, 0.85, 0.6]
        for index in expected.indices {
            #expect(abs(IndicatorWaveformDynamics.standingWeight(index: index, count: 5) - expected[index]) < 0.0001)
        }
        #expect(IndicatorWaveformDynamics.standingWeight(index: 7, count: 15) == 1)
        #expect(IndicatorWaveformDynamics.smooth(1, previous: 0) == 0.48)
        #expect(IndicatorWaveformDynamics.smooth(0, previous: 1) == 0.52)
        #expect(IndicatorWaveformDynamics.smooth(0, previous: 0) == 0)
    }

    @Test("Waveform gates silence and keeps background noise understated")
    func waveformNoiseFloor() {
        for db: Float in [-160, -70, -50, -.infinity, .infinity, .nan] {
            #expect(NotchWaveformLevel.amplitude(decibels: db) == 0)
        }
        #expect(NotchWaveformLevel.amplitude(decibels: -40) < 0.12)
        #expect(NotchWaveformLevel.amplitude(decibels: -30) > 0.4)
        #expect(NotchWaveformLevel.amplitude(decibels: -20) == 1)
        #expect(NotchWaveformLevel.amplitude(decibels: 0) == 1)
    }

    /// Fails when silence leaves a bar standing, or when the meter keeps reading after the last view
    /// that shows it is gone.
    @Test("The page's meeting level settles on silence and is read only for a view on screen")
    @MainActor func meetingLevelMeter() {
        #expect(MeetingLevelMeter.reading(decibels: -160, previous: 0) == 0)
        #expect(MeetingLevelMeter.reading(decibels: -30, previous: 0) > 0.3)
        var level: CGFloat = 1
        for _ in 0..<16 { level = MeetingLevelMeter.reading(decibels: -160, previous: level) }
        #expect(level == 0)

        let meter = MeetingLevelMeter()
        meter.power = { -20 }
        let first = NSObject(), second = NSObject()
        #expect(!meter.isReading)
        meter.startReading(ObjectIdentifier(first), every: MeetingLevelMeter.interval(reduceMotion: false))
        meter.startReading(ObjectIdentifier(second), every: MeetingLevelMeter.interval(reduceMotion: true))
        meter.read()
        #expect(meter.level == MeetingLevelMeter.reading(decibels: -20, previous: 0))
        meter.stopReading(ObjectIdentifier(first))
        #expect(meter.isReading)
        meter.stopReading(ObjectIdentifier(second))
        #expect(!meter.isReading && meter.level == 0)
    }

    @Test("Standing bars retain capsule dimensions with five or seven bars", arguments: [5, 7])
    func standingBarGeometry(count: Int) {
        let bounds = CGRect(x: 0, y: 0, width: 58, height: 20)
        let first = IndicatorWaveformDynamics.standingBarFrame(index: 0, count: count, amplitude: 0, bounds: bounds)
        let last = IndicatorWaveformDynamics.standingBarFrame(index: count - 1, count: count, amplitude: 1, bounds: bounds)
        #expect(first.width == 3)
        #expect(first.height == 3)
        #expect(last.height == 14)
        #expect(last.maxX - first.minX == CGFloat(count * 6 - 3))
        #expect((first.minX + last.maxX) / 2 == bounds.midX)
        #expect(first.midY == bounds.midY)
        #expect(last.midY == bounds.midY)
    }

    @Test("Seven standing bars stay inside narrow meeting and reduced-motion containers",
          arguments: [CGFloat(0), 1, 16, 27, 39, 42, 58])
    func constrainedStandingBars(width: CGFloat) {
        let bounds = CGRect(x: 10, y: 4, width: width, height: 20)
        for index in 0..<7 {
            let frame = IndicatorWaveformDynamics.standingBarFrame(
                index: index, count: 7, amplitude: 1, bounds: bounds)
            #expect(frame.minX >= bounds.minX - 0.0001)
            #expect(frame.maxX <= bounds.maxX + 0.0001)
            #expect(frame.minY >= bounds.minY)
            #expect(frame.maxY <= bounds.maxY)
            #expect(frame.width <= 3)
        }
    }

    @MainActor
    @Test("Notch cancel routes recording and processing to cancellation, never finish")
    func cancellationRouting() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let indicator = FloatingIndicatorController(configStore: makeTestConfigStore(supportDirectory: directory))
        defer { indicator.close() }
        var config = AppConfig()
        config.showFloatingIndicator = false
        var cancellations = 0
        var finishes = 0
        var discards = 0
        indicator.onCancelDictation = { cancellations += 1 }
        indicator.onStopToggleDictation = { finishes += 1 }
        indicator.onDiscardMeeting = { discards += 1 }
        indicator.cancelNotchActivity()
        #expect(cancellations == 0)
        for state: DictationState in [.preparing, .recording, .transcribing] {
            indicator.setState(state, config: config)
            indicator.cancelNotchActivity()
        }
        #expect(cancellations == 3)
        #expect(finishes == 0)
        indicator.setMeetingRecording(true, config: config)
        indicator.setState(.recording, config: config)
        indicator.cancelNotchActivity()
        #expect(discards == 1)
        #expect(cancellations == 3)
        indicator.setMeetingRecordingPaused(true, config: config)
        indicator.cancelNotchActivity()
        #expect(discards == 2)
        #expect(cancellations == 3 && finishes == 0)
    }

    @Test("Meeting notch handoff preserves live power and routes pause/stop without discard")
    @MainActor
    func meetingControlsAndSharedPower() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let indicator = FloatingIndicatorController(configStore: makeTestConfigStore(supportDirectory: directory))
        defer { indicator.close() }
        var config = AppConfig()
        config.showFloatingIndicator = false
        var pauses = 0
        var stops = 0
        var discards = 0
        indicator.onToggleMeetingPause = { pauses += 1 }
        indicator.onStopMeeting = { stops += 1 }
        indicator.onDiscardMeeting = { discards += 1 }
        indicator.toggleNotchMeetingPause()
        indicator.stopNotchMeeting()
        #expect(pauses == 0 && stops == 0)

        var power: Float = -45
        indicator.powerProvider = { power }
        indicator.setMeetingRecording(true, config: config)
        // Exercise the production surface handoff even on CI's non-notched display.
        indicator.prepareForNotchPresentation()
        #expect(indicator.powerProvider?() == -45)
        power = -22
        #expect(indicator.powerProvider?() == -22)
        indicator.toggleNotchMeetingPause()
        indicator.setMeetingRecordingPaused(true, config: config)
        indicator.prepareForNotchPresentation()
        indicator.toggleNotchMeetingPause()
        indicator.setMeetingRecordingPaused(false, config: config)
        indicator.prepareForNotchPresentation()
        #expect(indicator.powerProvider?() == -22)
        indicator.stopNotchMeeting()
        #expect(pauses == 2 && stops == 1 && discards == 0)
        indicator.setMeetingRecording(false, config: config)
        #expect(indicator.powerProvider == nil)
        indicator.stopNotchMeeting()
        #expect(stops == 1)
    }

    @Test("Notch is hidden until activity and has no idle hold")
    func activityTimeout() {
        var visibility = NotchActivityVisibility()
        let start = Date(timeIntervalSince1970: 100)
        let initiallyVisible = visibility.update(active: false, now: start)
        #expect(!initiallyVisible)
        let activeVisible = visibility.update(active: true, now: start)
        #expect(activeVisible)
        let ongoingVisible = visibility.update(active: true, now: start.addingTimeInterval(30))
        #expect(ongoingVisible)
        let justFinishedVisible = visibility.update(active: false, now: start.addingTimeInterval(31))
        #expect(justFinishedVisible)
        #expect(visibility.dismissAt == start.addingTimeInterval(31))
        let atDeadlineVisible = visibility.update(active: false, now: start.addingTimeInterval(31))
        #expect(!atDeadlineVisible)
        let restartedVisible = visibility.update(active: true, now: start.addingTimeInterval(37))
        #expect(restartedVisible)
        #expect(visibility.dismissAt == nil)
    }

    @Test("New activity cancels a pending idle deadline")
    func retrigger() {
        var visibility = NotchActivityVisibility()
        let now = Date()
        _ = visibility.update(active: true, now: now)
        _ = visibility.update(active: false, now: now)
        visibility.complete(now: now)
        #expect(visibility.dismissAt == now.addingTimeInterval(NotchCompletionTiming.duration))
        let retriggeredVisible = visibility.update(active: true, now: now.addingTimeInterval(2))
        #expect(retriggeredVisible)
        #expect(visibility.dismissAt == nil)
        let finishedVisible = visibility.update(active: false, now: now.addingTimeInterval(6))
        #expect(finishedVisible)
        #expect(visibility.dismissAt == now.addingTimeInterval(6))
    }

    @Test("Successful completion stays visible only for the outline animation")
    func completionLifetime() {
        var visibility = NotchActivityVisibility()
        let now = Date(timeIntervalSince1970: 100)
        _ = visibility.update(active: true, now: now)
        visibility.complete(now: now)
        #expect(visibility.dismissAt == nil)
        _ = visibility.update(active: false, now: now)
        visibility.complete(now: now)
        let duringPulse = visibility.update(active: false, now: now.addingTimeInterval(0.4))
        #expect(duringPulse)
        let afterPulse = visibility.update(active: false, now: now.addingTimeInterval(NotchCompletionTiming.duration))
        #expect(!afterPulse)
    }

    @Test("Notch preference survives configuration round-trip")
    func preference() throws {
        var config = AppConfig()
        config.indicatorAnchor = .notch
        let decoded = try JSONDecoder().decode(AppConfig.self, from: JSONEncoder().encode(config))
        #expect(decoded.indicatorAnchor == .notch)
    }

    @Test("External presentation is centered without a camera gap", arguments: [CGPoint.zero, CGPoint(x: -1920, y: 450)], [0.0, 24.0, 32.0])
    func externalGeometry(origin: CGPoint, menuHeight: Double) {
        let screen = CGRect(origin: origin, size: CGSize(width: 1920, height: 1080))
        let visible = CGRect(x: screen.minX, y: screen.minY, width: screen.width, height: screen.height - menuHeight)
        let geometry = NotchIndicatorGeometry.presentation(screen: screen, visibleFrame: visible,
            topInset: 0, left: nil, right: nil)
        #expect(geometry.cutout.width == 0)
        #expect(geometry.frame().midX == screen.midX)
        #expect(geometry.frame().maxY == screen.maxY)
        #expect(geometry.frame().width == 220)
        #expect(geometry.frame().height >= 28)
        #expect(screen.contains(geometry.frame()))
        #expect(geometry.instructionFrame(in: visible).maxY == geometry.frame().minY)
    }

    @Test("Loading follows built-in and external displays without another progress callback")
    @MainActor
    func externalLoadingRoundTrip() throws {
        let screen = try #require(NSScreen.main)
        var physical = true
        let notch = NotchIndicatorController(resolveGeometry: { target in
            physical ? NotchIndicatorGeometry(cutout: CGRect(x: target.frame.midX - 90,
                y: target.frame.maxY - 32, width: 180, height: 32), wingWidth: 110)
                : NotchIndicatorGeometry.presentation(screen: target.frame, visibleFrame: target.visibleFrame,
                    topInset: 0, left: nil, right: nil)
        })
        defer { notch.hide() }
        #expect(notch.showStatus(on: screen, kind: .loading, message: "Preparing"))
        notch.toggleInstructionExpansion()
        physical = false
        #expect(notch.refreshOutcomePlacement(on: screen))
        #expect(notch.screenFrame?.width == 220)
        #expect(notch.screenFrame?.maxY == screen.frame.maxY)
        #expect(notch.expandedPanelFrame == nil)
        physical = true
        #expect(notch.refreshOutcomePlacement(on: screen))
        #expect(notch.screenFrame?.width == 368)
        #expect(notch.status == .loading)
        #expect(notch.statusMessage == "Preparing")
        #expect(notch.expandedPanelFrame == nil)
    }

    @Test("No notch is inferred from processor or menu bar height")
    func unsupportedDisplay() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        #expect(NotchIndicatorGeometry.resolve(screen: screen, topInset: 0, left: nil, right: nil) == nil)
        #expect(NotchIndicatorGeometry.resolve(screen: screen, topInset: 32, left: nil, right: nil) == nil)
    }

    @Test("Camera stays aligned while the right edge leaves menu-bar clearance", arguments: [CGPoint.zero, CGPoint(x: -1800, y: 300)])
    func geometry(origin: CGPoint) throws {
        let screen = CGRect(origin: origin, size: CGSize(width: 1512, height: 982))
        let left = CGRect(x: screen.minX, y: screen.maxY - 32, width: 660, height: 32)
        let right = CGRect(x: screen.minX + 852, y: screen.maxY - 32, width: 660, height: 32)
        let geometry = try #require(NotchIndicatorGeometry.resolve(screen: screen, topInset: 32, left: left, right: right))
        #expect(geometry.cutout.width == 192)
        #expect(geometry.frame().maxY == screen.maxY)
        #expect(geometry.frame().height == 32)
        #expect(geometry.frame().minY == geometry.cutout.minY)
        #expect(screen.contains(geometry.frame()))
        // Preserve the physical camera gap even though the silhouette is asymmetric.
        #expect(geometry.frame().minX + geometry.wingWidth == left.maxX)
        #expect(geometry.frame().maxX - geometry.rightWingWidth == right.minX)
        let previousRightEdge = geometry.cutout.maxX + 110
        #expect(previousRightEdge - geometry.frame().maxX >= 32)
    }

    @Test("Overlapping auxiliary areas cannot create a notch")
    func malformedGeometry() {
        #expect(NotchIndicatorGeometry.resolve(screen: CGRect(x: 0, y: 0, width: 1440, height: 900),
            topInset: 32, left: CGRect(x: 0, y: 868, width: 800, height: 32),
            right: CGRect(x: 700, y: 868, width: 740, height: 32)) == nil)
    }
}

/// The classic pill's panel, which acts as visible without ever being ordered onto the screen.
private final class OffscreenPillPanel: InteractiveFloatingPanel {
    override var isVisible: Bool { true }
    override func orderFrontRegardless() {}
}
