#### Shortcut hint

A key cap paired with one `MuesliShortcut` model. Tier 1, a single component. Follows the same Raycast key cap reference as Key cap.

**Anatomy.** One slot, the shortcut's glyph string, drawn by `MuesliKeyCap`. The hint hides the glyph children from VoiceOver and exposes the shortcut label once.

**Variants and sizes.** No variant axis. The cap size follows Key cap. The model carries the key and modifiers or the special key case.

**States.** Rest only. The enclosing button or menu row supplies the state.

**Keyboard and accessibility.** No widget pattern, static content. VoiceOver reads the shortcut text. The shortcut itself is matched by `MuesliShortcut` in the key monitor or menu item, never by the hint view.

**Usage.**

- Use it for a keyboard shortcut beside an action label or in an action bar.
- Use `MuesliKeyCap` for a non-shortcut glyph string.
- Match the shortcut in the handler through `MuesliShortcut` so the shown and handled keys stay one value.

Swift: `MuesliShortcutHint(shortcut:)` in `design-system/atoms/muesli-key-cap.swift`.

---

## Gallery

![Shortcut hint gallery](../../../assets/screenshots/components/dark/shortcut-hint.png)

## Source

- [`muesli-key-cap.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift)
