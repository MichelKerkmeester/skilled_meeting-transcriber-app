#### Player controls

The transport controls of the recording player: skip back, the filled circular play or pause control and skip forward. Tier 1, a single component. Follows Untitled UI's media control group and the app's primary button treatment.

**Anatomy.** Three buttons in a tight horizontal group: a skip back icon button with a counterclockwise arrow and a small 15 of 8 points inside it, the play or pause circle with a play glyph sized from the media layout and shifted one point while paused, so the play glyph sits optically centred, and a skip forward icon button with a clockwise arrow and the same 15. The circular button uses `TranscriberPlayerButtonStyle`: an accent fill with the on-accent glyph and hover and press shades. Disabled shows a neutral fill and tertiary glyph.

**Variants and sizes.** No variant axis. `isPlaying` swaps the glyph and the help and accessibility label between Play recording and Pause recording. `isEnabled` disables all three buttons while no recording is loaded. The player around them turns off its speed chip and Space key cap with them. One size from the media layout play size at 30 points and the 28 point icon targets.

**States.** Rest, hover, pressed, focused and disabled. A disabled control answers neither the pointer nor a press. Hover shades the play circle and adds the quiet fill on the skip buttons. Press deepens the shade. Keyboard focus draws the shared `transcriberFocusRing`. Disabled drops the accent and dims the glyphs, and a disabled skip button draws no plate at all, so the dead controls never look more like buttons than the working ones.

**Keyboard and accessibility.** Native buttons with Space, Return and pointer activation. Skip buttons read Back 15 seconds and Forward 15 seconds. The play button reads Play recording or Pause recording. The player's Space monitor toggles playback when no text field holds the keyboard.

**Usage.**

- Use `TranscriberPlayerControls` for the transport row of `MeetingRecordingPlayerView`.
- On the meeting page the player keeps one row at every width (`keepsOneRow`): the waveform gives way first, then the Space key cap. A recording that is not there draws the same card with `isMissing` and says Recording unavailable.
- Use `TranscriberIconButtonStyle` for other icon buttons and `TranscriberButtonStyle(kind: .primary, shape: .circle)` for a non-media primary circle.
- Do not add a private play button style.

Swift: `TranscriberPlayerControls(isPlaying:isEnabled:onTogglePlayback:onSkipBack:onSkipForward:)` in `design-system/organisms/player-controls.swift`.

---

## Gallery

![Player controls gallery](../../../assets/screenshots/components/dark/player-controls.png)

## Source

- [`player-controls.swift`](../../../native/sources/native-app/design-system/organisms/player-controls.swift)
