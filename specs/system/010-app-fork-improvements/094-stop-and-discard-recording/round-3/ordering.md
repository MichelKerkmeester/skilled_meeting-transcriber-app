# Round three: one set of ordering rules for every dropdown

> The IDs refer to [`inventory.md`](./inventory.md). Round two's six rules (decision section 5.1) stay and are numbered R1 to R6 here. R7 to R14 are new. Design only.

---

## 1. The rules

### Kept from round two

- **R1. Group related items and divide the groups with separators.** HIG [Menus](https://developer.apple.com/design/human-interface-guidelines/menus).
- **R2. Frequent and primary first.** The row Return runs leads its menu. HIG [The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar) asks for menus "from most to least general or commonly used", and the same order holds inside a menu.
- **R3. Destructive last and apart.** A destructive row sits in its own last group, behind a separator, so a slip from the most used row never lands on it. HIG [Pull-down buttons](https://developer.apple.com/design/human-interface-guidelines/pull-down-buttons) marks destructive items in red and confirms them.
- **R4. No destructive Option alternate.** `isAlternate` would draw the destructive row in a safe row's slot.
- **R5. An ellipsis means "asks for more before it runs".** HIG Menus: "Append an ellipsis to a menu item's label when the action requires more information before it can complete." Round three adds: a row that opens a submenu or a panel page shows a chevron and **no** ellipsis, because the next list is the choice itself, as macOS submenus do. Three dots `...` are never used, always `…`.
- **R6. Casing follows the surface, not the renderer.** Menu bar menus (N1 to N6) and the notification card menu (N7) use title case, like every system menu beside them. Everything inside an app window uses sentence case: chips, inline SwiftUI menus, pop-up buttons, panels and context menus. Round two said "native menus use title case". This sharpens it, because a SwiftUI `Menu` in the meeting page is drawn by AppKit but read as app copy.

### New in round three

- **R7. Order inside a group follows the list's nature.**
  - Actions: by frequency (R2).
  - Scales: ascending by size, speed, strength or time (rates, intervals, retention, thresholds Strict to Loose as the scale runs).
  - Time ranges: short to long. History lists: newest first.
  - The person's own order wins wherever one exists: sidebar destinations, the folder tree, the custom template order.
  - **Alphabetical only for peer sets with no intrinsic order:** models within a provider, providers, apps, people, languages, tags, speakers in a picker that is not a transcript list.
- **R8. The neutral choice leads its list.** All, Automatic, Auto, Default or Everyone comes first, before the peers. A separator follows it when five or more peers follow.
- **R9. Management rows close a choice list**, after a separator: Manage templates…, Configure in Settings…, Connect a provider…, New folder…, New skill…. HIG The menu bar puts app configuration items with Settings, after the commands.
- **R10. Section headers name groups of peers, through the real API.** `NSMenuItem.sectionHeader(title:)` in AppKit, `Section("…")` in SwiftUI, `TranscriberActionSection.title` in the panel. Never a disabled plain item (N7 does this today). A menu of one group has no header.
- **R11. One chosen mark per renderer.** AppKit: `state = .on`, the system checkmark column. SwiftUI: a `Picker` or a `Toggle` inside the `Menu`, which AppKit draws with the same column. The panel: the checkmark in the leading icon slot plus `transcriberChosenValue`. Never a `"✓ "` text prefix (N6c, N6e) and never a trailing check (M1, Q1 to Q3).
- **R12. Unavailable rows stay visible and dimmed.** HIG Menus: "Show people when a menu item is unavailable." No surface hides a row because it is disabled. Rows that do not apply to the item at all (Stop on a finished meeting) are left out.
- **R13. One object, one set of verbs, one order, everywhere.** A meeting reads Open, Copy, recording group, Rename…, Move to folder, Edit people…, then Stop and discard…, Delete meeting… on every surface. The context menu of an item is the first section of its Command-K panel, never a different list.
- **R14. A key is shown only where it works.** Panels draw menu-owned keys (`shortcutIsMenuOwned`). The status bar menu draws none (round two). A SwiftUI `Menu` row draws none, because AppKit does not route a key to an unopened inline menu.

---

## 2. Proposed order, per item

Only what changes is spelled out. "Keep" means the current order already meets every rule.

### 2.1 AppKit menus

| ID | Proposed order | Rules |
| --- | --- | --- |
| N1 | About Skilled Transcriber, What's New in Skilled Transcriber, Check for Updates…, [sep], Settings… ⌘,, [sep], Services ▸, [sep], Hide Skilled Transcriber, Hide Others, Show All, [sep], Quit Skilled Transcriber. About opens the About page that already exists. Services comes from `NSApp.servicesMenu` | HIG The menu bar, R1 |
| N2 | Keep | |
| N3 | Keep | R7 (the person's order) |
| N4 | Stop Recording ⌘., [sep], Stop and Discard Recording… ⌥⌘. (round two 5.4 item 3) | R3, R4 |
| N5 | Keep | |
| N6 | [Upcoming header] events ▸, [sep], Open Skilled Transcriber, [sep], recording block per round two (Keep Recording, Stop Meeting Recording, Pause Meeting Recording, screen items), [sep], Stop and Discard Recording…, [sep]. When idle: Start Meeting Recording, Start Vidshot. Then [sep], Recent Dictations ▸, [sep], Dictation Model ▸, Cleanup Model ▸, Meeting Summary Backend ▸ (renamed from Meetings Backend to match the Settings label), [sep], Time Turner ▸, [sep], Settings…, What's New in Skilled Transcriber, Check for Updates…, [sep], Quit Skilled Transcriber | R1, R2, R6. Vidshot is a capture action, so it moves up beside Start Meeting Recording. "Quit" gains the app name like N1 |
| N6a | Record Meeting, [sep], Hide from Today | R3 (hiding removes the event from view), R13 ("Hide from Today" is the panel's wording) |
| N6b | Keep (newest first) | R7 |
| N6c | [On This Mac] models A to Z, [sep], [OpenAI] models A to Z, [sep], [OpenRouter] models A to Z, [sep], Configure in Settings…. `state = .on` replaces the `"✓ "` prefix | R7, R9, R10, R11 |
| N6d | Turn Off Cleanup moves last and apart: [On This Mac] models A to Z, [sep], [Hosted] providers A to Z ▸, [sep], Cleanup Settings…, [sep], Turn Off Cleanup. Turned off: Turn On Cleanup, [sep], Cleanup Settings… | R2 (choosing a model is the frequent act), R3 by analogy, R7 |
| N6e | Local backends first, then the rest A to Z, with `state = .on` | R7, R8, R11 |
| N6f | Pause Capture, Exclude “App”, [sep], Time Turner Settings…, [sep], Turn Off Time Turner | R2, R3 by analogy: turning a feature off sits apart from Pause |
| N7 | Join alternatives, [sep], [Record As] header through `sectionHeader`, capture modes | R6, R10 |

### 2.2 Pop-up buttons

| ID | Proposed order | Rules |
| --- | --- | --- |
| U1 | The definition order, with three checks added to the settings definition test: Off or Automatic first, scales ascending, peer lists A to Z. The disabled current-value row stays first | R7, R8 |
| U2 to U4 | Keep | |

### 2.3 Chips and SwiftUI menus

| ID | Proposed order | Rules |
| --- | --- | --- |
| C1 | All meetings, folders in tree order, [sep], [Activity] …, [sep], [Sources] … (when shown), [sep], [Group By] Date, Folder, [sep], Show people. What to show comes before how to arrange it. "Group by Date" rows drop the repeated prefix under their header | R1, R2, R10 |
| C2 | [Show], [Tag], [Threshold], [Sort], [sep], Clear filters. Tag moves up: it is the filter people reach for | R2, R9 |
| C3 | Keep. Chosen mark through a `Picker` | R11 |
| C4 | Keep | R8 |
| C5 | Keep | R8 |
| C6 | All apps, [sep], apps A to Z | R7, R8 |
| C7 | Keep (the AGENTS.md pane order) | R7 |
| C8 | Keep (ascending rates). Chosen mark through a `Picker` | R7, R11 |
| M1 | Keep. The trailing check becomes the leading system mark through a `Picker` | R11 |
| M2 | Keep | R7 |
| M3 | Keep | R7 |
| M4 | Keep. Picker mark | R11 |
| M5 | [Open Apps] running apps A to Z, [sep], Choose from Applications…. Switch to `.borderlessButton` like every other inline menu | R7, R9 |
| M6 | Attach files…, @ Attach a meeting…, Choose meetings…, [sep], Prepare a question ▸, Skills ▸ (no ellipsis on rows that open submenus) | R1, R5 |
| M7 | Skills A to Z, [sep], New skill…, Import SKILL.md… | R7, R9 |
| M8 | Copy edited draft, [sep], Export answer…, Export edited draft… | R1 |
| M9 | Providers, local first then A to Z, [sep], Connect a provider…. System mark | R7, R9, R11 |
| M10 | Keep, a single destructive row | |
| M11 | Check for updates, Versions ▸, [sep], Generate again… | Keep |
| M12 | Every 12 hours, Every 24 hours, [sep], Off | Keep, Off ends a reminder so it sits apart |
| M13 | [Starters] …, [sep], [Your Templates] … in the person's order | R7, R10 |
| M14 | Keep | |
| M15 | Choose from Contacts…, Enter a name…, [sep], Create new contact… (sentence case) | R2, R6 |
| M16 | Use “Name”, [sep], Add as new person | R2 |
| M17 | Remove the menu (dead code) | Section 9 of the inventory |
| M18 | Keep (transcript order is the person's context) | R7 |
| M19 | Keep | |
| M20 | All speakers, [sep], speakers in first-appearance order | R8 |
| M21 | Keep | |
| M22 | Auto, [sep], [Built-in templates] …, [Your templates] …, [sep], Manage templates… (sentence case headers) | R6, R8, R9 |
| M23 | Models A to Z, [sep], Download a model… when none | R7 |
| M24 | Keep | |
| M25, M26 | Replace both with the Command-K panel button the wide page already has, so the narrow layout shows the same list (R13). If kept: sentence case and P2's order | R6, R13 |
| K1, K9 | Keep (catalog order is size order) | R7 |
| K2 to K8 | Keep (Automatic, then A to Z) | R7, R8 |
| K10 | All apps, [sep], apps A to Z | R7, R8 |
| K11 | Choose a folder, folders in tree order as paths | R7, R13 |
| K12, K13 | Keep (newest first) | R7 |

### 2.4 Command-K panels and context menus

| ID | Proposed order | Rules |
| --- | --- | --- |
| P1 | [Title] Open ↵, Copy notes ⇧⌘C. [Recording] Stop recording ⌘., Pause recording, capture mode ⌘L. [Organize] Rename… ⌘R, Move to folder ▸ ⇧⌘M, Edit people… ⇧⌘P. [Delete] Stop and discard… ⌥⌘., Delete meeting… ⌃X. Then [View], [Meetings] unchanged | Round two 5.4, R5 (Move to folder loses its ellipsis), R13 (Edit people joins) |
| P1e | [Title] Join ↵, other join actions, capture mode, [sep], Add to meetings, Add to folder ▸, [sep], Hide from Today | R1, R3 |
| P2 | Round two 5.4 order, with Rename…, Move to folder ▸, Edit people…, Show recording in Finder in Organize, and "Export ▸", "Regenerate with ▸", "Change template ▸", "Re-transcribe ▸" without ellipsis | R5 |
| P3 | [Word] Edit word, Edit tags…, Set threshold ▸, Duplicate, Select, [Delete] Delete word…. [Dictionary] Add word, Show ▸, Tag ▸, Threshold ▸, Sort ▸, Select all shown words, Clear filters, [sep], Import dictionary…, Export dictionary…, Turn suggestions on or off | R2, R3, R5 |
| P4 | Keep row order (it already ends on Delete). Screen: Record voice note, Ask about dictations, Date range ▸, Open insights, App formatting… | R2 |
| P5 | Keep. "Copy CUA Trace" becomes "Copy CUA trace" | R6 |
| P6 | Keep. Delete chat… in its own last group | R3 |
| P7 | Keep, Delete last in its own group | R3 |
| P8 | [Person] Name voice, Rename…, Play sample, Merge with ▸, Open a meeting ▸, [Delete] Delete a sample ▸, Forget voice…. [People] Ask about meetings, Review older meetings…, Voice settings and calibration…, [sep], Forget all voices… | R2, R3, R5 |
| P9 | Keep. Reset all to defaults moves to the end of its section | R3 by analogy |
| P10 | [Template] Save or Duplicate to edit, Set as default, Duplicate, Move up, Move down, [Delete] Delete… | R3, R5 |
| P11 | [Title] Open ↵, Copy text, Show more meetings, Back to results. [Search] Search in ▸, Date range ▸, Filter by app… | R2, R5 |
| X1, X2, X3 | The first section of P1, P1e or P2, as R13 requires. X3 keeps every P2 section | R13 |
| X4, X5, X6, X17, X19 | Keep | |
| X7, X12, X15, X16, X20, X21 | The first section of P3, P6, P7, P8, P9, P4 or P5 | R13 |
| X8 | Move up, Move down, [sep], Reset sidebar order | R1 |
| X9 | New subfolder, Rename, Move to top level, [sep], Delete folder… (sentence case, ellipsis because it confirms) | R5, R6 |
| X10 | Rename, [sep], Delete chat… | R3, R5, R13 (P6 already says Delete chat…) |
| X11 | Edit…, Duplicate… | R2 |
| X13 | Edit, Duplicate, Move up, Move down, [sep], Delete… | R5 |
| X14 | Edit, [sep], Delete… | R3, R5 |
| X18 | P11 sections | R13 |

### 2.5 Other custom pickers

| ID | Proposed order |
| --- | --- |
| Q1, Q2 and the P1, P2 folder pages | One list: Unfiled, [sep], folders in tree order as paths, [sep], New folder…. A click on the current folder does nothing. Q1 and Q2 render through the panel's row (see the component file) |
| Q3 | Unknown current model first, then models A to Z, chosen row marked on the left |
| Q4 to Q7 | Keep the order. Rows take the menu row spec |
