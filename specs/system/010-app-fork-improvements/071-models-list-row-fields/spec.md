---
title: "Feature Specification: Phase 71: models-list-row-fields"
description: "The Models list row restated: the status pill moves into a fixed column before the logo, the model's Language and Precision appear as chips after the name and open a menu in place, and the size stays on the right. The detail pane's wrapped Precision label and oversized Download button are fixed in the same pass."
trigger_phrases:
  - "models list row fields"
  - "phase 71 models list"
  - "status pill before name"
  - "model language chip"
  - "model precision chip"
  - "models row settings"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 71: models-list-row-fields

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, a follow-up the operator asked for after the list shipped |
| **Status** | Landed in `91a8fce3`, closing records recorded 2026-12-17. Hidden install deferred to the operator, manual checks in the installed app deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main in this clone, work commit `91a8fce3`, closing records commit on top, no push by this records worker |
| **Parent Spec** | ../spec.md |
| **Phase** | 71 of 71 |
| **Predecessor** | 070-chat-popover-redesign |
| **Successor** | None |
| **Handoff Criteria** | Closed: the packet validates with `RESULT: PASSED`, Q1 to Q6 are answered, and the work landed in `91a8fce3`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Models list row (`ModelsListRow` and its status chip), the entry model that feeds it, the row's own menu controls, and two defects in the model detail pane. It covers `models-list-layout.swift`, `models-view.swift`, one small pure resolver for a row's chips, the tests, three renders and the catalog and playbook rows.

It does **not** change the model catalog, the download engine, the model store, the grouping or search of the list, the settings definitions behind Language and Precision, or the models themselves. A chip that changes a setting calls the setter that exists today; no new setting is introduced.

**Dependencies**:

- `056-raycast-models-list`, whose row order and status chip this packet restates.
- `MuesliSettingControl(controller:id:)` for `bodhan_language`, `cohere_language` and `qwen_language` (`muesli-settings-definitions.swift:590`), and the Bodhan precision picker that selects a variant (`models-view.swift:1863-1879`).
- `MuesliListMetrics.rowHeight` at 36 points (`muesli-list-components.swift:159`), which the chips must respect or change deliberately.
- `scripts/fork.sh` `TEST_FILTERS` for the suite this packet extends.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-14)

> "I want the avaialble, active, download or downloaded labels to be placed on the left
> BEFORE the name of the model"

> "the lsit items should have language, precision and those fields visible in the lsit as
> wel with clickable action so changing language from lsit item"

### Problem Statement

A Models row reads glyph, name, then the size and the status pill at the far right
(`models-list-layout.swift:331-355`). The status is the fact a person scans for, yet it is
the last thing on the row, and because the pill's width follows its word, the logo and name
of each row start at a different x. The row also carries nothing else: a model's Language
and Precision live only in the detail pane (`models-view.swift:1849-1892`), so comparing two
models means opening each one.

In the detail pane, the Precision label has no fixed width, so "Precision" wraps to
"Precisio n" beside a Language label that keeps its 64 point column
(`models-view.swift:1851-1854` against `:1864-1866`). The Download button is drawn larger
than the pane's other controls (`models-view.swift:1333-1343`, called at `:1456` and
`:1731`).

### Purpose

Put the status first, in one fixed column, so every logo and name lines up. Then let the row
answer the two questions a person actually compares models on: which language and which
precision, each as a chip that opens its menu where it sits. Keep the size on the right. Fix
the two detail pane defects in the same pass, because they are the same control language.

### Operator Decisions (2026-12-14)

| Decision | Consequence |
|----------|-------------|
| Status before the name | The pill takes a fixed-width column before the glyph, so logos and names align across every row and section |
| Fields on the row | Language and Precision, and whatever else a model exposes, sit after the name as chips, each opening a menu in place |
| Size stays right | The size keeps its trailing place and its `ViewThatFits` step-aside rule |
| Detail pane fixed | The Precision label gets the same 64 point column as Language, and the Download button takes the card's normal control size |
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14 from `muesli-app/native/muesli-native`, planning only, no app run:

```text
$ grep -n "static let rowHeight" sources/muesli-native-app/muesli-list-components.swift
159:    static let rowHeight: CGFloat = 36

$ grep -n "ModelsStatusChip(status\|Text(entry.title)\|Text(entry.size)" sources/muesli-native-app/models-list-layout.swift
334:            Text(entry.title)
345:                Text(entry.size)
353:            ModelsStatusChip(status: entry.status)

$ grep -n "Text(\"Precision\")\|frame(width: rem(100))" sources/muesli-native-app/models-view.swift
1864:                        Text("Precision")
1877:                        .frame(width: rem(100))

$ grep -n "let title: String\|let size: String\|var status" sources/muesli-native-app/models-list-layout.swift
103:    let title: String
104:    let size: String
107:    var status: ModelsListStatus
```

The order is confirmed: title at 334, size at 345, status last at 353. The entry has no
field for language or precision (`ModelsListEntry`, `models-list-layout.swift:85-111`), so a
row cannot draw a setting until the entry or its resolver carries one. The Precision label
has no width frame, while the Language label above it has `.frame(width: rem(64))`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- One fixed-width status column before the glyph, with the pill aligned across every section.
- The row order: status, glyph, name, setting chips, size.
- A chip per setting a model exposes, opening its menu in place and writing through the setter that exists today.
- A pure resolver that says which chips a row draws from its status, backend and variant.
- The detail pane's Precision label column and the Download button's size.
- Row accessibility: one label that names the new fields, and each chip read as a button.
- Tests, three renders, the catalog and playbook rows, and the changelog note.

### Out of Scope
- The model catalog, download engine, store, file validation and disk accounting.
- The list's grouping, search, scope chip and selection model.
- New settings, new model fields and any change to `bodhan_language`, `cohere_language` or `qwen_language` as definitions.
- The pane's other controls, its layout beyond the two named defects, and the Settings page.
- Any change to a real model, a download or the operator's library.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `models-list-layout.swift` | Modify | The row gains the status column, the chip row and the new accessibility label; one pure resolver names the chips |
| `models-view.swift` | Modify | The entry builder carries the chip values, the Precision label gets its column, the Download button takes the card size |
| `models-list-layout-tests.swift` | Modify | The resolver and the row order, in the gated `ModelsLibraryTests` suite or its nearest existing one |
| `screenshot-reference-render-tests.swift` | Modify | Three renders: the list with the column, a row with open chips, the detail pane |
| `app/feature-catalog/transcription-models/models-page.md` | Modify | The row order, the status column and the chips |
| `app/manual-testing-playbook/transcription-models/models-page.md` | Modify | One scenario: read the column, change the language from the row, check the pane |
| `app/changelog/v0.1.1.0.md` | Update | The pending entry, unless the next version file moved |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The status pill occupies a fixed-width column before the glyph, so every logo, name and chip start at one x on every row and in every section |
| REQ-002 | The row order is status, glyph, name, setting chips, size, with the size keeping its trailing place and its step-aside when the row is narrow |
| REQ-003 | A model that exposes Language draws a Language chip after its name, and choosing a language writes through the setter that exists today and reads back on the row |
| REQ-004 | A model that exposes Precision draws a Precision chip after its name, and choosing a precision writes through the variant selection that exists today |
| REQ-005 | The chips a row draws come from one pure resolver, so a model without a setting draws no empty chip and a disabled model draws its chips disabled with the reason |
| REQ-006 | The detail pane's Precision label keeps one 64 point column like Language and never wraps mid-word, and the Download button matches the card's other controls in height and padding |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | The row is one accessibility element that names its status, name, chips and size in that order, and each chip is reachable and operable as a button without opening the model |
| REQ-008 | The resolver and the row order have tests in a suite listed in `scripts/fork.sh` `TEST_FILTERS`, and three renders are drawn from fixtures |
| REQ-009 | The catalog, playbook, changelog and this packet's records follow the change, and the three checkers hold their baseline |
| REQ-010 | The gate passes twice from the final tree and `scripts/fork.sh build` prints its `ok` line |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: A render of the list shows one vertical line of pills, one of logos and one of names, and the size at the right edge on every row.
- **SC-002**: A render of one row with its Language menu open shows the menu anchored at the chip, over the row, with the current value checked.
- **SC-003**: A render of the detail pane shows "Precision" on one line and a Download button no larger than the card's other controls.
- **SC-004**: The resolver returns no chip for a model without a setting, two chips for a bilingual model, and disabled chips with a reason for an incompatible one.
- **SC-005**: The gate passes twice, the build prints `ok`, and the three checkers equal the baseline.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A chip on the row looks like a filter or a search token | The person reads it as page state, not the model's setting | Draw it as a control with a chevron and the model's value, and keep the filter controls in the bar above |
| Risk | Changing Precision on a row swaps the downloaded variant | A surprise download or a switch away from the active model | The chip writes through the existing variant path, which already asks before a download; Q3 names the confirmation |
| Risk | The fixed status column is too narrow for "Downloaded, update available" | The pill truncates or the column grows when one row needs it | Q1 measures the widest label and fixes the column to it, with a tooltip for the long form |
| Risk | Chips make the 36 point row taller | Fewer rows fit and the list rhythm changes | One chip row at metadata size inside the same height, proven by the render; a taller row needs a decision |
| Risk | A chip's menu opens over the next row | The list jumps when a menu closes | The menu is a popover anchored to the chip, as the model picker already is in chat |
| Risk | The row becomes three tap targets | Double click to open stops working | The body keeps its select and activate gestures; each chip consumes only its own click, pinned by a hit test |
| Dependency | `MuesliSettingControl` and the Bodhan precision picker | The chips must use the existing setters | Reuse both; no new setting and no second write path |
| Dependency | `scripts/fork.sh` `TEST_FILTERS` | A suite not listed never runs in the gate | Add the suite in the same commit as the test |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default | Answer |
|----|----------|----------------|------------------|--------|
| Q1 | What fixed width does the status column take? | Too narrow truncates "Downloaded, update available", too wide pushes the name | Measure the widest label at the metadata size and fix the column to that, around 96 points. The pill stays left-aligned inside it | default taken under the overnight directive, 2026-12-17: fixed 96 point column in `ModelsListRowLayout.statusColumnWidth`, pinned by `widestStatusLabelFitsTheFixedColumn` in `models-list-layout-tests.swift`. revised by the UI review fixes, 2026-12-17: the status copy "Not downloaded" as plain tertiary text keeps the pill's padding so every label starts at one x, and at Inter Medium 11 it measures 86.5 points, so `ModelsListRowLayout.statusColumnWidth` moved from 96 to 100 points and the width test adds the dot only for Active. Default taken under the review-fix pass, 2026-12-17: the review's suggested copy, reversible by one label and one constant, and the operator can still pick other copy |
| Q2 | Does the row show a chip when the model has one value only? | A chip that opens a one-item menu is noise, but an empty space is worse | Show the chip, disabled, with its single value, so the column reads consistently | default taken under the overnight directive, 2026-12-17: one-value setting draws a disabled chip with its value and the reason "Only one value is available." |
| Q3 | Does a Precision change from a row ask before it downloads or switches? | The variant is a different model file, and the active model may change | Yes for a download, no for a variant already on disk. The pane's existing confirmation is reused | default taken under the overnight directive, 2026-12-17: `ModelsRowChipResolver.precisionChoice` selects an on-disk variant without a prompt and asks before downloading a missing variant |
| Q4 | Does the row keep 36 points with chips? | Row density is the list's whole rhythm | Yes: chips at metadata size on the row's trailing group, no second line. Q4 is settled by the first render | default taken under the overnight directive, 2026-12-17: `ModelsListRowLayout.rowHeight` stays at `MuesliListMetrics.rowHeight` of 36 points, pinned by `rowOrderAndStatusColumn` |
| Q5 | Where does the status column start, before the glyph or inside a section inset? | It decides whether the column is part of the row or of the list | Part of the row, so selection and hover cover it and the alignment survives a window resize | default taken under the overnight directive, 2026-12-17: the fixed status cell is the first element inside `ModelsListRow`, before the glyph |
| Q6 | Does the detail pane's Download button shrink, or does the pane's button group become full width? | The screenshot shows an oversized button, but a full-width primary is also a valid pattern | Shrink to the card's control height at `rem(28)` and its 10 point padding, beside the other actions. Do not widen the group | default taken under the overnight directive, 2026-12-17: the Precision label takes the 64 point label column and Download uses `modelCardButton` at `rem(28)` beside the other actions. revised by the UI review fixes, 2026-12-17: `git show 91a8fce3` has no change to `modelCardButton`, which already had `minHeight: rem(28)` before the work, so the Download button fix is recorded as not reproduced and no code change was made. The Bodhan Flex pane now puts the Precision label on its own line under Language in the same 64 point label column, so the Language picker shows its value again |
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 8. CONTEXT

Two screenshots sit in `context/`, which is local-only: they show the model list on this Mac
with real sizes and download states and must never be copied into app docs, tests, fixtures,
a screenshot set or the public repository. `context/README.md` describes each one.

| File | What it shows |
|------|---------------|
| `context/CleanShot 2026-12-14 at 16.29.14.png` | The list in sections with logo, name, size and a status pill at the trailing edge; the row order this packet restates |
| `context/CleanShot 2026-12-14 at 16.30.08.png` | The detail controls with Language "Hindi", Precision "Lite" wrapped to "Precisio n" and an oversized Download button; the two pane defects |

<!-- /ANCHOR:context -->
