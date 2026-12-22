# Round four: every inventory row, its replacement and its commit

> Maps each of the 100 rows of [`../round-3/inventory.md`](../round-3/inventory.md) to its custom replacement under the operator's rule, keeps its order from [`../round-3/ordering.md`](../round-3/ordering.md) and names the Step B commit that lands it. Components are specified in [`menu-panel-v2.md`](./menu-panel-v2.md). Commits B1 to B15 are in [`../decision.md`](../decision.md) section 7. Design only.

Replacement names used below:

- **Status panel**: the status item's `TranscriberMenuPanelWindow` (v2 section 9).
- **Pop-up**: `TranscriberPopUpButton` opening the List variant (v2 section 7.1).
- **Pull-down**: `TranscriberMenuButton` opening the List variant (v2 section 7.2). A chip keeps `transcriberScopeChip()` as its label.
- **Context**: the Context variant in the floating host, opened at the pointer (v2 section 12).
- **List with field**: the List variant whose field filters and creates (v2 section 3.1).

"Order" points to the round-three row in `ordering.md` that the conversion applies in the same commit. "Kept" means round three kept the order.

---

## 1. Counts by kind

| Kind (inventory) | Rows | Converted to the Menu panel | Removed | Stays native | Already custom, v2 update |
| --- | --- | --- | --- | --- | --- |
| Menu bar `NSMenu` (N1 to N5) | 5 | 0 | 0 | 5 (exception E1) | 0 |
| Status bar `NSMenu` (N6 with N6a to N6f) | 1 | 1 | 0 | 0 | 0 |
| `NSMenu` popped from a button (N7) | 1 | 1 | 0 | 0 | 0 |
| `NSPopUpButton` hosts (U1 to U4) | 4 | 3 | 1 (U4) | 0 | 0 |
| SwiftUI `Menu`, scope chips (C1 to C8, C6 twice) | 9 | 9 | 0 | 0 | 0 |
| SwiftUI `Menu`, inline (M1 to M26) | 26 | 21 | 5 (M17, M23 to M26) | 0 | 0 |
| SwiftUI `Picker` in menu style (K1 to K14) | 14 | 14 | 0 | 0 | 0 |
| `TranscriberActionPanel`, Command-K (P1 to P11) | 11 | 0 | 0 | 0 | 11 |
| `TranscriberActionPanel`, context (X1 to X21) | 21 | 0 | 0 | 0 | 21 |
| Other custom pickers in a native popover (Q1 to Q8) | 8 | 8 (host and rows) | 0 | 0 | 0 |
| **Total** | **100** | **57** | **6** | **5** | **32** |

Native dropdowns converted: 49 (1 + 1 + 3 + 9 + 21 + 14). The Q rows are counted as converted because their host, SwiftUI `.popover`, is a native `NSPopover` with the system arrow and material. U1 alone covers about 29 named settings.

Two more dropdowns were found in round four that the inventory missed (section 8). With them, 59 surfaces convert.

---

## 2. AppKit menus

| ID | Replacement | Order | Commit |
| --- | --- | --- | --- |
| N1 App menu | **Stays native (E1).** About and Services added, Settings in its own group | `ordering.md` 2.1 N1 | B5 |
| N2 Edit menu | **Stays native (E1)** | Kept | none |
| N3 View menu | **Stays native (E1)** | Kept | none |
| N4 Meeting menu | **Stays native (E1).** The separator and "Stop and Discard Recording…" ⌥⌘. land in Step A | Round two 5.4 item 3 | Step A |
| N5 Window menu | **Stays native (E1)** | Kept | none |
| N6 Status bar menu | Status panel, root page. The recording block of Step A carries over unchanged | 2.1 N6 | B4 |
| N6a Upcoming event | Status panel page per event: Record meeting, separator, Hide from Today | 2.1 N6a | B4 |
| N6b Recent dictations | Status panel page, newest first, a dimmed "No dictations yet" row when empty | Kept | B4 |
| N6c Dictation model | Status panel page, radio group per provider under headers, mark column replaces the "✓ " prefix, closing "Configure in Settings…" | 2.1 N6c | B4 |
| N6d Cleanup model | Status panel page, provider rows drill in one more level. "Turn off cleanup" last and apart. Turning it on stays in the panel and moves to this page (v2 section 9) | 2.1 N6d | B4 |
| N6e Meeting summary backend | Status panel page, radio group | 2.1 N6e | B4 |
| N6f Time Turner | Status panel page | 2.1 N6f | B4 |
| N7 Notification card chevron | Pull-down from the chevron, List variant, "Record as" through a real section header, capture modes as a radio group | 2.1 N7 | B6 |

Casing in the status panel: round three's R6 gave the status menu title case because it sat among system menus. As a custom panel it is the app's own surface, so it takes **sentence case** like every other Menu panel ("Stop meeting recording", "Stop and discard recording…"). The menu bar menus N1 to N5 keep title case.

---

## 3. Pop-up buttons

| ID | Replacement | Order | Commit |
| --- | --- | --- | --- |
| U1 `TranscriberSettingControl` settings (about 29) | Pop-up. Index-based selection kept. The disabled current custom value stays the first row | 2.2 U1 and the settings definition test | B7 |
| U2 Paste shortcut | Pop-up | Kept | B7 |
| U3 Onboarding | Pop-up | Kept | B7 |
| U4 Export format in the save panel | **Removed.** The format is chosen on the Export page of the meeting panel (Export ▸ PDF, Markdown) before the save panel opens, and `ExportFormatAccessory` (`meeting-exporter.swift:475`) is deleted. A pop-up cannot float over a system save panel (E3) | Kept | B8 |

---

## 4. Scope chips

All become a pull-down with the chip label. Radio groups take the mark column, so icons stay.

| ID | Order | Commit |
| --- | --- | --- |
| C1 Meetings scope | 2.3 C1, groups as radio groups | B9 |
| C2 Dictionary scope | 2.3 C2. Show filters as a `staysOpen` checkbox section | B9 |
| C3 Models category | 2.3 C3 | B9 |
| C4 People scope | Kept | B9 |
| C5 Global search scope | Kept | B9 |
| C6 App filter, two variants | 2.3 C6 | B9 |
| C7 Settings section menu (narrow) | Kept. If 093's settings window drops the narrow layout, this row goes with it | B9 |
| C8 Playback speed | Kept, radio group | B9 |

---

## 5. Inline menus

| ID | Replacement | Order | Commit |
| --- | --- | --- | --- |
| M1 Activity date range | Pull-down, radio group (the trailing check goes) | 2.3 M1 | B10 |
| M2 Dictations date filter | Pull-down, radio group | Kept | B10 |
| M3 Set threshold (bulk) | Pull-down | Kept | B10 |
| M4 Models row chips | Pull-down, radio group | 2.3 M4 | B10 |
| M5 Cotypist Add app | Pull-down with a list with field (running apps can be many) | 2.3 M5 | B10 |
| M6 Chat composer plus | Pull-down, two pages (Prepare a question, Skills) | 2.3 M6 | B10 |
| M7 Chat skills | **Packet 092 replaces this menu with a custom popover.** B10 moves that popover's host to the floating host if it lands on `.popover` | 2.3 M7 | B10, after 092 |
| M8 Chat answer export | Pull-down | 2.3 M8 | B10 |
| M9 Chat model provider | **Packet 091 replaces the picker.** As M7 | 2.3 M9 | B10, after 091 |
| M10 Time Turner chunk | Pull-down, one destructive row | Kept | B10 |
| M11 Recap options | Pull-down with the Versions page | Kept | B10 |
| M12 Todo reminder | Pull-down, radio group | Kept | B10 |
| M13 Start from a starter | Pull-down | 2.3 M13 | B10 |
| M14 Insert placeholder | Pull-down | Kept | B10 |
| M15 Add person | Pull-down | 2.3 M15 | B10 |
| M16 Suggestion Add | Pull-down | 2.3 M16 | B10 |
| M17 More recording actions | **Removed in Step A** (dead code) | n/a | Step A |
| M18 Assign to… | Pull-down, list with field when over 8 speakers | Kept | B10 |
| M19 Join alternatives (now overlay) | Pull-down. The overlay is its own panel, so the menu is a child of it | Kept | B10 |
| M20 Transcript find speaker | Pull-down, radio group | 2.3 M20 | B10 |
| M21 Format notes | Pull-down. Key caps for the editor keys it answers (⌘B), since they work while the editor has focus (R14) | Kept | B10 |
| M22 Template: X | Pull-down, radio group, Manage templates… last | 2.3 M22 | B10 |
| M23 to M26 Narrow header menus | **Removed**, replaced by the Command-K button (round three) | 2.3 M25, M26 | B13 |

---

## 6. Pickers in menu style

All become a pop-up showing the current value.

| ID | Order | Commit |
| --- | --- | --- |
| K1 Variant, K9 Precision | Kept | B11 |
| K2 to K8 Language (seven models) | Kept (Automatic, then A to Z). Type-to-select matters most here: about 100 languages | B11 |
| K10 Time Turner search app | 2.3 K10 | B11 |
| K11 Chat scope folder | 2.3 K11, from the shared `folderSections` | B11 |
| K12 Vidshot capture, K13 Meeting media recording | Kept | B11 |
| K14 Notch preview state | Kept. A preview tool, converted anyway so the guard test needs no exception | B11 |

---

## 7. Command-K panels, context menus and the other custom pickers

| ID | Change in v2 | Order | Commit |
| --- | --- | --- | --- |
| P1 to P11 | Stay in-window. Gain the mark column, value on a row, the back row, the new keys and the menu roles from B1. Copy and order of round three | 2.4 | B1 (component), B14 (copy and order) |
| X1 to X21 | Move to the floating host, open at the pointer, outline the item, `showMenu` action. Sections unchanged, so R13 still holds | 2.4 | B3 |
| Q1, Q2 Folder popovers | One pull-down from the pill and the row button, built from `folderSections` | 2.5 | B12 |
| Q3 Chat model list | Owned by packet 091. B12 moves its host if 091 lands on `.popover` | 2.5 | B12, after 091 |
| Q4 Speaker picker | List with field | Kept | B12 |
| Q5 to Q7 Tag popovers | List with field, "Create tag “Name”" as the last row | Kept | B12 |
| Q8 Template icon picker | The host moves to the Menu panel surface with a grid body. The icons inside belong to packet 095 | n/a | B12 |

---

## 8. Found in round four, not in the inventory

| ID | Surface | Where | Replacement | Commit |
| --- | --- | --- | --- | --- |
| Z1 | Chat history list in the compact chat | `meeting-chat-view.swift:309`, a `.popover` of 280 by 340 | List with field, newest first | B12 |
| Z2 | Recap sources | `time-turner-recap-view.swift:190`, a `.popover` of source settings | Pull-down with a `staysOpen` checkbox section | B12 |

Other `.popover` uses are content, not choice lists, and are outside the rule: citation (`meeting-chat-view.swift:182`), recording details (`meeting-detail-view.swift:1287`), insights hover (`insights-view.swift:932`), the people editor (`meeting-participants-view.swift:72`, `:259`), the recap schedule settings (`time-turner-recap-view.swift:183`) and Time Turner search (`time-turner-view.swift:412`). The calendar popover (`time-turner-page.swift:116`) moves to the Menu panel surface with E5.

---

## 9. What stays native, in one list

1. The menu bar menus N1 to N5 and the items macOS inserts into them (E1).
2. The text context menu on selectable and editable text (E2).
3. Controls inside the save and open panels and `NSAlert` (E3).
4. The share picker and the contact picker (E4).
5. Date fields and the graphical calendar, pending the operator's yes (E5).
6. The Dock menu, which the app does not use (E6).
7. Switches and segmented controls, which are not dropdowns.
