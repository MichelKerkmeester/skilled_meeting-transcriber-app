#### Recording bar

The live recording state row of the meeting page: the recording dot, state word, elapsed timer, capture mode, waveform and the Pause and Stop controls. Tier 1, a single molecule built from the shared buttons and icons. Follows Untitled UI's button and badge patterns.

**Anatomy.** A 7 point recording dot, `Recording` or `Paused` in the state ink, the tabular elapsed timer, a 16 point divider, a microphone glyph with the capture mode label, a decorative coral waveform and the trailing Pause or Resume and Stop buttons. `MuesliRecordingBarLogic` owns the state words, button titles and waveform pattern.

**Variants and sizes.** One size on a 68 point row with 24 point horizontal margins and a 12 point gap. `isPaused` swaps the coral dot and word to the amber transcribing role and the Pause title to Resume. `captureMode` is empty when no mode is known. `isEnabled` disables both buttons while a recording prepares.

**States.** Recording and paused states. Rest, hover, pressed, focused and disabled states come from the shared secondary and recording button styles. Stop keeps the coral fill because it ends the live state. A paused row turns amber and names the state in words.

**Keyboard and accessibility.** Pause is a native button with a `Pause recording` or `Resume recording` tooltip. Stop is a native button with a `Stop recording` tooltip. VoiceOver reads the state word, timer, capture mode and button names. The dot and waveform are hidden from VoiceOver, so the state never rests on hue alone.

**Usage.**

- Use `MuesliRecordingBar` at the top of the live recording page below the meeting header.
- Keep capture mode switch, mark moment, screen record and discard in the page action panel and their existing keys.
- Do not draw a private recording row or a second stop button style.

Swift: `MuesliRecordingBar` and `MuesliRecordingBarLogic` in `design-system/molecules/muesli-recording-bar.swift`.

---

## Gallery

![Recording bar gallery](../../../assets/screenshots/components/dark/recording-bar.png)

## Source

- [`muesli-recording-bar.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-recording-bar.swift)
