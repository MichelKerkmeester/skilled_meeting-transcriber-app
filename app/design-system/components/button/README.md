#### Button

The one filled, tinted, bordered or quiet action control. Tier 1, a single component. Follows Untitled UI's Button (`base/buttons`) for its variant and size ladder and React Aria's Button for the native button contract.

**Anatomy.** One slot, `label`, with an optional leading icon inside it. The label owns its typography and horizontal padding. The style draws the fill, border, foreground, resting depth, hover overlay, pressed compression, keyboard focus ring and disabled treatment. The shape is `rounded` at `cornerMedium`, `capsule` or `circle` through `TranscriberControlShape`.

**Variants and sizes.** One axis, `kind`, with eight values: `primary` (accent fill, `onAccent` content, lifted depth), `recording` (`recordingFill` with dark ink, the one live hue), `secondary` (`surfacePrimary` fill with edge depth), `raised` (`backgroundRaised` fill with edge depth), `tinted` (accent tint with `accentText`), `destructive` (neutral border and `destructiveText`, red tint on hover), `destructiveTinted` (red tint at rest), and `quiet` (no resting chrome, hover and press add a neutral fill). `shape` is `rounded`, `capsule` or `circle`. An optional `size` sets the minimum height from the scale: `compact` 22, `regular` 28 and `large` 36 points. `bordered` overrides the default border and `compresses` turns off resting depth for flat list rows. A `Button(role: .destructive)` maps to the destructive kind unless the caller already chose a destructive kind.

**States.** Rest, hover, pressed, focused and disabled. Hover and press shade the fill and owned overlays. Press compresses the drawn control to 98 percent, which Reduce Motion removes while colour feedback stays. Keyboard focus draws a two point `accentText` ring. Disabled dims the foreground and drops depth. Depth shows at rest and hover only.

**Keyboard and accessibility.** Native `Button` semantics, so Space and Return activate, shortcuts keep working and VoiceOver reads the label. The icon is hidden and the label names the action. Focus is never drawn by the system, the style owns the two point ring. A busy state is announced by the label that changes, not by a separate icon.

**Usage.**

- Use `primary` for the one main action of a surface and `secondary` or `raised` for the next actions.
- Use `recording` only for a live stop or record action.
- Use `destructive` or `destructiveTinted` for a destructive action, or pass `role: .destructive`.
- Use `TranscriberIconButtonStyle` for an icon-only action and `TranscriberTextButton` for a text link action.
- Never add a private `ButtonStyle` in a screen.

Swift: `TranscriberButtonStyle(kind:size:shape:bordered:compresses:)` and `.transcriber(_:size:shape:bordered:compresses:)` in `design-system/atoms/button-style.swift`.

---

## Gallery

![Button gallery](../../../assets/screenshots/components/dark/buttons.png)

## Source

- [`button-style.swift`](../../../native/sources/native-app/design-system/atoms/button-style.swift)
