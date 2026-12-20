#### Switch

The one switch style of the app. Tier 1, a single component. Follows the platform switch contract through SwiftUI's `ToggleStyle` and Raycast's switch treatment.

**Anatomy.** One slot, the toggle label, which stays visually hidden because every switch sits beside its own row label. The track is a capsule and the knob is a circle. The on track uses `MuesliTheme.toggleAccent`, which the theme sets to success green, and the off track uses `listBorder`. The knob is `textPrimary` white for the automatic sizes and `listAsh` for the compact off state.

**Variants and sizes.** One axis, `size`, with `automatic` and `compact`. `automatic` follows `controlSize`: mini is 30 by 18, small is 36 by 20 and regular is 44 by 24. `compact` is 26 by 15 for the Meetings stats line.

**States.** On and off, hover and press through the button interaction, focused and disabled. Keyboard focus draws a two point `accentText` ring around the capsule. Disabled dims the track and knob to 45 percent. The knob slides with the shared feedback animation, which Reduce Motion removes.

**Keyboard and accessibility.** Native `Toggle` semantics through an accessibility representation using the system switch style. Space toggles it. VoiceOver reads the toggle label and its on or off value. The track colour is never the only cue because the knob position and the spoken value carry the state.

**Usage.**

- Use `.toggleStyle(.muesliSwitch)` for every switch in the app.
- Use `.toggleStyle(.muesliCompactSwitch)` for the small stats line switch.
- Keep the native `.checkbox` style for a checkbox.
- Never give a plain switch a hue other than the shared toggle accent.

Swift: `MuesliSwitchStyle(size:)` and the `.muesliSwitch` and `.muesliCompactSwitch` shorthands in `design-system/atoms/muesli-switch-style.swift`.

---

## Gallery

![Switch gallery](../../../assets/screenshots/components/dark/switch.png)

## Source

- [`muesli-switch-style.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-switch-style.swift)
