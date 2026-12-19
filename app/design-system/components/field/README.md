#### Field

The one text field chrome for a single line field and a multiline editor. Tier 1, a single component. Follows Untitled UI's Input for its boxed anatomy and keeps the native SwiftUI text field inside for input methods, undo and dictation.

**Anatomy.** Three slots: an optional leading symbol, the text surface and an optional trailing overlay. The field draws a raised fill, a 3:1 edge, the `cornerMedium` radius, a 28 point minimum height and an accent focus ring. The typed value uses `textPrimary`, the placeholder uses `textPlaceholder`. A rest-state value can be replaced by an attributed resting text, as a table cell does for a search match.

**Variants and sizes.** One axis, `chrome`, with `boxed`, `bare` and `search`. `boxed` draws the fill, edge and two point focus ring. `bare` draws no fill or edge and is the action panel filter. `search` draws the boxed well with a resting edge and no focus ring, because a search field shows focus with its caret alone. There is one height from the control height token. `muesliEditor` gives a `TextEditor` the same fill, edge, radius and focus ring for multiline text.

**States.** Rest, hover through the pointer, focused, invalid and disabled. Focus strokes `accentText` at two points on a boxed field. An invalid field draws its edge in `destructiveText`. The system focus ring is always off. A bare field keeps focus with its caret.

**Keyboard and accessibility.** Native text input semantics, so typing, selection, undo, paste, IME composition and dictation keep working. Pass the field untitled with its text as `value`, so the style draws the placeholder and names the field for VoiceOver. A field with no placeholder passes an accessibility label. The leading symbol is hidden from VoiceOver.

**Usage.**

- Use `muesliField` for every single-line field in the main window.
- Use `muesliEditor` for a multiline editor that should share the same chrome.
- Use `MuesliSearchField` for a list search bar and `MuesliSearchBar` for the bar itself.
- Never use `.textFieldStyle(.roundedBorder)` or a raw `TextField` chrome in a screen.

Swift: `muesliField(...)` and `muesliEditor(isFocused:isInvalid:chrome:)` in `design-system/atoms/muesli-field-style.swift`.

---

## Gallery

![Field gallery](../../../assets/screenshots/components/dark/field.png)

## Source

- [`muesli-field-style.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift)
