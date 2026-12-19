#### Search bar

The one search bar of every list screen and the global search panel. Tier 1, a single component. Follows Raycast's search bar with a bare field, optional count and trailing accessories.

**Anatomy.** A horizontal 48 point bar with a bare `MuesliSearchField` behind a magnifying glass, an optional gray match total, and an accessory slot for scope chips, filters or a view switch. A hairline closes the bottom edge. `MuesliSearchBar` wraps the bar; `MuesliSearchField` draws the field alone.

**Variants and sizes.** No variant axis. `count` adds the total, `dragsWindow` lets the empty parts move a window in the dashboard, `onSubmit` and `onTab` customize keys, and the accessory is any view. `MuesliSearchField` handles Escape by clearing first and releasing the keyboard second.

**States.** Rest, focused, empty and filled. Focus shows only the caret, with no ring and no border. A clear button appears at the trailing edge while the field holds text. Escape clears the query first, then gives the keyboard back.

**Keyboard and accessibility.** Native text field semantics. The bar exposes the placeholder as its accessibility label. The clear button reads Clear search. Typing filters the list, Return submits, Tab moves on where the screen asks, Escape follows the clear then release rule. Input method composition is respected before list keys.

**Usage.**

- Use `MuesliSearchBar` at the top of Meetings, Dictations, People, Models, Dictionary and search-driven lists.
- Use `MuesliSearchField` alone inside a floating panel or sheet.
- Use `muesliField` for a form field that is not a search.

Swift: `MuesliSearchBar(placeholder:text:isFocused:count:accessibilityLabel:accessibilityIdentifier:dragsWindow:onSubmit:onTab:accessory:)` and `MuesliSearchField(...)` in `design-system/molecules/muesli-search-bar.swift`.

---

## Gallery

![Search bar gallery](../../../assets/screenshots/components/dark/search-bar.png)

## Source

- [`muesli-search-bar.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift)
