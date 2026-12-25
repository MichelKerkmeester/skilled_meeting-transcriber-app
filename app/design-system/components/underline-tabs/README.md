#### Underline tabs

The underlined tab row of a page header or pane. Tier 1, a single component. Follows Untitled UI's Underline tabs and the WAI-ARIA tabs pattern.

**Anatomy.** Tabs laid out horizontally. Each tab holds a label, an optional key cap, which a narrow row leaves out, and a bottom indicator line in the accent role while selected.

**Variants and sizes.** No variant axis. Tabs carry a name, optional shortcut and selected flag. One height and one underline weight from the underline tab metrics.

**States.** Rest, hover, selected, focused and disabled. Hover lifts the label to primary ink. A disabled tab uses `disabledGraphic` and does not answer the pointer. The selected tab keeps one font weight and moves the underline. Keyboard navigation draws the shared `transcriberFocusRing` inside the focused tab, or on the selected tab while the row alone holds focus, so a row never shows two rings. The arrow keys leave from the focused tab and take the ring along, and a mouse click never leaves one behind.

**Keyboard and accessibility.** Tab semantics with the button trait and the selected trait. Return or Space activates. The screen maps number shortcuts. VoiceOver reads the tab name and its shortcut.

**Usage.**

- Use it for in-page tabs such as the Notes and Transcript tabs above a finished meeting document.
- Use `TranscriberToolbarTabs` for the Settings page section navigation.

- Pass `scrolls` where the row can be wider than its place. The tabs then scroll in a `TranscriberTabScroller`, which keeps the open tab in sight, over a rule that stays put. While the row scrolls, each edge of the scroller holds an inset of the caret glyph and `spacing8`, outside the scrolling place, so no tab rests under a caret. A row that fits takes no inset. A caller that sizes whole tabs itself fills `TranscriberTabStripLogic.restingPlace` and passes `tabsFillRestingPlace`.
- Use `TranscriberUnderlineTabsBlock` where the tabs carry actions. It draws one line, then one line without the tab key caps, then the actions under the tabs. The rule always lies at the foot of the tab line with the underline of the open tab, and in that last form the actions take the line below it.

Swift: `TranscriberUnderlineTabs(options:selection:accessibilityLabel:title:shortcut:showsKeyCaps:scrolls:drawsRule:)`, `TranscriberUnderlineTabsBlock(options:selection:accessibilityLabel:title:shortcut:isTabsDisabled:actions:)`, its parts `TranscriberUnderlineTab` and `TranscriberTabScroller` and the model `TranscriberUnderlineTabsLogic` in `underline-tabs.swift`.

---

## Gallery

![Underline tabs gallery](../../../assets/screenshots/components/dark/underline-tabs.png)

## Source

- [`underline-tabs.swift`](../../../native/sources/native-app/design-system/molecules/underline-tabs.swift)
