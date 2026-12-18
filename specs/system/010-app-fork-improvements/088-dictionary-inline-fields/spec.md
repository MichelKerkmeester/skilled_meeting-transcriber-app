---
title: "Feature Specification: Phase 88: dictionary-inline-fields"
description: "The Dictionary page rebuilt as an editable table, Option A of the approved decision: every field of a word shown and editable where it sits, Finder-style header sorting with a sort chip, a Match cell with meter, percent and band, a pinned new word row, and the shared inline-table component in the design system that the People and Templates pages build on next."
trigger_phrases:
  - "dictionary inline fields"
  - "dictionary editable table"
  - "dictionary header sorting"
  - "inline table component"
  - "phase 88"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 88: dictionary-inline-fields

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request, design approved as Option A |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head; manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-17 |
| **Branch** | `o088`, started from `r088` at `e2e92cb3` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md`, `research/research.md`, `mockups/option-a-table.html` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked, for the Dictionary: "It would be preferred to have the fields etc visible by default instead of having to click each item first", plus sorting and a list or view-type UI, Finder-like. The operator approved Option A of `decision.md`: "is approved do make sure we properly update and use design system".

### Problem Statement

The Dictionary needs an editable table that exposes each field and supports sorting without opening a separate editor. The shipped page was a Raycast list of 36 point lines. The exact threshold percent and the date added were not shown, and the band chip hid 88 and 90 behind "Strict". No field could change where it was shown: editing took a double-click or Return and opened one edit row at a time, and tags lived in a separate popover. Sorting offered four choices hidden inside the filter chip's menu, with no column headers and no sort by replacement, threshold or tags. The research in `research/research.md` section 1 measures this against `dictionary-view.swift` and the reference screenshots.

### Purpose

Show every field of every word at rest and let each change where it sits, sort by any field the Finder way, keep today's density and calm, and do it through a shared design-system component so the People and Templates pages reuse it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git grep -n 'struct DictionaryEditRow\|enum DictionarySort' b57d455b -- app/muesli-native/sources
b57d455b:app/muesli-native/sources/muesli-core/dictionary-browser.swift:9:public enum DictionarySort: String, CaseIterable, Identifiable, Sendable {
b57d455b:app/muesli-native/sources/muesli-native-app/dictionary-view.swift:1186:private struct DictionaryEditRow: View {
```

At the base the sort is a four-case enum and editing goes through one `DictionaryEditRow` at a time. REQ-002 and REQ-003 are met when the same search at the code commit finds neither, because the sort became a key and a direction and every cell edits in place.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The Dictionary page as an editable table: Heard as, Write as, Match, Tags and Added columns under a 28 point header that sorts on click and reverses on a second click.
- Cells that are plain text at rest, draw a Slate hairline on a hovered row and the field well while they hold the caret. Return or leaving a cell saves it, Escape reverts typed text and a second Escape leaves the cell.
- Tab and Shift-Tab across Heard as, Write as and Match, then the next row.
- The Match cell: meter, exact percent and band at rest, Left and Right arrows stepping one point, a click or Return opening the slider with three presets.
- A Tags cell with up to three chips, a "+N" count and a plus for the tag editor.
- An Added column with the date, empty for an imported word without one.
- A new word row pinned above the first word, focused by Command-N, ready for the next word after Return.
- A sort chip beside the filter chip, compact on a narrow page.
- The sort model as a column and a direction, with the four command-line sort names kept.
- The shared component in code and in the design system: tokens, states, usage, the HTML entry and the mapping ledger.
- Swift Testing suites for sorting, cell commit and revert and the keyboard, registered in the gate filters.
- Catalog, playbook, changelog and README alignment, and the Dictionary reference renders.

### Out of Scope

- A Cards view or any second view type (Option C). The decision keeps one table view.
- A per-row marker for words added from Suggestions, which needs a new stored field. Default, pending operator.
- New command-line sort names for the new columns.
- The People and Templates pages, which packets 089 and 090 build on this commit.
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-core/dictionary-browser.swift` | `DictionarySortKey` and `DictionarySort` as a column and a direction, sorting with missing values last |
| `app/muesli-native/sources/muesli-native-app/muesli-inline-table-layout.swift` | New shared rules: metrics, columns, widths and drop order, header click, sort chip words, Tab order, cell edit |
| `app/muesli-native/sources/muesli-native-app/muesli-inline-table.swift` | New shared views: cell chrome, text cell, sortable header, sort chip, meter |
| `app/muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | `DictionaryTable` columns and cell rules, key outcomes for a focused cell, filter chip label without the sort |
| `app/muesli-native/sources/muesli-native-app/dictionary-view.swift` | The table, rows, Match and Tags cells, new word row, editing and keys, Match popover |
| `app/muesli-native/sources/muesli-native-app/muesli-control-styles.swift` | Optional `restingText` on `muesliField`, so a resting cell keeps the search tint |
| `app/muesli-native/tests/muesli-tests/dictionary-table-tests.swift` | New `DictionaryTableTests` |
| `app/muesli-native/tests/muesli-tests/muesli-inline-table-tests.swift` | New `MuesliInlineTableTests` |
| `app/muesli-native/tests/muesli-tests/dictionary-browser-tests.swift`, `dictionary-list-layout-tests.swift` | Updated for the new sort titles, filter chip and key outcomes |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Dictionary shots updated, `17f-dictionary-200`, `17g-dictionary-min` and the `inline-table-parts` gallery added |
| `scripts/fork.sh` | `DictionaryTableTests` and `MuesliInlineTableTests` in `TEST_FILTERS` |
| `app/design-system/README.md`, `muesli-design-system.html`, `styles/mapping.md` | The Editable Table component |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `README.md` | Docs aligned with the table |
| `app/assets/screenshots/` | Dictionary renders, two new screens and one new gallery |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | Every field of a word shows at rest: Heard as, Write as or "Same as heard", Match as meter, percent and band, up to three tags with a count of the rest, and the date added |
| REQ-002 | Heard as and Write as change where they sit: a click or Tab gives the caret, Return or leaving saves through `updateCustomWord`, Escape reverts and then leaves, an emptied Heard as is refused and an emptied Write as clears the replacement |
| REQ-003 | A column header sorts by its field and a second click reverses. Text starts A to Z, Match from the strictest and Added from the newest. Missing values go last in both directions |
| REQ-004 | A sort chip names the sort and offers every column and both directions, and the action panel's Sort page offers the same |
| REQ-005 | The Match cell steps by one point on Left and Right while focused and opens the slider and presets on a click or Return |
| REQ-006 | A new word row stays above the first word, Command-N focuses it and Return adds the word and keeps the row ready |
| REQ-007 | With no cell focused the arrows move rows and Return focuses the selected row's first cell. Command-K, marks, the bulk bar and the context menu keep working |
| REQ-008 | Tags then Added give way in a narrow window at the same unzoomed width at every zoom, and the editable cells always show |
| REQ-009 | The table is a shared component in code and in the design system, with tokens only, no new color and no hard-coded size outside `rem` |
| REQ-010 | The replacement and band filters stay. The command line's four sort names keep their order |
| REQ-011 | New suites run in the gate, the build prints its `ok` line and both gate runs pass with zero failures at or above 2928 tests |
| REQ-012 | Catalog, playbook, changelog and README describe the table, the checkers keep their baselines, and the Dictionary renders are re-taken with `check_set.py` passing |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Every field of every word reads at rest without a click, in render `17-dictionary`.
- **SC-002**: A cell edit saves on Return or on leaving and reverts on Escape, proven by `DictionaryTableTests` and `MuesliInlineTableTests`.
- **SC-003**: The build prints its `ok` line and two gate runs pass at or above 2928 tests.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Focus moves commit a cell | A click elsewhere saves typed text | Commit only changed text, and Escape reverts first |
| Risk | Return under an input method | The key monitor may take Return mid-composition | The monitor yields while the field editor has marked text. Verify manually |
| Risk | Narrow window | Columns could crowd the editable cells | Tags then Added drop first, tested at every zoom |
| Dependency | People and Templates pages | They build on the shared component next | The component holds no Dictionary type |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The layout follows `mockups/option-a-table.html`. Values come from the design system only:

| Part | Values |
|------|--------|
| Header | 28 points, `backgroundBase`, `listHairline` rule, labels 11 medium `textTertiary`, the sorted one `textSecondary` with a small arrow |
| Row | 36 points (`MuesliListMetrics.rowHeight`), 8 point inset and gaps, `MuesliSelectionPlate` at a 7 point radius |
| Cell at rest | Plain text with an 8 point inner inset, values 13, Heard as medium, Write as `textSecondary`, placeholders `textPlaceholder` |
| Cell on a hovered row | 1 point `listBorder` hairline at `cornerMedium` |
| Cell with the caret | `backgroundRaised` and a 1 point `borderStrong` edge at `cornerMedium`, the existing Dictionary field well |
| Sort chip | The `muesliScopeChip` look, "Sort: Heard as, A to Z", compact "Heard as ↑" when the full label does not fit |
| Meter | 36 by 4 points, `surfacePrimary` track, `textSecondary` fill, no hue |
| Match popover | Percent field, `ThresholdSlider`, presets as `.muesli(.primary)` for the one in use and `.secondary` for the others |
| Columns | Heard as 1.2 over 96, Write as 1.2 over 96, Match 0.2 over 128, Tags 0.9 over 96 dropping second, Added 0.2 over 84 dropping first |

Keyboard: the shared key monitor already sees Return and Escape in a one-line field, so a focused cell takes Return to save and Escape to revert, and leaves the arrows to the caret. Tab is read by `onKeyPress` on each cell, as the search bar does. Every cell is a native `TextField`, so dictation, paste, input methods and undo work in it.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

| ID | Question | Default taken |
|----|----------|---------------|
| Q1 | Do the replacement and band filters stay now that header sort covers them? | They stay in the filter chip. Default, pending operator |
| Q2 | Is a per-row marker for words added from Suggestions wanted? | Not added, because it needs a new stored field. Default, pending operator |
| Q3 | Should the 17b reference render show typed text? | It opens the cell on the stored text, because a changed fixture edit saves when the render window closes and would leak into later shots |
| Q4 | What happens at the 520 point minimum window with the sidebar open? | The table holds its three editable cells. The compact bar keeps Actions visible, and the Match cell prioritizes the percent and band above the meter |
<!-- /ANCHOR:questions -->
