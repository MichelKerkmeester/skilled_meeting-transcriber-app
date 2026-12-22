# Round three: every dropdown, menu and picker in the app

> Research for round three. Line numbers were read on 2026-12-17 from `app/native/sources/native-app/` unless another root is named. Design only: no app source was changed. The ordering rules are in [`ordering.md`](./ordering.md), the design-system component in [`design-system-menu.md`](./design-system-menu.md) and the decision in [`../decision.md`](../decision.md) section 6.

---

## 1. Method

1. `rg` over `sources/` for `NSMenu(`, `NSMenuItem(`, `NSPopUpButton`, `Menu {`, `Menu(`, `Picker(`, `.pickerStyle(.menu)`, `.popover(`, `TranscriberActionPanel(`, `transcriberItemContextMenu(` and `TranscriberAction(`. Every hit was opened and its items read in source order.
2. The shared hosts were followed to their callers: `TranscriberActionPanel` (`list-components.swift:809`), the anchored context menu (`item-context-menu.swift:591`), `ActivityActionPanelOverlay` (`activity-list-components.swift:265`, the Command-K host of six screens) and `FixedWidthPopUp` (`settings-view.swift:4085`).
3. The rendered look was read from the reference screenshots in `app/assets/screenshots/` (`components/dark/action-panel.png`, `screens/dark/01b-meetings-action-panel.png`, `04b-meeting-action-panel.png`, `28-settings-meetings.png`).

Not covered: segmented switches and underline tabs (they are not dropdowns), sheets and alerts, and system pickers whose content the app does not set (`DatePicker`, `NSSharingServicePicker` at `insights-share-view.swift:463`, `CNContactPicker` at `meeting-contact-picker.swift:52`). They are listed in section 8 for completeness only.

Notation in the order columns: items are separated by commas, `[sep]` is a separator, `[Header]` is a section header, `▸` opens a submenu or panel page, `(icon)` marks a row that draws an icon today. Icons are not chosen here: packet 095 owns them.

---

## 2. Counts

| Kind | Count | Rendering the app controls |
| --- | --- | --- |
| AppKit `NSMenu`, main menu bar | 5 menus | Titles, order, separators, keys, state, images |
| AppKit `NSMenu`, status item | 1 menu with 9 submenus | Same, no keys shown |
| AppKit `NSMenu`, popped up from a custom button | 1 (notification card chevron) | Same |
| AppKit `NSPopUpButton` | 2 components, 4 hosts, about 29 named settings | Titles, order, disabled rows |
| SwiftUI `Menu` (AppKit draws the list) | 35 | Titles, order, `Divider`, `Section`, label icons, roles |
| SwiftUI `Picker` in menu style | 14 | Titles, order |
| Custom `TranscriberActionPanel`, Command-K | 11 screens | Everything |
| Custom `TranscriberActionPanel`, anchored context menu | 21 item kinds | Everything |
| Other custom popover pickers | 8 | Everything |
| **Total dropdown surfaces** | **100** (5 + 1 + 1 + 4 + 35 + 14 + 11 + 21 + 8, system pickers excluded) | |

The SwiftUI `Menu` count is the eight chips of 5.1 (C6 counted twice for its two variants) and the 26 menus of 5.2. Every chip in 5.1 is drawn with `transcriberScopeChip()` (`list-components.swift:504`). Four menus of 5.2 show only in the narrow meeting layout.

---

## 3. AppKit menus (native, title case)

| ID | Surface | Where | Current order | Keys | Component |
| --- | --- | --- | --- | --- | --- |
| N1 | App menu | `app-delegate.swift:263-306` | Settings…, What's New in Skilled Transcriber, Check for Updates…, [sep], Hide Skilled Transcriber, Hide Others, Show All, [sep], Quit Skilled Transcriber | ⌘, · ⌘H · ⌥⌘H · ⌘Q | `NSMenu`, stays native. No About item, no Services submenu |
| N2 | Edit menu | `app-delegate.swift:313-337` | Undo, Redo, [sep], Cut, Copy, Paste, Delete, [sep], Select All, [sep], Find | ⌘Z ⇧⌘Z ⌘X ⌘C ⌘V ⌘A ⌘F | `NSMenu`, already the HIG standard |
| N3 | View menu | `app-delegate.swift:340`, items `:398-449` | Sidebar destinations in the person's sidebar order, [sep], Zoom In, Zoom Out, Actual Size, zoom level (disabled) | ⌘1 to ⌘9, ⌘+ (hidden ⌘=), ⌘-, ⌘0 | `NSMenu` |
| N4 | Meeting menu | `app-delegate.swift:347-363` | Stop Recording, Discard Recording… | ⌘. · none | `NSMenu`. Round two order applies |
| N5 | Window menu | `app-delegate.swift:367-389` | Minimize, Zoom, [sep], Close Window, [sep], Bring All to Front | ⌘M · ⌘W | `NSMenu` |
| N6 | Status bar menu | `status-bar-controller.swift:171-268` | [Upcoming header] events ▸, [sep], Open Skilled Transcriber, recording block (Pause Meeting Recording, Keep recording, Stop Meeting Recording, screen items, Discard Meeting Recording...) or Start Meeting Recording, [sep], Recent Dictations ▸, Dictation Model ▸, Cleanup Model ▸, Meetings Backend ▸, [sep], Time Turner ▸ (icon), Start Vidshot (icon, optional), Settings…, What's New in Skilled Transcriber, Check for Updates…, [sep], Quit | none | `NSMenu` |
| N6a | Upcoming event submenu | `status-bar-controller.swift:496-503` | Record Meeting, Hide from Skilled Transcriber | none | `NSMenu` |
| N6b | Recent Dictations | `:207-221` | Last dictations, newest first, or "No dictations yet" (disabled) | none | `NSMenu` |
| N6c | Dictation Model | `:225-296` | [Local] downloaded models in catalog order, [sep], [OpenAI] presets, [sep], [OpenRouter] presets. The chosen row carries a `"✓ "` text prefix | none | `NSMenu`, uses `sectionHeader` |
| N6d | Cleanup Model | `:347-411` | Turn Off Cleanup, [sep], [Local Models] choices, [sep], [Hosted & Server Models] provider ▸ (each: models, [sep], Configure in Settings…), [sep], Cleanup Settings…. The chosen row uses `state = .on` | none | `NSMenu`. The same menu is also popped up from the status button after turning cleanup on (`:426`) |
| N6e | Meetings Backend | `:298-315` | Backends in `MeetingSummaryBackendOption.selectable` order, chosen row with `"✓ "` prefix | none | `NSMenu` |
| N6f | Time Turner | `:546-571` | Pause Capture, Turn Off Time Turner, Exclude “App”, [sep], Time Turner Settings… (or Enable Time Turner…, [sep], Time Turner Settings…) | none | `NSMenu` |
| N7 | Notification card chevron | `meeting-notification-controller.swift:566-592` | Join alternatives, [sep], "Record as" (a disabled plain item), capture modes (icon, `state = .on` on the current one) | none | `NSMenu` popped up from a custom button |

---

## 4. Native pop-up buttons

| ID | Surface | Where | Lists | Component |
| --- | --- | --- | --- | --- |
| U1 | Every finite setting rendered by `TranscriberSettingControl` | `setting-control.swift:78`, wrapper `settings-view.swift:4085-4170` | The definition's choices in definition order, with the current custom value as a disabled first row when it is not a choice. 7 `menu`, 14 `textMenu` and 8 `presets` definitions in `settings-definitions.swift`, plus `add` definitions that carry choices (not counted one by one) | `FixedWidthPopUp`, an `NSPopUpButton`. Screenshot `28-settings-meetings.png` |
| U2 | Paste shortcut | `paste-shortcut-control.swift:137` | Paste key choices | `FixedWidthPopUp` |
| U3 | Onboarding | `onboarding-view.swift:828` | Model or language choice | `FixedWidthPopUp` |
| U4 | Export format in the save panel | `meeting-exporter.swift:495` | Export formats | `NSPopUpButton` in the save panel accessory |

---

## 5. SwiftUI menus and pickers (AppKit draws the list)

### 5.1 Scope chips (`transcriberScopeChip`)

| ID | Surface | Where | Current order | Chosen mark |
| --- | --- | --- | --- | --- |
| C1 | Meetings scope chip | `meetings-view.swift:959-1029` | All meetings, [sep], folders (sidebar tree order, as paths), [sep], [Group by] Group by Date, Group by Folder, [sep], sources (All sources, devices), [sep], [Activity] All, Dictations, Cotypist, Quill, Vidshots, [sep], People | Icon swapped for a checkmark |
| C2 | Dictionary scope chip | `dictionary-view.swift:172`, `:197-240` | [Show] replacement filters, [Threshold] filters, [Tag] All tags, Untagged, tags with counts, [Sort] sorts, [sep], Clear filters | `choice()` row |
| C3 | Models category chip | `models-view.swift:298-322` | All categories, categories | Checkmark label on the chosen row only, plain text on the rest |
| C4 | People scope chip | `people-view.swift:180` | Everyone, Named voices, Unnamed voices | Checkmark label on the chosen row only |
| C5 | Global search scope chip | `global-search-panel.swift:649` | All, [sep], content kinds, People, [Sort by] sorts | Icon swapped for a checkmark |
| C6 | Dictations and Timeline app filter | `target-application-icon-view.swift:93`, `:125` (two variants) | All apps, [sep], apps in use order | Not read |
| C7 | Settings section menu (narrow) | `settings-section-list.swift:520` | General, Dictations, Meetings, Appearance, Experimental, [Models] model pages | None |
| C8 | Recording player speed | `meeting-recording-player-view.swift:469` | Rates ascending | Checkmark label on the chosen row only |

### 5.2 Other SwiftUI menus

| ID | Surface | Where | Current order | Keys |
| --- | --- | --- | --- | --- |
| M1 | Activity statline date menu (Timeline, Dictations, Meetings activity) | `activity-list-components.swift:438-475` | Date ranges, short to long | none. The chosen row draws a **trailing** checkmark |
| M2 | Dictations date filter | `dictations-view.swift:245-273` | Date ranges | none |
| M3 | Dictionary bulk "Set threshold" | `dictionary-view.swift:864-876` | Strict, Standard, Loose | none |
| M4 | Models row chips | `models-list-layout.swift:519-539` | Chip choices | none |
| M5 | Cotypist "Add app" | `settings-view.swift:2299-2326` | [Open apps] running apps, Choose from Applications… | none. The only `.menuStyle(.button)` in the app |
| M6 | Chat composer plus menu | `meeting-chat-view.swift:534-564` | Attach files…, Choose meetings…, @ Attach a meeting…, Prepare a question… ▸, Skills… ▸ (all with icons) | none |
| M7 | Chat skills menu | `meeting-chat-view.swift:316`, items `:408-415` | Skills (catalog order), [sep], New skill…, Import SKILL.md… | none |
| M8 | Chat answer export | `meeting-chat-view.swift:1007-1016` | Export answer…, Copy edited draft, Export edited draft… | none |
| M9 | Chat model picker, provider | `meeting-chat-model-picker.swift:35-51` | Providers, [sep], Connect a provider… | none. Chosen row has a leading AI check icon |
| M10 | Time Turner chunk "…" | `time-turner-view.swift:450-452` | Forget this chunk… (only item, destructive) | none |
| M11 | Time Turner recap options | `time-turner-recap-view.swift:229-248` | Check for updates, Versions ▸, [sep], Generate again… | none |
| M12 | Time Turner todo reminder | `time-turner-todos-view.swift:122` | Every 12 hours, Every 24 hours, [sep], Off | none |
| M13 | Templates "Start from a starter" | `meeting-templates-view.swift:924-940` | Starters, [sep], custom templates | none |
| M14 | Templates "Insert placeholder" | `meeting-templates-view.swift:1050-1060` | Placeholders in enum order | none |
| M15 | Participants "Add person" | `meeting-participants-view.swift:302-341` | Enter a name…, Choose from Contacts…, Create New Contact… (icons) | none |
| M16 | Participant suggestion "Add" | `meeting-participants-view.swift:269` | Add as new person, Use “Name” … | none |
| M17 | Participants "More recording actions" | `meeting-participants-view.swift:128-153` | Add people…, [sep], Discard meeting (destructive) | none. **Unreachable**: no caller passes `compactDiscardAction` (`rg compactDiscardAction` finds only the view itself) |
| M18 | Dropped speaker names "Assign to…" | `meeting-dropped-speaker-names-view.swift:173` | Speaker labels in transcript order | none |
| M19 | Meeting now overlay join alternatives | `meeting-now-overlay-view.swift:293-310` | Join alternatives (icons) | none |
| M20 | Transcript find, speaker | `meeting-detail-view.swift:3870-3879` | All speakers, speakers in order of first appearance | none |
| M21 | Notes "Format notes" | `meeting-detail-view.swift:711-719` | Heading, Bold, Bullet, Checkbox | none, although the editor answers ⌘B |
| M22 | Recording "Template: X" | `meeting-detail-view.swift:1311-1325`, items `:1340-1386` | Auto, [Built-in Templates] …, [Custom Templates] …, [sep], Manage templates… | none |
| M23 | Re-transcribe (header) | `meeting-detail-view.swift:1187-1204` | Downloaded meeting models, or a "Download a meeting model in Settings" line | none |
| M24 | Resume split chevron | `meeting-detail-view.swift:1808-1827` | Resume recording, Start a follow-up (icons) | none |
| M25 | Narrow page "Export" | `meeting-detail-view.swift:1559-1592` | Export Notes or Export Transcript, Export Full Meeting (icons, title case) | none |
| M26 | Narrow page "More actions" (…) | `meeting-detail-view.swift:1596-1690` | Template ▸, Regenerate ▸ (Use Settings (X), [sep], provider ▸ models), Re-transcribe ▸, Edit, [sep], Show Recording, Delete Meeting (destructive, title case) | none |

M23 to M26 render only in the narrow meeting layout (`compactQuickNotesHeader`, `meeting-detail-view.swift:505`, chosen by `DashboardWindowLayout.usesCompactQuickNotes`, `dashboard-root-view.swift:31`). They repeat what the Command-K panel offers, in another order and another casing.

### 5.3 Pickers in menu style

| ID | Surface | Where | Lists |
| --- | --- | --- | --- |
| K1 | Model detail: Variant | `models-view.swift:1583` | Model variants in catalog order |
| K2 to K8 | Model detail: Language (seven models) | `models-view.swift:1602`, `:1855`, `:1924`, `:1939`, `:1988`, `:2003`, `:2018`, `:2033` | Automatic first, then languages alphabetically (`WhisperKitLanguage`, `models.swift:844`) |
| K9 | Model detail: Precision | `models-view.swift:1959` | Precisions |
| K10 | Time Turner search app | `time-turner-view.swift:550` | All apps, apps |
| K11 | Chat scope folder | `meeting-chat-scope-picker.swift:43` | Choose a folder, folders by name in store order |
| K12 | Vidshot capture | `feedback-capture-view.swift:87` | Captures |
| K13 | Meeting media recording | `meeting-media-view.swift:76` | Recordings |
| K14 | Notch instruction preview state | `notch-instruction-preview.swift:61` | Preview phases. A preview tool, not shipped UI |

---

## 6. Custom: `TranscriberActionPanel`

The component is `TranscriberActionPanel` (`list-components.swift:809-955`) with its numbers in `TranscriberListMetrics` (`:172-180`): 330 point wide, a 34 point filter field, 32 point rows, 6 point inner padding, a 340 point scroll cap, a 12 point corner on `backgroundRaised`, a Slate `listBorder` edge, a 7 percent top highlight and a black 80 percent shadow (radius 25, y 18). Rows: 12 point SF Symbol in a 15 point slot, title Inter 13 medium, the `TranscriberSelectionPlate` on the highlighted row (radius 7), the Return key cap on that row in place of its own key, a chevron for a row with children, coral `destructiveText` ink for destructive rows. Section titles are `metadata` (11 medium) in `textTertiary`. The chosen row of a single-choice group swaps its symbol for `checkmark` and sets `transcriberChosenValue`.

### 6.1 Command-K panels

| ID | Screen | Where | Current order (root page) |
| --- | --- | --- | --- |
| P1 | Meetings list, a meeting | `meetings-view.swift:1301-1311`, `meetingActions` `:1340-1384` | [Title] Open meeting or Open notes ↵, Copy notes ⇧⌘C, Pause recording, capture mode ⌘L, Stop recording ⌘., Rename… ⌘R, Move to folder… ▸ ⇧⌘M, Delete meeting… ⌃X. [View] Group by Date, Group by Folder ⌥⌘G, Sort order ▸, Date range ▸. [Meetings] New meeting ⌘N, Ask…, Import audio file…, Import from Granola…, Meeting templates…, Show activity ▸, Show people, Open insights, iCloud sync, Clear filters |
| P1e | Meetings list, a calendar event | `meetings-view.swift:1397-1441` | [Title] Join (armed) ↵, other join actions, capture mode, Add to meetings, Add to folder… ▸ ⇧⌘M, Hide from Today. Then View and Meetings as P1 |
| P2 | Meeting page | `meeting-detail-chrome.swift:143-160`, items `:162-302`, pages `meeting-detail-view.swift:2948-3075` | [Title] Copy notes ⇧⌘C, Show notes ⌥⌘1, Show transcript ⌥⌘2, Ask about this meeting ⌘J. [Recording] live: Stop recording ⌘., Pause recording, capture mode, Mark this moment ⇧⌘M, Record screen…, Discard recording…. Finished: Resume recording ⇧⌘R, Start a follow-up, Play or pause recording ⌥⌘P, Split recording. [Notes] Export… ▸ ⌘E, Regenerate notes ⌘R, Regenerate with… ▸, Change template… ▸ ⌘T, Restore previous notes, Re-transcribe… ▸, Repair transcript, Edit notes ⌥⌘E. [Organize] Rename…, Move to folder… ▸ ⇧⌘M, Edit people… ⇧⌘P, Show recording in Finder. [Delete] Delete meeting… ⌃X |
| P3 | Dictionary | `dictionary-view.swift:624`, sections `:636-650`, actions `:669-835` | [Marked] when marked. [Word] Edit word, Set threshold… ▸, Edit tags…, Duplicate, Select, Delete word…. [Dictionary] Add word, Import dictionary…, Export dictionary…, Turn suggestions on or off, Show ▸, Threshold ▸, Tag ▸, Sort ▸, Select all shown words, Clear filters |
| P4 | Dictations | `dictations-view.swift:388-412` via `ActivityActionPanelOverlay` | [Row] Copy ↵, Paste to front app, Show details, Delete dictation…. [Dictations] Ask about dictations, Record voice note, Date range ▸, App formatting…, Open insights |
| P5 | Timeline (activity feed) | `activity-feed-view.swift`, rows `activity-list-layout.swift:225-275` | [Row] Open or Copy ↵, Paste to front app, Show details, Copy summary and transcript, Copy CUA Trace, Delete … (last). Screen actions as Meetings activity |
| P6 | Chat index | `chat-popover-chrome.swift:567-595` | [Row] Open chat, Rename…, Delete chat…. [Chat] New chat, Ask about meetings |
| P7 | Models | `models-view.swift:817`, `:854-1040` | [Model] Set active, Choose variant… ▸, Download or Pause download, Update…, Delete …. [Models] Show category… ▸, Check for model updates |
| P8 | People | `people-view.swift:386-475` | [Person or voice] Name voice, Play sample, Rename…, Merge with… ▸, Open a meeting… ▸, Delete a sample… ▸, Forget voice…. [People] Ask about meetings, Review older meetings…, Voice settings and calibration…, Forget all voices… |
| P9 | Shortcuts | `shortcuts-view.swift:590-650` | [Shortcut] Record new shortcut ↵, Reset to default, Turn on or off, Review access. [Shortcuts] Reset all to defaults, Show first conflict, Recording mode ▸, hands-free toggle |
| P10 | Templates | `meeting-templates-view.swift:480-535`, `:560` | [Template] Duplicate to edit or Save, Duplicate, Set as default, Move up, Move down, Delete. [Templates] New template, Import templates…, Export templates… |
| P11 | Global search | `global-search-panel.swift:785-806`, items `global-search-layout.swift:242-290` | [Title] Open, Copy text, Back to results, Show more meetings. [Search] Search in… ▸, Filter by app…, Date range… ▸ |

### 6.2 Anchored context menus (same panel, opened by a secondary click)

`transcriberItemContextMenu` (`item-context-menu.swift:661-718`) shows the item's own sections, titles the first one with the item and drops the headers of the rest (`:686-696`).

| ID | Item | Where | Order |
| --- | --- | --- | --- |
| X1 | Meeting row | `meetings-view.swift:1220` | Same as P1 first section |
| X2 | Today card | `meetings-today-overview.swift:404`, sections `meetings-view.swift:1228-1237` | P1 or P1e first section |
| X3 | Meeting page header | `meeting-detail-view.swift:325` | All P2 sections |
| X4 | Transcript bubble | `meeting-detail-view.swift:4020` | Copy |
| X5 | Live transcript line | `live-transcript-view.swift:88` | Copy |
| X6 | Speaker chip | `meeting-speaker-assignment-view.swift:786` | Change who this is |
| X7 | Dictionary word | `dictionary-view.swift:346` | P3 word section |
| X8 | Sidebar destination | `sidebar-order.swift:215-232` | Move up, Move down, Reset sidebar order |
| X9 | Sidebar folder | `sidebar-view.swift:605-628` | New Subfolder, Rename, Move to Top Level, [sep], Delete. **Title case**, Delete has no ellipsis though it confirms |
| X10 | Chat history row | `meeting-chat-view.swift:440`, `:453-464` | Rename, Delete (confirms, no ellipsis) |
| X11 | Chat skill | `meeting-chat-view.swift:654`, `:611-622` | Duplicate…, Edit… |
| X12 | Chat index row | `chat-popover-chrome.swift:539` | P6 row section |
| X13 | Template (Templates page) | `meeting-templates-view.swift:694`, `:720-746` | Edit, Duplicate, Move up, Move down, [sep], Delete (confirms, no ellipsis) |
| X14 | Template (manager window) | `meeting-templates-manager-view.swift:243-258` | Edit, Delete (no separator, no ellipsis) |
| X15 | Model row | `models-view.swift:427` | P7 model section |
| X16 | Person row | `people-view.swift:303` | P8 first section |
| X17 | Voice sample | `person-voice-detail-view.swift:73-80` | Delete sample… |
| X18 | Search result | `global-search-panel.swift:713` | P11 sections |
| X19 | Search person | `global-search-panel.swift:692` | P11 sections |
| X20 | Shortcut row | `shortcuts-view.swift:284` | P9 first section |
| X21 | Activity row (Timeline, Dictations) | `activity-list-components.swift:168`, `:300` | P4 or P5 row section |

---

## 7. Other custom pickers

| ID | Surface | Where | Lists | Look today |
| --- | --- | --- | --- | --- |
| Q1 | Folder popover, meeting page header pill | `meeting-detail-view.swift:1957-1990`, row `:1992-2012` | Folders by name (no Unfiled row), [sep], "New Folder..." (three dots, title case). Clicking the current folder unfiles it | Callout 13 regular, 28 point rows, `.Skilled Transcriber(.quiet)` hover, trailing `accentText` checkmark |
| Q2 | Folder popover, list row | `meeting-list-item-view.swift:210-250`, row `:254-275` | Unfiled, [sep], folders as breadcrumbs, parents with a filled icon | Same row as Q1 |
| Q3 | Chat model list | `ai-elements-swift/sources/ai-elements-swift/ai-model-selector.swift:36-70` | Models of the provider, "Current custom model" first when unknown | Inter 12 regular, 32 point rows, chosen row filled with `theme.surface`, trailing check |
| Q4 | Speaker picker popover | `meeting-speaker-assignment-view.swift:795-830` | Not “Name”, Clear name, then the assignment list | Quiet buttons and a search field |
| Q5 to Q7 | Dictionary tag popovers | `dictionary-view.swift:882`, `:1076`, `:1339` | Tags, new tag field | Popover rows |
| Q8 | Template icon picker | `meeting-templates-view.swift:1223` | Icon grid | Grid, owned by packet 095 |

Q8 is listed and left to 095.

---

## 8. System pickers, out of scope

`DatePicker` at `meeting-chat-scope-picker.swift:71-72`, `time-turner-page.swift:117`, `time-turner-view.swift:402`, `:556`. `NSSharingServicePicker` at `insights-share-view.swift:463`. `CNContactPicker` at `meeting-contact-picker.swift:52`. The app sets none of their rows.

---

## 9. Findings that change earlier rounds

1. **A sixth discard surface exists, and it is dead.** M17 holds "Discard meeting" in a "More recording actions" menu, but no caller supplies its action. Round two's list of surfaces did not include it. The build plan removes the menu rather than rename it.
2. **The narrow meeting layout carries a second action menu** (M23 to M26) that round two did not see. It has its own order, title case on a main-window surface, "Show Recording" and "Delete Meeting" where the panel says "Show recording in Finder" and "Delete meeting…", and no discard row.
3. **Three folder pickers disagree** (P1 and P2 pages, Q1, Q2): Unfiled present or absent, path or name, "New folder…" or "New Folder...", and a click on the current folder that either does nothing or unfiles.
