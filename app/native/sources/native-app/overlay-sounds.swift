// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Sounds
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Sounds.swift lines 6-124
import AppKit
import Foundation

// MARK: - 1. CHOICES

/// One choice in the overlay sound picker, grouped the way Veil offers them.
struct OverlaySoundChoice: Identifiable, Equatable, Sendable {
    enum Group: String, Sendable {
        case basics = ""
        case chimes = "Veil chimes"
        case system = "Mac sounds"
        case own = "Your own"
    }

    let id: String
    let title: String
    let group: Group
}

/// The persisted sound settings. Veil stores these keys in UserDefaults, so existing values and
/// defaults from the Veil conventions carry over. Missing keys fall back to theme sound, 0.8
/// volume and pause music off.
struct OverlaySoundSettings {
    let defaults: UserDefaults

    static let soundKey = "sound"
    static let volumeKey = "soundVolume"
    static let pauseMusicKey = "pauseMusic"
    static let customPathKey = "customSoundPath"
    static let customNameKey = "customSoundName"
    static let spotifyLinkKey = "spotifyLink"
    static let defaultSound = OverlaySounds.themeSound
    static let defaultVolume = 0.8

    var sound: String {
        get { defaults.string(forKey: Self.soundKey) ?? Self.defaultSound }
        nonmutating set { defaults.set(newValue, forKey: Self.soundKey) }
    }

    var soundVolume: Double {
        get {
            guard defaults.object(forKey: Self.volumeKey) != nil else { return Self.defaultVolume }
            return min(max(defaults.double(forKey: Self.volumeKey), 0), 1)
        }
        nonmutating set { defaults.set(min(max(newValue, 0), 1), forKey: Self.volumeKey) }
    }

    var pauseMusic: Bool {
        get { defaults.bool(forKey: Self.pauseMusicKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.pauseMusicKey) }
    }

    var customSoundPath: String {
        get { defaults.string(forKey: Self.customPathKey) ?? "" }
        nonmutating set { defaults.set(newValue, forKey: Self.customPathKey) }
    }

    var customSoundName: String {
        get { defaults.string(forKey: Self.customNameKey) ?? "" }
        nonmutating set { defaults.set(newValue, forKey: Self.customNameKey) }
    }

    var spotifyLink: String {
        get { defaults.string(forKey: Self.spotifyLinkKey) ?? "" }
        nonmutating set { defaults.set(newValue, forKey: Self.spotifyLinkKey) }
    }

}

/// Everything the overlay can play when it opens: no sound, the theme's own sound, a synthesized
/// chime, a Mac system sound, the user's own audio file, or a song in the Spotify app.
enum OverlaySounds {
    static let none = "None"
    static let customFile = "custom"
    static let spotify = "spotify"
    static let themeSound = "theme"

    static let chimes = ChimeSynth.presets.map(\.name)
    static let system = ["Glass", "Hero", "Submarine", "Ping", "Purr", "Funk", "Blow", "Pop", "Tink"]

    /// A chime name or a Mac system sound name is playable by name. Special choices have their own ids.
    nonisolated static func isKnown(_ name: String) -> Bool {
        (ChimeSynth.presetNames + system).contains(name)
    }

    static let choices: [OverlaySoundChoice] = [
        OverlaySoundChoice(id: none, title: "None", group: .basics),
        OverlaySoundChoice(id: themeSound, title: "Theme's sound", group: .basics),
    ]
        + chimes.map { OverlaySoundChoice(id: $0, title: $0, group: .chimes) }
        + system.map { OverlaySoundChoice(id: $0, title: $0, group: .system) }
        + [
            OverlaySoundChoice(id: customFile, title: "Audio file…", group: .own),
            OverlaySoundChoice(id: spotify, title: "Spotify song", group: .own),
        ]

    /// The title the picker shows for a choice, naming the picked file once one is stored.
    static func choiceTitle(for id: String, settings: OverlaySoundSettings) -> String {
        if id == customFile, !settings.customSoundName.isEmpty {
            return "File: \(settings.customSoundName)"
        }
        return choices.first { $0.id == id }?.title ?? id
    }

    @MainActor static func play(_ name: String? = nil, theme: OverlayTheme? = nil) {
        OverlaySoundPlayer.shared.play(name, theme: theme)
    }

    @MainActor static func playForOverlay(theme: OverlayTheme? = nil) {
        OverlaySoundPlayer.shared.playForOverlay(theme: theme)
    }

    @MainActor static func playStart(themeID: String) {
        OverlaySoundPlayer.shared.playStart(themeID: themeID)
    }

    @MainActor static func stop() {
        OverlaySoundPlayer.shared.stop()
    }

    @MainActor static func endOverlay() {
        OverlaySoundPlayer.shared.endOverlay()
    }

    @MainActor static func setCustom(from source: URL, directory: URL = AppIdentity.supportDirectoryURL) throws {
        try OverlaySoundPlayer.shared.setCustom(from: source, directory: directory)
    }
}

// MARK: - 2. OUTPUT

/// The audio seam behind the sound player. The app plays through `NSSound` and tests record calls.
@MainActor
protocol OverlaySoundOutput: AnyObject {
    @discardableResult func play(data: Data, volume: Float) -> Bool
    @discardableResult func playStart(data: Data, volume: Float) -> Bool
    @discardableResult func play(fileURL: URL, volume: Float) -> Bool
    @discardableResult func playSystemSound(named name: String, volume: Float) -> Bool
    func stop()
}

@MainActor
final class NSSoundOutput: OverlaySoundOutput {
    private var current: NSSound?
    private var startSound: NSSound?

    @discardableResult func play(data: Data, volume: Float) -> Bool {
        guard let sound = NSSound(data: data) else { return false }
        return start(sound, volume: volume)
    }

    @discardableResult func playStart(data: Data, volume: Float) -> Bool {
        guard let sound = NSSound(data: data) else { return false }
        startSound?.stop()
        startSound = nil
        sound.volume = volume
        guard SoundOutput.play(sound, named: "overlay") else { return false }
        startSound = sound
        return true
    }

    @discardableResult func play(fileURL: URL, volume: Float) -> Bool {
        guard let sound = NSSound(contentsOf: fileURL, byReference: false) else { return false }
        return start(sound, volume: volume)
    }

    @discardableResult func playSystemSound(named name: String, volume: Float) -> Bool {
        guard let sound = NSSound(named: NSSound.Name(name)) else { return false }
        return start(sound, volume: volume)
    }

    func stop() {
        current?.stop()
        current = nil
        startSound?.stop()
        startSound = nil
    }

    private func start(_ sound: NSSound, volume: Float) -> Bool {
        stop()
        sound.volume = volume
        guard SoundOutput.play(sound, named: "overlay") else { return false }
        current = sound
        return true
    }
}

enum OverlaySoundFiles {
    /// True when `NSSound` can open the file, which is the same check the custom picker runs.
    static func isPlayable(_ url: URL) -> Bool {
        NSSound(contentsOf: url, byReference: true) != nil
    }
}

// MARK: - 3. PLAYER

/// What one sound choice resolves to after theme lookup and fallbacks.
enum OverlaySoundAction: Equatable {
    case none
    case chime(String)
    case system(String)
    case file(URL)
    case spotify(String)

    var isSpotify: Bool {
        if case .spotify = self { return true }
        return false
    }
}

/// Resolves, plays and stops overlay sounds. The player owns the current sound, the synthesized
/// chime cache and the overlay music pause state, so tests can drive it with a recording output
/// and a fake music controller.
@MainActor
final class OverlaySoundPlayer {
    static let shared = OverlaySoundPlayer()

    let defaults: UserDefaults
    let output: OverlaySoundOutput
    let music: MusicControlling

    private var startedSpotify = false
    private var pausedMusicForOverlay = false
    private var chimeCache: [String: Data] = [:]
    private var startCache: [String: Data] = [:]

    init(
        defaults: UserDefaults = .standard,
        output: OverlaySoundOutput? = nil,
        music: MusicControlling? = nil
    ) {
        self.defaults = defaults
        self.output = output ?? NSSoundOutput()
        self.music = music ?? MusicControl.shared
    }

    var settings: OverlaySoundSettings { OverlaySoundSettings(defaults: defaults) }

    /// Resolves a stored or named choice to the action that will play. A missing custom file, an
    /// invalid Spotify link and a Spotify app that is not installed all fall back to Glass, as in Veil.
    func resolve(_ name: String? = nil, theme: OverlayTheme? = nil) -> OverlaySoundAction {
        let requested = name ?? settings.sound
        if requested == OverlaySounds.themeSound {
            let selected = theme ?? OverlayThemeCatalog.selectedTheme(defaults: defaults)
            let themed = selected.style.sound ?? "Glass"
            return themed == OverlaySounds.themeSound ? .system("Glass") : resolve(themed)
        }
        switch requested {
        case OverlaySounds.none:
            return .none
        case OverlaySounds.spotify:
            guard let uri = MusicControl.spotifyURI(from: settings.spotifyLink), music.spotifyInstalled else {
                return .system("Glass")
            }
            return .spotify(uri)
        case OverlaySounds.customFile:
            let path = settings.customSoundPath
            guard !path.isEmpty, FileManager.default.fileExists(atPath: path) else { return .system("Glass") }
            return .file(URL(fileURLWithPath: path))
        default:
            if ChimeSynth.presets.contains(where: { $0.name == requested }) {
                return .chime(requested)
            }
            return .system(requested)
        }
    }

    /// Plays a choice for a preview or a direct play call. Passing nil plays the stored choice.
    func play(_ name: String? = nil, theme: OverlayTheme? = nil) {
        stop()
        perform(resolve(name, theme: theme))
    }

    /// Called when the meeting overlay opens: optionally pauses music, then plays the chosen sound.
    func playForOverlay(theme: OverlayTheme? = nil) {
        stop()
        let action = resolve(nil, theme: theme)
        if settings.pauseMusic {
            music.pauseForOverlay(skipSpotify: action.isSpotify)
            pausedMusicForOverlay = true
        }
        perform(action)
    }

    /// Called when the meeting overlay closes: stops the overlay sound and resumes any music the
    /// overlay paused. With the pause flag off nothing was paused, so nothing is resumed.
    func endOverlay() {
        stop()
        guard pausedMusicForOverlay else { return }
        pausedMusicForOverlay = false
        music.resumeAfterOverlay()
    }

    /// Stops whatever sound this player started. A Spotify song started here is paused again, and
    /// music the user was playing is never touched.
    func stop() {
        output.stop()
        if startedSpotify {
            startedSpotify = false
            music.pauseSpotify()
        }
    }

    /// The theme's short sound for the moment the meeting starts. Silent when None is chosen.
    func playStart(themeID: String) {
        guard settings.sound != OverlaySounds.none, let preset = ChimeSynth.starts[themeID] else { return }
        let data = startCache[themeID] ?? ChimeSynth.wav(for: preset)
        startCache[themeID] = data
        _ = output.playStart(data: data, volume: Float(settings.soundVolume) * 0.8)
    }

    /// Copies the picked audio file into the app support folder so it survives the original
    /// moving, validates it and removes the previous custom file.
    func setCustom(
        from source: URL,
        directory: URL = AppIdentity.supportDirectoryURL,
        now: Date = Date(),
        validate: (URL) -> Bool = OverlaySoundFiles.isPlayable
    ) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        guard validate(source) else { throw CocoaError(.fileReadCorruptFile) }
        let current = settings
        let ext = source.pathExtension.isEmpty ? "audio" : source.pathExtension
        let stamp = Int(now.timeIntervalSince1970)
        var dest = directory.appendingPathComponent("sound-\(stamp).\(ext)")
        if source.standardizedFileURL != dest.standardizedFileURL {
            var suffix = 2
            while FileManager.default.fileExists(atPath: dest.path) {
                dest = directory.appendingPathComponent("sound-\(stamp)-\(suffix).\(ext)")
                suffix += 1
            }
            try FileManager.default.copyItem(at: source, to: dest)
        }
        let oldPath = current.customSoundPath
        let repicked = !oldPath.isEmpty && URL(fileURLWithPath: oldPath).standardizedFileURL == source.standardizedFileURL
        // Only a copy this app made in its own folder is removed. A stored path can lead elsewhere.
        let old = URL(fileURLWithPath: oldPath).standardizedFileURL
        if !oldPath.isEmpty, old != dest.standardizedFileURL,
           old.deletingLastPathComponent().path == directory.standardizedFileURL.path {
            try? FileManager.default.removeItem(at: old)
        }
        current.customSoundPath = dest.path
        current.customSoundName = repicked && !current.customSoundName.isEmpty
            ? current.customSoundName
            : source.deletingPathExtension().lastPathComponent
    }

    private func perform(_ action: OverlaySoundAction) {
        let volume = Float(settings.soundVolume)
        switch action {
        case .none:
            return
        case .chime(let name):
            if let data = chimeData(for: name), output.play(data: data, volume: volume) { return }
            output.playSystemSound(named: "Glass", volume: volume)
        case .system(let name):
            output.playSystemSound(named: name, volume: volume)
        case .file(let url):
            if !output.play(fileURL: url, volume: volume) {
                output.playSystemSound(named: "Glass", volume: volume)
            }
        case .spotify(let uri):
            music.playSpotify(uri)
            startedSpotify = true
        }
    }

    private func chimeData(for name: String) -> Data? {
        if let data = chimeCache[name] { return data }
        guard let preset = ChimeSynth.presets.first(where: { $0.name == name }) else { return nil }
        let data = ChimeSynth.wav(for: preset)
        chimeCache[name] = data
        return data
    }
}

// MARK: - 4. SESSION

/// Connects the meeting overlay's open and close edges to the sound player: one sound per
/// overlay, the optional music pause and resume, and the theme's start sound at meeting start.
@MainActor
final class OverlaySoundSession {
    static let shared = OverlaySoundSession(player: OverlaySoundPlayer.shared)

    let player: OverlaySoundPlayer
    private var openOccurrence: String?
    private var startTask: Task<Void, Never>?

    init(player: OverlaySoundPlayer) {
        self.player = player
    }

    func overlayDidOpen(
        occurrenceKey: String,
        theme: OverlayTheme,
        meetingStart: Date? = nil,
        now: Date = Date()
    ) {
        if openOccurrence == occurrenceKey { return }
        if openOccurrence != nil {
            player.endOverlay()
        }
        openOccurrence = occurrenceKey
        player.playForOverlay(theme: theme)
        scheduleStartSound(occurrenceKey: occurrenceKey, theme: theme, meetingStart: meetingStart, now: now)
    }

    func overlayDidClose() {
        guard openOccurrence != nil else { return }
        openOccurrence = nil
        startTask?.cancel()
        startTask = nil
        player.endOverlay()
    }

    private func scheduleStartSound(
        occurrenceKey: String,
        theme: OverlayTheme,
        meetingStart: Date?,
        now: Date
    ) {
        startTask?.cancel()
        startTask = nil
        guard let meetingStart, theme.style.reactive else { return }
        let wait = meetingStart.timeIntervalSince(now)
        guard wait > 0.3, wait < 3600 else { return }
        let themeID = theme.id
        startTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            guard !Task.isCancelled, let self, self.openOccurrence == occurrenceKey else { return }
            self.player.playStart(themeID: themeID)
        }
    }
}
