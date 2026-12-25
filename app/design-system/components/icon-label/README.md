#### Icon label

A glyph and a title set as one label from a shared control size. Tier 1, a single component. Follows Untitled UI's `iconLeading` slot pattern and SwiftUI's `LabelStyle` contract.

**Anatomy.** Two slots in drawing order: the `icon` glyph in a fixed square frame and the `title` text beside it. The spacing defaults to `spacing6` and can be overridden.

**Variants and sizes.** `size` takes `compact`, `regular` or `large`, which sets the glyph frame to the `glyphSmall`, `glyphMedium` or `glyphLarge` role. `size` also sets the title type: caption medium at `compact` and `regular`, callout medium at `large`, so the words grow with the zoom as the glyph does. `showsTitle` hides the title while keeping the glyph slot for an icon-only label.

**States.** No states of its own. The enclosing `Button` or row paints hover, pressed, focused, selected and disabled ink through its own component.

**Keyboard and accessibility.** It draws no control, so it has no key contract. VoiceOver reads the title and skips the decorative glyph. When the glyph is the only carrier of meaning, the enclosing control carries the label.

**Usage.**

- Use it inside a `Button`, a menu trigger or a settings row where a glyph sits beside a title.
- Use `.labelStyle(.transcriberIconLabel(size:))` rather than per-site glyph frames.
- Use `TranscriberIconButtonStyle` for an icon-only action.

Swift: `TranscriberIconLabelStyle(size:spacing:showsTitle:)` in `design-system/atoms/icon-button.swift`.

---

## Gallery

![Icon label gallery](../../../assets/screenshots/components/dark/icon-label.png)

## Source

- [`icon-button.swift`](../../../native/sources/native-app/design-system/atoms/icon-button.swift)
