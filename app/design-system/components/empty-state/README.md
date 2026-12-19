#### Empty state

The one empty state of the main window: a glyph, a title, a secondary line and an optional action. Tier 1, a single component. Follows Untitled UI's empty state slots and Raycast's list empty view.

**Anatomy.** Three slots in drawing order: a display Phosphor glyph at `glyphDisplay` in `textTertiary`, a `title3` primary title, an optional `callout` secondary detail capped at 320 points, and the action view below. Content is centred and fills the width.

**Variants and sizes.** No variant axis. The generic `action` slot draws any button or stays empty through the `EmptyView` initializer. One size from the type ramp.

**States.** Rest only. An action inside draws its own state. The empty state is not interactive itself.

**Keyboard and accessibility.** No widget pattern. It contains its children so VoiceOver reads the title, detail and action in order. The glyph is decorative and hidden. The title states what is empty and the detail names the way forward.

**Usage.**

- Use it for an empty list, an empty search result, a dictionary with no words and a failed model load.
- Pair its action slot with a primary and a secondary button when two starting points exist, as the empty Meetings and People pages pair New meeting with Command-N and Import audio.
- Put an inline gesture row, such as a prompt key cap between Hold and speak, in the action slot when the empty state teaches a shortcut.
- Use `MuesliNotice` for a failure notice above content that still exists.
- Never draw a one-off empty view or `ContentUnavailableView`.

Swift: `MuesliEmptyState(symbol:title:detail:action:)` in `design-system/molecules/muesli-empty-state.swift`.

---

## Gallery

![Empty state gallery](../../../assets/screenshots/components/dark/empty-state.png)

## Source

- [`muesli-empty-state.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-empty-state.swift)
