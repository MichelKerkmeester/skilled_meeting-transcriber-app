#### Settings form skeleton

The loading placeholder of a Settings pane: the shape of its first two groups while the first model availability scan runs. Tier 1, a single component. Follows [Untitled UI's Loading indicators](https://www.untitledui.com/react/components/loading-indicators) for the role and [shadcn/ui's Skeleton](https://ui.shadcn.com/docs/components/skeleton) for the bars in place of content.

**Anatomy.** Slots in drawing order, once per group: the `heading bar`, 10 points high on `surfaceSelected` at `cornerSmall`, then a raised `card` (`TranscriberCard`) of 46 point rows, each holding a `row bar` for the label on the same fill (10 points high, differing in length the way real labels do) and a trailing bar at the size of the control that lands there, the switch's 36 by 20 or the menu's 275 by 28. In a narrow form a menu row stacks its 10-point label bar in a 28-point first-line frame over a menu bar as wide as the column, and a switch row stays side by side.

**Variants and sizes.** No variant axis. It draws two groups, one of two rows and one of six, on the insets and row height of the form in cards, so the rows land without a jump. A row is 46 points high at least, and a stacked menu row as high as its two lines and their padding.

**States.** Rest only. It takes no pointer. The shared shimmer light crosses the bars unless Reduce Motion holds them still. The pane replaces it with the form when the scan lands.

**Keyboard and accessibility.** None, static content. VoiceOver hears one "Loading settings" label and never the bars.

**Usage.**

- Use it under a pane's title while the values of the form are not known yet.
- Do not use it for a value that refreshes later. The row keeps its last value then.

Swift: `SettingsFormSkeleton()` in `design-system/organisms/setting-row.swift`.

---

## Gallery

![Settings form skeleton gallery](../../../assets/screenshots/components/dark/settings-form-skeleton.png)

## Source

- [`setting-row.swift`](../../../native/sources/native-app/design-system/organisms/setting-row.swift)
