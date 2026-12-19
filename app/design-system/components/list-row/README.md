#### List row

The keyboard list item: leading text, icon, title, optional subtitle or title-first secondary line and trailing accessories. Tier 1, a single component. Follows Raycast's `List.Item` accessories model and Untitled UI's table row.

**Anatomy.** Slots in drawing order: optional leading time text in a 56 point tabular column, optional leading icon (symbol, avatar or swatch), title, optional subtitle with optional search highlights, optional excerpt, or in the title-first form the `subtitleLine` under the title with optional `subtitleLineHighlights`, a flexible spacer and a trailing accessory stack with an optional avatar slot. Accessories are a tag, folder badge, text, symbol, shortcut, dot or ring. The title takes the first line in the title-first form and the `subtitleLine` sits directly under it in `metadata` `textSecondary`, so a long title never shrinks for metadata. The selection plate sits behind the row.

**Variants and sizes.** Axes are `icon` (`symbol`, `avatar`, `swatch`) and `accessory` (`tag`, `folder`, `text`, `symbol`, `shortcut`, `dot`, `ring`). `titleInk` softens the title inside a detail pane. `accessibilityHint` names the default action. The row is 36 points high from `MuesliListMetrics.rowHeight`, growing to the 44 point `MuesliListMetrics.avatarRowHeight` when it carries avatars or a `subtitleLine`. The title-first `subtitleLine` form gives the title higher layout priority than the trailing accessory stack, so the faces collapse to a count and the remaining accessories yield before the title truncates.

**States.** Rest, hover, selected and focused. Hover fills the plate with `backgroundHover`. Selected fills it with `surfaceSelected` and the inset white top highlight. Focus is owned by the enclosing keyboard list. Disabled is not a row state.

**Keyboard and accessibility.** The row is one combined accessibility element with the button trait and the selected trait while selected. A double click or Return activates, a single click selects. The hint names the primary action. A row with nested controls uses a custom view with the same selection plate and layout.

**Custom rows.** The rows the audit named stay custom or are superseded, and the reason is recorded here so a look-alike is not added by accident:

- `ActivityRowView` (`activity-list-components.swift`) wraps `MuesliListRow` with the context menu and the expandable details block. It is a composite of the shared row, not a second row recipe.
- `ModelsListRow` (`models-list-layout.swift`) keeps a fixed status column, a model glyph and adaptive chips that step down under `ViewThatFits`, which the accessory enum does not express.
- `SettingsSectionRow` and `DictionaryWordRow` and `DictionaryEditRow` are superseded by the inline table and settings rows at this head.
- `SearchDictationRow` and `SearchMeetingRow` (`search-results-view.swift`) render a highlighted excerpt and per-row copy actions, so they keep their search-specific layout.
- `DictionarySuggestionRow` (`dictionary-view.swift`) pairs observed and replacement words with Add and Dismiss inline actions.
- `TimelineVidshotRow` (`activity-feed-view.swift`) hosts a poster preview, playback and two row actions over several lines.
- `ICloudLinkedDeviceRow` (`settings-view.swift`) is a status chip with a glyph, two text lines and a check mark.
- `PermissionGuideAppRow` and `AccessibilityPermissionDragRowView` (`accessibility-permission-guide-controller.swift`) belong to the exempt permission-guide surface at fixed metrics.
- `TimelineRowActionButton` (`dictation-row-view.swift`) is a quiet icon action in a row, not a row itself.
- `SidebarRowFeedback` is the sidebar navigation feedback modifier and lives in the design-system screen control styles.

**Usage.**

- Use `MuesliListRow` for a keyboard or mouse list of meetings, dictations, people, folders and searchable items.
- Use `subtitleLine` for a title-first meeting row, with the folder and match count on the secondary line and the faces and time trailing.
- Use `MuesliActionRow` inside a Menu panel and `MuesliSettingRow` inside Settings.
- Add a new accessory to the enum when the shared row needs it instead of a new row struct.

Swift: `MuesliListRow(icon:title:subtitle:excerpt:subtitleLine:subtitleLineHighlights:titleHighlights:subtitleHighlights:excerptHighlights:leadingText:accessories:avatars:titleInk:isSelected:accessibilityHint:onSelect:onActivate:)` in `design-system/molecules/muesli-list-row.swift`.

---

## Gallery

![List row gallery](../../../assets/screenshots/components/dark/list-row.png)

## Source

- [`muesli-list-row.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift)
