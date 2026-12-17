---
title: "Decision: Dictionary inline fields"
description: "The design options for showing every Dictionary field at rest with Finder-style sorting, and the operator's approval of Option A, the editable table."
trigger_phrases:
  - "dictionary inline fields decision"
  - "dictionary editable table option"
importance_tier: "normal"
contextType: "decision"
---
# Dictionary inline fields: decision

Operator ask: "for dictionary ... It would be preferred to have the fields etc visible by default instead of having to click each item first", plus sorting and a list or view-type UI, Finder-like.

Mockups: `mockups/index.html` compares the options against today's screenshots. Each option has its own HTML and a headless PNG render. Research and sources: `research/research.md`.

## Options

### A. Editable table, Finder list view

Columns Heard as, Write as, Match, Tags and Added under a 28 point header that sorts on click and reverses on a second click. Every cell is a field at rest (plain text, a hairline on row hover, a well on focus), Tab walks a row, Return saves, Escape reverts. Match shows a meter, the exact percent and the band, and opens the shipped slider with presets. A "New word" row is pinned at the top.

- For: densest (about 13 rows at 760 points, as today), the Mac's own pattern for this data (Text Replacements, Finder list view), quiet at rest, sorts by every field, reuses the Shortcuts table layout the app already ships.
- Against: hover and focus states must carry the "this is editable" cue, which needs care for discoverability. Five columns need a narrow-width rule.

### B. Always-open field rows, Raycast list

Today's edit row on every line: two field wells, a Loose, Default, Strict switch with the percent, tags and the date. No headers, so sort, direction and grouping (by tag or band) live in one menu.

- For: smallest code step, closest to the shipped look, grouping by tag comes for free.
- Against: 26 boxes and 13 segmented controls on one screen read as a form, not a list. The switch cannot set 88 or 90 percent. No header sort, which is the Finder gesture asked for.

### C. Table plus Cards switch

Option A as the Table view plus a Cards view (Command-1 and Command-2), where each card labels every field and gives the threshold a direct slider.

- For: answers "view type" literally, and cards are the most self-explaining for a new user.
- Against: about 8 words per screen, two views to build, test and keep in step, for a list that rarely tops a few hundred short entries.

## Recommendation

**Option A.** It meets both asks in one surface: every field is shown and editable where it sits, and sorting works the Finder way, by header, with a sort chip for the keyboard. It keeps today's density and calm, and it extends a table pattern the app already proves on the Shortcuts page instead of a new one. The view-type part of the ask is better served on the meeting folder view (the same packet's folder work), where tiles carry real content. A Cards view for the Dictionary can be added later on top of A without rework, if the operator still wants it after using the table.

Open for the operator: whether the replacement and band filters stay (A moves them into the sort chip's menu, since header sort now covers them) and whether a per-row source marker for words added from Suggestions is wanted (needs a new stored field).

## Rough build plan for A

No code was changed for this packet. Files named are where the work would land.

1. **Sort model** (`app/muesli-native/sources/muesli-core/dictionary-browser.swift`): replace `DictionarySort` with a key (word, replacement, threshold, firstTag, addedAt) plus an ascending flag, keep `.addedAt` descending as the default, and map the four old values on load. Extend `DictionaryBrowser.visible` and its tests.
2. **Table layout logic** (new `app/muesli-native/sources/muesli-native-app/dictionary-table-layout.swift`, modelled on `shortcuts-table-layout.swift`): column fractions, the 28 point header, header-click to sort and reverse, which columns drop below a width, and the cell focus order for Tab.
3. **Rows and cells** (`dictionary-view.swift`): replace `DictionaryWordRow` and `DictionaryEditRow` with one `DictionaryTableRow` whose word and replacement cells are always `TextField`s with the bare chrome, showing `dictionaryFieldWell` only on focus and the `listBorder` hairline on row hover. Commit per cell on Return or focus loss through the existing `DictionaryEditDraft.committed` and `controller.updateCustomWord`. Escape reverts the cell.
4. **Match cell**: reuse `ThresholdEditor` and `ThresholdSlider` (same file), with a meter, percent and band label as the resting label, and left and right arrows stepping one point when focused.
5. **Tags cell**: render all tags with `MuesliBadge`, drop the two-tag cap in `DictionaryListLogic.tagChips` for the table, and open the existing `DictionaryTagEditor` from a trailing plus.
6. **Added column**: format `addedAt`, and show nothing for entries imported without a date.
7. **New word row**: pin the add row above the first word, focused by Command-N (`DictionaryShortcuts.add`), keep the row open after Return for the next word.
8. **Keys** (`dictionary-list-layout.swift`, `DictionaryListLogic.outcome`): Return on a row focuses its first cell instead of opening an edit row, Tab and Shift-Tab move cells, Escape reverts then leaves the cell, arrows move rows when no cell is focused. Keep Command-K, marks and the bulk bar.
9. **Search bar chip** (`dictionary-view.swift`, `scopeMenu`): split into a tag filter chip and a sort chip whose label names the key and direction. Update `DictionaryListLogic.scopeLabel` and its tests.
10. **Docs and evidence**: update `app/design-system/` if a new table token is added, the Dictionary screenshots `17-` to `17e-` and `18-` in `app/assets/screenshots/screens/dark/`, the feature catalog and playbook rows for the Dictionary, and the pending app changelog, per the fork's packet rules.

Checks for the build: the Dictionary unit tests for sort, layout and key outcomes, a manual pass for focus, IME, dictation into a cell, undo and hit testing, and the page at 200 percent zoom and at the 520 point minimum window.
