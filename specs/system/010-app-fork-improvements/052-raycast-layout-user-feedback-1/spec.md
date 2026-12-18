---
title: "Feature Specification: Phase 52: raycast-layout-user-feedback-1"
description: "Four changes the user asked for after using the installed app: the whole notes as markdown in the Meetings list pane, a meetings column beside an open meeting, a clearer audio player row, and a hero block that opens each People section with unnamed voices first."
trigger_phrases:
  - "raycast layout user feedback"
  - "phase 52 raycast"
  - "meetings pane markdown notes"
  - "meetings column beside meeting"
  - "people section heroes"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 52: raycast-layout-user-feedback-1

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Superseded: closed on 2026-12-18 in the recD lane, the People hero blocks removed on purpose by 089-people-inline-fields and the player color moved from Info Blue to Mist by a later pass, nothing restored, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/muesli-recovery/052` at `d81a564` and handed back as `scratch/052.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 52 of 52 |
| **Predecessor** | 051-raycast-layout-review-fixes |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `d81a564`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and each change has a before and after image |
| **Closure** | 2026-12-18, recD lane, operator decision: close as superseded. The People hero blocks were removed on purpose by 089-people-inline-fields, which makes their absence its acceptance test at `specs/system/010-app-fork-improvements/089-people-inline-fields/spec.md:61`, and no PeopleSectionHero, mostHeard or ACTION NEEDED string remains under `app/muesli-native/sources/`. The player's Info Blue was reversed to Mist by a later pass at `app/muesli-native/sources/muesli-native-app/meeting-recording-player-view.swift:551-555`, asserted at `app/muesli-native/tests/muesli-tests/meeting-playback-model-tests.swift:79-80` and recorded at `app/design-system/styles/mapping.md:142,193` and `app/changelog/v0.1.0.0.md:193`. Nothing is restored. The ADRs sit in `decision-record.md` and the operator items in `implementation-summary.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Meetings list detail pane, the meeting page as opened from the Meetings list, the recording player row and the People list sections; their tests, screenshots and records. Settings and Models, and Chat are built in parallel by other designers and are not touched. Nothing is committed, pushed or installed, and Muesli is not quit or launched.

**Dependencies**:
- Main of the nested repo at `d81a564`, which carries the Raycast screens, the review fixes, Settings and Models, and Chat. The work began on `4391285` and was moved onto `40385e5` and then `d81a564` as those landed; the conflicts were a catalog anchor line, the user guide list, the screen count and the two chat-panel pictures, all redrawn or merged by hand.
- The design review in `review.md`, whose must-fix and should-fix items are built here.
- The Raycast Style Reference and its mapping ledger in `muesli-app/design-system/styles/`. There is no mockup for these changes.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The user looked at the installed app and named four problems. The Meetings list pane showed notes as flat text with literal bold markers and cut them off after 1,200 characters. With a meeting open there was no way to step to another meeting without going back to the list. The audio player row was gray on gray: a key-cap play button and a waveform whose unplayed bars almost vanished. On People, the named and unnamed voices sat under two small gray headers and read as one list.

### Purpose
Fix all four in the established Raycast language, keep every existing action and shortcut, and show each change as a before and after image.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh (d81a564, coordinator baseline)
Test run with 2099 tests in 194 suites passed.
$ checkers.sh (clean d81a564 worktree)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The pane draws the full notes, agenda or transcript with the meeting page's renderer, pinned facts above, scrolling under them; long people lists fold to two names and a count.
- Quote lines (`>`) render in that shared renderer, on the meeting page too.
- A 240 point meetings column beside an open meeting with the Meetings list's own search bar, rows and day groups; Option-Command-Up and Down step, Option-Command-L folds it, the choice is stored, and it steps aside under a 900 point page.
- The player row: transport group with a filled Info Blue play button, Info Blue played bars and white unplayed bars at 3.32 to 1, white and gray time, a speed chip, hover scrubbing line and time; Space unchanged.
- People: a hero block for each section, unnamed voices first with an amber "Action needed" eyebrow and "Name voice", named voices with what voice memory does and the person heard most.
- Tests, screenshots, index and contact sheet, catalog, playbook and user guide.

### Out of Scope
- Settings and Models, and Chat screens.
- The meeting page opened from in-page Search, Timeline or a chat citation: the column belongs to the Meetings view, which the global search panel also opens into, and a citation keeps its way back to the chat.
- A column scope chip: 240 points has no room beside the field; the column follows the folder being browsed.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The four requested changes are built, each shown before and after |
| REQ-002 | No function or shortcut becomes unreachable; new keys are free in the app menu and on the page |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Changed behavior has tests: pane notes and people, quotes, column keys and steps, player row, People order and heroes |
| REQ-005 | The changed screenshots are redrawn and copied, with fixtures only |
| REQ-006 | Catalog, playbook, user guide, screenshot index and contact sheet follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The images in `~/muesli-recovery/052-work/sbs/` show each change before and after.
- **SC-002**: `git apply --check` of `scratch/052.patch` exits 0 on a fresh `d81a564`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | `meeting-notes-view.swift` and `muesli-list-components.swift` are shared | A parallel patch conflicts | Additive changes only: a `compact` option and quote lines; the list components are read, not changed |
| Risk | Two key monitors on the meeting page | A key handled twice | The page passes keys it has no action for; the column takes only its three keys |
| Risk | Unnamed voices first changes the first selection on People | The bar opens on "Name voice" | Intended; playbook and catalog follow |
| Dependency | Patch on `d81a564` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What the user should confirm is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
