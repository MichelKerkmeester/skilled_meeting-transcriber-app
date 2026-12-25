---
title: "Sound effects"
description: "The app plays cue sounds for dictation, Quill and model preparation events, and the meeting overlay plays synthesized chimes, Mac system sounds, custom audio files or a Spotify song with an optional music pause and Spotify and Music now-playing."
trigger_phrases:
  - "sound effects"
  - "dictation sounds"
  - "quill sounds"
  - "model ready sound"
  - "overlay sounds"
  - "music pause"
  - "now playing"
version: 1.0.0.0
---

# Sound effects

## 1. OVERVIEW

The app plays cue sounds for dictation, Quill and model preparation events.

The user meets the cues during dictation, Quill and onboarding. The "Play sound effects" toggle sits in the **Menu bar and sounds** section of the Appearance pane and the "Play Quill sounds" toggle sits in the Quill section of the Experimental pane.

The fork adds Veil's overlay sound system beside the recording cues. Opening the meeting overlay can play a choice from None, the theme's own sound, fourteen synthesized chimes, nine Mac system sounds, a custom audio file or a Spotify song. The setting lives in UserDefaults under `sound`, `soundVolume` (default 0.8), `pauseMusic` (default off), `customSoundPath`, `customSoundName` and `spotifyLink`. Nothing plays at launch.

With pause music on, opening the overlay pauses Spotify and Music only when they are already playing, and closing the overlay resumes the apps the overlay paused. With the flag off nothing pauses. Now-playing reads Spotify and Music through a controller seam and feeds the music widget and the now-playing view. The app calls no Veil service and makes no network request for sounds. Automation permission is requested only on first use, never at launch.

---

## 2. HOW IT WORKS

`SoundController` plays the system sounds `Tink` for dictation start, `Purr` for the dictation release cue and `Glass` when a model becomes ready. It plays the bundled clips `quill-activate` and `quill-release` for Quill. The app calls `prewarmLifecycleSounds` at launch.

`soundEnabled` defaults to true and controls the "Play sound effects" toggle. `quilSoundEnabled` controls the "Play Quill sounds" toggle separately. The controller skips dictation and Quill cues when the default output is headphone-like. Dictation cues also wait until no meeting is recording.

The model-ready cue plays through `playModelReady` when an onboarding model finishes preparing. The call passes `soundEnabled` as the gate.

`ChimeSynth` synthesizes the fourteen choice presets and the theme start sounds from additive sine partials into 16-bit mono 44.1 kHz WAV data. `OverlaySounds` names the choices, the system sounds and the special ids and `OverlaySoundSettings` reads the stored keys with the Veil defaults. `OverlaySoundPlayer` resolves a choice through the theme sound lookup and falls back to Glass for a missing custom file, an invalid Spotify link or a missing Spotify app. It plays through an `OverlaySoundOutput`, caches rendered chime data and copies a picked custom file into app support first, removing the previous file and updating the stored path only after the copy succeeds.

`OverlaySoundSession` hooks the meeting overlay open and close edges. Opening plays the chosen sound and pauses music when `pauseMusic` is on, and closing stops the sound, resumes any paused music and cancels the theme's start sound. A reactive theme schedules its short start sound for the meeting start time.

`MusicControl` reads and controls Spotify and Music through `/usr/bin/osascript` on one serial queue behind the `MusicControlling` seam and the `MusicScriptRunning` seam. Every read and command goes through the runner queue and returns its result to the main actor, so opening the overlay or refreshing a widget never blocks on a player. `spotifyURI(from:)` normalizes track, album, playlist, artist, episode and show links, `nowPlaying()` reads Spotify first then Music, and `pauseForOverlay` and `resumeAfterOverlay` track which players the overlay paused. `AppleScriptMusicRunner` is the real runner, and `NowPlayingModel` and `NowPlayingView` render the state on the design system roles. `MusicControl.installWidgetHooks` connects the shared widget feed to the live now-playing read and the play, pause and seek commands.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/sound-controller.swift` | Handler | line 48: SoundController plays lifecycle cues and prewarms their sounds |
| `native/sources/native-app/controller.swift` | Handler | line 15849: shouldPlayDictationLifecycleSounds gates dictation cues on meeting state and output device |
| `native/sources/native-app/settings-definitions.swift` | Shared | line 149: settingsDefinitions registers the sound toggles |
| `native/sources/native-app/models.swift` | Shared | line 2303: soundEnabled declares the sound setting and its default |
| `native/sources/native-app/settings-view.swift` | Handler | Renders the sound toggles in the Appearance and Quill settings sections |
| `native/sources/native-app/chime-synth.swift` | Shared | line 9: ChimeSynth synthesizes the chime presets and theme start sounds into WAV data |
| `native/sources/native-app/overlay-sounds.swift` | Handler | line 77: OverlaySounds names the choices, line 28: OverlaySoundSettings reads and stores them, line 220: OverlaySoundPlayer resolves and plays a choice, line 387: OverlaySoundSession hooks the overlay open and close edges |
| `native/sources/native-app/music-control.swift` | Handler | line 160: MusicControl reads now-playing and pauses or resumes Spotify and Music through the controller seam, line 33: NowPlaying, line 448: NowPlayingView |
| `native/sources/native-app/overlay-theme.swift` | Shared | line 337: ThemeStyle carries the theme sound name in its sound property |
| `native/sources/native-app/design-system/organisms/meeting-now-overlay.swift` | Handler | line 936: MeetingNowOverlay opens the overlay sound session and closes it when the overlay leaves |
| `native/sources/native-app/widgets/widget-editor.swift` | Handler | line 1731: WidgetEditorModel installs the live now-playing hooks on the shared widget feed |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/appearance-effects-tests.swift` | Automated test | Covers disabled cues and the bundled Quill sound assets |
| `native/tests/transcriber-tests/overlay-sounds-tests.swift` | Automated test | Checks every chime preset renders audio, the sound choices and custom file persist and play, the theme sound lookup and the overlay music pause flag |
| `native/tests/transcriber-tests/music-control-tests.swift` | Automated test | Checks Spotify and Music now-playing through the controller seam, the pause and resume state machine, the rendered now-playing states and the widget hooks |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/sound-effects.md`
- Origin: fork-changed (veil-sounds)

Related references:
- [marauders-map.md](marauders-map.md) - Uses the same sound controller for the countdown clip
- [settings-window.md](settings-window.md) - Holds the sound toggles
- [widgets.md](widgets.md) - The music widget that reads the now-playing feed
- [theme.md](theme.md) - Themes that name their own start and overlay sound
- [meeting-now-overlay.md](../meeting-detection/meeting-now-overlay.md) - The overlay whose open and close events play the sound and pause music
