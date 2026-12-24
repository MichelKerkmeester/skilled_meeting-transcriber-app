#### Switch

The one switch style of the app. Tier 1, a single component. Follows the platform switch contract through SwiftUI's `ToggleStyle` and Raycast's switch treatment.

**Anatomy.** One slot, the toggle label, which stays visually hidden because every switch sits beside its own row label. The track is a capsule and the knob is a circle. The on track uses `TranscriberTheme.toggleAccent`, which the theme sets to success green, and the off track uses `listBorder`. The knob is `textPrimary` white for the automatic sizes and `listAsh` for the compact off state.

**Variants and sizes.** One axis, `size`, with `automatic` and `compact`. `automatic` is 36 by 20 in every form and does not read `controlSize`, so a stepped control size cannot scale it twice. `compact` is 26 by 15 for a statline.

**States.** On and off, hover, pressed, focused and disabled. A disabled switch answers neither the pointer nor a press. Keyboard navigation draws the shared `transcriberFocusRing` around the capsule, and a mouse click leaves none. Disabled dims the track and knob to 45 percent. The knob slides with the shared feedback animation, which Reduce Motion removes.

**Keyboard and accessibility.** Native `Toggle` semantics through an accessibility representation using the system switch style. Space toggles it. VoiceOver reads the toggle label and its on or off value. The track colour is never the only cue because the knob position and the spoken value carry the state.

**Usage.**

- Use `.toggleStyle(.transcriberSwitch)` for every switch in the app.
- Use `.toggleStyle(.transcriberCompactSwitch)` for the small stats line switch.
- Use `ZoomedCheckboxStyle` for a check box. Pass `showsLabel: true` where the label stands beside the box and a click on it ticks.
- Never give a plain switch a hue other than the shared toggle accent.

Swift: `TranscriberSwitchStyle(size:)` and the `.transcriberSwitch` and `.transcriberCompactSwitch` shorthands in `design-system/atoms/switch-style.swift`.

---

## Gallery

![Switch gallery](../../../assets/screenshots/components/dark/switch.png)

## Source

- [`switch-style.swift`](../../../native/sources/native-app/design-system/atoms/switch-style.swift)
