# Round four: Menu panel v2

> Proposed design-system update for `app/design-system/`. Design only: no app source was changed. It extends the Menu panel of [`../round-3/design-system-menu.md`](../round-3/design-system-menu.md) section 2, which stays valid unless a row below replaces it. IDs refer to [`../round-3/inventory.md`](../round-3/inventory.md). The row-by-row conversion is in [`conversion-map.md`](./conversion-map.md) and the build plan in [`../decision.md`](../decision.md) section 7. Values are existing `TranscriberTheme` roles or `TranscriberListMetrics` numbers unless marked **new**.

---

## 1. The rule and why v2 exists

The operator, verbatim: "regarding dropdowns, make sure we dont use any native swift components anywhere and only use our custom design system components".

This reverses round three's "native stays native" (section 1 item 3 of the round-three component file). Every dropdown, picker, pop-up button, pull-down, context menu and the status bar menu becomes the Menu panel. Round three kept the native ones because they did things the panel did not: submenus that open beside the menu, type-to-select, full keyboard tracking, VoiceOver menu roles, the system checkmark column, a closed control that shows its value, and a status item menu that opens over any app. v2 adds each of those to the panel, so the conversion loses none of them.

The README sentence "Native switches, pickers and menus keep system rendering" (`app/design-system/README.md:359`) becomes "Native switches keep system rendering. Every menu, pop-up button, pull-down and picker list is the Menu panel." Switches are not dropdowns and stay native.

---

## 2. Exceptions: what stays native

Only the system can draw these. Each one names its technical reason.

| ID | Surface | Why it cannot be custom |
| --- | --- | --- |
| E1 | **The menu bar's own menus: App, Edit, View, Meeting and Window** (N1 to N5), with the items macOS inserts into them (Services, AutoFill, Start Dictation, Emoji and Symbols, the window list) | The menu bar is drawn and tracked by the system for every app. An app hands it an `NSMenu` through `NSApp.mainMenu` and cannot replace the menu chrome, highlight or tracking. Round three's N1 to N5 order and copy fixes still apply |
| E2 | The text context menu on selectable or editable text (`NSTextView`, `NSTextField` and the SwiftUI fields built on them) | The system fills it per selection with spelling, grammar, Writing Tools, Look Up, Translate, Services, Share and AutoFill. Several of these have no public API to list or run from another view. The app already yields here on purpose (`item-context-menu.swift:226`, "A right click on selectable text keeps the system menu") |
| E3 | Controls inside system panels: the save and open panels (Where pop-up, Tags, file type list) and `NSAlert` | The panel belongs to the system and, in a sandboxed build, runs out of process. The app can only add an accessory view. The one app pop-up inside a save panel (U4) is removed rather than kept, see `conversion-map.md` |
| E4 | System pickers whose rows the app does not own: the share picker (`NSSharingServicePicker`, `insights-share-view.swift:463`) and the contact picker (`CNContactPicker`, `meeting-contact-picker.swift:52`) | Their rows come from the system and its extensions. The call that lists share services yourself, `NSSharingService.sharingServices(forItems:)`, is deprecated since macOS 13 |
| E5 | Date entry: the `DatePicker` fields (`meeting-chat-scope-picker.swift:71-72`, `time-turner-view.swift:402`, `:556`) and the graphical calendar (`time-turner-page.swift:121`) | **Proposed exception, the operator to confirm.** A date field is an entry control, not a list of choices. A custom one would rebuild locale calendars, the first weekday, era handling and VoiceOver's date grid. The popover that hosts the graphical calendar (`time-turner-page.swift:116`) does move to the Menu panel surface |
| E6 | The Dock icon menu | The system draws it. The app adds no items today (`rg applicationDockMenu` finds nothing), so nothing converts |

The status item **button** in the menu bar is also the system's. Only what opens from it becomes custom (section 9).

---

## 3. Anatomy, unchanged from round three

Surface, width, filter field, row height, icon slot, title, selection plate, key cap, destructive and disabled ink, section header and separator keep the values in round three's section 2. Two round-three changes are confirmed: the chosen check in `accentText` (Mist `#E6E6E6`), and the submenu chevron shown beside the key cap.

### 3.1 Variants

| Variant | Filter field | Width | Opened by | Host |
| --- | --- | --- | --- | --- |
| Command-K | Yes | 330 | ⌘K, the Actions button | In-window layer, as today |
| Context | Yes, collapsed until the first typed character (section 6) | 330 | Secondary click, Control-click, ⇧F10, the context-menu key, VoiceOver Show menu | **New** floating host (section 8) |
| List | No | Fits content, 220 minimum, 330 maximum, never narrower than its trigger | A pop-up button, a pull-down, a chip, the status item | **New** floating host |
| List with field | Yes, the field also creates (for example "Create tag “Name”") | 260 | The speaker and tag pickers (Q4 to Q7), chat history | **New** floating host |

### 3.2 The mark column (**new**)

Round three put the chosen check into the icon slot, which drops the row's icon (inconsistency 1, C1 loses its folder icon). v2 adds a **mark column** in front of the icon slot, as the native menu has one.

| Part | Value |
| --- | --- |
| Width | 14, gap 6 to the icon slot. Shown on every row of a panel as soon as one row in it can carry a mark, so titles stay aligned |
| On | `checkmark` 10 semibold in `accentText` |
| Mixed | `minus` 10 semibold in `accentText` |
| Off | Empty |
| Rows without a mark in a marked panel | Empty column, title aligned with the rest |

Icons in the icon slot stay as packet 095 sets them.

---

## 4. Checkmark and radio groups (**new**)

The row model gains a `TranscriberActionMark` and a group kind. Today the chosen row sets `transcriberChosenValue` and swaps its symbol (`TranscriberActionPanel`, `list-components.swift:809` onward).

| Kind | Behaviour | Mark | Closes on choose |
| --- | --- | --- | --- |
| Radio group | Exactly one row on per group. A group is a section, or the rows between two separators | Check on the chosen row | Yes |
| Checkbox row | Independent on or off | Check when on | Yes by default. A section may set `staysOpen` for filter sets the person toggles in a run (C2 Show filters, the recap sources) |
| Mixed | A checkbox standing for a partly on set (marked words with mixed tags) | Dash | Yes |

Rules:

1. A radio group always sits under a header or between separators, so the person sees the set (R10).
2. The neutral choice leads the group (R8).
3. A disabled current value that is not a choice (U1's custom value) shows as the first row of its group, dimmed, with the check, as `FixedWidthPopUp` does today.
4. Selection reports an **index or an id, never a title**. `FixedWidthPopUp` already reports an index to avoid label collisions (`settings-view.swift:4089`), and the trigger keeps that contract.

---

## 5. Submenus: drill-in, not cascading

**Decision: drill-in pages.** A row with children opens a page that replaces the list in the same panel, with a back row on top.

Why drill-in:

1. **The panel already does it.** `TranscriberActionPanelState` has pages, `back()` and a page title (`list-components.swift:731`, `:742`, `:795`), and all 11 Command-K panels use them. One behaviour everywhere is R13 applied to the component.
2. **One window, one focus, one list for VoiceOver.** A cascade needs a second floating window per level, focus moving between windows, and a pointer-intent triangle so a diagonal move does not close the child. Every extra window is one more thing to close on a space change or a display change (section 9).
3. **The status panel sits at the screen edge.** A status item near the right edge would make each cascade flip left over its parent. Drill-in never leaves the panel's frame.
4. **The filter already searches across pages** (`TranscriberActionPanelLogic`), so a cascade would have to be flattened for search anyway.

What drill-in costs: a submenu's rows no longer show beside the parent, so choosing a Dictation model takes a click on "Dictation model" first. The parent row shows the current value on its right (section 7.3), so the person reads the state without opening the page, which is what the cascade's hover gave.

| Part | Value |
| --- | --- |
| Back row | 28 high, `chevron.left` 10 semibold in `textTertiary`, then the page title in `metadata` `textSecondary`. Clicking it, ←, or Escape goes back one page |
| Open a page | Click, Return, Space or → on a row with children |
| Hover | Never opens a page. No hover timers |
| Panel height | Animates to the page's height over 120 ms, top edge fixed. With Reduce Motion it jumps |
| Width | The page keeps the parent's width, so the panel never jumps sideways |
| Depth | Two levels at most (Cleanup model, then a provider). A third level is a design error |

---

## 6. Type-to-select (**new**)

| Variant | What typing does |
| --- | --- |
| Command-K, list with field | Goes into the filter field, as today |
| Context | The first printable character reveals the filter field with that character in it, so the list narrows. Without typing, the panel shows no field, so a context menu looks like a menu |
| List (pop-up, pull-down, chip, status) | **Type-to-select.** Characters typed within 1 second of each other form a prefix. The highlight moves to the first enabled row whose title starts with it, case and diacritic insensitive, searching from the current row and wrapping. A pause resets the prefix. Space with an empty prefix activates the row, as in `NSMenu` |

Matching uses the visible title only, never a hidden keyword, so the result is predictable.

---

## 7. Triggers (**new**)

### 7.1 Pop-up button: the closed control shows the current value

Replaces `FixedWidthPopUp` (U1 to U3) and every `Picker` in menu style (K1 to K14). Name: **`TranscriberPopUpButton`**.

| Part | Value |
| --- | --- |
| Size | 28 high, width from the widest choice like `FixedWidthPopUp`, or the caller's fixed width |
| Fill and edge | `surfacePrimary` `#201C19`, 1 point `listBorder` `#2F3031`, corner 7, the 7 percent top highlight |
| Title | The current value, Inter 13 regular, `textPrimary`, tail truncation, padding 10 |
| Indicator | `chevron.up.chevron.down` 9 semibold, `textTertiary`, trailing, padding 8 |
| Hover | `backgroundHover` `#1C1916` |
| Pressed and open | `surfaceSelected` `#26221F` plate, the indicator in `textSecondary` |
| Keyboard focus | The selection plate, as `mapping.md` line 122 says a focused button keeps its own plate |
| Disabled | Title and indicator `textTertiary`, no hover |
| Opens | The List variant, placed so the **chosen row sits over the trigger** and its title lines up with the trigger's title, as `NSPopUpButton` does. If that pushes the panel off the screen, it shifts and scrolls to keep the chosen row visible |
| Keys | Space, Return, ↓ or ↑ open it. While closed, ↑ and ↓ do **not** change the value, as with the native control |

### 7.2 Pull-down button: the closed control shows its action or filter

Replaces SwiftUI `Menu` (C1 to C8, M1 to M22) and `NSMenu` popped from a button (N7). Name: **`TranscriberMenuButton`**, with the round-three `transcriberMenuButton(sections:)` modifier for any custom label.

| Part | Value |
| --- | --- |
| Label | The caller's label. Chips keep `transcriberScopeChip()` |
| Indicator | `chevron.down` 8 semibold, `textTertiary`, when the label has no own glyph |
| Opens | The List variant below the trigger, left edges aligned, 4 points gap. Above it when there is no room below |
| Keys | Space, Return or ↓ open it |

### 7.3 Value on a row

A row that opens a choice page (Dictation model, Playback speed) shows the current value on its right in `textTertiary`, before the chevron. When the row is too narrow, the value truncates first and the title stays whole.

---

## 8. One floating host (**new**)

Today the context menu is a SwiftUI layer inside the window (`TranscriberItemContextMenuLayer`, `item-context-menu.swift:590`). It is clipped by the window, so a menu near the window edge can never extend past it as a native menu does. A pop-up button near the bottom of the settings window, which packet 093 makes a separate smaller window, would be cut off.

v2 adds **`TranscriberMenuPanelWindow`**, one borderless `NSPanel` that hosts every List and Context panel.

| Property | Value |
| --- | --- |
| Style | `.borderless`, `.nonactivatingPanel`, transparent background, the panel draws its own surface and shadow |
| Level | `.popUpMenu` |
| Parent | A child window of the trigger's window, so it moves with it and closes with it. The status panel has no parent (section 9) |
| Key | `canBecomeKey` is true, so it takes the keyboard without activating the app |
| Placement | In screen coordinates, clamped to the `visibleFrame` of the trigger's screen with 8 points margin, flipped above or left when it does not fit |
| Closes on | Choosing a leaf row, Escape on the root page, a click outside (local and global mouse monitors), the parent window resigning key, moving, resizing or starting a sheet (the observer at `item-context-menu.swift:507` already lists these), a space change, a screen change, and the app hiding |
| After close | Focus returns to the trigger, or to the item for a context menu |
| One at a time | Opening a panel closes any other, through `TranscriberContextMenuCoordinator.closeAll()` |

Command-K stays in-window: it is centred on the content and never meets an edge.

---

## 9. The status bar panel (**new**)

`statusItem.menu = menu` (`status-bar-controller.swift:127`) is removed. The status item button opens a `TranscriberMenuPanelWindow` with the status sections instead. The rows and order are round three's N6 (ordering 2.1), with the submenus as pages.

| Concern | Behaviour |
| --- | --- |
| Opening | `button.action` toggles the panel on mouse down, as a menu opens on press. `button.highlight(true)` while open, so the status item looks pressed like a native one |
| Placement | Top edge 4 points under the menu bar (`button.window.frame.minY`), left edge aligned with the button's left minus the panel padding, clamped into the screen's `visibleFrame` |
| Multiple displays | With separate Spaces per display, the status item shows on each display's menu bar. The panel opens on the screen of the button that was clicked (`button.window?.screen`), measured at each open, never cached |
| Full-screen spaces | `collectionBehavior` `[.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]`, so it shows over a full-screen app and never appears in Mission Control or ⌘\` |
| Focus | The panel becomes key without activating the app, so the front app keeps its menu bar and its window stays key underneath, as with a native status menu. The keyboard works at once. A row that opens a window (Open Skilled Transcriber, Settings…) activates the app after the panel closes |
| Closing | A second click on the button, Escape on the root page, a click anywhere outside (a global monitor sees clicks in other apps and on other status items), choosing a leaf row, a space change (`NSWorkspace.activeSpaceDidChangeNotification`), a screen change (`NSApplication.didChangeScreenParametersNotification`), sleep, and the menu bar hiding in a full-screen space |
| Content | Built when it opens, as `menuNeedsUpdate` does now (`status-bar-controller.swift:72`), and refreshed while open when the recording state changes, so Stop never shows for a finished recording |
| Turning cleanup on | Today AppKit closes the menu and the code pops the Cleanup model menu again (`status-bar-controller.swift:420-426`). With the panel, "Turn on cleanup" stays open and moves to the Cleanup model page |
| Keys | No key caps in the status panel (R14, round two), but the arrows, type-to-select, Return, Space, ← and → work |
| VoiceOver | The status item button keeps its label. Opening posts the menu-opened notification and moves the VoiceOver cursor to the first row |

---

## 10. Full keyboard navigation (**new** where marked)

| Key | Action |
| --- | --- |
| ↑ ↓ | Move the highlight, skipping disabled rows, headers and separators. Wraps at the ends (**new**, `NSMenu` wraps) |
| ⌥↑ ⌥↓, Home, End | First or last enabled row (**new**) |
| Page Up, Page Down | One visible page of rows (**new**) |
| Return, Enter, Space | Run the row, open its page, or flip its mark. Space types into a field when one has focus |
| → | Open the highlighted row's page (**new**) |
| ← | Back one page. On the root page it does nothing (**new**) |
| Escape, ⌘. | Back one page, or close on the root page |
| Tab | Ignored, as in `NSMenu`, so focus never leaves an open menu |
| A key equivalent shown on a row | Runs that row while the panel is open (R14, as today through `TranscriberActionPanelLogic.action(for:in:)`) |
| Typing | Section 6 |

The pointer and the keyboard share one highlight. Moving the mouse over a row highlights it, a key press after that starts from it.

---

## 11. VoiceOver and accessibility (**new**)

SwiftUI has no menu role. The host therefore exposes the panel through AppKit accessibility on `TranscriberMenuPanelWindow`'s content view, one `NSAccessibilityElement` per row, so VoiceOver meets a real menu.

| Element | Role | Value and attributes |
| --- | --- | --- |
| Panel | `menu` | Label: the menu's title or the item's name. Child count read on open |
| Row | `menuItem` | Title. `menuItemMarkChar` "✓" for on, "–" for mixed. Enabled state. The shortcut through `menuItemCmdChar` and modifiers when it has one |
| Row with a page | `menuItem` with a submenu child, so VoiceOver says "submenu" |
| Section header | `staticText`, not focusable |
| Back row | `menuItem` labelled "Back to" and the parent title |
| Pop-up button | `popUpButton`, value the current choice |
| Pull-down button | `menuButton` |
| Notifications | Menu opened on show, menu closed on close, focused element changed as the highlight moves |
| Actions | `press` on rows, `showMenu` on triggers and on every item with a context menu (replacing the current "Show actions" custom action, `item-context-menu.swift:702`) |

Reduce Motion drops the page animation. Increase Contrast swaps the `listBorder` edge for `strong` and keeps the selection plate. Full Keyboard Access reaches every trigger by Tab.

---

## 12. Right-click context menus

| Part | v2 |
| --- | --- |
| Opens on | Secondary click, Control-click, ⇧F10, the context-menu key, VoiceOver Show menu |
| Placement | Top-left corner at the pointer, as native context menus do. **Change:** today it anchors at the item's leading edge with the pointer's x (`TranscriberContextMenuLayout.place`, `item-context-menu.swift:41`). Keyboard opening keeps the leading-edge anchor, since there is no pointer |
| Overflow | Flips up or left past the window edge, through the floating host (section 8) |
| The item | Keeps a 1 point Mist outline while its menu is open, so the person sees what the menu acts on, as Finder does |
| First section header | Names the item, later sections keep separators and drop headers (kept from round three) |
| Text | Selectable and editable text keeps the system menu (exception E2) |

---

## 13. States drawn on the component sheet

Frame [`05-menu-panel-v2-sheet.png`](./05-menu-panel-v2-sheet.png) shows: the pop-up button in its five states, the pull-down button, a radio group with the mark column, a checkbox group with a mixed row, a drill-in page with its back row, a context panel with the field revealed, the value-on-a-row pattern, the keyboard table and the accessibility tree. Type-to-select is shown in frame [`04-radio-picker.png`](./04-radio-picker.png). Nothing is drawn for the typed prefix, as in a native menu.

---

## 14. Proposed design-system edits

These extend round three's list.

1. `README.md:359`: the sentence in section 1. A **Menus** subsection gives the exceptions of section 2, the variants and triggers, and points to this spec.
2. `design-system.html`, 06 Component Library: entries for Menu panel, Pop-up button and Pull-down button, with the specimens of this round's sheet.
3. `design-system.html`, 08 Status Bar Menu: becomes "Status bar panel", rewritten from the new sections after the build.
4. `styles/mapping.md`, section 6 Depth: the shadow row as round three proposed, now covering the floating host.
5. A new reference render for each trigger in `app/assets/screenshots/components/dark/`.
