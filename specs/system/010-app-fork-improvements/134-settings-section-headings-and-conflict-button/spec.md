---
title: "Feature Specification: Clear section headings in Models and Shortcuts and a conflict button that acts"
description: "Section names in Models and Shortcuts look like ordinary rows, and the conflict button of Shortcuts seems to do nothing. Both get a clear form."
trigger_phrases:
  - "settings section headings and conflict button"
  - "clear section headings in models and shortcuts"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Clear section headings in Models and Shortcuts and a conflict button that acts

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 1 |
| **Priority** | P1, operator request of 2026-12-25 |
| **Status** | Draft |
| **Created** | 2026-12-25 |
| **Branch** | `d129-rel`, planned, not started |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25 with a picture of Models: "btw we want more prominent section dividers in [Models] you barely notice it now as transcription live meetings captions dont properly look different from normal items". With a picture of Shortcuts: "also this conflict button doesnt do anything" and "And for shortcuts page same problems sub sections not properly distinctly seperated".

### Problem Statement
The section names in Models and Shortcuts are drawn in the 11 point gray of metadata, the same look as the Status words and column names around them, so a section is hard to see. The conflict button selects the first conflicted row and scrolls to it. When that row is already selected and in view, nothing visible happens, and with several conflicts it never reaches the second.

### Purpose
A reader sees at a glance where a section starts in Models and Shortcuts, and every press of the conflict button does something visible.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git grep -n 'metadata())\|listAsh)' 97bf7c579 -- app/native/sources/native-app/design-system/molecules/section-header.swift
97bf7c579:app/native/sources/native-app/design-system/molecules/section-header.swift:71:        .font(TranscriberTheme.metadata())
97bf7c579:app/native/sources/native-app/design-system/molecules/section-header.swift:72:        .foregroundStyle(TranscriberTheme.listAsh)
$ grep -n 'static let resume = ' app/native/sources/native-app/meeting-detail-chrome.swift
19:    static let resume = TranscriberShortcut("r", [.command, .shift])
$ grep -n 'let meetingRecordingDefault' -A4 app/native/sources/native-app/models.swift
1966:    static let meetingRecordingDefault = HotkeyConfig(
1967-        keyCode: UInt16.max,
1968-        label: "⌘⇧R",
1969-        combinationModifiers: UInt(NSEvent.ModifierFlags([.command, .shift]).rawValue),
1970-        combinationKeyCode: 15
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add one prominent form to `TranscriberListSectionHeader`: a larger semibold title in the primary ink, more room above than below, and a hairline across the list above every section but the first.
- Use that form in the Models list and the Shortcuts table.
- Make the conflict button act on every press: one conflict opens Replace shortcut on its row, several conflicts are visited in turn.
- Settle the conflict the app ships with, after the operator chose which action gets other keys.
- Update the component page, catalog, playbook, changelog and pictures that show these two pages.

### Out of Scope
- The section names of other lists, because their rows start with a white title. They are looked at once in the pictures.
- The column order, rows and search of both pages, which nobody asked to change.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/design-system/molecules/section-header.swift` | Modify | The prominent form |
| `app/native/sources/native-app/models-view.swift` | Modify | Uses it, and the line leaves with its heading |
| `app/native/sources/native-app/shortcuts-view.swift` | Modify | Uses it, and the conflict button acts |
| `app/native/sources/native-app/shortcuts-table-layout.swift` | Modify | The order in which conflicts are visited |
| `app/native/sources/native-app/meeting-detail-chrome.swift` or `app/native/sources/native-app/models.swift` | Modify | Other default keys for one of the two actions |
| `app/native/tests/transcriber-tests/design-system-molecule-tests.swift`, `app/native/tests/transcriber-tests/shortcuts-table-tests.swift` | Modify | Tests of both parts |
| `app/design-system/`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/` | Modify | Documents follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/design-system/molecules/section-header.swift
app/native/sources/native-app/models-view.swift
app/native/sources/native-app/shortcuts-view.swift
app/native/sources/native-app/shortcuts-table-layout.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | A section name in Models and Shortcuts is larger, heavier and brighter than the Status words and column names, and a hairline stands above every section but the first. | A pixel test on the heading passes, and the pictures of both pages at 100 and 150 percent show it |
| REQ-002 | With one conflict, a press on the button shows the row and starts Replace shortcut. Escape cancels and keeps the old keys. | A test with the conflicted row already selected and in view passes |
| REQ-003 | With several conflicts, each press goes to the next conflicted row in table order and starts again after the last. | A test with two conflicts passes |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-004 | A search that hides the conflicted row is cleared first, as today. | The present search test still passes |
| REQ-005 | A fresh installation shows no conflict between the default keys of the app. | A test counts zero conflicts on the default settings |
| REQ-006 | A heading and its line never stand alone above "More below". | Seen in the picture of a low Models window |
| REQ-007 | Component page, manifest, catalog, playbook and changelog are true. | Convention, catalog and playbook checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The suites `DesignSystemMoleculeTests`, `ShortcutsTableTests` and those of Models pass.
- **SC-002**: A person who presses the conflict button sees the row ask for new keys, or the next conflicted row light up.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Dependency | The pause of 2026-12-25 and layer 2 of design round 14 | No start before both end | Take the packet up after the join of round 14 |
| Dependency | Round 14 part `l2-settings-models` also changes Models | A clash in `models-view.swift` | Join that part first |
| Risk | A press starts recording keys when the person only wanted to look | Low | Escape cancels, and the help text says what the press does |
| Risk | Bigger headings push rows out of a low window | Low | Look at the low window at 150 percent |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Which action gets other keys? Shift-Command-R is the default for "Start or stop meeting recording" everywhere on the Mac and also fixed for "Resume recording" on the meeting page. Recommended: the global one keeps it and Resume recording moves to Option-Command-R, if that is free. OPEN, for the operator.
<!-- /ANCHOR:questions -->

---
