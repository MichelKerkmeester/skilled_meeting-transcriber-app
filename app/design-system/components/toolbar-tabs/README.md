#### Toolbar tabs

The icon-over-label tab row in the Settings page section navigation with optional count or dot badges. Tier 1, a single component. Follows the macOS settings toolbar and the WAI-ARIA tabs pattern.

**Anatomy.** Tabs laid out horizontally. Each tab holds an icon over a label and an optional count or dot badge. `TranscriberToolbarTabButton` draws one tab.

**Variants and sizes.** One axis, `badge`, with `count` and `dot`. `TranscriberToolbarTabsKeys` maps Command-1 to Command-8 to the tabs. One size from the toolbar metrics.

**States.** Rest, hover, selected, focused and disabled. The selected tab takes the raised fill and primary ink. Focus draws the shared ring.

**Keyboard and accessibility.** Tab semantics with arrow keys and Command-1 to Command-8. VoiceOver reads the tab title and its badge value. The selected trait moves with selection.

**Usage.**

- Use it for the Settings page section navigation.
- Use `TranscriberUnderlineTabs` for in-page tabs.

Swift: `TranscriberToolbarTabs(...)` and `TranscriberToolbarTabsKeys` in `toolbar-tabs.swift`.

---

## Gallery

![Toolbar tabs gallery](../../../assets/screenshots/components/dark/toolbar-tabs.png)

## Source

- [`toolbar-tabs.swift`](../../../native/sources/native-app/design-system/molecules/toolbar-tabs.swift)
