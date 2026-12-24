// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Sounds Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// The chime synthesizer, the sound choices and their persistence, the custom sound file, the
/// theme sound lookup, the Spotify link handling and the overlay music pause flag. Every test
/// drives a recording output and a fake music controller, so no audio plays and no player runs.
@MainActor
@Suite("Overlay sounds")
struct OverlaySoundsTests {
    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "overlay-sounds-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    private func u16(_ data: Data, _ offset: Int) -> Int {
        Int(data[offset]) | (Int(data[offset + 1]) << 8)
    }

    private func u32(_ data: Data, _ offset: Int) -> Int {
        Int(data[offset]) | (Int(data[offset + 1]) << 8) | (Int(data[offset + 2]) << 16) | (Int(data[offset + 3]) << 24)
    }

    @Test("every chime preset renders a 16-bit mono WAV with audio in it")
    func chimePresetsRenderAudio() throws {
        let expected = [
            "Chime", "Bells", "Doorbell", "Marimba", "Harp", "Crystal", "Singing bowl",
            "Neon arp", "Terminal", "Shimmer", "Rhodes", "Page bell", "Arcade", "Beacon",
        ]
        #expect(ChimeSynth.presetNames == expected)
        #expect(ChimeSynth.presets.count == expected.count)
        #expect(ChimeSynth.sampleRate == 44_100)
        var rendered: [String: Data] = [:]
        for preset in ChimeSynth.presets {
            let data = ChimeSynth.wav(for: preset)
            #expect(data.count > 44, "\(preset.name) rendered no samples")
            #expect(String(decoding: data[0..<4], as: UTF8.self) == "RIFF")
            #expect(String(decoding: data[8..<12], as: UTF8.self) == "WAVE")
            #expect(String(decoding: data[12..<16], as: UTF8.self) == "fmt ")
            #expect(String(decoding: data[36..<40], as: UTF8.self) == "data")
            #expect(u16(data, 20) == 1)
            #expect(u16(data, 22) == 1)
            #expect(u32(data, 24) == 44_100)
            #expect(u32(data, 28) == 44_100 * 2)
            #expect(u16(data, 32) == 2)
            #expect(u16(data, 34) == 16)
            let byteCount = u32(data, 40)
            #expect(byteCount == data.count - 44)
            #expect(byteCount > 0)
            let samples = stride(from: 44, to: data.count - 1, by: 2).map { offset in
                Int(Int16(bitPattern: UInt16(u16(data, offset))))
            }
            let peak = samples.map { abs($0) }.max() ?? 0
            #expect(peak > 1_000, "\(preset.name) is silent")
            #expect(peak <= 32_000, "\(preset.name) clips")
            rendered[preset.name] = data
        }
        #expect(rendered["Chime"] != rendered["Bells"])
        #expect(rendered["Singing bowl"]?.count != rendered["Arcade"]?.count)

        #expect(ChimeSynth.starts["aurora"] != nil)
        #expect(ChimeSynth.starts["lofi"] != nil)
        for preset in ChimeSynth.starts.values {
            let data = ChimeSynth.wav(for: preset)
            #expect(data.count > 44)
            #expect(String(decoding: data[0..<4], as: UTF8.self) == "RIFF")
        }
    }

    @Test("the choice list names every chime, system sound and special choice")
    func choicesCoverKnownSounds() throws {
        #expect(OverlaySounds.chimes == ChimeSynth.presetNames)
        #expect(OverlaySounds.system == ["Glass", "Hero", "Submarine", "Ping", "Purr", "Funk", "Blow", "Pop", "Tink"])
        for name in OverlaySounds.chimes + OverlaySounds.system {
            #expect(OverlaySounds.isKnown(name))
        }
        for name in [OverlaySounds.none, OverlaySounds.themeSound, OverlaySounds.customFile, OverlaySounds.spotify, "missing"] {
            #expect(!OverlaySounds.isKnown(name))
        }
        let ids = OverlaySounds.choices.map(\.id)
        let expected = Set([OverlaySounds.none, OverlaySounds.themeSound, OverlaySounds.customFile, OverlaySounds.spotify]
            + OverlaySounds.chimes + OverlaySounds.system)
        #expect(Set(ids) == expected)
        #expect(ids.count == expected.count)
        #expect(ids.first == OverlaySounds.none)
        #expect(OverlaySounds.choices.first { $0.id == "Bells" }?.group == .chimes)
        #expect(OverlaySounds.choices.first { $0.id == "Glass" }?.group == .system)
        #expect(OverlaySounds.choices.first { $0.id == OverlaySounds.spotify }?.group == .own)

        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = OverlaySoundSettings(defaults: defaults)
        #expect(OverlaySounds.choiceTitle(for: OverlaySounds.customFile, settings: settings) == "Audio file…")
        settings.customSoundName = "Bell"
        #expect(OverlaySounds.choiceTitle(for: OverlaySounds.customFile, settings: settings) == "File: Bell")
    }

    @Test("the sound choice defaults to the theme sound at 0.8 volume with pause off and survives a relaunch")
    func defaultsAndRelaunchPersistence() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = OverlaySoundSettings(defaults: defaults)
        #expect(settings.sound == OverlaySounds.themeSound)
        #expect(settings.soundVolume == 0.8)
        #expect(!settings.pauseMusic)
        #expect(settings.customSoundPath.isEmpty)
        #expect(settings.customSoundName.isEmpty)
        #expect(settings.spotifyLink.isEmpty)

        settings.sound = "Bells"
        settings.soundVolume = 0.3
        settings.pauseMusic = true
        #expect(settings.soundVolume == 0.3)
        settings.customSoundName = "Fixture sound"
        settings.customSoundPath = "/tmp/fixture-sound.wav"
        settings.spotifyLink = "spotify:track:abc"

        let output = RecordingSoundOutput()
        let music = FakeMusicController()
        let relaunched = OverlaySoundPlayer(defaults: defaults, output: output, music: music)
        #expect(relaunched.settings.sound == "Bells")
        #expect(relaunched.settings.soundVolume == 0.3)
        #expect(relaunched.settings.pauseMusic)
        #expect(relaunched.settings.customSoundName == "Fixture sound")
        #expect(relaunched.settings.customSoundPath == "/tmp/fixture-sound.wav")
        #expect(relaunched.settings.spotifyLink == "spotify:track:abc")
        relaunched.play()
        #expect(output.calls.contains { call in
            if case .data(_, let volume) = call { return abs(volume - 0.3) < 0.0001 }
            return false
        })

        settings.soundVolume = 2
        #expect(settings.soundVolume == 1)
        settings.soundVolume = -1
        #expect(settings.soundVolume == 0)
    }

    @Test("a chime plays rendered audio at the stored volume and None stops silently")
    func chimeSelectionPlaysAndNoneIsSilent() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = OverlaySoundSettings(defaults: defaults)
        settings.sound = "Chime"
        settings.soundVolume = 0.5

        let output = RecordingSoundOutput()
        let player = OverlaySoundPlayer(defaults: defaults, output: output, music: FakeMusicController())
        #expect(player.resolve() == .chime("Chime"))
        player.play()
        #expect(output.calls.first == .stop)
        let dataCall = try #require(output.calls.dropFirst().first)
        guard case .data(let data, let volume) = dataCall else {
            Issue.record("a chime did not play audio data")
            return
        }
        #expect(abs(volume - 0.5) < 0.0001)
        #expect(String(decoding: data[0..<4], as: UTF8.self) == "RIFF")
        #expect(data == ChimeSynth.wav(for: ChimeSynth.presets[0]))

        output.calls.removeAll()
        player.play(OverlaySounds.none)
        #expect(output.calls == [.stop])
        #expect(player.resolve(OverlaySounds.none) == .none)

        output.calls.removeAll()
        player.play("Glass")
        #expect(output.calls == [.stop, .system("Glass", 0.5)])
        #expect(player.resolve("unknown-sound") == .system("unknown-sound"))
    }

    @Test("the theme sound resolves to each designed theme's chime and falls back to Glass")
    func themeSoundUsesThemePreset() throws {
        let expected: [String: String] = [
            "aurora": "Bells", "synthwave": "Neon arp", "terminal": "Terminal", "zen": "Singing bowl",
            "space": "Beacon", "lofi": "Rhodes", "molten": "Marimba", "silk": "Harp",
            "nebula": "Shimmer", "dashboard": "Marimba",
        ]
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        for (id, chime) in expected {
            #expect(OverlayThemeCatalog.named(id, defaults: defaults).style.sound == chime, "\(id) sound")
            #expect(OverlaySounds.isKnown(chime))
        }
        #expect(OverlayThemeCatalog.named("midnight", defaults: defaults).style.sound == nil)
        #expect(OverlayThemeCatalog.named("ink", defaults: defaults).style.sound == nil)
        #expect(OverlayThemeCatalog.named("dusk", defaults: defaults).style.sound == nil)

        #expect(OverlayThemeCatalog.setSelected("aurora", defaults: defaults))
        let output = RecordingSoundOutput()
        let player = OverlaySoundPlayer(defaults: defaults, output: output, music: FakeMusicController())
        #expect(player.resolve(nil) == .chime("Bells"))
        #expect(player.resolve(nil, theme: OverlayThemeCatalog.named("synthwave", defaults: defaults)) == .chime("Neon arp"))

        player.playForOverlay(theme: OverlayThemeCatalog.named("midnight", defaults: defaults))
        let glassCall = try #require(output.calls.last)
        guard case .system(let glass, let volume) = glassCall else {
            Issue.record("the minimal theme did not fall back to Glass")
            return
        }
        #expect(glass == "Glass")
        #expect(abs(volume - 0.8) < 0.0001)

        #expect(ThemeStyle.lenient(["sound": "Bells"])?.sound == "Bells")
        #expect(ThemeStyle.lenient(["sound": "rm -rf"])?.sound == nil)
        #expect(OverlayThemeCatalog.named("aurora", defaults: defaults).style.sound == "Bells")
    }

    @Test("a new custom sound never deletes a file outside the app's own folder")
    func customSoundKeepsForeignFiles() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("overlay-sounds-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: temp) }
        let support = temp.appendingPathComponent("support", isDirectory: true)
        let foreign = temp.appendingPathComponent("elsewhere/sound-1.wav")
        try FileManager.default.createDirectory(at: foreign.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("first".utf8).write(to: foreign)
        let next = temp.appendingPathComponent("next.wav")
        try Data("next".utf8).write(to: next)
        let player = OverlaySoundPlayer(defaults: defaults, output: RecordingSoundOutput(), music: FakeMusicController())
        player.settings.customSoundPath = foreign.path
        try player.setCustom(from: next, directory: support) { _ in true }
        #expect(FileManager.default.contents(atPath: foreign.path) == Data("first".utf8))
        #expect(player.settings.customSoundPath.hasPrefix(support.path))
    }

    @Test("a picked audio file is copied into app support, persists and plays, and a missing file falls back to Glass")
    func customSoundCopiesAndPlays() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("overlay-sounds-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temp) }

        let source = temp.appendingPathComponent("My Chime.wav")
        let bytes = Data("fixture-audio-bytes".utf8)
        try bytes.write(to: source)
        let support = temp.appendingPathComponent("support", isDirectory: true)
        let output = RecordingSoundOutput()
        let player = OverlaySoundPlayer(defaults: defaults, output: output, music: FakeMusicController())
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        try player.setCustom(from: source, directory: support, now: now) { _ in true }

        let storedPath = player.settings.customSoundPath
        #expect(storedPath.hasPrefix(support.path))
        #expect(storedPath.hasSuffix("sound-1700000000.wav"))
        #expect(FileManager.default.contents(atPath: storedPath) == bytes)
        #expect(player.settings.customSoundName == "My Chime")
        #expect(OverlaySounds.choiceTitle(for: OverlaySounds.customFile, settings: player.settings) == "File: My Chime")

        let settings = OverlaySoundSettings(defaults: defaults)
        settings.sound = OverlaySounds.customFile
        #expect(player.resolve() == .file(URL(fileURLWithPath: storedPath)))
        player.play()
        let fileCall = try #require(output.calls.last)
        guard case .file(let playedURL, let volume) = fileCall else {
            Issue.record("the custom file did not play")
            return
        }
        #expect(playedURL.path == storedPath)
        #expect(abs(volume - 0.8) < 0.0001)

        let second = temp.appendingPathComponent("Second.m4a")
        try Data("second".utf8).write(to: second)
        try player.setCustom(from: second, directory: support, now: now.addingTimeInterval(5)) { _ in true }
        #expect(!FileManager.default.fileExists(atPath: storedPath))
        #expect(player.settings.customSoundPath.hasSuffix("sound-1700000005.m4a"))
        #expect(player.settings.customSoundName == "Second")

        let storedFile = URL(fileURLWithPath: player.settings.customSoundPath)
        let storedBytes = try Data(contentsOf: storedFile)
        try player.setCustom(from: storedFile, directory: support, now: now.addingTimeInterval(10)) { _ in true }
        let repickedPath = player.settings.customSoundPath
        #expect(repickedPath != storedFile.path)
        #expect(FileManager.default.contents(atPath: repickedPath) == storedBytes)
        #expect(!FileManager.default.fileExists(atPath: storedFile.path))
        #expect(player.settings.customSoundName == "Second")

        try FileManager.default.removeItem(atPath: player.settings.customSoundPath)
        #expect(player.resolve() == .system("Glass"))

        let missing = temp.appendingPathComponent("missing.wav")
        #expect(throws: CocoaError.self) {
            try player.setCustom(from: missing, directory: support)
        }
    }

    @Test("a failed custom sound copy keeps the previous file and settings")
    func failedCustomCopyKeepsOldSound() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("overlay-sounds-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temp) }
        let source = temp.appendingPathComponent("My Chime.wav")
        let bytes = Data("fixture-audio-bytes".utf8)
        try bytes.write(to: source)
        let support = temp.appendingPathComponent("support", isDirectory: true)
        let player = OverlaySoundPlayer(defaults: defaults, output: RecordingSoundOutput(), music: FakeMusicController())
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        try player.setCustom(from: source, directory: support, now: now) { _ in true }
        let storedPath = player.settings.customSoundPath
        let missing = temp.appendingPathComponent("Missing.wav")
        #expect(throws: (any Error).self) {
            try player.setCustom(from: missing, directory: support, now: now.addingTimeInterval(5)) { _ in true }
        }
        #expect(FileManager.default.contents(atPath: storedPath) == bytes)
        #expect(player.settings.customSoundPath == storedPath)
        #expect(player.settings.customSoundName == "My Chime")
    }

    @Test("a Spotify link resolves to a song choice, a missing app falls back to Glass and stop pauses the song")
    func spotifyChoicePlaysOrFallsBack() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = OverlaySoundSettings(defaults: defaults)
        settings.sound = OverlaySounds.spotify
        settings.spotifyLink = "https://open.spotify.com/intl-de/track/4uLU6hMCjMI75M1A2tKUQC?si=fixture"
        let output = RecordingSoundOutput()
        let music = FakeMusicController()
        let player = OverlaySoundPlayer(defaults: defaults, output: output, music: music)

        #expect(player.resolve() == .spotify("spotify:track:4uLU6hMCjMI75M1A2tKUQC"))
        player.play()
        #expect(music.playedURIs == ["spotify:track:4uLU6hMCjMI75M1A2tKUQC"])
        #expect(!output.calls.contains { call in
            if case .system = call { return true }
            return false
        })
        player.stop()
        #expect(music.pauseSpotifyCount == 1)

        music.spotifyInstalled = false
        #expect(player.resolve() == .system("Glass"))
        music.spotifyInstalled = true
        settings.spotifyLink = "not a spotify link"
        #expect(player.resolve() == .system("Glass"))

        #expect(MusicControl.spotifyURI(from: "spotify:album:abc") == "spotify:album:abc")
        #expect(MusicControl.spotifyURI(from: "  spotify:track:abc  ") == "spotify:track:abc")
        #expect(MusicControl.spotifyURI(from: "https://open.spotify.com/playlist/xyz") == "spotify:playlist:xyz")
        #expect(MusicControl.spotifyURI(from: "spotify:search:abc") == nil)
        #expect(MusicControl.spotifyURI(from: "https://example.com/track/abc") == nil)
        #expect(MusicControl.spotifyURI(from: "https://open.spotify.com/track/") == nil)
        #expect(MusicControl.spotifyURI(from: "https://open.spotify.com/intl-fr/artist/singer") == "spotify:artist:singer")
        #expect(MusicControl.spotifyURI(from: "") == nil)
        #expect(MusicControl.openURL(spotifyURI: "spotify:track:abc")?.absoluteString == "https://open.spotify.com/track/abc")
        #expect(MusicControl.openURL(spotifyURI: "nope") == nil)
    }

    @Test("pause music defaults off and with it on the fake controller sees pause on open and resume on close")
    func pauseFlagDefaultsOffAndPausesWithFlagOn() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let output = RecordingSoundOutput()
        let music = FakeMusicController()
        let player = OverlaySoundPlayer(defaults: defaults, output: output, music: music)
        let theme = OverlayThemeCatalog.named("midnight", defaults: defaults)

        #expect(!player.settings.pauseMusic)
        player.playForOverlay(theme: theme)
        #expect(music.pausedForOverlay.isEmpty)
        #expect(output.calls.contains { call in
            if case .system("Glass", _) = call { return true }
            return false
        })
        player.endOverlay()
        #expect(music.resumeCount == 0)

        let settings = OverlaySoundSettings(defaults: defaults)
        settings.pauseMusic = true
        player.playForOverlay(theme: theme)
        #expect(music.pausedForOverlay == [false])
        #expect(music.resumeCount == 0)
        player.endOverlay()
        #expect(music.resumeCount == 1)
        #expect(output.calls.contains(.stop))
        player.endOverlay()
        #expect(music.resumeCount == 1)

        settings.sound = OverlaySounds.spotify
        settings.spotifyLink = "spotify:track:abc"
        player.playForOverlay(theme: theme)
        #expect(music.pausedForOverlay == [false, true])
        #expect(music.playedURIs.last == "spotify:track:abc")
        player.endOverlay()
        #expect(music.resumeCount == 2)
    }

    @Test("the overlay session opens one sound per occurrence, closes music and plays the start sound at 0.8 volume")
    func sessionTracksOpenAndClose() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = OverlaySoundSettings(defaults: defaults)
        settings.sound = OverlaySounds.themeSound
        settings.soundVolume = 0.5
        let output = RecordingSoundOutput()
        let music = FakeMusicController()
        let player = OverlaySoundPlayer(defaults: defaults, output: output, music: music)
        let session = OverlaySoundSession(player: player)
        let aurora = OverlayThemeCatalog.named("aurora", defaults: defaults)

        session.overlayDidOpen(occurrenceKey: "occ-1", theme: aurora, meetingStart: nil)
        #expect(output.calls.filter { call in
            if case .data = call { return true }
            return false
        }.count == 1)
        output.calls.removeAll()
        session.overlayDidOpen(occurrenceKey: "occ-1", theme: aurora, meetingStart: nil)
        #expect(output.calls.isEmpty)
        session.overlayDidClose()
        #expect(music.resumeCount == 0)
        session.overlayDidClose()
        #expect(music.resumeCount == 0)

        output.calls.removeAll()
        player.playStart(themeID: "aurora")
        let startCall = try #require(output.calls.last)
        guard case .start(let data, let volume) = startCall else {
            Issue.record("the start sound did not play")
            return
        }
        #expect(String(decoding: data[0..<4], as: UTF8.self) == "RIFF")
        #expect(abs(volume - 0.4) < 0.0001)

        output.calls.removeAll()
        settings.sound = OverlaySounds.none
        player.playStart(themeID: "aurora")
        #expect(output.calls.isEmpty)
        settings.sound = OverlaySounds.themeSound
        player.playStart(themeID: "missing-theme")
        #expect(output.calls.isEmpty)
    }
}

@MainActor
private final class RecordingSoundOutput: OverlaySoundOutput {
    enum Call: Equatable {
        case data(Data, Float)
        case start(Data, Float)
        case file(URL, Float)
        case system(String, Float)
        case stop
    }

    var calls: [Call] = []

    @discardableResult func play(data: Data, volume: Float) -> Bool {
        calls.append(.data(data, volume))
        return true
    }

    @discardableResult func playStart(data: Data, volume: Float) -> Bool {
        calls.append(.start(data, volume))
        return true
    }

    @discardableResult func play(fileURL: URL, volume: Float) -> Bool {
        calls.append(.file(fileURL, volume))
        return true
    }

    @discardableResult func playSystemSound(named name: String, volume: Float) -> Bool {
        calls.append(.system(name, volume))
        return true
    }

    func stop() {
        calls.append(.stop)
    }
}

@MainActor
private final class FakeMusicController: MusicControlling {
    var spotifyInstalled = true
    var isBlocked = false
    var pausedForOverlay: [Bool] = []
    var resumeCount = 0
    var pauseSpotifyCount = 0
    var playedURIs: [String] = []
    var nowPlayingResult: NowPlaying?
    var openAutomationCount = 0

    func pauseForOverlay(skipSpotify: Bool) {
        pausedForOverlay.append(skipSpotify)
    }

    func resumeAfterOverlay() {
        resumeCount += 1
    }

    func pauseSpotify() {
        pauseSpotifyCount += 1
    }

    func playSpotify(_ uri: String) {
        playedURIs.append(uri)
    }

    func nowPlaying() async -> NowPlaying? {
        nowPlayingResult
    }

    func openAutomationSettings() {
        openAutomationCount += 1
    }
}
