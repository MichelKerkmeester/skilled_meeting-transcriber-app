#### List row

The one-line keyboard list item, the taller setup row and the display-only row: leading text, icon, title, optional subtitle or title-first secondary line and trailing accessories or a custom trailing slot. Tier 1, a single component with two layouts. Follows Raycast's `List.Item` accessories model and Untitled UI's table row.

**Anatomy.** Slots in drawing order: optional leading time text in a 56 point tabular column, optional leading icon (symbol, avatar or swatch), title, optional subtitle with optional search highlights, an optional excerpt line, an optional secondary `metaLine` such as chat history's `2 messages · 09:34` with optional `metaLineHighlights`, a flexible spacer and a trailing accessory stack or custom `trailing` view. Accessories are a tag, folder badge, text, column, symbol, shortcut, dot, ring, meter, stat, percent, status, action, hint or chip key cap. In the title-first form the `subtitleLine` sits directly under the title in `metadata` `textSecondary` with optional `subtitleLineHighlights` from the shared search highlight, and the title takes higher layout priority than the trailing accessory stack, so the faces collapse to a count and the other accessories yield before the title truncates. A `column` accessory draws a metadata value such as a result date in a fixed right-aligned trailing column, `MuesliListMetrics.trailingDateWidth`, so dates line up across rows. A meter stretches between the title and the trailing columns for a ranked breakdown row, and `titleColumnWidth` fixes the title column above the meters. The title uses `titleWeight`, medium by default while chat history rows pass semibold. The list layout sits on the selection plate. The setup layout is a 64 point row with 16 point side padding, a 20 point leading glyph, a 13 point semibold title and a 12 point regular subtitle, used by the onboarding permission and quick-reference cards. A setup row carrying an inline control, such as the meeting start choice, uses the 68 point `setupControlRowHeight` and its custom trailing slot.

**Variants and sizes.** Axes are `icon` (`symbol`, `avatar`, `swatch`), `accessory` (`tag`, `folder`, `text`, `column`, `symbol`, `shortcut`, `dot`, `ring`, `meter`, `stat`, `percent`, `status`, `action`, `hint`, `keyCap`) and `layout` (`list`, `setup`). `subtitleBelowTitle` draws the subtitle on its own line under the title, such as a template's Default for new meetings metadata or Custom layout line, `stacksSubtitle` draws the subtitle on a second line under the title for a 44 point row with a meeting cue, and `subtitleLine` is the title-first secondary line carrying the folder and match count. The row grows to the 44 point `MuesliListMetrics.avatarRowHeight` when it holds avatars or a `subtitleLine`. `titleInk` softens the title inside a detail pane, `titleWeight` defaults to medium while chat history rows pass semibold, and `accessibilityHint` names the default action. The list layout is 36 points high from `MuesliListMetrics.rowHeight`, with an optional `rowHeight` override for a taller density such as the 44 point speaker picker row, the setup layout is 64 points high from `MuesliListMetrics.setupRowHeight` and a setup row with an inline control is 68 points high from `MuesliListMetrics.setupControlRowHeight`. A caller may set `isInteractive` to false for a display-only row, which drops click, double-tap, hover and button actions and reads as static text.

**States.** The list layout has rest, hover, selected and focused states: hover fills the plate with `backgroundHover` and selected fills it with `surfaceSelected` plus the inset white top highlight. Focus is owned by the enclosing keyboard list. The setup layout is static except for its trailing action button, which takes the shared secondary button states. Status accessories read success in `successText`, neutral status in `listAsh` and warning or destructive tones in their theme roles. Disabled is not a row state. A static `isInteractive: false` row has no hover, focus or pressed state.

**Keyboard and accessibility.** The list layout is one combined accessibility element with the button trait and the selected trait while selected. A double click or Return activates, a single click selects, and the hint names the primary action. A static `isInteractive: false` row carries no button trait, hint or activation and reads its title and subtitle as plain text. A row with nested controls uses a custom view with the same selection plate and layout. The setup layout combines its text and trailing hints into one reading unless it carries an inline action button or a custom trailing control, in which case the children stay their own focusable elements.

**Custom rows.** The rows the audit named stay custom or are superseded, and the reason is recorded here so a look-alike is not added by accident:

- `ActivityRowView` (`activity-list-components.swift`) wraps `MuesliListRow` with the context menu and the expandable details block. It is a composite of the shared row, not a second row recipe.
- `ModelsListRow` (`models-list-layout.swift`) keeps a fixed status column, a model glyph and adaptive chips that step down under `ViewThatFits`, which the accessory enum does not express.
- Onboarding permission rows, quick-reference rows and the meeting setup card use `MuesliListRow` with `layout: .setup`, the status and action accessories and the `trailing` slot instead of a local row recipe.
- `SettingsSectionRow` and `DictionaryWordRow` and `DictionaryEditRow` are superseded by the inline table and settings rows at this head.
- `SearchDictationRow` and `SearchMeetingRow` (`search-results-view.swift`) render a highlighted excerpt and per-row copy actions through the shared `MuesliSearchHighlightLogic`, so they keep their search-specific layout without a private tint helper.
- `DictionarySuggestionRow` (`dictionary-view.swift`) pairs observed and replacement words with Add and Dismiss inline actions.
- `TimelineVidshotRow` (`activity-feed-view.swift`) hosts a poster preview, playback and two row actions over several lines.
- `ICloudLinkedDeviceRow` (`settings-view.swift`) is a status chip with a glyph, two text lines and a check mark.
- `PermissionGuideAppRow` and `AccessibilityPermissionDragRowView` (`accessibility-permission-guide-controller.swift`) belong to the exempt permission-guide surface at fixed metrics.
- `TimelineRowActionButton` (`dictation-row-view.swift`) is a quiet icon action in a row, not a row itself.
- `SidebarRowFeedback` is the sidebar navigation feedback modifier and lives in the design-system screen control styles.

**Usage.**

- Use the list layout for a keyboard or mouse list of meetings, dictations, people, folders and searchable items.
- Use the setup layout for onboarding permission rows, quick-reference rows and other 64 point cards with a trailing status or action.
- Use `subtitleLine` for a title-first meeting row, with the folder and match count on the secondary line and the faces and time trailing.
- Use a static `isInteractive: false` row for a display-only list of recordings or references.
- Use `MuesliActionRow` inside a Menu panel and `MuesliSettingRow` inside Settings.
- Add a new accessory to the enum when the shared row needs it instead of a new row struct.

Swift: `MuesliListRow(icon:title:subtitle:subtitleBelowTitle:excerpt:titleColumnWidth:titleHighlights:subtitleLine:subtitleLineHighlights:metaLine:metaLineHighlights:subtitleHighlights:excerptHighlights:stacksSubtitle:leadingText:accessories:avatars:titleInk:rowHeight:titleWeight:isSelected:accessibilityHint:isInteractive:layout:trailing:onAccessoryAction:onSelect:onActivate:)` in `design-system/molecules/muesli-list-row.swift`.

---

## Gallery

![List row gallery](../../../assets/screenshots/components/dark/list-row.png)

## Source

- [`muesli-list-row.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift)
