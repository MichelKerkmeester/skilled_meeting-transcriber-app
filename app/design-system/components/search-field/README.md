#### Search field

The bare search field behind a magnifying glass with a clear button and Escape handling. Tier 1, a single component. Follows Raycast's search field.

**Anatomy.** A `transcriberField` with a magnifying glass, the query text and a clear button while text is present. A bare field shows focus with its caret alone. A boxed field draws the raised fill, medium radius and shared focus ring in a sheet or popover.

**Variants and sizes.** No numeric variant axis. A `chrome` choice of `bare`, `boxed` or `search` fits a list bar, floating panel, sheet or picker. `search` is defined for a search field that sits in a page rather than a bar. It draws the boxed well and resting edge with no focus ring, and no screen passes it today. The plain field takes `onSubmit`, `onTab` and `onEmptyEscape`, while the picker field takes only `keys`, so the plain callbacks cannot be passed where the picker branch would drop them. `size` takes a `TranscriberControlSize` and defaults to `regular`. `trailingText` is the short word before the clear button, such as the 2 of 4 find position. Only the plain field takes it. `shortPlaceholder` is the short placeholder drawn when the field is too narrow for the full words.

**States.** Rest, focused and filled. The clear button appears while the field holds text. Escape clears first and releases the keyboard second. A boxed field strokes the shared 2 point `accentText` focus ring.

**Keyboard and accessibility.** Native text field semantics. The placeholder or label names the field. The clear button reads Clear search. Input method composition is respected before Escape and list keys. With `keys`, an AppKit-backed native field hands Up, Down, Return and Escape to the picker list only while no marked text is composing.

**Usage.**

- Use it inside `TranscriberSearchBar` or alone in a floating panel or sheet.
- Use `transcriberField` for a non-search field.

Swift: `TranscriberSearchField(_:text:isFocused:accessibilityLabel:accessibilityIdentifier:onSubmit:onTab:onEmptyEscape:chrome:font:size:trailingText:shortPlaceholder:)` for a plain field, `TranscriberSearchField(_:text:isFocused:accessibilityLabel:accessibilityIdentifier:keys:chrome:font:size:shortPlaceholder:)` for a picker field, and `TranscriberSearchFieldPickerCoordinator` in `design-system/molecules/search-bar.swift`.

---

## Gallery

![Search field gallery](../../../assets/screenshots/components/dark/search-field.png)

## Source

- [`search-bar.swift`](../../../native/sources/native-app/design-system/molecules/search-bar.swift)
