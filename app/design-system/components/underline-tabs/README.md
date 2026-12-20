#### Underline tabs

The underlined tab row of a page header or pane. Tier 1, a single component. Follows Untitled UI's Underline tabs and the WAI-ARIA tabs pattern.

**Anatomy.** Tabs laid out horizontally. Each tab holds a label, an optional key cap and a bottom indicator line in the accent role while selected.

**Variants and sizes.** No variant axis. Tabs carry a name, optional shortcut and selected flag. One height and one underline weight from the underline tab metrics.

**States.** Rest, hover, selected, focused and disabled. Hover lifts the label to primary ink. The selected tab keeps one font weight and moves the underline. Focus draws the two point ring around the label.

**Keyboard and accessibility.** Tab semantics with the button trait and the selected trait. Return or Space activates. The screen maps number shortcuts. VoiceOver reads the tab name and its shortcut.

**Usage.**

- Use it for in-page tabs such as a Settings pane or the chat inspector.
- Use `MuesliToolbarTabs` for the Settings page section navigation.

Swift: `MuesliUnderlineTabs(options:selection:title:shortcut:)` in `muesli-underline-tabs.swift`.

---

## Gallery

![Underline tabs gallery](../../../assets/screenshots/components/dark/underline-tabs.png)

## Source

- [`muesli-underline-tabs.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-underline-tabs.swift)
