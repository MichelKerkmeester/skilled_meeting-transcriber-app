#### Search bar

The one search bar of the Dictations, People and Dictionary lists, the activity feed, the Settings section pages and the global search panel. The Meetings and Models pages build their search rows from `TranscriberSearchField` instead, the Models page through the Settings page's one field. Tier 1, a single component. Follows Raycast's search bar with a bare field, optional count and trailing accessories.

**Anatomy.** A horizontal 48 point bar with a bare `TranscriberSearchField` behind a magnifying glass, an optional gray match total and an accessory slot for scope chips, filters or a view switch. A hairline closes the bottom edge. `TranscriberSearchBar` wraps the bar. `TranscriberSearchField` draws the field alone.

**Variants and sizes.** No variant axis. `count` adds the total, `dragsWindow` lets the empty parts move a window in the dashboard, `onSubmit` and `onTab` customize keys. The accessory is any view. `TranscriberSearchField` handles Escape by clearing first and releasing the keyboard second.

**States.** Rest, focused, empty and filled. Focus shows only the caret, with no ring and no border. A clear button appears at the trailing edge while the field holds text. Escape clears the query first, then gives the keyboard back.

**Keyboard and accessibility.** Native text field semantics. The field uses the supplied `accessibilityLabel`, or the placeholder when that label is nil. `accessibilityIdentifier` sets its accessibility identifier. The clear button reads Clear search. Typing filters the list, Return submits, Tab moves on where the screen asks, Escape follows the clear then release rule. Input method composition is respected before list keys.

**Usage.**

- Use `TranscriberSearchBar` at the top of Dictations, People, Dictionary, the activity feed and the global search panel. A Settings section page drawn on its own draws it through `SettingsPageLayout.pageSearchRow`.
- The Meetings page builds its search row from `TranscriberSearchField` with its chip rows. Models reads the Settings page's one search field, a `TranscriberSearchField`, through `SettingsPageSearch` and `SettingsPageLayout`, showing only its scope chip.
- Use `TranscriberSearchField` alone inside a floating panel or sheet.
- Use `transcriberField` for a form field that is not a search.

Swift: `TranscriberSearchBar(_:text:isFocused:count:accessibilityLabel:accessibilityIdentifier:dragsWindow:onSubmit:onTab:accessory:)` and `TranscriberSearchField(...)` in `design-system/molecules/search-bar.swift`.

---

## Gallery

![Search bar gallery](../../../assets/screenshots/components/dark/search-bar.png)

## Source

- [`search-bar.swift`](../../../native/sources/native-app/design-system/molecules/search-bar.swift)
