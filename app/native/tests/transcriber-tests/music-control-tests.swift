// ───────────────────────────────────────────────────────────────
// MODULE: Music Control Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// Now-playing from Spotify and Music through the controller seam, the pause and resume state
/// machine against a fake script runner, the pause flag off by default and its pause and resume
/// through a fake music controller, and the rendered now-playing states.
@MainActor
@Suite("Music control")
struct MusicControlTests {
    private let fixedNow = Date(timeIntervalSinceReferenceDate: 1_000_000)

    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "music-control-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    @Test("now-playing reads a Spotify fixture with position, artwork, link, album and volume")
    func nowPlayingReadsSpotifyFixture() async throws {
        let runner = FakeMusicRunner()
        runner.running = [.spotify]
        let fixture = [
            "Fixture Song",
            "Fixture Artist",
            "true",
            "https://i.scdn.co/image/fixture",
            "42.5",
            "215000",
            "spotify:track:abc123",
            "false",
            "Fixture Album",
            "true",
            "70",
        ].joined(separator: "\n")
        runner.handler = { script in
            if script.contains("current track") {
                return MusicScriptOutcome(output: fixture, blocked: false)
            }
            return MusicScriptOutcome(output: "", blocked: false)
        }
        let control = MusicControl(runner: runner)
        let track = try #require(await control.nowPlaying(readAt: fixedNow))

        #expect(track.app == .spotify)
        #expect(track.title == "Fixture Song")
        #expect(track.artist == "Fixture Artist")
        #expect(track.album == "Fixture Album")
        #expect(track.playing)
        #expect(track.position == 42.5)
        #expect(track.duration == 215)
        #expect(track.artworkURL == URL(string: "https://i.scdn.co/image/fixture"))
        #expect(track.url == URL(string: "https://open.spotify.com/track/abc123"))
        #expect(!track.shuffling)
        #expect(track.repeating)
        #expect(track.volume == 70)
        #expect(track.readAt == fixedNow)
        #expect(track.position(at: fixedNow.addingTimeInterval(10)) == 52.5)
        #expect(runner.scripts.contains { $0.contains("com.spotify.client") && $0.contains("current track") })

        let widgetTrack = track.widgetTrack
        #expect(widgetTrack.title == "Fixture Song")
        #expect(widgetTrack.app == "Spotify")
        #expect(widgetTrack.duration == 215)
        #expect(widgetTrack.readAt == fixedNow)

        let commaFixture = [
            "Nome", "Artista", "false", "not a url", "1,5", "2000",
            "spotify:track:x", "false", "Album", "false", "50",
        ].joined(separator: "\n")
        let paused = try #require(MusicControl.parseSpotifyNowPlaying(commaFixture, readAt: fixedNow))
        #expect(!paused.playing)
        #expect(paused.position == 1.5)
        #expect(paused.duration == 2)
        #expect(paused.artworkURL == nil)
        #expect(paused.url == URL(string: "https://open.spotify.com/track/x"))
        #expect(paused.position(at: fixedNow.addingTimeInterval(100)) == 1.5)
        #expect(MusicControl.parseSpotifyNowPlaying("", readAt: fixedNow) == nil)
    }

    @Test("now-playing falls back to Music when Spotify is silent and reads nil when neither plays")
    func nowPlayingFallsBackToMusic() async throws {
        let runner = FakeMusicRunner()
        runner.running = [.spotify, .music]
        runner.handler = { script in
            if script.contains("com.spotify.client") {
                return MusicScriptOutcome(output: "", blocked: false)
            }
            if script.contains("com.apple.Music") {
                return MusicScriptOutcome(output: "Music Song\nMusic Artist\ntrue", blocked: false)
            }
            return MusicScriptOutcome(output: "", blocked: false)
        }
        let control = MusicControl(runner: runner)
        let track = try #require(await control.nowPlaying(readAt: fixedNow))
        #expect(track.app == .music)
        #expect(track.title == "Music Song")
        #expect(track.artist == "Music Artist")
        #expect(track.playing)
        #expect(track.duration == 0)
        #expect(track.artworkURL == nil)

        let pausedFixture = "Paused Song\nPaused Artist\nfalse"
        let paused = try #require(MusicControl.parseMusicNowPlaying(pausedFixture, readAt: fixedNow))
        #expect(!paused.playing)
        #expect(paused.app == .music)
        #expect(MusicControl.parseMusicNowPlaying("", readAt: fixedNow) == nil)

        runner.handler = { _ in MusicScriptOutcome(output: "", blocked: false) }
        #expect(await control.nowPlaying(readAt: fixedNow) == nil)

        let idleRunner = FakeMusicRunner()
        let idle = MusicControl(runner: idleRunner)
        #expect(await idle.nowPlaying(readAt: fixedNow) == nil)
        #expect(idleRunner.scripts.isEmpty)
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

    @Test("now-playing renders the Spotify, Music and empty states through a fake controller")
    func nowPlayingRendersThroughFakeController() async throws {
        let controller = StubMusicController()
        let model = NowPlayingModel(controller: controller)
        let spotify = NowPlaying(
            app: .spotify,
            title: "Fixture Song",
            artist: "Fixture Artist",
            album: "Fixture Album",
            playing: true,
            position: 30,
            duration: 180,
            url: URL(string: "https://open.spotify.com/track/abc"),
            readAt: fixedNow
        )
        let music = NowPlaying(
            app: .music,
            title: "Other Song",
            artist: "Other Artist",
            playing: false,
            readAt: fixedNow
        )
        let states: [(String, NowPlaying?)] = [("spotify", spotify), ("music", music), ("empty", nil)]
        for (name, state) in states {
            controller.nowPlayingResult = state
            await model.refresh()
            #expect(model.track == state)
            let view = NowPlayingView(track: model.track, now: fixedNow)
                .frame(width: 280, height: 64)
                .environment(\.colorScheme, .dark)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            let image = try #require(renderer.cgImage, "\(name) now playing drew nothing")
            #expect(image.width == 280 && image.height == 64)
            print("MUSIC-RENDER \(name) \(image.width)x\(image.height)")
        }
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

    @Test("the widget hooks read the controller's track and forward the play and seek commands")
    func widgetHooksReadTrackAndForwardCommand() async throws {
        let runner = FakeMusicRunner()
        runner.running = [.music]
        runner.handler = { script in
            if script.contains("current track") {
                return MusicScriptOutcome(output: "Music Song\nMusic Artist\ntrue", blocked: false)
            }
            return MusicScriptOutcome(output: "", blocked: false)
        }
        let control = MusicControl(runner: runner)
        let data = WidgetData()
        data.trackLoader = { await control.nowPlaying()?.widgetTrack }
        await data.refreshTrack(force: true)
        #expect(data.track?.title == "Music Song")
        #expect(data.track?.app == "Music")

        await control.handleWidgetCommand("playpause")
        #expect(runner.scripts.contains { $0.contains("com.apple.Music") && $0.contains("playpause") })
        await control.handleWidgetCommand("previous")
        #expect(runner.scripts.contains { $0.contains("com.apple.Music") && $0.contains("previous track") })
        await control.handleWidgetCommand("next")
        #expect(runner.scripts.contains { $0.contains("com.apple.Music") && $0.contains("next track") })
        await control.handleWidgetCommand("seek:12.5")
        #expect(runner.scripts.contains { $0.contains("com.apple.Music") && $0.contains("set player position to 12.50") })

        let hooked = WidgetData()
        MusicControl.installWidgetHooks(on: hooked)
        #expect(hooked.trackLoader != nil)
        #expect(hooked.musicCommand != nil)
        #expect(hooked.openMusicSettings != nil)
    }

    @Test("music reads and commands run on the runner queue off the main thread")
    func musicScriptsRunOffMainThread() async throws {
        let runner = QueuedMusicRunner()
        let control = MusicControl(runner: runner)
        let track = try #require(await control.nowPlaying(readAt: fixedNow))
        #expect(track.title == "Main Song")
        control.pauseForOverlay(skipSpotify: false)
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay == [.music])
        control.resumeAfterOverlay()
        await control.waitForPendingCommands()
        #expect(control.pausedByOverlay.isEmpty)
        control.pauseSpotify()
        await control.waitForPendingCommands()
        await control.handleWidgetCommand("playpause")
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
    var nowPlayingResult: NowPlaying?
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

    func nowPlaying() async -> NowPlaying? {
        nowPlayingResult
    }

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
        if script.contains("current track") {
            return MusicScriptOutcome(output: "Main Song\nMain Artist\ntrue", blocked: false)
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
