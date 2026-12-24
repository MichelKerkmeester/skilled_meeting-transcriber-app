// ───────────────────────────────────────────────────────────────
// MODULE: Music Control
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Sounds.swift lines 127-239
import AppKit
import Foundation
import SwiftUI

// MARK: - 1. MODEL

/// The two Mac players the overlay can read and pause. Spotify and Music each expose their
/// state through AppleScript, so no account link or app registration is needed to control them.
enum MusicApp: String, CaseIterable, Sendable {
    case spotify = "Spotify"
    case music = "Music"

    var bundleID: String {
        switch self {
        case .spotify: return "com.spotify.client"
        case .music: return "com.apple.Music"
        }
    }
}

enum MusicPlaybackState: String, Sendable {
    case playing
    case paused
    case stopped
}

/// One song a player reports, with the position estimate that moves between polls.
struct NowPlaying: Equatable, Sendable {
    var app: MusicApp
    var title: String
    var artist: String
    var album: String = ""
    var playing: Bool
    var position: Double = 0
    var duration: Double = 0
    var artworkURL: URL? = nil
    var url: URL? = nil
    var shuffling: Bool = false
    var repeating: Bool = false
    var volume: Double = 0
    var readAt: Date = Date()

    /// Where the song is now, estimated since the last poll.
    func position(at now: Date) -> Double {
        guard duration > 0 else { return 0 }
        return min(duration, position + (playing ? max(0, now.timeIntervalSince(readAt)) : 0))
    }

    /// The same song in the widget feed's shape.
    var widgetTrack: WidgetData.Track {
        return WidgetData.Track(
            title: title,
            artist: artist,
            playing: playing,
            app: app.rawValue,
            artwork: artworkURL,
            position: position,
            duration: duration,
            url: url,
            shuffling: shuffling,
            album: album,
            repeating: repeating,
            volume: volume,
            readAt: readAt
        )
    }
}

// MARK: - 2. SEAMS

/// What one AppleScript run reports back. A blocked run means macOS refused the Automation grant.
struct MusicScriptOutcome: Equatable, Sendable {
    var output: String?
    var blocked: Bool
}

/// The low-level seam behind `MusicControl`, so tests never start a process or touch a real player.
protocol MusicScriptRunning: AnyObject {
    var spotifyInstalled: Bool { get }
    func isRunning(_ app: MusicApp) -> Bool
    func runScript(_ script: String) -> MusicScriptOutcome
    func enqueue(_ work: @escaping @Sendable () -> Void)
    func openAutomationSettings()
}

/// What the overlay sound player needs from music control. The controller seam keeps the
/// pause flag and now-playing tests on a fake controller with no AppleScript behind it.
@MainActor
protocol MusicControlling: AnyObject {
    var spotifyInstalled: Bool { get }
    var isBlocked: Bool { get }
    func pauseForOverlay(skipSpotify: Bool)
    func resumeAfterOverlay()
    func pauseSpotify()
    func playSpotify(_ uri: String)
    func nowPlaying() async -> NowPlaying?
    func openAutomationSettings()
}

// MARK: - 3. APPLE SCRIPT RUNNER

/// Runs Spotify and Music scripts one at a time, off the main thread, so a pause can never land
/// after the play that was meant to follow it. Nothing runs until a feature asks for it.
final class AppleScriptMusicRunner: MusicScriptRunning {
    private let queue = DispatchQueue(label: "com.skilled.transcriber.overlay-music", qos: .userInitiated)

    var spotifyInstalled: Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: MusicApp.spotify.bundleID) != nil
    }

    func isRunning(_ app: MusicApp) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).isEmpty
    }

    func runScript(_ script: String) -> MusicScriptOutcome {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        guard (try? process.run()) != nil else {
            return MusicScriptOutcome(output: nil, blocked: false)
        }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        let errText = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        // Error -1743 means macOS has not allowed this app to control the player yet.
        let blocked = errText.contains("-1743")
        guard process.terminationStatus == 0 else {
            return MusicScriptOutcome(output: nil, blocked: blocked)
        }
        let output = String(decoding: data, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return MusicScriptOutcome(output: output, blocked: blocked)
    }

    func enqueue(_ work: @escaping @Sendable () -> Void) {
        queue.async(execute: work)
    }

    func openAutomationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - 4. MUSIC CONTROL

/// Controls Spotify and Music through AppleScript. Now-playing reads the same fields as the
/// widget feed, ported from `Sources/Veil/Widgets.swift` lines 114-224.
@MainActor
final class MusicControl: MusicControlling {
    static let shared = MusicControl()
    static let spotifyID = MusicApp.spotify.bundleID
    static let musicID = MusicApp.music.bundleID

    let runner: MusicScriptRunning
    private(set) var pausedByOverlay: Set<MusicApp> = []
    private(set) var isBlocked = false
    private var pendingCommand: Task<Void, Never>?

    init(runner: MusicScriptRunning = AppleScriptMusicRunner()) {
        self.runner = runner
    }

    /// Serializes music commands on the main actor while their scripts run on the runner queue.
    private func enqueueCommand(_ work: @escaping @MainActor () async -> Void) {
        let previous = pendingCommand
        pendingCommand = Task { @MainActor in
            if let previous { await previous.value }
            await work()
        }
    }

    /// Waits for commands queued before this call, so their state and scripts are settled.
    func waitForPendingCommands() async {
        if let pendingCommand { await pendingCommand.value }
    }

    /// Runs one script on the runner queue and returns its outcome to the main actor.
    private func queuedScript(_ script: String) async -> MusicScriptOutcome {
        await withCheckedContinuation { continuation in
            runner.enqueue { [runner] in
                continuation.resume(returning: runner.runScript(script))
            }
        }
    }

    var spotifyInstalled: Bool { runner.spotifyInstalled }

    func isRunning(_ app: MusicApp) -> Bool {
        runner.isRunning(app)
    }

    /// Turns an open.spotify.com link or a spotify: URI into a playable spotify: URI for
    /// tracks, albums, playlists, artists and episodes. Anything else returns nil.
    nonisolated static func spotifyURI(from link: String) -> String? {
        let text = link.trimmingCharacters(in: .whitespacesAndNewlines)
        let kinds = ["track", "album", "playlist", "artist", "episode", "show"]
        if text.hasPrefix("spotify:") {
            let parts = text.split(separator: ":")
            return parts.count == 3 && kinds.contains(String(parts[1])) ? text : nil
        }
        guard let url = URL(string: text), url.host?.hasSuffix("spotify.com") == true else { return nil }
        // Paths can carry a locale prefix, for example /intl-de/track/abc.
        let parts = url.pathComponents.filter { $0 != "/" && !$0.hasPrefix("intl-") }
        guard parts.count >= 2, kinds.contains(parts[0]), !parts[1].isEmpty else { return nil }
        return "spotify:\(parts[0]):\(parts[1])"
    }

    /// Maps a playable spotify: URI back to its public web address.
    nonisolated static func openURL(spotifyURI uri: String) -> URL? {
        let parts = uri.split(separator: ":")
        guard parts.count == 3, parts[0] == "spotify" else { return nil }
        return URL(string: "https://open.spotify.com/\(parts[1])/\(parts[2])")
    }

    func playbackState(of app: MusicApp) async -> MusicPlaybackState {
        guard runner.isRunning(app) else { return .stopped }
        let outcome = await queuedScript("tell application id \"\(app.bundleID)\" to return player state as string")
        record(outcome)
        let value = (outcome.output ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return MusicPlaybackState(rawValue: value) ?? .stopped
    }

    /// Pauses whichever running players are playing right now and remembers them, so closing the
    /// overlay resumes only the music the overlay itself paused. Apps that were already paused
    /// stay paused, and apps that were not running are never launched.
    func pauseForOverlay(skipSpotify: Bool) {
        enqueueCommand { [weak self] in
            guard let self else { return }
            for app in MusicApp.allCases {
                if app == .spotify && skipSpotify { continue }
                guard !self.pausedByOverlay.contains(app), self.runner.isRunning(app) else { continue }
                guard await self.playbackState(of: app) == .playing else { continue }
                let outcome = await self.queuedScript("tell application id \"\(app.bundleID)\" to pause")
                self.record(outcome)
                self.pausedByOverlay.insert(app)
            }
        }
    }

    func resumeAfterOverlay() {
        enqueueCommand { [weak self] in
            guard let self else { return }
            let paused = self.pausedByOverlay
            self.pausedByOverlay.removeAll()
            for app in MusicApp.allCases where paused.contains(app) {
                guard self.runner.isRunning(app) else { continue }
                let outcome = await self.queuedScript("tell application id \"\(app.bundleID)\" to play")
                self.record(outcome)
            }
        }
    }

    func pauseSpotify() {
        enqueueCommand { [weak self] in
            guard let self, self.runner.isRunning(.spotify) else { return }
            let outcome = await self.queuedScript("tell application id \"\(MusicApp.spotify.bundleID)\" to pause")
            self.record(outcome)
        }
    }

    /// Plays a song, album or playlist in Spotify. A cold start can take several seconds, so the
    /// play is retried once after Spotify answers scripting.
    func playSpotify(_ uri: String) {
        let safe = uri.filter { $0.isLetter || $0.isNumber || $0 == ":" }
        let id = MusicApp.spotify.bundleID
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return }
        if !runner.isRunning(.spotify) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            NSWorkspace.shared.openApplication(at: appURL, configuration: config)
        }
        let state = "tell application id \"\(id)\" to return player state as string"
        let play = "tell application id \"\(id)\" to play track \"\(safe)\""
        runner.enqueue { [runner] in
            let deadline = Date().addingTimeInterval(15)
            var outcome = runner.runScript(state)
            while outcome.output == nil, !outcome.blocked, Date() < deadline {
                Thread.sleep(forTimeInterval: 0.5)
                outcome = runner.runScript(state)
            }
            guard !outcome.blocked else { return }
            _ = runner.runScript(play)
            Thread.sleep(forTimeInterval: 1)
            if runner.runScript(state).output != "playing" {
                _ = runner.runScript(play)
            }
        }
    }

    func openAutomationSettings() {
        runner.openAutomationSettings()
    }

    /// Reads the current song from Spotify first, then Music, mirroring the widget feed.
    /// Paused Spotify keeps its place when Music is silent, and a stopped player reads as nil.
    func nowPlaying() async -> NowPlaying? {
        await nowPlaying(readAt: Date())
    }

    /// Reads now-playing with a fixed read time, so position estimates are deterministic in tests.
    func nowPlaying(readAt: Date) async -> NowPlaying? {
        var found: NowPlaying?
        if runner.isRunning(.spotify) {
            let script = """
            tell application id "\(MusicApp.spotify.bundleID)"
                if player state is stopped then return ""
                set t to current track
                return (name of t) & "\\n" & (artist of t) & "\\n" & ((player state is playing) as string) & "\\n" & (artwork url of t) & "\\n" & (player position as string) & "\\n" & ((duration of t) as string) & "\\n" & (spotify url of t) & "\\n" & (shuffling as string) & "\\n" & (album of t) & "\\n" & (repeating as string) & "\\n" & (sound volume as string)
            end tell
            """
            let outcome = await queuedScript(script)
            record(outcome)
            if let output = outcome.output {
                found = Self.parseSpotifyNowPlaying(output, readAt: readAt)
            }
        }
        if found?.playing != true, runner.isRunning(.music) {
            let script = """
            tell application id "\(MusicApp.music.bundleID)"
                if player state is stopped then return ""
                return (name of current track) & "\\n" & (artist of current track) & "\\n" & ((player state is playing) as string)
            end tell
            """
            let outcome = await queuedScript(script)
            record(outcome)
            if let output = outcome.output, let music = Self.parseMusicNowPlaying(output, readAt: readAt) {
                if music.playing || found == nil { found = music }
            }
        }
        return found
    }

    /// Forwards a widget control to the running player. The widget hook carries the command name.
    func handleWidgetCommand(_ command: String) async {
        if command == "playpause" || command == "previous" || command == "next" {
            let app = await nowPlaying()?.app ?? MusicApp.allCases.first { runner.isRunning($0) }
            guard let app else { return }
            let script: String
            switch command {
            case "previous": script = "tell application id \"\(app.bundleID)\" to previous track"
            case "next": script = "tell application id \"\(app.bundleID)\" to next track"
            default: script = "tell application id \"\(app.bundleID)\" to playpause"
            }
            let outcome = await queuedScript(script)
            record(outcome)
            return
        }
        guard command.hasPrefix("seek:"), let seconds = Double(String(command.dropFirst(5))) else { return }
        let app = await nowPlaying()?.app ?? MusicApp.allCases.first { runner.isRunning($0) }
        guard let app else { return }
        let value = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), max(0, seconds))
        let outcome = await queuedScript("tell application id \"\(app.bundleID)\" to set player position to \(value)")
        record(outcome)
    }

    /// Points the shared widget feed at live Spotify and Music now-playing. Nothing runs until a
    /// live music widget asks for the track.
    static func installWidgetHooks(on data: WidgetData) {
        data.trackLoader = { [weak data] in
            let track = await MusicControl.shared.nowPlaying()?.widgetTrack
            data?.musicBlocked = track == nil && MusicControl.shared.isBlocked
            return track
        }
        data.openMusicSettings = { MusicControl.shared.openAutomationSettings() }
        data.musicCommand = { command in
            Task { @MainActor in await MusicControl.shared.handleWidgetCommand(command) }
        }
    }

    // MARK: 4.1 PARSERS

    /// Reads the eleven fields of the Spotify script, one per line. Spotify reports duration in
    /// milliseconds and its volume on a 0 to 100 scale.
    nonisolated static func parseSpotifyNowPlaying(_ output: String, readAt: Date = Date()) -> NowPlaying? {
        let fields = output.components(separatedBy: "\n")
        guard fields.count >= 11, !fields[0].isEmpty else { return nil }
        let number = { (text: String) in Double(text.replacingOccurrences(of: ",", with: ".")) ?? 0 }
        let artwork = URL(string: fields[3]).flatMap { $0.scheme == "https" ? $0 : nil }
        return NowPlaying(
            app: .spotify,
            title: fields[0],
            artist: fields[1],
            album: fields[8],
            playing: fields[2] == "true",
            position: number(fields[4]),
            duration: number(fields[5]) / 1000,
            artworkURL: artwork,
            url: openURL(spotifyURI: fields[6]),
            shuffling: fields[7] == "true",
            repeating: fields[9] == "true",
            volume: number(fields[10]),
            readAt: readAt
        )
    }

    /// Reads the three fields of the Music script. Music reports no artwork, length or link.
    nonisolated static func parseMusicNowPlaying(_ output: String, readAt: Date = Date()) -> NowPlaying? {
        let fields = output.components(separatedBy: "\n")
        guard fields.count >= 3, !fields[0].isEmpty else { return nil }
        return NowPlaying(
            app: .music,
            title: fields[0],
            artist: fields[1],
            playing: fields[2] == "true",
            readAt: readAt
        )
    }

    // MARK: 4.2 PRIVATE

    private func record(_ outcome: MusicScriptOutcome) {
        if outcome.output != nil || outcome.blocked {
            isBlocked = outcome.blocked
        }
    }
}

// MARK: - 5. NOW PLAYING MODEL AND VIEW

/// Pulls the current song through the music controller seam, so a view or test can follow
/// either real players or a fake controller without duplicating the read rules.
@MainActor
final class NowPlayingModel: ObservableObject {
    @Published private(set) var track: NowPlaying?
    let controller: MusicControlling

    init(controller: MusicControlling = MusicControl.shared) {
        self.controller = controller
    }

    func refresh() async {
        track = await controller.nowPlaying()
    }
}

private enum NowPlayingMetrics {
    static var progressWidth: CGFloat { rem(64) }
    static var progressHeight: CGFloat { rem(4) }
}

/// The now-playing line on the design system roles. It shows either player's song, or the
/// quiet nothing-playing state, and it never starts a player by itself.
struct NowPlayingView: View {
    let track: NowPlaying?
    var now: Date = Date()

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: "music.note", size: TranscriberTheme.glyphMedium)
                .foregroundStyle(TranscriberTheme.accentText)
            if let track {
                VStack(alignment: .leading, spacing: 0) {
                    Text(track.title)
                        .font(TranscriberTheme.headline())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                    Text("\(track.artist) · \(track.app.rawValue)")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: TranscriberTheme.spacing4)
                if track.duration > 0 {
                    progress(track)
                }
                TranscriberStoredIcon(
                    symbol: track.playing ? "pause.fill" : "play.fill",
                    size: TranscriberTheme.glyphSmall,
                    label: track.playing ? "Playing" : "Paused"
                )
                .foregroundStyle(TranscriberTheme.textPrimary)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Nothing playing")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                    Text("Spotify or Music")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(TranscriberTheme.spacing8)
        .background(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .fill(TranscriberTheme.surfacePrimary)
        )
        .accessibilityElement(children: .combine)
    }

    private func progress(_ track: NowPlaying) -> some View {
        let fraction = min(max(track.position(at: now) / track.duration, 0), 1)
        return GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(TranscriberTheme.chartTrack)
                Capsule().fill(TranscriberTheme.accentText).frame(width: proxy.size.width * fraction)
            }
        }
        .frame(width: NowPlayingMetrics.progressWidth, height: NowPlayingMetrics.progressHeight)
        .accessibilityHidden(true)
    }
}
