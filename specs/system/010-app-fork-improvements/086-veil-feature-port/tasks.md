---
title: "Tasks: Phase 86: veil-feature-port"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil feature port tasks"
importance_tier: "normal"
contextType: "research"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 86: veil-feature-port

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`V` is the Veil source tree at its external read-only path. `S` is `app/muesli-native/sources/muesli-native-app/`. `D` is `app/design-system/`. `P` is `specs/system/010-app-fork-improvements/`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the lane brief, the repo rules and the audit report for this packet. Verify: the brief's deliverables list matches the audit's five open items. Evidence: audit items 1 to 5 are answered in `research/research.md` section 7.
- [x] T002 Inventory the Veil source tree with `rg` and `ls`. Verify: 123 Swift files under `V/Sources/Veil` and no LICENSE file at the root. Evidence: the counts are recorded in `spec.md` Measured Behavior and every inventory row in `research/research.md` section Q1 cites its Veil file.
- [x] T003 Map our app's design system and features with `rg`. Verify: the role map at `D/styles/mapping.md:33-54`, 44 components in `D/components.json` and the absent systems (WidgetKit, CoreBluetooth, Metal, MSAL, Spotify) confirmed by grep. Evidence: `research/research.md` sections Q2 and Q3 cite our files.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Research

- [x] T004 Answer Q1, the full Veil feature inventory. Verify: every row cites its Veil source file. Evidence: `research/research.md` section Q1, 53 rows across six subsections.
- [x] T005 Answer Q2, the UI/UX token mapping onto our design system. Verify: every mapping names our token or component or the new one needed. Evidence: `research/research.md` section Q2.
- [x] T006 Answer Q3, the gap table against our app. Verify: each row classifies present, partial or missing and cites our source files. Evidence: `research/research.md` section Q3.
- [x] T007 Answer Q4, the conflicts, each with a recommendation. Verify: seven conflicts named, among them the 064 placement overlap and the missing LICENSE file. Evidence: `research/research.md` section Q4.
- [x] T008 Answer Q5, the phased port plan. Verify: ten phases named with scope, files, tests, screenshots and risks each, plus the order rationale. Evidence: `research/research.md` section Q5.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Closing

- [x] T009 Scaffold the ten child packets 097 to 106 from the Q5 plan. Verify: each folder holds spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json and `scripts/done-check.sh`. Evidence: `ls` of each folder under `P/`.
- [x] T010 Register this packet and the ten children in the parent. Verify: phase map rows 86 and 97 to 106 in `P/spec.md`, eleven new children_ids entries in `P/graph-metadata.json` and a log line in `P/goal.md`. Evidence: the parent diff in the r086 lane commits.
- [x] T011 Close this packet's records. Verify: `spec.md` Status reads Done, the false generated research block is replaced, and `plan.md`, `tasks.md`, `checklist.md` and `implementation-summary.md` exist. Evidence: this file and the packet folder listing.
- [x] T012 Validate every touched packet. Verify: `validate.sh --strict` prints `RESULT: PASSED` for this packet, for each child 097 to 106 and for the parent with `--no-recursive`. Evidence: the validator outputs recorded in `implementation-summary.md` and in the lane summary at `lanes/r086-summary.md`.
- [x] T013 Run each child done-check once. Verify: planning legs print OK and build legs print FAIL with the planned, not built message, so each script exits 1. Evidence: the done-check outputs recorded in the lane summary.
- [x] T014 Commit each packet locally on branch `r086` with the Spec trailer, no push. Verify: `git log` shows one commit per child, one for the parent registration and the closing commits for this packet. Evidence: the commit list in the lane summary at `lanes/r086-summary.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]` Evidence: every task above carries its evidence line.
- [x] No `[B]` blocked tasks remaining Evidence: no task in this file carries `[B]`.
- [ ] Manual verification passed Left open: the six product decisions and three runtime checks in `research/research.md` section 6 are the operator's and stay open by design.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `research/research.md`
- **Successor**: See `../097-veil-port-foundation/spec.md`
<!-- /ANCHOR:cross-refs -->

---
