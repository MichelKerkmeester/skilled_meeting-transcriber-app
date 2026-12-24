// ───────────────────────────────────────────────────────────────
// MODULE: Appearance Effects Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
import AppKit
@testable import TranscriberApp

@Suite("SoundController")
@MainActor
struct SoundControllerTests {

    /// The sounds the block asks for. A test host asks and stays silent, see `SoundOutput`.
    private func requested(_ block: () -> Void) -> [String] {
        let recorder = SoundOutput.Recorder()
        SoundOutput.$recorder.withValue(recorder, operation: block)
        return recorder.requests
    }

    @Test("each lifecycle sound asks for its own system or bundled sound")
    func enabledSounds() {
        #expect(requested { SoundController.playDictationStart(enabled: true) } == ["Tink"])
        #expect(requested { SoundController.playDictationInsert(enabled: true) } == ["Purr"])
        #expect(requested { SoundController.playQuillStart(enabled: true) } == ["quill-activate"])
        #expect(requested { SoundController.playQuillRelease(enabled: true) } == ["quill-release"])
        #expect(requested { SoundController.playModelReady(enabled: true) } == ["Glass"])
    }

    @Test("disabled sounds ask for nothing")
    func disabledSounds() {
        #expect(requested {
            SoundController.playDictationStart(enabled: false)
            SoundController.playDictationInsert(enabled: false)
            SoundController.playQuillStart(enabled: false)
            SoundController.playQuillRelease(enabled: false)
            SoundController.playModelReady(enabled: false)
        }.isEmpty)
    }

    @Test("Quill lifecycle sounds are distinct bundled assets")
    func quillLifecycleAssets() throws {
        let activationURL = try #require(
            SoundController.bundledLifecycleSoundURL(named: "quill-activate")
        )
        let releaseURL = try #require(
            SoundController.bundledLifecycleSoundURL(named: "quill-release")
        )
        let activationData = try Data(contentsOf: activationURL)
        let releaseData = try Data(contentsOf: releaseURL)

        #expect(!activationData.isEmpty)
        #expect(!releaseData.isEmpty)
        #expect(activationData != releaseData)
    }
}

@Suite("MenuBarIconRenderer")
struct MenuBarIconRendererTests {

    @Test("make(choice:) returns a non-nil image for SF Symbol")
    func makeReturnsImage() {
        let image = MenuBarIconRenderer.make(choice: "mic.fill")
        #expect(image != nil)
    }

    @Test("make(choice:) returns a template image for menu bar adaptation")
    func makeIsTemplate() {
        let image = MenuBarIconRenderer.make(choice: "mic.fill")
        #expect(image?.isTemplate == true)
    }

    @Test("make(choice:) returns a non-zero size image")
    func makeHasSize() {
        let image = MenuBarIconRenderer.make(choice: "mic.fill")
        #expect((image?.size.width ?? 0) > 0)
        #expect((image?.size.height ?? 0) > 0)
    }

    @Test("official mark is a resolution-independent template")
    func officialMarkIsResolutionIndependent() {
        let image = MenuBarIconRenderer.make(choice: "transcriber")
        #expect(image?.isTemplate == true)
        #expect(image?.size == NSSize(width: 18, height: 18))
        #expect(image?.representations.contains { $0 is NSCustomImageRep } == true)
    }

    @Test("official mark uses the canonical app artwork at source resolution")
    func officialMarkUsesCanonicalArtwork() {
        let sourceRect = MenuBarIconRenderer.canonicalMarkSourceRect
        let mask = MenuBarIconRenderer.canonicalMarkMask

        #expect(sourceRect == CGRect(x: 20, y: 185, width: 984, height: 655))
        #expect(MenuBarIconRenderer.canonicalMarkOpacityBoost == 1.08)
        #expect(mask?.width == 984)
        #expect(mask?.height == 655)
        if let mask, let provider = mask.dataProvider, let data = provider.data {
            let bytes = CFDataGetBytePtr(data)!
            #expect(bytes[3] == 0)
        }
    }

    @Test("hotkey cues preserve modifier side and combinations")
    func hotkeyCueLabels() {
        #expect(MenuBarIconRenderer.hotkeyCueLabel(for: HotkeyConfig(keyCode: 61, label: "Right Option")) == "R⌥")
        #expect(MenuBarIconRenderer.hotkeyCueLabel(for: HotkeyConfig(keyCode: 59, label: "Left Ctrl")) == "L⌃")
        #expect(MenuBarIconRenderer.hotkeyCueLabel(for: .meetingRecordingDefault) == "⌘⇧R")
    }

    @Test("status shortcut cue is compact while detail keeps menu bar size")
    func statusShortcutCueTypography() {
        let title = MenuBarIconRenderer.statusTitle(hotkey: .default, detail: "Meeting in 5m")
        let cueFont = title.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
        let detailIndex = (title.string as NSString).range(of: "Meeting").location
        let detailFont = title.attribute(.font, at: detailIndex, effectiveRange: nil) as? NSFont

        #expect(cueFont?.pointSize == 11)
        #expect((detailFont?.pointSize ?? 0) > (cueFont?.pointSize ?? 0))
    }

    @Test("status shortcut cue can be hidden independently of meeting detail")
    func statusShortcutCueCanBeHidden() {
        let withoutHotkey = MenuBarIconRenderer.statusTitle(
            hotkey: .default,
            showsHotkey: false,
            detail: "Meeting in 5m"
        )
        let withoutEither = MenuBarIconRenderer.statusTitle(
            hotkey: .default,
            showsHotkey: false
        )

        #expect(withoutHotkey.string == "Meeting in 5m")
        #expect(withoutEither.string.isEmpty)
    }
}
