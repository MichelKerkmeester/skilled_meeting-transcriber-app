---
title: "Acceptance Criteria: Phase 36: merge-and-land"
description: "The criteria the merge and land packet satisfies before it closes, each with the evidence observed in the merge clone, the main tree and the installed app."
trigger_phrases:
  - "merge and land acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
# Acceptance Criteria: Phase 36: merge-and-land

<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/036-merge-and-land
**Level:** 2
**Status:** Met
**Date:** 2026-12-11
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the merged tree, When the gate runs, Then every test name of both builds' final gate logs runs and every feature, marker and filter of both sides is present | `036-work/logs/gate-1.log` and `gate-2.log`: 2486 union names, `missing 0 new 0`; 24 markers over 30 features; TEST_FILTERS holds both lists (`tasks.md` T005, T007, T021) | Met | - |
| AC-002 | REQ-002 | Given the merged tree, When it is gated and built, Then the gate passes twice and the build prints `ok` | `1954 tests in 164 suites passed` twice; `036-work/logs/build.log` ends with the `ok` line | Met | - |
| AC-003 | REQ-003 | Given the merged tree, When the checkers run, Then they hold the baseline | anchors 1 (`agent-terminal`, also in both source clones), playbook 0, convention 21 and 0 | Met | - |
| AC-004 | REQ-004 | Given the gate, When main is changed, Then the gate was green first | Gate 2 and the build finished before `git apply` on main; main tree `76b7680` equals the gated clone's | Met | - |
| AC-005 | REQ-005 | Given the Skilled Transcriber commits, When they are pushed, Then each has a body, `Spec:` and `Commit-Id:` and `origin/main` holds them | `7b4fd17`, `a5873c6`, `4e91cfa`, `105fe1a`, `86611c6`, `62dd209`, Commit-Id 0000094 to 0000099; `git ls-remote origin main` prints `62dd209` | Met | - |
| AC-006 | REQ-006 | Given the AI Systems mirror commits, When the subtree is compared, Then it equals the nested HEAD tree | `git rev-parse HEAD:"AI Systems/Skilled Transcriber Meeting Transcriptions"` prints `588d294`, the nested `HEAD^{tree}` | Met | - |
| AC-007 | REQ-007 | Given the install, When it is read back, Then backups exist, `status.sh` passes and the history records it | `Skilled Transcriber-2026-12-11-0809.app` present; `status.sh` exit 0, every line `ok`; history row in `62dd209` | Met | - |
| AC-008 | REQ-008 | Given the AI Systems commits, When they are pushed, Then `origin/main` of the AI Systems repo holds them | Pushed on 2026-12-11 with the operator-approved one-push route gate override (the gate flagged the unrelated hub `cli-external-orchestration`): `99f459709..b4a18d139  main -> main`, and `git status -sb` shows `main...origin/main` with nothing ahead | Met | - |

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
`decision-record.md`.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Records closed on 2026-12-18 in the recB lane.

Every criterion is met with observed evidence. AC-008 closed once the operator approved the one-push route gate override and the AI Systems push went through. The pre-rewrite commit ids of AC-005 and AC-006 no longer resolve in this checkout after the 2026-12-17 fresh-history rewrite (108). The merged content is verified at HEAD (app/fork/features.tsv:25-31, app/fork/markers.json:19-25, scripts/fork.sh:79).
<!-- /ANCHOR:closure -->
