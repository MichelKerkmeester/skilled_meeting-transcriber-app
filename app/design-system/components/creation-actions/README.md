#### Creation actions

The two starting points an empty library offers to produce a transcript: a primary New meeting carrying its Command-N key cap beside a secondary Import audio. Tier 1, a single component. Follows Untitled UI's Button leading-icon slot and Badge shortcut convention for a paired creation action in the app's own Inter hierarchy.

**Anatomy.** One horizontal pair at `spacing8`. The primary button holds a `plus` glyph at `glyphSmall`, the title `New meeting` and a `MuesliKeyCap` reading the shared Command-N shortcut. The secondary button holds a `trayArrowDown` glyph at `glyphSmall` and the title `Import audio`. Both labels sit in `caption` semibold at the `controlHeight` minimum with `spacing12` horizontal padding, the primary button in the primary kind and Import audio in the secondary kind. The titles and shortcut live on the component as `newMeetingTitle`, `importAudioTitle` and `newMeetingShortcut`.

**Variants and sizes.** No variant axis. One size at the regular control height. The primary New meeting button takes `isNewMeetingDisabled` while a meeting records or starts. The component takes the New meeting and Import audio closures and optional accessibility hints, so each page supplies only its folder scope and its own route.

**States.** Each button keeps the shared button style's rest, hover, pressed, focused, disabled and selected drawing. New meeting takes the disabled state with `textTertiary` once while recording or starting. Import audio stays enabled in its secondary kind. The pair itself has no state of its own.

**Keyboard and accessibility.** Both controls are native buttons in tab order. Tab reaches each, Space or Return activates the focused button and the key cap names Command-N without claiming the key. VoiceOver reads each button's title and its hint, the default New meeting hint describing a quick note and the default Import audio hint describing an audio file imported as a transcript. The leading glyphs are decorative and hidden.

**Usage.**

- Use `MuesliCreationActions` in the action slot of `MuesliEmptyState` on the pristine Meetings library and the empty People page.
- Use it when both the New meeting quick note and the Import audio route are available, never for a single button alone.
- Never rebuild the pair page-locally or repeat its copy in page logic.

Swift: `MuesliCreationActions(isNewMeetingDisabled:newMeetingHint:importAudioHint:onNewMeeting:onImportAudio:)` in `muesli-creation-actions.swift`.

---

## Gallery

![Creation actions gallery](../../../assets/screenshots/components/dark/creation-actions.png)

## Source

- [`muesli-creation-actions.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-creation-actions.swift)
