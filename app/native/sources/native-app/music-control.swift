// ───────────────────────────────────────────────────────────────
// MODULE: Music Control
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Sounds.swift lines 127-239
import AppKit
import Foundation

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
}

/// What the overlay sound player needs from music control. A fake controller keeps the
/// pause and Spotify start tests away from real players.
@MainActor
protocol MusicControlling: AnyObject {
    var spotifyInstalled: Bool { get }
    func pauseForOverlay(skipSpotify: Bool)
    func resumeAfterOverlay()
    func pauseSpotify()
    func playSpotify(_ uri: String)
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
}

// MARK: - 4. MUSIC CONTROL

/// Controls Spotify and Music through AppleScript for the meeting notice.
@MainActor
final class MusicControl: MusicControlling {
    static let shared = MusicControl()

    let runner: MusicScriptRunning
    private(set) var pausedByOverlay: Set<MusicApp> = []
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

    func playbackState(of app: MusicApp) async -> MusicPlaybackState {
        guard runner.isRunning(app) else { return .stopped }
        let outcome = await queuedScript("tell application id \"\(app.bundleID)\" to return player state as string")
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
                _ = await self.queuedScript("tell application id \"\(app.bundleID)\" to pause")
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
                _ = await self.queuedScript("tell application id \"\(app.bundleID)\" to play")
            }
        }
    }

    func pauseSpotify() {
        enqueueCommand { [weak self] in
            guard let self, self.runner.isRunning(.spotify) else { return }
            _ = await self.queuedScript("tell application id \"\(MusicApp.spotify.bundleID)\" to pause")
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
}
