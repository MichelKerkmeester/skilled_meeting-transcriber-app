#### Scope chip

The label and chrome of a scope menu or pull-down trigger in a search bar. Tier 1, a single component. Follows Raycast's dropdown chip and Untitled UI's Dropdown trigger.

**Anatomy.** `TranscriberScopeChipLabel` is the one-line `callout` label in `textSecondary`. The `.transcriberScopeChip()` modifier draws the raised chip: `backgroundRaised` fill, `listBorder` edge, 6 point radius, a compact 22 point height and a trailing down chevron. `.transcriberPanelChip()` adds the three point label inset a borderless menu needs so both chip styles keep one size and gap.

**Variants and sizes.** No variant axis. One compact height from `compactControlHeight`. A plain label and a panel button label share one look through the two modifier entry points.

**States.** Rest and open through the enclosing menu trigger. Hover and press belong to the trigger's button style. A disabled trigger dims its label through `isEnabled` in the enclosing control.

**Keyboard and accessibility.** The enclosing menu button or trigger carries the accessibility label and the hint that it opens choices. The chevron is hidden. Space, Return or Down opens the Menu panel. The chip never handles keys itself.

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
