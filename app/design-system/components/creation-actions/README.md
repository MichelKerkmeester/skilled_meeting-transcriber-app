#### Creation actions

The two starting points an empty library offers to produce a transcript: Start meeting with its Command-N key cap beside Import audio. Tier 1, a single component, drawn by the pristine Meetings library. The bar of an empty People page takes its Start meeting title from here. Follows Untitled UI's Button leading-icon slot and Badge shortcut convention for a paired creation action in the app's own Inter hierarchy.

**Anatomy.** One horizontal pair at `spacing8`, both in the secondary kind, because the sidebar keeps the one primary Start meeting button in view on every page. Start meeting holds a `microphone` glyph at `glyphSmall`, the shared title and a `TranscriberKeyCap` reading `newMeetingShortcut`. Import audio holds a `trayArrowDown` glyph at `glyphSmall` and its title. Both labels sit in `captionMedium` at the `controlHeight` minimum with `spacing10` horizontal padding, as every button does. The titles and shortcut are static members of the component, and the sidebar, the action panels, Insights and the Shortcuts page read the same title, so the action keeps one name.

**Variants and sizes.** No variant axis. One size at the regular control height. Start meeting can be disabled while a meeting records or starts. Each page passes its action closures and folder scope, and the optional accessibility hints default to one sentence each.

**States.** Each button keeps the shared button style's rest, hover, pressed, focused, disabled and selected drawing. Start meeting takes the disabled state with `textTertiary` once while recording or starting. Import audio stays enabled. The pair itself has no state.

**Keyboard and accessibility.** Both controls are native buttons in tab order. Tab reaches each, Space or Return activates the focused button and the key cap names Command-N without taking the key. VoiceOver reads each button's title and hint, and the leading glyphs are hidden as decorative.

**Usage.**

- Use `TranscriberCreationActions` in the action slot of `TranscriberEmptyState` on the pristine Meetings library.
- Use it when both the Start meeting and the Import audio route are available, never for a single button alone.
- Never rebuild the pair page-locally or repeat its copy in page logic.

Swift: `TranscriberCreationActions(isNewMeetingDisabled:newMeetingHint:importAudioHint:onNewMeeting:onImportAudio:)` in `creation-actions.swift`.

---

## Gallery

![Creation actions gallery](../../../assets/screenshots/components/dark/creation-actions.png)

## Source

- [`creation-actions.swift`](../../../native/sources/native-app/design-system/molecules/creation-actions.swift)
