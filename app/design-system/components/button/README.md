#### Button

The one filled, tinted, bordered or quiet action control. Tier 1, a single component. Follows Untitled UI's Button (`base/buttons`) for its variant and size ladder and React Aria's Button for the native button contract.

**Anatomy.** One slot, `label`, with an optional leading icon inside it. `TranscriberButtonLabel` is the one padded text label: the title, an optional trailing glyph, the type and side padding of its button style's size, at actual size on a zoom exempt surface. A font set around the button does not reach it, and `font` names another type. Any other label with no font of its own takes the system face of its control size, resized with the window zoom. A caller passes the plain control size, since a size already stepped with the zoom would scale that face twice. The style draws the fill, border, foreground, resting depth, hover overlay, pressed compression, keyboard focus ring and disabled treatment. The type is 12 medium at the compact and regular sizes and 13 medium at the large one. The shape is `rounded` at `cornerSmall`, 6 points, `capsule` or `circle` through `TranscriberControlShape`. The fill, the depth lines, the edge and the focus ring all follow that one outline.

**Variants and sizes.** Four axes: `kind`, `shape`, `state` and `size`. `kind` has eight values: `primary` (accent fill, `onAccent` content, lifted depth), `recording` (`recordingFill` with dark ink, the one live hue), `secondary` (`surfacePrimary` fill with edge depth), `raised` (`backgroundRaised` fill with edge depth), `tinted` (accent tint with `accentText`), `destructive` (neutral border and `destructiveText`, red tint on hover), `destructiveTinted` (red tint at rest), and `quiet` (no resting chrome, hover and press add a neutral fill). `shape` is `rounded`, `capsule` or `circle`. An optional `size` sets the minimum height from the scale: `compact` 22, `regular` 28 and `large` 36 points, the values of `TranscriberControlSize`. `TranscriberButtonLabel` takes the same size for its type and side padding, 10 points at the regular one and 8 at the compact one. Its own `size` wins when a caller names one. Every button that names the compact size takes clicks over 24 points (the hit floor) and draws at 22. `extendsHitArea` gives a compact recovery action a 28 point hit area without drawing it larger. `bordered` overrides the default border and `compresses` turns off resting depth for flat list rows. A `Button(role: .destructive)` maps to the destructive kind unless the caller already chose a destructive kind.

**States.** Rest, hover, pressed, focused and disabled. Hover and press shade the fill and owned overlays. Press compresses the drawn control to 98 percent, which Reduce Motion removes while colour feedback stays. A button that opens a menu or panel stays open while that shows: it is filled as a pressed one, flat, with a `borderStrong` edge, also for a kind with no resting edge, and it does not compress. Keyboard navigation draws the shared `transcriberFocusRing`, two points of `accentText` outside a dark gap, and a mouse click never leaves one behind. `suppressesFocusRing: true` leaves the focus ring to a surrounding group, so neighbouring segments do not draw crossing rings. Disabled dims the foreground and drops depth. A disabled text button keeps the `surfacePrimary` plate and its edge, and the edge lies under the label, so an outline the label draws, such as the one of a chosen segment, stays whole. `disabledPlate: false` draws a disabled control as its bare label in `textTertiary`, for a history chevron beside its working twin. Depth shows at rest and hover only.

**Keyboard and accessibility.** Native `Button` semantics, so Space and Return activate, shortcuts keep working and VoiceOver reads the label. The icon is hidden and the label names the action. Focus is never drawn by the system, the style owns the two point ring, and the shared focus modality shows it only after keyboard navigation moved focus. A busy state is announced by the label that changes, not by a separate icon.

**Usage.**

- Use `primary` for the one main action of a surface and `secondary` or `raised` for the next actions.
- Use `recording` only for a live stop or record action.
- Use `destructive` or `destructiveTinted` for a destructive action, or pass `role: .destructive`.
- Use `TranscriberIconButtonStyle` for an icon-only action and `TranscriberTextButton` for a text link action.
- Use `TranscriberRevealedButtonStyle(base:isVisible:)` for a button that shows on hover or keyboard focus only. It hides the drawing at rest and keeps the button for VoiceOver and the keyboard. Never rest such a button at a nearly clear opacity, because it is then still drawn.
- Never pass a bare string label to a filled or bordered button, because its text would touch the edge. Use `TranscriberButtonLabel`.
- Never add a private `ButtonStyle` in a screen.

Swift: `TranscriberButtonStyle(kind:size:shape:bordered:compresses:disabledPlate:extendsHitArea:usesDefaultHeight:verticalHitOutset:suppressesFocusRing:)`, `.transcriber(_:size:shape:bordered:compresses:disabledPlate:extendsHitArea:usesDefaultHeight:verticalHitOutset:suppressesFocusRing:)` and `TranscriberButtonLabel(_:size:leading:trailing:font:)` in `design-system/atoms/button-style.swift`.

---

## Gallery

![Button gallery](../../../assets/screenshots/components/dark/buttons.png)

## Source

- [`button-style.swift`](../../../native/sources/native-app/design-system/atoms/button-style.swift)
