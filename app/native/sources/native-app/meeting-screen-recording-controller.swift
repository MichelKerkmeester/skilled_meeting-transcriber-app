// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Screen Recording Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import AVFoundation
import ScreenCaptureKit
import Observation
import TranscriberCore

// MARK: - 2. MEETING SCREEN RECORDING CONTROLLER
@MainActor @Observable
final class MeetingScreenRecordingController {
    var items: [MeetingVideoClip] = []
    var message: String?
    var messageMeetingID: Int64?
    var recordingNeedsScreenPermission = false
    private var recordedSessions: Set<UUID> = []
    private var sessionClipIDs: [UUID: Set<String>] = [:]
    private var recordingSessionID: UUID?
    @ObservationIgnored private var initializationTask: Task<Void, Never>?
    @ObservationIgnored private var spaceTask: Task<Int64, Never>?
    @ObservationIgnored private var maintenanceTask: Task<Void, Never>?
    var recordingMeetingID: Int64?
    var isAwaitingConfirmation = false
    var isPreparing = false
    var isFinalizing = false
    var pauseState = ScreenRecordingPauseState()
    var sourceName = ""
    @ObservationIgnored private var reloadTask: Task<Void, Never>?
    @ObservationIgnored private var reloadGeneration = 0
    var freeBytes: Int64 = 0
    let audioRouter = ScreenAudioRouter()
    @ObservationIgnored private var meetingStore: MeetingVideoStore?
    @ObservationIgnored private var recorder: ScreenVideoRecorder?
    @ObservationIgnored private var recordingItem: MeetingVideoClip?
    @ObservationIgnored var flushRecordingAudio: (() -> Void)?
    @ObservationIgnored private var announcementSound: NSSound?
    @ObservationIgnored private var confirmationWindow: NSWindow?
    @ObservationIgnored private var startTask: Task<Void, Never>?
    @ObservationIgnored private var finalizationTask: Task<Void, Never>?
    @ObservationIgnored private var filter: SCContentFilter?
    @ObservationIgnored private var meetingStart = Date()
    @ObservationIgnored private var clipStart = Date()
    @ObservationIgnored private var token = UUID()
    private let databaseURL: URL

    init(databaseURL: URL, supportDirectory: URL = AppIdentity.supportDirectoryURL) {
        self.databaseURL = databaseURL
        initializationTask = Task { [weak self] in
            let videos = await Task.detached(priority: .utility) {
                Result { try MeetingVideoStore(databaseURL: databaseURL,
                    root: supportDirectory.appendingPathComponent("meeting-recordings/videos")) }
            }.value
            guard let self else { return }
            do { self.meetingStore = try videos.get() } catch { self.message = error.localizedDescription }
            self.reload()
        }
        maintenanceTask = Task { [weak self] in
            await self?.initializationTask?.value
            let videos = self?.meetingStore
            await Task.detached(priority: .utility) {
                do {
                    try videos?.maintain(recoverRecording: Self.recoverableDuration)
                } catch { NSLog("Meeting video recovery: %@", error.localizedDescription) }
            }.value
            self?.reload()
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(30)) } catch { return }
                guard self != nil else { return }
                await Task.detached(priority: .utility) {
                    do { try videos?.maintain(recoverRecording: Self.recoverableDuration) } catch { NSLog("Meeting video cleanup: %@", error.localizedDescription) }
                }.value
                self?.reload()
            }
        }
    }

    // Probe on a background task, never during UI rendering.
    nonisolated static func recoverableDuration(_ url: URL) -> Double? {
        let asset = AVURLAsset(url: url)
        guard asset.isPlayable, !asset.tracks(withMediaType: .video).isEmpty else { return nil }
        let duration = CMTimeGetSeconds(asset.duration)
        return duration.isFinite && duration > 0 ? duration : nil
    }

    func hasMedia(meetingID: Int64) -> Bool {
        // On a read error preserve the meeting rather than deleting potentially retained video.
        (try? meetingStore?.hasMedia(meetingID: meetingID)) ?? true
    }

    func refreshCatalog() async {
        await initializationTask?.value
        reload()
        await reloadTask?.value
    }

    func reload() {
        reloadGeneration += 1
        guard reloadTask == nil else { return }
        reloadTask = Task { [weak self] in
            guard let self else { return }
            defer { self.reloadTask = nil }
            while !Task.isCancelled {
                let generation = self.reloadGeneration
                let meetingStore = self.meetingStore
                do {
                    let snapshot = try await Task.detached(priority: .utility) {
                        try meetingStore?.items() ?? []
                    }.value
                    if generation == self.reloadGeneration {
                        if self.items != snapshot { self.items = snapshot }
                        self.updateSpace()
                    }
                } catch { if generation == self.reloadGeneration { self.message = error.localizedDescription } }
                if generation == self.reloadGeneration { return }
            }
        }
    }

    func mediaURL(_ item: MeetingVideoClip) -> URL? {
        guard item.mediaDeletedAt == nil else { return nil }
        return try? meetingStore?.url(for: item.path)
    }
    func updateSpace() {
        Task { [weak self] in await self?.refreshSpace() }
    }
    private func refreshSpace() async {
        if let spaceTask { freeBytes = await spaceTask.value; return }
        let root = databaseURL.deletingLastPathComponent()
        let task = Task.detached(priority: .utility) {
            ((try? FileManager.default.attributesOfFileSystem(forPath: root.path)[.systemFreeSize]) as? NSNumber)?.int64Value ?? 0
        }
        spaceTask = task
        freeBytes = await task.value
        spaceTask = nil
    }

    func deleteMeeting(_ id: Int64) throws {
        let ids = Set(items.filter { $0.meetingID == id }.map(\.id))
        try meetingStore?.delete(ids: ids)
        reload()
    }
    func deleteAllMeetings() throws {
        let ids = Set(items.map(\.id))
        try meetingStore?.delete(ids: ids)
        reload()
    }

    func requestRecording(meetingID: Int64, sessionID: UUID, startedAt: Date, presentationWindow: NSWindow, isStillActive: @escaping () -> Bool) {
        guard recordingMeetingID == nil, !isPreparing, !isFinalizing else { return }
        isPreparing = true; message = nil; messageMeetingID = meetingID; token = UUID()
        recordingNeedsScreenPermission = false
        let attempt = token
        startTask = Task {
            defer { if token == attempt { isPreparing = false } }
            do {
                await initializationTask?.value
                guard token == attempt, isStillActive() else { return }
                if !CGPreflightScreenCaptureAccess() { FeaturePermission.screenRecording.request() }
                guard CGPreflightScreenCaptureAccess() else {
                    recordingNeedsScreenPermission = true
                    throw ScreenVideoRecorder.error("Allow Screen Recording in System Settings, then try again.")
                }
                let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
                guard token == attempt, isStillActive() else { return }
                let sources = content.windows.compactMap { window -> MeetingScreenSource? in
                    guard let app = window.owningApplication,
                          app.processID != ProcessInfo.processInfo.processIdentifier,
                          window.windowLayer == 0, window.frame.width > 100, window.frame.height > 100,
                          NSRunningApplication(processIdentifier: app.processID)?.activationPolicy == .regular else { return nil }
                    return MeetingScreenSource(id: "window-\(window.windowID)", title: app.applicationName,
                        subtitle: window.title?.isEmpty == false ? window.title! : "Untitled window",
                        filter: SCContentFilter(desktopIndependentWindow: window), isDisplay: false,
                        icon: NSRunningApplication(processIdentifier: app.processID)?.icon)
                }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
                + content.displays.enumerated().map { index, display in
                    MeetingScreenSource(id: "display-\(display.displayID)", title: "Display \(index + 1)",
                        subtitle: "\(display.width) × \(display.height)",
                        filter: SCContentFilter(display: display, excludingWindows: []), isDisplay: true,
                        icon: TranscriberGlyphImage.image(.monitor, size: 16))
                }
                guard !sources.isEmpty else { throw ScreenVideoRecorder.error("No screen source is available.") }
                guard presentationWindow.isVisible, presentationWindow.attachedSheet == nil else {
                    throw ScreenVideoRecorder.error("Close the current dialog, then try Record screen again.")
                }
                isAwaitingConfirmation = true
                // The picker opens from the main window, so it starts at that window's zoom, bounded
                // by that window and by the screen: a sheet cannot grow past the window it hangs
                // from. The base keeps the window size the picker has always opened with, so actual
                // size looks exactly as before.
                let pickerSize = TranscriberZoomWindowSizing.sheetContentSize(
                    base: CGSize(width: 748, height: 588), factor: TranscriberTheme.zoom.factor,
                    screen: (presentationWindow.screen ?? NSScreen.main)?.visibleFrame.size,
                    presenting: presentationWindow.contentLayoutRect.size
                )
                let sheet = NSWindow(contentRect: NSRect(origin: .zero, size: pickerSize),
                                     styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
                sheet.title = "Record meeting screen"
                sheet.backgroundColor = TranscriberTheme.nsHex(TranscriberTheme.backgroundBaseHex)
                sheet.isReleasedWhenClosed = false
                confirmationWindow = sheet
                var selection: MeetingScreenSource?
                var announce = false
                sheet.contentViewController = NSHostingController(rootView: MeetingScreenSourcePicker(sources: sources) { source, playAnnouncement in
                    selection = source
                    announce = playAnnouncement
                    presentationWindow.endSheet(sheet, returnCode: source == nil ? .cancel : .OK)
                })
                NSApp.activate(ignoringOtherApps: true)
                presentationWindow.makeKeyAndOrderFront(nil)
                let response = await withCheckedContinuation { continuation in
                    presentationWindow.beginSheet(sheet) { response in continuation.resume(returning: response) }
                }
                sheet.orderOut(nil)
                sheet.contentViewController = nil
                confirmationWindow = nil
                isAwaitingConfirmation = false
                guard response == .OK, let selection, token == attempt, isStillActive() else { return }
                filter = selection.filter
                sourceName = "\(selection.title) — \(selection.subtitle)"
                meetingStart = startedAt; recordingMeetingID = meetingID; recordingSessionID = sessionID; pauseState = .init()
                try await beginClip(attempt: attempt)
                recordedSessions.insert(sessionID)
                // The optional announcement must never gate capture or its retention.
                if announce, token == attempt, isStillActive() {
                    announcementSound?.stop()
                    if let clip = Bundle.module.url(forResource: "recording-announcement", withExtension: "aiff"),
                       let audioFile = try? AVAudioFile(forReading: clip), audioFile.length > 0,
                       let sound = NSSound(contentsOf: clip, byReference: false), SoundOutput.play(sound, named: "recording-announcement") {
                        announcementSound = sound
                    } else {
                        message = "Announcement could not play. Screen recording continues; please notify participants manually."
                    }
                }
            } catch { message = error.localizedDescription; recordingMeetingID = nil; filter = nil }
        }
    }

    private func beginClip(attempt: UUID) async throws {
        guard let store = meetingStore else { throw ScreenVideoRecorder.error("Meeting video storage is unavailable. Please restart \(AppIdentity.displayName) and try again.") }
        guard token == attempt, recorder == nil, let filter, recordingMeetingID != nil, !pauseState.isPaused else { return }
        await refreshSpace()
        guard token == attempt, recorder == nil, recordingMeetingID != nil, !pauseState.isPaused else { return }
        guard freeBytes > 2_000_000_000 else { throw ScreenVideoRecorder.error("Screen recording needs at least 2 GB of free disk space.") }
        let url = try store.url(for: UUID().uuidString + ".mp4")
        let recording = ScreenVideoRecorder(url: url)
        recording.onFailure = { [weak self] reason in
            Task { @MainActor in
                guard let self, self.token == attempt else { return }
                self.message = reason; await self.stopRecording()
            }
        }
        clipStart = Date()
        let item = MeetingVideoClip(kind: .meetingVideo, meetingID: recordingMeetingID, capturedAt: clipStart,
            source: sourceName, path: url.lastPathComponent, meetingOffset: max(0, clipStart.timeIntervalSince(meetingStart)))
        try store.beginRecording(item)
        recordingItem = item
        if let sessionID = recordingSessionID { sessionClipIDs[sessionID, default: []].insert(item.id) }
        recorder = recording; audioRouter.set(recording)
        let scale = Double(filter.pointPixelScale)
        let rect = filter.contentRect
        let factor = min(1, 2560 / max(1, rect.width * scale))
        do { try await recording.start(filter: filter, width: Int(rect.width * scale * factor), height: Int(rect.height * scale * factor)) }
        catch {
            audioRouter.set(nil); recorder = nil; recordingItem = nil
            store.endRecording(item)
            // Durable cleanup survives a failed removal
            try? store.delete(ids: [item.id])
            throw error
        }

    }
    private func finishClip(discard: Bool = false) async {
        if let pending = finalizationTask { await pending.value; return }
        guard let recording = recorder, var item = recordingItem else { return }
        flushRecordingAudio?()
        recorder = nil; recordingItem = nil; audioRouter.set(nil); isFinalizing = true
        let videos = meetingStore, pendingItem = item
        recording.onFinalized = { videos?.endRecording(pendingItem) }
        let task = Task {
            defer { isFinalizing = false }
            do {
                item.duration = try await recording.stop()
                if !discard {
                    item.bytes = (try FileManager.default.attributesOfItem(atPath: recording.url.path)[.size] as? NSNumber)?.int64Value ?? 0
                    guard let meetingStore else { throw ScreenVideoRecorder.error("Video storage is unavailable.") }
                    let completed = item
                    try await Task.detached(priority: .utility) { try meetingStore.persistCompleted(completed) }.value
                    reload()
                }
            } catch {
                messageMeetingID = item.meetingID
                message = "Screen recording was interrupted. Its file and recovery information were retained: \(error.localizedDescription)"
            }
            if discard {
                meetingStore?.endRecording(item)
                let videos = meetingStore, id = item.id
                do {
                    try await Task.detached(priority: .utility) { try videos?.delete(ids: [id]) }.value
                } catch { message = "Video cleanup will be retried: \(error.localizedDescription)" }
            }
        }
        finalizationTask = task
        await task.value
        finalizationTask = nil
    }
    func stopRecording(discard: Bool = false) async {
        token = UUID()
        announcementSound?.stop()
        announcementSound = nil
        if let sheet = confirmationWindow, let parent = sheet.sheetParent {
            parent.endSheet(sheet, returnCode: .cancel)
        }
        let pendingStart = startTask
        await pendingStart?.value
        startTask = nil; isPreparing = false
        await finishClip(discard: discard)
        recordingMeetingID = nil; recordingSessionID = nil; filter = nil; pauseState = .init()
    }
    func hasRecording(in sessionID: UUID) -> Bool { recordedSessions.contains(sessionID) }

    func discardSession(_ sessionID: UUID) async {
        if recordingSessionID == sessionID { await stopRecording(discard: true) }
        let ids = sessionClipIDs.removeValue(forKey: sessionID) ?? []
        let videos = meetingStore
        do {
            try await Task.detached(priority: .utility) { try videos?.delete(ids: ids) }.value
        } catch { message = "Could not remove discarded video: \(error.localizedDescription)" }
        recordedSessions.remove(sessionID)
        reload()
    }

    func toggleScreenPause() {
        guard recordingMeetingID != nil, !isFinalizing, !isPreparing else { return }
        pauseState.userPaused.toggle(); reconcilePause()
    }
    func setMeetingPaused(_ value: Bool) {
        guard recordingMeetingID != nil else { return }
        pauseState.meetingPaused = value; reconcilePause()
    }
    private func reconcilePause() {
        let attempt = token
        Task {
            await startTask?.value
            await finalizationTask?.value
            guard token == attempt else { return }
            if pauseState.isPaused { await finishClip() }
            else if recorder == nil {
                do { try await beginClip(attempt: attempt) }
                catch { message = error.localizedDescription; await stopRecording() }
            }
        }
    }
}
