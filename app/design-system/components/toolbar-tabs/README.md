#### Toolbar tabs

The icon-over-label tab row in the Settings page section navigation with optional count or dot badges. Tier 2, a behaviour model and a Root with named slots. Follows the macOS settings toolbar and the WAI-ARIA tabs pattern.

**Anatomy.** Tabs laid out horizontally. Each tab holds an icon over a label and an optional count or dot badge. `TranscriberToolbarTabButton` draws one tab. A count capsule starts 2 points inside the glyph's trailing corner and grows away from it, so more digits never cover the glyph.

**Variants and sizes.** Four axes. `badge` has `count` and `dot`. `distributesWidth`, off by default, gives every tab an equal share of the row, as the Settings page does below its 1024 point threshold. `showsSelection`, on by default, hides the selected fill when false, as the page does while a search moves the attention to the results. `scrolls`, off by default, lets a row that is wider than its place scroll and keep the open tab in sight. One size from the toolbar metrics.

**States.** Rest, hover, selected, focused, hit and dimmed. A hit tab (`isHit`) holds something for the current search and draws its glyph and label in `textPrimary` without the plate. A dimmed tab draws them in `textTertiary` and stays selectable. The selected tab takes the raised fill and primary ink. Keyboard navigation draws the shared `transcriberFocusRing` inside a tab that holds focus itself, or on the selected tab while the row alone holds focus, so a row never shows two rings. The arrow keys leave from the focused tab and take the ring along, and a mouse click leaves none.

**Keyboard and accessibility.** Tab semantics. `TranscriberToolbarTabsKeys` moves Left and Right with wrapping, and Home and End jump to the ends. VoiceOver reads the tab title and its badge value. The selected trait moves with selection.

**Usage.**

- Use it for the Settings page section navigation.
- Use `TranscriberUnderlineTabs` for in-page tabs.

- Pass `scrolls` where the row can be wider than its place. The tabs share the place while every name fits, and scroll with the open tab in sight once they do not. With `distributesWidth`, a row too narrow for equal tabs gives each name its own width while all names fit. A narrower row scrolls with every tab at one width, so that whole tabs rest at both edges, fades 24 points over an edge where more follow and draws a caret on that fade. A row no wider than its place draws neither.

Swift: `TranscriberToolbarTabs(tabs:selection:accessibilityLabel:distributesWidth:showsSelection:scrolls:)`, `TranscriberToolbarTabsKeys` and `TranscriberToolbarTabsLogic` in `toolbar-tabs.swift`.

---

## Gallery

![Toolbar tabs gallery](../../../assets/screenshots/components/dark/toolbar-tabs.png)

## Source

- [`toolbar-tabs.swift`](../../../native/sources/native-app/design-system/molecules/toolbar-tabs.swift)
