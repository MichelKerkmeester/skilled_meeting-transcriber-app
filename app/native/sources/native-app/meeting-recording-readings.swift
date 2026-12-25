// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Recording Readings
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The readings of a live recording: how long it has recorded, and how loud what it captures is.
// The surfaces of a recording read them from here or from the session, so they can never disagree.
import AppKit
import Observation
import SwiftUI
import TranscriberCore
import os

// MARK: - 1. RECORDED TIME

/// How long a meeting has recorded, without its pauses.
struct MeetingRecordedTime: Equatable, Sendable {
    let startedAt: Date
    private var pausedSeconds: TimeInterval = 0
    private var pausedAt: Date?

    init(startedAt: Date) {
        self.startedAt = startedAt
    }

    var isPaused: Bool { pausedAt != nil }

    /// Pausing twice or resuming twice changes nothing.
    mutating func setPaused(_ paused: Bool, at date: Date) {
        if paused {
            if pausedAt == nil { pausedAt = date }
        } else if let start = pausedAt {
            pausedSeconds += max(0, date.timeIntervalSince(start))
            pausedAt = nil
        }
    }

    /// The recorded seconds at a moment. During a pause every later moment gives the same answer.
    func seconds(at now: Date) -> TimeInterval {
        max(0, (pausedAt ?? now).timeIntervalSince(startedAt) - pausedSeconds)
    }

    /// The recorded time as a clock, such as "21:09" or "1:02:09".
    func clock(at now: Date) -> String {
        TranscriberDateFormatting.elapsedClock(from: startedAt, to: startedAt.addingTimeInterval(seconds(at: now)))
    }
}

// MARK: - 2. CALL AUDIO LEVEL

/// How loud the call audio is, from the samples as they arrive, on the microphone's scale: the root
/// mean square against full scale, in decibels. The audio callback only adds up and never waits.
final class MeetingSystemAudioLevel: Sendable {
    /// A tenth of a second at 16 kHz, one bar of the wave and close to one microphone buffer.
    static let windowFrames = 1_600
    static let staleAfter: TimeInterval = 1

    private struct State {
        var sumOfSquares: Double = 0
        var frames = 0
        var decibels: Float = -160
        var measuredAt: TimeInterval = -.infinity
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    func note(_ samples: [Int16], now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        var sum: Double = 0
        for sample in samples {
            let value = Double(sample) / Double(Int16.max)
            sum += value * value
        }
        let total = sum
        let frames = samples.count
        // A reader holds the lock for a moment only. The callback skips this buffer rather than wait.
        _ = state.withLockIfAvailable { state in
            state.sumOfSquares += total
            state.frames += frames
            guard state.frames >= Self.windowFrames else { return }
            let rms = (state.sumOfSquares / Double(state.frames)).squareRoot()
            state.decibels = rms > 0.000_001 ? Float(max(-160, min(0, 20 * log10(rms)))) : -160
            state.measuredAt = now
            state.sumOfSquares = 0
            state.frames = 0
        }
    }

    /// Forgets what was measured. Without this a short pause or a switch of mode would show the sound
    /// from before it, for as long as it is not yet stale.
    func reset() {
        state.withLock { $0 = State() }
    }

    /// The last measured tenth of a second, and silence once that is a second old.
    func decibels(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Float {
        state.withLock { now - $0.measuredAt < Self.staleAfter ? $0.decibels : -160 }
    }
}

// MARK: - 3. PAGE LEVEL

/// The smoothed level of what the live meeting captures, from 0 to 1, for the page's wave. It reads
/// only while a view that shows it is on screen.
@MainActor
@Observable
final class MeetingLevelMeter {
    /// Below the floor a reading is room noise and draws a dot. At the ceiling a bar is full, which
    /// is louder than people usually speak, so speech from -45 to -20 moves through most of the height.
    nonisolated static let floorDecibels: Float = -50
    nonisolated static let ceilingDecibels: Float = -14
    /// How far one reading moves towards the new sound. It rises fast so a short word still shows,
    /// and falls slower so the wave does not flicker.
    static let riseWeight: CGFloat = 0.65
    static let fallWeight: CGFloat = 0.35
    /// Three readings make one bar of the recording wave, because the meter reads thirty times a
    /// second and the wave takes ten bars a second.
    static let readingsPerBar = 3

    private(set) var level: CGFloat
    /// The power of the recorded sound in decibels. The controller installs it.
    @ObservationIgnored var power: () -> Float = { -160 }
    /// Calls for a new bar of the recording wave. Three readings at thirty a second make one bar,
    /// so the wave keeps its ten bars a second while riding readings that already happen. A view
    /// that shows the wave installs it, and the meter calls it only while it reads.
    @ObservationIgnored var barReading: (@MainActor () -> Void)?
    /// Calls when the last reader stops, so the wave stands still at once instead of being told
    /// so by readings that no longer come.
    @ObservationIgnored var readingStopped: (@MainActor () -> Void)?
    @ObservationIgnored var readingsSinceBar = 0
    /// The wave the feed belongs to. Only this wave can end the feed.
    @ObservationIgnored weak var fedRecorder: RecordingLevelRecorder?
    /// Keeps a test that counts this meter apart from one counting another meter beside it.
    let counterScope = "meeting-level-\(UUID().uuidString)"
    /// The reading interval each view on screen asked for.
    @ObservationIgnored private var readers: [ObjectIdentifier: TimeInterval] = [:]
    @ObservationIgnored private var timer: Timer?

    /// A picture starts on the level it draws.
    init(level: CGFloat = 0) {
        self.level = level
    }

    var isReading: Bool { timer != nil }

    /// Thirty readings a second, with Reduce Motion too. The smoothing moves a fixed part per reading,
    /// so another rate would draw other heights and take another time to reach quiet.
    static func interval(reduceMotion: Bool) -> TimeInterval {
        1.0 / 30.0
    }

    /// The height a sound of this power draws, as a part of the whole wave.
    nonisolated static func amplitude(decibels: Float) -> CGFloat {
        guard decibels.isFinite else { return 0 }
        let part = (decibels - floorDecibels) / (ceilingDecibels - floorDecibels)
        return CGFloat(max(0, min(1, part)))
    }

    /// One reading. The last trace of a sound settles on 0, so a silent meeting stops changing
    /// anything on screen.
    static func reading(decibels: Float, previous: CGFloat) -> CGFloat {
        let target = amplitude(decibels: decibels)
        let next = previous + (target - previous) * (target > previous ? riseWeight : fallWeight)
        return next < 0.005 ? 0 : next
    }

    func startReading(_ reader: ObjectIdentifier, every interval: TimeInterval) {
        guard readers[reader] != interval else { return }
        readers[reader] = interval
        schedule()
    }

    func stopReading(_ reader: ObjectIdentifier) {
        guard readers.removeValue(forKey: reader) != nil else { return }
        schedule()
    }

    func read() {
        // The timer is the only caller in the app, and it exists only while a reader is reading.
        // A reading asked for after the last reader stopped therefore changes nothing.
        guard isReading else { return }
        let next = Self.reading(decibels: power(), previous: level)
        if next != level { level = next }
        readingsSinceBar += 1
        guard readingsSinceBar >= Self.readingsPerBar else { return }
        readingsSinceBar = 0
        guard let barReading else { return }
        PerformanceCounters.count(.recordingBarReadings, scope: counterScope)
        barReading()
    }

    private func schedule() {
        timer?.invalidate()
        timer = nil
        guard let interval = readers.values.min() else {
            level = 0
            readingsSinceBar = 0
            readingStopped?()
            return
        }
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self else { timer.invalidate(); return }
                self.read()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}

extension PerformanceCounters.Name {
    /// A bar reading of the recording wave ran.
    static let recordingBarReadings = PerformanceCounters.Name(rawValue: "recordingBarReadings")
}

// MARK: - 4. READING VIEW

extension View {
    /// Keeps the meter reading while this view is in a window the person can see.
    func readsMeetingLevel(_ meter: MeetingLevelMeter) -> some View {
        modifier(MeetingLevelReading(meter: meter))
    }
}

private struct MeetingLevelReading: ViewModifier {
    let meter: MeetingLevelMeter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.background {
            MeetingLevelReader(meter: meter, interval: MeetingLevelMeter.interval(reduceMotion: reduceMotion))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Follows its window: a closed, minimised or fully covered window reads nothing.
private struct MeetingLevelReader: NSViewRepresentable {
    let meter: MeetingLevelMeter
    let interval: TimeInterval

    func makeNSView(context: Context) -> ReaderView { ReaderView() }

    func updateNSView(_ view: ReaderView, context: Context) {
        view.follow(meter, every: interval)
    }

    static func dismantleNSView(_ view: ReaderView, coordinator: ()) {
        view.follow(nil, every: 0)
    }

    final class ReaderView: NSView {
        private var meter: MeetingLevelMeter?
        private var interval: TimeInterval = 0

        func follow(_ meter: MeetingLevelMeter?, every interval: TimeInterval) {
            if self.meter !== meter { self.meter?.stopReading(ObjectIdentifier(self)) }
            self.meter = meter
            self.interval = interval
            update()
        }

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeOcclusionStateNotification, object: window)
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                NotificationCenter.default.addObserver(self, selector: #selector(windowVisibilityChanged),
                                                       name: NSWindow.didChangeOcclusionStateNotification, object: window)
            }
            update()
        }

        @objc private func windowVisibilityChanged() { update() }

        private func update() {
            if window?.occlusionState.contains(.visible) == true {
                meter?.startReading(ObjectIdentifier(self), every: interval)
            } else {
                meter?.stopReading(ObjectIdentifier(self))
            }
        }
    }
}
