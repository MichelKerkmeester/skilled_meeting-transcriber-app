#### Scope chip

The label and chrome of a scope menu or pull-down trigger in a search bar. Tier 1, a single component. Follows Raycast's dropdown chip and Untitled UI's Dropdown trigger.

**Anatomy.** `TranscriberScopeChipLabel` is the one-line 12 medium value in `textPrimary`. The `.transcriberScopeChip()` modifier adds the insets and the trailing down chevron inside the `chip` face of `transcriberTriggerChrome`: `surfacePrimary` fill, `surfaceBorder` edge at rest, 6 point radius and a 28 point height, with 10 point sides and a 12 point chevron 6 points clear of the label. It goes on the trigger's label. `.transcriberPanelChip()` is the same chip for a panel button label.

**Variants and sizes.** No variant axis. `size` takes a `TranscriberControlSize`, `regular` (28 points) by default and `compact` (22 points) in a dense panel or row. A plain label and a panel button label share one look through the two modifier entry points.

**States.** The chip face answers the pointer, stays filled while its panel is open, which the trigger reports through `transcriberTriggerIsOpen`, and draws the keyboard ring. While its panel is open and the trigger is enabled, the chip's edge turns `borderStrong`, so an open chip reads apart from a pressed one. A disabled trigger draws label and chevron in `textTertiary` and its edge in `listBorder`.

**Keyboard and accessibility.** The enclosing menu button or trigger carries the accessibility label and the hint that it opens choices. The chevron is hidden. Space, Return or Down opens the Menu panel. The chip never handles keys itself. Settings' Meetings Jump to section chip uses a plain Button that toggles an inline `TranscriberActionPanel`. It has no closed-state Down shortcut and no "Opens a menu" accessibility hint. Its custom arrows, Return and Escape handler runs only while that panel is open. The closed Button retains normal button activation.

**Usage.**

- Use it for a scope or filter menu beside a search bar and for a pull-down trigger in a toolbar.
- Use `TranscriberMenuButton` for a pull-down with a fixed text title and `TranscriberMenuTrigger` for any custom label.
- Apply `.transcriberMenuLabel` to a menu trigger label that needs the shared inline label treatment.

Swift: `TranscriberScopeChipLabel(title:)`, `.transcriberScopeChip()` and `.transcriberPanelChip()` in `design-system/molecules/scope-chip.swift`.

---

## Gallery

![Scope chip gallery](../../../assets/screenshots/components/dark/scope-chip.png)

## Source

- [`scope-chip.swift`](../../../native/sources/native-app/design-system/molecules/scope-chip.swift)
