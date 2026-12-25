// ───────────────────────────────────────────────────────────────
// MODULE: Music Control Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// The pause and resume state machine against a fake script runner, the pause flag off by default
/// and its pause and resume through a fake music controller. Every script runs against a fake.
@MainActor
@Suite("Music control")
struct MusicControlTests {
    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "music-control-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    @Test("pauseForOverlay pauses only playing players, skips Spotify when asked and resumes the paused ones")
    func pauseResumeStateMachine() async throws {
        let runner = FakeMusicRunner()
        runner.running = [.spotify, .music]
        var states: [MusicApp: String] = [.spotify: "playing", .music: "paused"]
        runner.handler = { script in
            if script.contains("return player state") {
                if script.contains("com.spotify.client") {
                    return MusicScriptOutcome(output: states[.spotify], blocked: false)
                }
                if script.contains("com.apple.Music") {
                    return MusicScriptOutcome(output: states[.music], blocked: false)
                }
            }
            return MusicScriptOutcome(output: "", blocked: false)
        }
        let control = MusicControl(runner: runner)

        control.pauseForOverlay(skipSpotify: false)
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay == [.spotify])
        #expect(runner.scripts.contains { $0.contains("com.spotify.client") && $0.hasSuffix("to pause") })
        #expect(!runner.scripts.contains { $0.contains("com.apple.Music") && $0.hasSuffix("to pause") })

        runner.scripts.removeAll()
        control.pauseForOverlay(skipSpotify: false)
        await control.waitForPendingCommands()
        #expect(!runner.scripts.contains { $0.hasSuffix("to pause") })
        #expect(control.pausedByOverlay == [.spotify])

        runner.scripts.removeAll()
        control.resumeAfterOverlay()
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay.isEmpty)
        #expect(runner.scripts == ["tell application id \"com.spotify.client\" to play"])
        runner.scripts.removeAll()
        control.resumeAfterOverlay()
        await control.waitForPendingCommands()
        #expect(runner.scripts.isEmpty)

        states = [.spotify: "playing", .music: "playing"]
        runner.scripts.removeAll()
        control.pauseForOverlay(skipSpotify: true)
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay == [.music])
        #expect(!runner.scripts.contains { $0.contains("com.spotify.client") && $0.hasSuffix("to pause") })
        #expect(runner.scripts.contains { $0.contains("com.apple.Music") && $0.hasSuffix("to pause") })
        control.resumeAfterOverlay()
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay.isEmpty)
        #expect(runner.scripts.last == "tell application id \"com.apple.Music\" to play")

        runner.running = []
        runner.scripts.removeAll()
        control.pauseForOverlay(skipSpotify: false)
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay.isEmpty)
        #expect(runner.scripts.isEmpty)
    }

    @Test("a blocked Automation grant is reported and opens the Settings pane on request")
    func blockedAutomationIsReported() async throws {
        let runner = FakeMusicRunner()
        runner.running = [.spotify]
        runner.handler = { _ in MusicScriptOutcome(output: nil, blocked: true) }
        let control = MusicControl(runner: runner)
        #expect(!control.isBlocked)
        control.pauseForOverlay(skipSpotify: false)
        await control.waitForPendingCommands()
        #expect(control.isBlocked)
        #expect(control.pausedByOverlay.isEmpty)
        control.openAutomationSettings()
        #expect(runner.automationOpened == 1)
    }

    @Test("the pause flag defaults off and the fake music controller sees pause on open and resume on close")
    func pauseFlagDefaultsOffAndFakeControllerSeesPauseAndResume() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(!OverlaySoundSettings(defaults: defaults).pauseMusic)

        let output = SilentSoundOutput()
        let controller = StubMusicController()
        let player = OverlaySoundPlayer(defaults: defaults, output: output, music: controller)
        let theme = OverlayThemeCatalog.named("aurora", defaults: defaults)

        player.playForOverlay(theme: theme)
        #expect(controller.pauseCalls.isEmpty)
        #expect(controller.resumeCount == 0)
        player.endOverlay()
        #expect(controller.resumeCount == 0)

        defaults.set(true, forKey: OverlaySoundSettings.pauseMusicKey)
        let session = OverlaySoundSession(player: player)
        session.overlayDidOpen(occurrenceKey: "occurrence-1", theme: theme, meetingStart: nil)
        #expect(controller.pauseCalls == [false])
        #expect(controller.resumeCount == 0)
        session.overlayDidClose()
        #expect(controller.resumeCount == 1)
        session.overlayDidClose()
        #expect(controller.resumeCount == 1)
    }

    @Test("music commands run on the runner queue off the main thread")
    func musicScriptsRunOffMainThread() async throws {
        let runner = QueuedMusicRunner()
        let control = MusicControl(runner: runner)
        control.pauseForOverlay(skipSpotify: false)
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay == [.music])
        control.resumeAfterOverlay()
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay.isEmpty)
        control.pauseSpotify()
        await control.waitForPendingCommands()
        #expect(!runner.mainThreadFlags.isEmpty)
        #expect(runner.mainThreadFlags.allSatisfy { !$0 })
    }
}

private final class FakeMusicRunner: MusicScriptRunning {
    var spotifyInstalled = true
    var running: Set<MusicApp> = []
    var handler: ((String) -> MusicScriptOutcome)?
    var scripts: [String] = []
    var enqueued: [@Sendable () -> Void] = []
    var automationOpened = 0

    func isRunning(_ app: MusicApp) -> Bool {
        running.contains(app)
    }

    func runScript(_ script: String) -> MusicScriptOutcome {
        scripts.append(script)
        if let handler { return handler(script) }
        return MusicScriptOutcome(output: "", blocked: false)
    }

    func enqueue(_ work: @escaping @Sendable () -> Void) {
        enqueued.append(work)
        work()
    }

    func openAutomationSettings() {
        automationOpened += 1
    }
}

@MainActor
private final class StubMusicController: MusicControlling {
    var spotifyInstalled = true
    var isBlocked = false
    var pauseCalls: [Bool] = []
    var resumeCount = 0

    func pauseForOverlay(skipSpotify: Bool) {
        pauseCalls.append(skipSpotify)
    }

    func resumeAfterOverlay() {
        resumeCount += 1
    }

    func pauseSpotify() {}

    func playSpotify(_ uri: String) {}

    func openAutomationSettings() {}
}

private final class QueuedMusicRunner: MusicScriptRunning {
    var spotifyInstalled = true
    var running: Set<MusicApp> = [.music]
    private let queue = DispatchQueue(label: "music-control-test-queue")
    private let lock = NSLock()
    private var flags: [Bool] = []
    private var recorded: [String] = []

    var mainThreadFlags: [Bool] {
        lock.lock()
        defer { lock.unlock() }
        return flags
    }

    var scripts: [String] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    func isRunning(_ app: MusicApp) -> Bool {
        running.contains(app)
    }

    func runScript(_ script: String) -> MusicScriptOutcome {
        lock.lock()
        flags.append(Thread.isMainThread)
        recorded.append(script)
        lock.unlock()
        if script.contains("return player state") {
            return MusicScriptOutcome(output: "playing", blocked: false)
        }
        return MusicScriptOutcome(output: "", blocked: false)
    }

    func enqueue(_ work: @escaping @Sendable () -> Void) {
        queue.async(execute: work)
    }

    func openAutomationSettings() {}
}

@MainActor
private final class SilentSoundOutput: OverlaySoundOutput {
    @discardableResult func play(data: Data, volume: Float) -> Bool { true }
    @discardableResult func playStart(data: Data, volume: Float) -> Bool { true }
    @discardableResult func play(fileURL: URL, volume: Float) -> Bool { true }
    @discardableResult func playSystemSound(named name: String, volume: Float) -> Bool { true }
    func stop() {}
}
