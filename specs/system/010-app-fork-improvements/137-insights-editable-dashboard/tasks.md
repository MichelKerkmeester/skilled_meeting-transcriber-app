---
title: "Tasks: Arrange, hide and add the cards of Insights on the page itself"
description: "Tasks for arranging, hiding and adding the cards of Insights in place."
trigger_phrases:
  - "insights editable dashboard tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Arrange, hide and add the cards of Insights on the page itself

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`. When `spec.md` declares a Watch Set, a `[x]` task appends `[VERIFIED_AT:<sha>]` naming the commit its Verify ran at, plus `:<digest12>` copied from the `expected_digest` detail EVIDENCE_STATE_FINGERPRINT prints with `--digests`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 List every card, its section anchor and every key of the page (`app/native/sources/native-app/insights-view.swift`). Verify: the list stands in the build summary. [VERIFIED_AT:4f5b419e5:a117f4248c9d]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Add the cards, the layout value, its packing and its store (`app/native/sources/native-app/insights-layout.swift`). Verify: the layout tests print `issues 0`. Evidence: `InsightsCardLayoutTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:16e04535cdc9]
- [x] T003 Draw the page from the layout, with the standard order equal to today (`app/native/sources/native-app/insights-view.swift`). Verify: the present Insights suites print `issues 0`. Evidence: `InsightsTests`, `InsightsLayoutTests` and `InsightsBklitChartTests` print `issues 0` [VERIFIED_AT:e1f0e2e30:eeb8701e0da0]
- [x] T004 Add the Cards button with its menu, Reset layout, Undo and Redo on the page (`app/native/sources/native-app/insights-view.swift`). Verify: show, hide, reset and undo tests print `issues 0`. Evidence: `InsightsCardLayoutTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:5cec2389395a]
- [x] T005 Add grip, Hide button, right-click menu and drop mark (`app/native/sources/native-app/insights-card-editing.swift`). Verify: the hide tests print `issues 0`. Evidence: `InsightsCardLayoutTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:c9a566c519a9]
- [x] T006 Add the drag, which moves offsets only and commits at a crossing (`app/native/sources/native-app/insights-card-editing.swift`). Verify: the card run counter stays within its budget. Evidence: `InsightsCardLayoutTests` and `WindowResizePageWidthsTests` print `issues 0` [VERIFIED_AT:e1f0e2e30:462b25e062c5]
- [x] T007 Add arrow keys and VoiceOver actions (`app/native/sources/native-app/insights-card-editing.swift`). Verify: their tests print `issues 0`. Evidence: `InsightsCardLayoutTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:bcee478de08a]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Write the suite and put it into the gate and a shard (`app/native/tests/transcriber-tests/insights-card-layout-tests.swift`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0. [VERIFIED_AT:e1f0e2e30:50e6c07283d1]
- [x] T009 Compile and run the suites of the changed files (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: all Insights suites print `issues 0` [VERIFIED_AT:e1f0e2e30:fc5bcca475f0]
- [x] T010 Draw the controls, a drag and hidden cards wide, narrow, at 100 and 150 percent and look at them (`app/assets/screenshots/`). Verify: each picture is named with what it shows. Evidence: pictures 21aa to 21al show the grip and Hide button, the Cards menu, a held card, two hidden cards, all cards hidden and one narrow column, each at 100 and 150 percent [VERIFIED_AT:e1f0e2e30:1f336b6019d1]
- [x] T011 Update component page, manifest, catalog, playbook, both skills and changelog (`app/`). Verify: all checkers print `violations=0`. Evidence: the checkers print `violations=0` [VERIFIED_AT:e1f0e2e30:f0bc54fa7445]
- [x] T012 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`. Evidence: `validate.sh --strict --quiet` prints `RESULT: PASSED` [VERIFIED_AT:e1f0e2e30:46593d96a5a3]
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: `spec.md` section 4 [VERIFIED_AT:e1f0e2e30:4305ae0d1043]
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: `plan.md` section 3 [VERIFIED_AT:e1f0e2e30:7bb592508282]
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `scripts/checks/convention_check.py app` prints `violations=0` Evidence: it prints `violations=0` [VERIFIED_AT:e1f0e2e30:691e42b07796]
- [x] CHK-011 [P0] The compile log holds no error Evidence: the compile ends with `exit=0` [VERIFIED_AT:e1f0e2e30:dbca04b06cf5]
- [x] CHK-012 [P1] Comments explain the durable why and name no packet or task Evidence: the convention checker reads every changed file [VERIFIED_AT:e1f0e2e30:88b98a5836b1]
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The Insights suites and the new suite print `issues 0` Evidence: the run named in the verification table [VERIFIED_AT:e1f0e2e30:55878649466b]
- [x] CHK-021 [P0] Tests use a store of their own, never the settings of the app Evidence: each test makes a store of its own [VERIFIED_AT:e1f0e2e30:f1003f043afc]
- [x] CHK-022 [P1] Damaged, unknown and missing card names are tested Evidence: `InsightsCardLayoutTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:5a962db73f86]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Only card names are stored Evidence: the store holds card names and nothing else [VERIFIED_AT:e1f0e2e30:fb7dc0224046]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Changelog, catalog, playbook, design system and both skills describe the controls as built Evidence: `app/changelog/v0.1.1.0.md`, both skills, catalog, playbook and component page name them [VERIFIED_AT:e1f0e2e30:144ad5c63cfa]
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Logs and trial pictures live outside the tracked tree Evidence: they stand in the recovery folder outside the repository [VERIFIED_AT:e1f0e2e30:d8f702358f37]
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|---|---|---|
| P0 Items | 7 | 7/7 |
| P1 Items | 4 | 4/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-25
<!-- /ANCHOR:summary -->

---
