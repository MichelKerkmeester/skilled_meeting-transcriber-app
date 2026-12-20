#### Shortcut hint

A key cap naming one shortcut, used in tooltips, bar hints, menu rows and the onboarding quick reference. Tier 1, a single static component. Follows Untitled UI's Dropdowns for the trailing shortcut addon and React Aria's Menu for reading the shortcut with its action.

**Anatomy.** One slot, the `key caps` surface, a single `MuesliKeyCap` of the chosen style set from a `MuesliShortcut`. The inline style draws the compact Raycast cap, the chip style draws the 6 point radius onboarding chip and the preview style is available where a teaching cap is needed. With `spaced` true the glyphs are separated by a space, as the onboarding quick reference shows `⌘ T`.

**Variants and sizes.** Axis `style` has `inline`, `preview` and `chip`. One size per style and one tone. The caller passes a `MuesliShortcut` and the hint decides the glyph text from the shortcut model, so the shown key and the handled key stay one value.

**States.** Rest only, static decoration. It follows the enabled state of the control or menu item it describes and never takes hover, press or focus.

**Keyboard and accessibility.** None, static content hidden to VoiceOver as children and read once through the shortcut label. The owning button's accessibility label and help text carry the shortcut in words. The caps never intercept the key presses they name.

**Usage.**

- Use it inside a button label or a help line when a shortcut is worth showing.
- Use `MuesliShortcutHint(shortcut:style:spaced:)` for onboarding quick-reference caps.
- Use a single `MuesliKeyCap` where only a raw key label is shown.
- Never make the caps the only way to discover an action.

Swift: `MuesliShortcutHint(shortcut:style:spaced:)` in `design-system/atoms/muesli-key-cap.swift`.

---

## Gallery

![Shortcut hint gallery](../../../assets/screenshots/components/dark/shortcut-hint.png)

## Source

- [`muesli-key-cap.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift)
