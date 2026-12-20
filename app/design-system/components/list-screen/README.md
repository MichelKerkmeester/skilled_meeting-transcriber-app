#### List screen

The shell of a keyboard list screen: a search bar on top, the list content below and an optional footer such as an action bar. Tier 2, a layout shell with named slots. Follows Raycast's List screen composition.

**Anatomy.** Three slots in drawing order: `search` for the `MuesliSearchBar`, `content` for the stats line, list, table or empty state, and an optional `footer` for the action bar. The shell stacks them in a zero-spacing vertical stack, fills the available area and paints the page background.

**Variants and sizes.** No variant axis. Each slot accepts any view, including `EmptyView`. The shell fills the parent size and uses the page background role. Screen-specific bands such as Today, the stats line and the player stay inside the content or above the shell.

**States.** Rest only. Focus, selection and hover belong to the search bar, rows and actions inside the slots.

**Keyboard and accessibility.** No widget pattern. The shell preserves child order for VoiceOver, search first, then content, then footer. The search field keeps the first focus through its own focus binding. The shell adds no traits and no focus ring.

**Usage.**

- Use `MuesliListScreen` for Meetings, Dictations and People and for any new keyboard list screen.
- Use `MuesliListRow`, `MuesliSearchBar`, `MuesliEmptyState` and `MuesliActionBar` inside its slots.
- Do not rebuild the search row, background and fill in a screen body.

Swift: `MuesliListScreen(search:content:footer:)` in `design-system/organisms/muesli-list-screen.swift`.

---

## Gallery

![List screen gallery](../../../assets/screenshots/components/dark/list-screen.png)

## Source

- [`muesli-list-screen.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-list-screen.swift)
