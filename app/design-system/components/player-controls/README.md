#### Player controls

The transport controls of the recording player: skip back, the filled circular play or pause control and skip forward. Tier 1, a single component. Follows Untitled UI's media control group and the app's primary button treatment.

**Anatomy.** Three buttons in a tight horizontal group: a skip back icon button with the go-back-15 glyph, the play or pause circle with a play glyph sized from the media layout and shifted one point while playing to sit optically centred, and a skip forward icon button. The circular button uses `MuesliPlayerButtonStyle`: an accent fill with the on-accent glyph and hover and press shades. Disabled shows a neutral fill and tertiary glyph.

**Variants and sizes.** No variant axis. `isPlaying` swaps the glyph and the help and accessibility label between Play recording and Pause recording. `isEnabled` disables all three buttons while no recording is loaded. One size from the media layout play size at 30 points and the 28 point icon targets.

**States.** Rest, hover, pressed, focused and disabled. Hover shades the play circle and adds the quiet fill on the skip buttons. Press deepens the shade. Focus draws the shared two point ring. Disabled drops the accent and dims the glyphs.

**Keyboard and accessibility.** Native buttons with Space, Return and pointer activation. Skip buttons read Back 15 seconds and Forward 15 seconds. The play button reads Play recording or Pause recording. The player's Space monitor toggles playback when no text field holds the keyboard.

**Usage.**

- Use `MuesliPlayerControls` for the transport row of `MeetingRecordingPlayerView`.
- Use `MuesliIconButtonStyle` for other icon buttons and `MuesliButtonStyle(kind: .primary, shape: .circle)` for a non-media primary circle.
- Do not add a private play button style.

Swift: `MuesliPlayerControls(isPlaying:isEnabled:onTogglePlayback:onSkipBack:onSkipForward:)` in `design-system/organisms/muesli-player-controls.swift`.

---

## Gallery

![Player controls gallery](../../../assets/screenshots/components/dark/player-controls.png)

## Source

- [`muesli-player-controls.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-player-controls.swift)
