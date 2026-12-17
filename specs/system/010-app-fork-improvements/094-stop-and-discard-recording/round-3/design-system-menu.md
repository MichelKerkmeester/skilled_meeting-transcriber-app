# Round three: the menu component and the inconsistencies

> Proposed addition to `app/design-system/`. Design only. IDs refer to [`inventory.md`](./inventory.md), rules to [`ordering.md`](./ordering.md). Every value below is an existing `MuesliTheme` role or `MuesliListMetrics` number unless it is marked **new**.

---

## 1. Decision

1. **The app already has one custom menu component: `MuesliActionPanel`** (`muesli-list-components.swift:809`). It serves all 11 Command-K panels and all 21 anchored context menus. The design system does not document it as a component: `README.md` describes it only in prose (Meeting people, "330pt, a 12pt radius and a deep shadow"), and `muesli-design-system.html` has no menu, panel or picker section. Round three proposes to name it **Menu panel** in the design system and give it a written spec (section 2).
2. **Every custom dropdown uses the Menu panel, or its rows.**
   - Q1 and Q2 (folder popovers): replaced by the Menu panel opened on a primary click. The anchored presenter already exists (`MuesliContextMenuCoordinator.open`, `muesli-item-context-menu.swift:353`), so this needs a small **new** `muesliMenuButton(sections:)` modifier that opens the same request from a button instead of a secondary click.
   - Q3 (`AIModelSelector`, vendored `ai-elements-swift`): stays its own view, because AGENTS.md says chat presentation reuses `ai-elements-swift`. Its rows take the Menu row spec through `aiElementsTheme`: Inter 13 medium, the selection plate, the leading chosen mark.
   - Q4 to Q7 (speaker and tag popovers): keep their popover, which also holds a field. Their list rows take the Menu row spec.
   - M25 and M26 (narrow meeting header): removed in favour of the Command-K panel the wide layout opens (R13).
3. **Native menus stay native.** That covers N1 to N7, U1 to U4, C1 to C8, M1 to M24 and K1 to K14. The design system already says so ("Native switches, pickers and menus keep system rendering", `README.md`, Control feedback), and round two showed what a custom status menu would cost. No concrete reason to replace one was found in round three: each of them either sits in the menu bar, is a pop-up button in a settings row, or is a short inline choice list where macOS behaviour (type-select, VoiceOver, keyboard tracking, the menu sliding past the window edge) matters more than the highlight colour. They take only the rules of `ordering.md` and the items in section 3.

### What the app controls on a native menu

| Controls | Cannot control |
| --- | --- |
| Titles, order, separators | Background material and vibrancy |
| Section headers (`NSMenuItem.sectionHeader`, SwiftUI `Section`) | Highlight colour: it is the person's system accent |
| Chosen and mixed state (`state`, `Picker`, `Toggle`) | Row height, padding and corner radius |
| Key equivalents on menu bar items | The font of key equivalents and of the checkmark column |
| Enabled state, tooltips, indentation | Menu shadow, width rules, scrolling arrows |
| Template images (SF Symbols) per row | Dark or light: set once for the app by `NSApp.appearance` (`muesli-controller.swift:2441-2448`) |
| `NSMenu.font` and attributed titles | |

`NSMenu.font` and attributed titles could switch native menus to Inter. Round three does not propose it: the system draws key equivalents and checkmarks in the system font beside it, so a menu would mix two families, and the status menu sits next to other apps' menus in SF.

---

## 2. Spec: Menu panel

Two variants share one row.

| Part | Command-K and context menu (exists) | List variant (**new**, no filter) |
| --- | --- | --- |
| Width | 330 (`actionPanelWidth`) | Fits content, 220 minimum, 330 maximum |
| Filter field | 34 high (`actionPanelSearchHeight`), Inter 13, placeholder "Search actions…", hairline under it | None |
| Surface | `backgroundRaised` `#181513`, corner 12, 1 point `listBorder` `#2F3031` edge, 1 point white 7 percent top highlight | Same |
| Shadow | Black 80 percent, radius 25, y 18 | Same |
| Inner padding | 6 (`actionPanelPadding`) | 6 |
| Scroll cap | 340 | 340 |

### Row

| Part | Value |
| --- | --- |
| Height | 32 (`actionPanelRowHeight`), horizontal padding 10, gap 10 |
| Icon slot | 15 wide, SF Symbol 12 medium in `textSecondary`. The slot is kept even when a row has no icon, so titles align. Icons themselves belong to packet 095 |
| Title | Inter 13 medium, `textPrimary`, one line, tail truncation |
| Highlighted row | `MuesliSelectionPlate`: `surfaceSelected` `#26221F`, corner 7, top highlight. Hover without keyboard focus: `backgroundHover` `#1C1916` |
| Key | One `MuesliKeyCap`: Inter 11 medium, `surfacePrimary` `#201C19` fill, `listBorder` edge, corner 4, 18 by 17 minimum, glyphs in macOS order ⌃⌥⇧⌘. The highlighted row shows ↵ in place of its own key |
| Submenu | `chevron.right` 10 semibold in `textTertiary`, trailing. **Change:** shown on every row that opens a page. Today a key cap hides it (Move to folder ⇧⌘M). Proposed: key cap, 6 point gap, chevron |
| Chosen | `checkmark` in the icon slot. **Change:** in `accentText` (Mist `#E6E6E6`) instead of `textSecondary`, the role `mapping.md` gives "selected-item labels and meaningful icons". `muesliChosenValue` for VoiceOver stays |
| Destructive | Title and icon in `destructiveText` `#FF6363`. Always in the last section |
| Disabled | Title, icon and key in `textTertiary` `#8C8D8D`, no plate, not focusable (R12) |

### Groups

| Part | Value |
| --- | --- |
| Section header | `metadata` (Inter 11 medium), `textTertiary`, padding 10 / 6 top / 3 bottom, 23 high. Sentence case |
| Separator | 1 point `listHairline` `#24201E`, 4 points above and below |
| Anchored menu | The first header names the item, later sections keep their separators but no header (`muesli-item-context-menu.swift:686-696`). Kept |
| Empty filter | "No matching actions", callout, `textTertiary` |

### Copy

Sentence case. `…` only when the row asks for more input (R5). No ellipsis on a row that opens a page.

### Proposed design-system edits

1. `README.md`: a **Menus** subsection under Control feedback with the decision in section 1, the R1 to R14 summary and a pointer to the row spec.
2. `muesli-design-system.html`: a "Menu panel" entry in 06 Component Library with the specimen of frame `round-3/06-menu-component.png`.
3. `styles/mapping.md`, section 6 Depth: the ledger says "No drop shadows on cards or panels: Applied", but the Menu panel draws a deep shadow on purpose. Record "floating menus and the action panel: Adapted, one shadow so a floating list separates from the page under it".
4. `muesli-design-system.html` 08 Status Bar Menu table: it lists items that no longer exist (STT Backend, Meeting Summary, Recent Meetings) and misses Dictation Model, Cleanup Model, Time Turner and Vidshot. Rewrite it from `status-bar-controller.swift` after the build.

---

## 3. Inconsistencies found

1. **Six ways to mark the chosen row.** A `"✓ "` text prefix (N6c, N6e), the native `state` column (N6d, N7), a checkmark swapped into the icon slot (C1, C5, all panels), a checkmark label on the chosen row only, which shifts its text against its neighbours (C3, C4, C8, M4), a trailing check (M1, Q1, Q2, Q3) and a leading AI check icon (M9). Fix: R11.
2. **Four highlight colours in one window.** Native and SwiftUI menus use the person's system accent. The Menu panel uses `surfaceSelected`. The folder popovers use the quiet button hover. `AIModelSelector` uses `theme.surface`. Only the custom ones can change, and section 1 aligns them.
3. **Three row heights and two type styles for list rows.** Menu panel 32 points, Inter 13 medium. Folder popovers about 28 points (6 + 6 + text), Inter 13 regular (`callout`). `AIModelSelector` 32 points, Inter 12 regular. Native menus use the system height.
4. **Casing.** Title case inside the main window: X9 "New Subfolder", "Move to Top Level", P5 "Copy CUA Trace", M15 "Create New Contact…", M22 "Built-in Templates", "Custom Templates", M25 "Export Full Meeting", M26 "Show Recording", "Delete Meeting", Q1 "New Folder...". Sentence case in a title-case menu: N6 "Keep recording" (round two).
5. **Ellipsis.**
   - Three dots: N6 "Discard Meeting Recording...", Q1 "New Folder...".
   - An ellipsis on rows that open a page: "Move to folder…", "Add to folder…", "Set threshold…", "Search in…", "Date range…" (P11), "Merge with…", "Open a meeting…", "Delete a sample…", "Export…", "Regenerate with…", "Change template…", "Re-transcribe…", "Show category…", "Choose variant…". The same kind of row has none elsewhere: "Sort order", "Date range" (P1, P4), "Show", "Threshold", "Tag", "Show activity".
   - No ellipsis on deletes that confirm: X9 "Delete", X10 "Delete", X13 "Delete", X14 "Delete", P10 "Delete".
   - Submenus with an ellipsis: M6 "Prepare a question…", "Skills…".
6. **One object, several names.** Discard: "Discard Recording…" (N4), "Discard Meeting Recording..." (N6), "Discard recording…" (P2), "Discard meeting" (M17), "Discard meeting…" (notch help). Hide an event: "Hide from Skilled Transcriber" (N6a) and "Hide from Today" (P1e). The summary model: "Meetings Backend" (N6) and "Meeting summary backend" in Settings (`muesli-settings-definitions.swift:745`). Reveal: "Show recording in Finder" (P2) and "Show Recording" (M26). Delete a chat: "Delete" (X10) and "Delete chat…" (P6). Rename a chat: "Rename" and "Rename…".
7. **One verb, two keys.** Rename is ⌘R in the Meetings list and has no key on the meeting page, where ⌘R is Regenerate notes. Move to folder is ⇧⌘M in the list and loses its key on a live page, where Mark this moment takes ⇧⌘M. Both are known trade-offs in code comments (`meeting-detail-chrome.swift:27-29`, `:282`). Recorded, not changed by this round.
8. **Section headers through a disabled item.** N7 "Record as" is a disabled plain row, while N6c and N6d use `sectionHeader`.
9. **Repeated prefixes under a header.** C1 shows "Group by Date" under a "Group by" header.
10. **Icons are uneven.** In the status menu only Time Turner and Vidshot have images. N7, M6, M15, M19, M24, M25 and M26 have icons, every other inline menu has none, and every panel row has one. The Rename icon is `pencil` in P1 and `pencil.line` in P2. Marked for packet 095, no icon is chosen here.
11. **One `.menuStyle(.button)`.** M5 draws a bordered button, every other inline menu is borderless.
12. **Three folder pickers, three behaviours.** Unfiled present (Q2, panel pages) or missing (Q1). Path (panel pages), breadcrumb (Q2) or bare name (Q1). A click on the current folder unfiles it (Q1) or does nothing (the rest).
13. **A second, hidden action menu.** The narrow meeting layout (M23 to M26) repeats the Command-K panel in its own order and casing, without the discard row.
14. **Dead code.** M17's "Discard meeting" menu has no caller.
15. **Documentation drift.** The design-system HTML status menu table, the missing Menu component and the shadow ledger row (section 2, proposed edits 2 to 4).
