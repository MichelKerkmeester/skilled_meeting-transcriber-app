#### Empty state

The one empty state of the main window: an optional glyph, a title, a secondary line and an optional action. Tier 1, a single component. Follows Untitled UI's empty state slots and Raycast's list empty view.

**Anatomy.** Slots in drawing order: an optional display Phosphor glyph at `glyphDisplay` in `textTertiary`, a `title3` primary title, an optional `callout` secondary detail capped at 340 points, and the action view below. Content is centred and fills the width.

**Variants and sizes.** Two axes. `layout` is `stacked` (the default, centred and filling an empty screen) or `inline`, one quiet `callout` row in `textSecondary` with the action beside it, for an empty part of a page that keeps content around it, such as a meeting with no notes. `showsGlyph` is with `true` (the default, showing the glyph) and `false` (dropping it, as the chat window does at short heights before shrinking the composer). The generic `action` slot draws any button or stays empty through the `EmptyView` initializer. One size from the type ramp.

Two actions stand side by side when they fit, else one over the other. `transcriberEmptyPlacement()` stands the block with its middle at 45 percent of the free height, at least 48 points from the top. In a pane too low for that, such as under a banner at a large zoom, the room above gives way so the whole block with its button stays in view, and a pane lower than the block scrolls. A page whose board draws another place passes it as `centre`.

**States.** Rest only. An action inside draws its own state. The empty state is not interactive itself.

**Keyboard and accessibility.** No widget pattern. It contains its children so VoiceOver reads the title, detail and action in order. The glyph is decorative and hidden. The title states what is empty and the detail names the way forward.

**Usage.**

- Use it for an empty list, an empty search result, a dictionary with no words and a failed model load.
- Use the inline layout for empty meeting notes: "No notes for this meeting" with an Add notes button, and no editor frame or toolbar until the person asks to write.
- Pair its action slot with `TranscriberCreationActions` when the empty Meetings library offers Start meeting with Command-N and Import audio.
- Put an inline gesture row, such as a prompt key cap between Hold and speak, in the action slot when the empty state teaches a shortcut.
- Use `TranscriberNotice` for a failure notice above content that still exists.
- Never draw a one-off empty view or `ContentUnavailableView`.

Swift: `TranscriberEmptyState(symbol:title:detail:showsGlyph:layout:action:)` and `TranscriberEmptyState(symbol:title:detail:showsGlyph:layout:)` in `design-system/molecules/empty-state.swift`.

---

## Gallery

![Empty state gallery](../../../assets/screenshots/components/dark/empty-state.png)

## Source

- [`empty-state.swift`](../../../native/sources/native-app/design-system/molecules/empty-state.swift)
