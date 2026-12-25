---
title: "Implementation Plan: Write every list date as 25.12.2026"
description: "One function writes the date of a row and every list uses it."
trigger_phrases:
  - "list dates plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Write every list date as 25.12.2026

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app |
| **Storage** | None |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
One function turns a date into day, month and year with dots. Lists that say "Today" or "Yesterday" ask for the word first.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] The operator gave the form and both places

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The suites of the changed files print `issues 0`
- [ ] All checkers print `violations=0`
- [ ] This packet passes strict validation
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One shared formatting function

### Key Components
- **`TranscriberDateFormatting.listDate`**: the date alone
- **`TranscriberDateFormatting.listDateTime`**: the date and the clock, for a row without a place for the clock
- **`FolderBrowserLogic.shortDate`**: "Today", "Yesterday" or the date
- **`TranscriberListColumn.date`**: one width for all of them

### Data Flow
A row gives its date to the function and draws the text it gets.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---|---|---|---|
| Row of a folder | "Tue 24" in the time column | date column | Pictures, folder browser tests |
| Folders column, tiles, folder list | Three forms | one form | Folder browser tests |
| People, Dictionary, search | Three forms | one form | Their table tests |
| Chat lists, speaker picker, review, failed and import rows | Six forms | one form | Their tests |

Required inventories:
- Every `.formatted(.dateTime`, `dateStyle` and `dateFormat` in the app, with list or no list.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|---|---|---|
| Unit | The form, near days, other years | Folder browser, People, Dictionary and search tests |
| Unit | Column width | `DesignSystemMolecule` tests |
| Visual | Narrow columns at 100 and 150 percent | Reference pictures |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|---|---|---|---|
| Shared heavy build slot | External | In use by the speed loop | Compile waits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a present test fails for a reason of this packet.
- **Procedure**: revert its commits. Every list has its old form back.
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|---|---|---|
| Setup | `d129-rel` at `a57d1fab2` | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Close and landing |
<!-- /ANCHOR:phase-deps -->

---
