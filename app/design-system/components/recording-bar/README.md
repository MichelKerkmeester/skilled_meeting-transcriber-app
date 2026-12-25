#### Recording bar

The live recording state row of the meeting page: the recording dot, state word, elapsed timer, capture mode, the sound the meeting records, and the Mark, Pause and Stop controls. Tier 1, a single organism built from the shared buttons and icons. Follows Untitled UI's button and badge patterns.

**Anatomy.** A 7 point recording dot, `Recording` or `Paused` in the state ink, the tabular elapsed timer, a 16 point divider, the capture mode as a chip with its glyph and a caret, the wave and the trailing Mark, Pause or Resume and Stop buttons. `TranscriberRecordingBarLogic` owns the words. `RecordingLevelHistory` keeps the last levels, ten a second, and says when it has been quiet for ten seconds. A level is the louder of the microphone and the call audio in a Live meeting and the microphone alone in person, both measured as the root mean square in decibels against full scale.

**Starting.** `TranscriberStartingBar` stands in the same row until audio is recorded. It shows a small progress indicator, `Starting`, one sentence that says what the start waits for and Cancel. It has no coral, no timer and no waveform, because each of those tells that sound is recorded.

**Variants and sizes.** A 44 point row with the page gutter as its horizontal margins and a 12 point gap, 36 points with `isShort` on a short page. Every control is `compact`, 22 high, and takes clicks over the 28 points of a regular control. The two lines of a narrow window stand 6 apart with 6 above and below. `isPaused` swaps the coral dot and word to the amber transcribing role and the Pause title to Resume. `captureMode` is empty when no mode is known, and without `captureSections` it is plain text. `meter` is the live level, and nil draws a flat wave. `isEnabled` disables Mark, Pause and Stop. It does not disable the capture-mode menu or Try again. Words get the room first and the wave is the only part that flexes, down to its floor of 84 points. A row short of room gives way in one order: the gaps close to 8 points and the divider and the glyph beside the mode's word leave, the mode becomes its glyph, then Mark becomes its glyph. The state word, the time, Pause and Stop always keep theirs. The row stays one line from 520 points. Under that it takes two lines with Stop last at the right edge.

**Wave.** 22 high, bars 2 wide and 2 apart. A dot is a quiet tenth of a second, and a bar grows from -50 decibels to the full height at -14, so speech from -45 to -20 moves through most of it. A level rises faster than it falls, and is read at the same rate with Reduce Motion. Under -46 decibels a level is a dot. New bars enter at the right and travel left at one place a reading, drawn at up to 30 frames a second by the wave alone. It draws nothing while every bar it shows is a dot and wakes with the next sound. A pause and a switch of mode forget the call level. On two lines the wave stands between Pause and Stop while it keeps its floor there, and else on the first line.

**States.** Recording, paused, quiet and refused. With a live meter, the quiet count advances only from readings fed while the bar is installed and its window reports visible. Removing the bar stops its feed. A closed, minimised or fully covered window stops the meter. Covered-window or removed time adds no levels and no quiet seconds, and readings resume when the bar returns or the window becomes visible. Ten seconds in which the microphone and the call are both under -46 decibels show "No sound heard" in the warning ink before grey dots. The dots keep the wave's floor as a heard wave does, so words leave in the same order, and only the narrowest one line row gives the floor up. A paused wave is standing grey dots. A mode the meeting could not take shows a warning glyph, "Couldn't switch to Live meeting" and a quiet Try again. With Reduce Motion nothing travels and the bars fill as far as the sound is loud. Rest, hover, pressed, focused and disabled states come from the shared secondary and recording button styles. Stop keeps the coral fill because it ends the live state. A paused row turns amber and names the state in words.

**Keyboard and accessibility.** Pause is a native button with a `Pause recording` or `Resume recording` tooltip. Mark is a native button named Mark, also when only its glyph fits. The mode is a menu named "Capture mode" with the mode in force. Stop is a native button with a `Stop recording` tooltip. VoiceOver reads the state word, timer, capture mode and button names. The dot and waveform are hidden from VoiceOver, so the state never rests on hue alone.

**Usage.**

- Use `TranscriberRecordingBar` at the top of the live recording page below the meeting header.
- Use `TranscriberStartingBar` in its place while a meeting starts, and never the recording bar with a zero timer.
- Keep the model control out of the bar. A live meeting page draws it in the date line under its title at every width.
- Keep screen record and discard in the page action panel. The panel and the keys also carry the mode and Mark.
- Pin levels in a picture with `meetingRecordingRenderLevels`, never with a fixed pattern in the app.
- Do not draw a private recording row or a second stop button style.

Swift: `TranscriberRecordingBar` and `TranscriberRecordingBarLogic` in `design-system/organisms/recording-bar.swift`, `TranscriberStartingBar` in `design-system/molecules/starting-bar.swift`.

---

## Gallery

![Recording bar gallery](../../../assets/screenshots/components/dark/recording-bar.png)

## Source

- [`recording-bar.swift`](../../../native/sources/native-app/design-system/organisms/recording-bar.swift)
- [`starting-bar.swift`](../../../native/sources/native-app/design-system/molecules/starting-bar.swift)
