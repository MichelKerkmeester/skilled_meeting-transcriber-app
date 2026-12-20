#### Search field

The bare search field behind a magnifying glass with a clear button and Escape handling. Tier 1, a single component. Follows Raycast's search field.

**Anatomy.** A `muesliField` with a magnifying glass, the query text and a clear button while text is present. A bare field shows focus with its caret alone. A boxed field draws the raised fill, medium radius and shared focus ring in a sheet or popover.

**Variants and sizes.** No numeric variant axis. A `chrome` choice of `bare` or `boxed` fits a list bar, floating panel, sheet or picker. The plain field takes `onSubmit`, `onTab` and `onEmptyEscape`, while the picker field takes only `keys`, so the plain callbacks cannot be passed where the picker branch would drop them. One height from the list search bar.

**States.** Rest, focused and filled. The clear button appears while the field holds text. Escape clears first and releases the keyboard second. A boxed field strokes the shared 2 point `accentText` focus ring.

**Keyboard and accessibility.** Native text field semantics. The placeholder or label names the field. The clear button reads Clear search. Input method composition is respected before Escape and list keys. With `keys`, an AppKit-backed native field hands Up, Down, Return and Escape to the picker list only while no marked text is composing.

**Usage.**

- Use it inside `MuesliSearchBar` or alone in a floating panel or sheet.
- Use `muesliField` for a non-search field.

Swift: `MuesliSearchField(_:text:isFocused:accessibilityLabel:accessibilityIdentifier:onSubmit:onTab:onEmptyEscape:chrome:font:)` for a plain field, `MuesliSearchField(_:text:isFocused:accessibilityLabel:accessibilityIdentifier:keys:chrome:font:)` for a picker field, and `MuesliSearchFieldPickerCoordinator` in `design-system/molecules/muesli-search-bar.swift`.

---

## Gallery

![Search field gallery](../../../assets/screenshots/components/dark/search-field.png)

## Source

- [`muesli-search-bar.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift)
