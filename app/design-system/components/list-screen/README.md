#### List screen

The shell of a keyboard list screen: a search bar on top, the list content below and an optional footer. Tier 1, a single component. Follows Raycast's List screen composition.

**Anatomy.** Three slots in drawing order: `search` for the `TranscriberSearchBar`, `content` for the stats line, list, table or empty state, and an optional `footer`. The shell only stacks search, content and footer in a zero-spacing vertical stack, fills the available area and paints the page background. Meetings supplies its header and page action row inside the search slot. Other callers supply their own search and content views.

**Variants and sizes.** No variant axis. Each slot accepts any view, including `EmptyView`. The shell fills the parent size and uses the page background role. Screen-specific bands such as Today, the stats line and the player stay inside the content or above the shell.

**States.** Rest only. Focus, selection and hover belong to the search bar, rows and actions inside the slots.

**Keyboard and accessibility.** No widget pattern. The shell preserves child order for VoiceOver, search first, then content, then footer. The search field keeps the first focus through its own focus binding. The shell adds no traits and no focus ring.

**Usage.**

- Use `TranscriberListScreen` for Meetings, Dictations and People and for any new keyboard list screen.
- Use `TranscriberListRow`, `TranscriberSearchBar`, `TranscriberEmptyState` and `TranscriberActionBar` inside its slots.
- Do not rebuild the search row, background and fill in a screen body.
- Put a scrolling form or a page of cards in `TranscriberPageScroll` from `page-layout.swift`, and what is pinned above it in `transcriberPinnedPageColumn` with the same two numbers. Both keep the room of an always visible scroll bar, so a short and a long page share their edges.

Swift: `TranscriberListScreen(search:content:footer:)` in `design-system/organisms/list-screen.swift`.

---

## Gallery

![List screen gallery](../../../assets/screenshots/components/dark/list-screen.png)

## Source

- [`list-screen.swift`](../../../native/sources/native-app/design-system/organisms/list-screen.swift)
