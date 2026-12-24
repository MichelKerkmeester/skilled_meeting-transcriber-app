---
title: "Implementation Plan: Meeting page and notes"
description: "Moves the meeting page actions into its header, swaps the fixed notes toolbar for a selection-only floating bar with divider blocks and an empty state, makes crumbs and history navigate, and adds a people picker to transcript rows, reusing the shared action panel and speaker assignment path."
trigger_phrases:
  - "meeting page and notes plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Meeting page and notes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit TextKit 2 |
| **Framework** | The app's design system (`TranscriberTheme`, `TranscriberActionPanel`, `TranscriberMenuTrigger`) |
| **Storage** | `DictationStore` through `MeetingSpeakerNamesModel` and `updateMeetingTranscript` |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests/`, the lane gate and the fixture render harness |

### Overview
Each of the five operator reports maps to one surface: the page action bar, the notes editor chrome, the notes divider, the header history and the transcript row speaker. Every change reuses an existing shared part so no new dropdown or one-off view appears. A later report asked for one height for every row that opens a place, which the shared column row now enforces by requiring its newest meeting line.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- The five findings are read in full in `open-findings.md`, with their follow-ups.
- The earlier cut-off session's uncommitted diff is reviewed and kept or fixed.

### Definition of Done
- Two gate runs pass with zero failures and equal counts at or above 3800.
- Every changed screen and component is re-rendered, viewed and checked by `check_set.py` and `check_readme_images.py`.
- Catalog, playbook, changelog and design-system docs match the code, and their checkers report zero violations.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Shared design-system parts stay tier-clean. A molecule such as `TranscriberTranscriptTurn` takes a wrapper closure, and the page builds the organism-level trigger.

### Key Components
The first two belong to the notes editor and do not land with the first part.
- `TranscriberNotesToolbar` and `NotesToolbarModel.groups`: the floating bar and its overflow.
- `TranscriberEmptyState` with `layout: .inline`: the empty notes row.
- `DashboardVisits` and `TranscriberController.stepPage`: the app-wide page history.
- `TranscriptSpeakerPicker`: picker sections and the one-line split.

### Data Flow
A picker pick reaches `MeetingDetailView.applySpeakerPick`, which writes through `MeetingSpeakerNamesModel` (and `updateMeetingTranscript` for a one-line split). The store posts the speaker name change, so the transcript, filter, copies and People re-read the name.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `pageActionBar` in `meeting-detail-view.swift` | Draws the page actions | Moved under the path bar with `.header` placement | `action-bar-header-tests.swift` guard |
| `NotesBlockEditor.body` | Drew the fixed toolbar | Draws the bar only from `floatingBarOrigin` | `notes-block-editor-tests.swift` and render `04t-notes-select-1440` |
| `NotesBlockDocument.isDividerLine` | Read `---` only | Reads every run of three or more `*`, `-` or `_` | `dividerRoundTrip` and `dividerRunAfterTextLineLoadsAsDivider` tests |
| `TranscriberPathBar` and `TranscriberPaneHeader` crumbs | Dead text without a menu | Links through `onOpen` and `TranscriberPaneCrumb.open` | Playbook MUE scenario for the meeting page |
| `TranscriberTranscriptTurn` | Plain speaker text | Optional `speakerTrigger` wrapper | `TranscriptTurnsTests` picker tests |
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
|-----------|-------|-------|
| Unit | Toolbar groups, divider round trip, page visits, picker sections and one-line split | Swift Testing |
| Integration | The full app gate, twice | `gate.sh` |
| Manual | The meeting page, notes editor and transcript picker scenarios | Manual testing playbook |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Speaker assignment service | Internal | Green | Picks could not be saved |
| Shared heavy build slots | Internal | Green | Build, gate and render wait |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A gate failure or a render regression traced to this lane after it lands.
- **Procedure**: Revert the lane's commits on `w120` with `git revert`, newest first. No schema or settings change needs undoing.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | The findings and the inherited diff | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Landing |
<!-- /ANCHOR:phase-deps -->

---
