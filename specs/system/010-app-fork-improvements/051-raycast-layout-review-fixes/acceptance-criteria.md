---
title: "Acceptance Criteria: Phase 51: raycast-layout-review-fixes"
description: "The criteria the review fixes satisfy before they close, each with evidence observed in the clone at 855f64e."
trigger_phrases:
  - "raycast layout review fixes acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 51: raycast-layout-review-fixes

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/051-raycast-layout-review-fixes
**Level:** 2
**Status:** Closed on 2026-12-18 in the recB lane as done
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the review's gap list, When the pass ends, Then each gap is fixed or listed with its reason | Fixed and open lists in `implementation-summary.md`; side-by-side images in `~/transcriber-recovery/051-work/sbs/` viewed | Met | - |
| AC-002 | REQ-002 | Given the iCloud button leaves the search bars, When a person needs sync, Then the action panel offers it | `DashboardICloudSyncAction` in the Meetings, Dictations and Timeline screen actions; the panel test `iCloudSyncAction` passes | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | `gate1.log` and `gate2.log`: `Test run with 2078 tests in 191 suites passed` (baseline 2068); `build.log`: `ok    .../transcriber-fork-recovery-051/stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it | 10 new tests and 6 updated in seven test files, all passing in both gates | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and set beside the mockups | `render-after.log`: `wrote 105 pictures`; the 34 pictures this change touches copied (30 screens, 4 components); ten side-by-side images at one scale | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with no finding outside the `855f64e` set, playbook 0, convention 21 and 0; `check_set.py` prints `RESULT: PASS` | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Closed on 2026-12-18 in the recB lane as done.

Every row is `Met` from evidence observed in the clone at 855f64e on 2026-12-12 (the gate passed twice at 2078 tests in 191 suites and the build printed its `ok` line). The rows stay Met because they record what was observed at landing. The work landed through later packets, and some areas were later replaced on purpose: 052-raycast-layout-user-feedback-1 replaced the plain-line pane agenda with markdown, 054-raycast-shared-search replaced the system-sheet search panel with a fading overlay, 061-component-library/002-atoms replaced `TimelineStatlineSwitchStyle` with shared `TranscriberSwitchStyle`, and 053 plus the later palette moved surfaces to the warm ladder. The patch artifact `scratch/051.patch` is gitignored and absent and 855f64e is not an ancestor of HEAD, so the patch check cannot re-run. The code is verified at HEAD instead. The real-window titlebar strip check on macOS 14 and the side-by-side image review in `~/transcriber-recovery/051-work/sbs/` stay with the operator.
<!-- /ANCHOR:closure -->
