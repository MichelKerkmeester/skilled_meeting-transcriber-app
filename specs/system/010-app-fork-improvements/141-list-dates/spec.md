---
title: "Feature Specification: Write every list date as 25.12.2026"
description: "Every date in a list reads as day, month and year with dots, at one length."
trigger_phrases:
  - "list dates"
  - "date format in lists"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Write every list date as 25.12.2026

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-25 |
| **Status** | In progress |
| **Created** | 2026-12-25 |
| **Branch** | `join-1225`, forwarded to `d129-rel` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25, with a picture of a folder that shows "Tue 24" and one of the Folders column that shows "Wed, 23 Dec": "in lists like these we show day and nubmer, thats bad.. we we ant to show this format "25.12.2026" also here".

### Problem Statement
Each list writes its dates in a form of its own, and the one in a folder names neither month nor year.

### Purpose
A person reads the same whole date in every list.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show a57d1fab2:app/native/sources/native-app/meetings-view.swift | grep -n "weekday(.abbreviated).day()"
3548:            let day = date.formatted(.dateTime.weekday(.abbreviated).day())
```

Eight more functions and views format a list date by themselves, six of them without the year.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Rows of a folder, the Folders column, folder tiles, the folder list, People, voice samples, Dictionary, search results, the speaker picker, Review older meetings, failed recordings, import rows, the related meetings of a meeting page and the lists of the chat.
- In an earlier column of the browser the date moves under the title, because beside it a title kept about six letters at 150 percent.
- One shared function for all of them and a column that holds the new form.

### Out of Scope
- "Today" and "Yesterday" stay as words where a list had them.
- Day headings, the Today band, charts, task chips, the calendar and the menu bar.
- The head of a meeting page and exported files, which are no lists.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/date-formatting.swift` | Modify | The shared functions |
| `app/native/sources/native-app/design-system/molecules/list-row.swift` | Modify | Width of the date column |
| `app/native/sources/native-app/` | Modify | Every list named above |
| `app/native/tests/transcriber-tests/` | Modify | Tests that name a date |
| `app/`, `sk-code--skilled-transcriber/` | Modify | Documents follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/date-formatting.swift
app/native/sources/native-app/design-system/molecules/list-row.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | Both lists of the pictures show `25.12.2026`. | Pictures at 100 and 150 percent |
| REQ-002 | No date is cut and the faces stay on one line down a list. | Column test passes, pictures |
| REQ-003 | Region and year change nothing about the form. | `MeetingsFolderBrowser` tests pass |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-004 | Every list named in scope uses the shared function. | The touched suites pass |
| REQ-005 | Documents and changelog are true. | All checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The suites of the touched lists print `issues 0`.
- **SC-002**: The operator sees the form in the installed version.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Risk | A longer date takes room from the title beside it | Medium | The title is cut, never the date. Pictures in a narrow column |
| Risk | Rows with "Today" and with a date shift the faces | Medium | One fixed column holds both |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: A date needs no locale formatter, so drawing a list costs no more than before.

### Security

- **NFR-S01**: Nothing is stored.

### Reliability

- **NFR-R01**: The form is the same in every region.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A day or month of one digit gets a leading zero, so all dates are as long.
- A word that was imported without a date still shows nothing.
- A row with a clock and no column of its own for it shows date and clock.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|---|---|---|
| Scope | 7/25 | One function, many small places |
| Risk | 4/25 | Width in narrow columns |
| Research | 2/20 | Every place is listed |
| **Total** | **13/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None that blocks. Keeping "Today" and "Yesterday" is an assumption the operator is told about.
<!-- /ANCHOR:questions -->

---
