---
title: "Acceptance Criteria: Phase 29: app-intents-build"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "app intents build acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/029-app-intents-build"
    last_updated_at: "2026-12-08T21:00:00Z"
    last_updated_by: "planning-session"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-029-app-intents-build"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions:
      - "Plan a phase for it, 2026-12-08"
      - "Before 026 (Recommended), 2026-12-08"
      - "Always xcodebuild (Recommended), 2026-12-08"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 29: app-intents-build

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/029-app-intents-build
**Level:** 2
**Status:** In progress
**Date:** 2026-12-08
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list`, `gate_names`, `lib_run`, `sig_hash`, `ent_hash` and `timed` are the functions in the `tasks.md` notation block. `$C`, `$SC`, `$K` and `$STAGED` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the edited `cmd_build`, When `bash scripts/fork.sh build` runs, Then it builds through xcodebuild into the fork cache and the staged app holds the metadata | `timed fork-build-warm bash scripts/fork.sh build` prints `exit=0`, `tail -n 1 "$C/timed-last.log"` starts with `ok` and ends with `Shortcuts metadata`, `ls "$STAGED/Contents/Resources" \| grep -c appintents` prints 1 and `ls "$C/xcodebuild/release/Build/Products/Release" \| grep -cx 'Muesli.app'` prints 1 | Met | - |
| AC-002 | REQ-002 | Given three doctored copies of the staged app, When `verify_shortcuts` runs on each, Then each fails with its own message and the untouched app passes | `scratch/negative.txt` holds the exit code 1 and the message for `none`, `bad` and `short`, and `lib_run verify_shortcuts "$STAGED"` exits 0 and prints nothing. `grep -c 'verify_shortcuts "${app}"' scripts/fork.sh` prints 1, so `verify_app` calls it | Met | - |
| AC-003 | REQ-003 | Given the staged app and the build of today, When signature, entitlements, LocalVQE and the deep signature check are compared, Then nothing differs | `sig_hash "$STAGED"` and `ent_hash "$STAGED"` equal the `sig=` and `ent=` lines of `scratch/before.txt`, `codesign --verify --deep --strict "$STAGED"` exits 0 and `muesli_localvqe_runtime_is_complete "$STAGED/Contents/MacOS"` exits 0 | Met | - |
| AC-004 | REQ-004 | Given the tree after the phase, When the whole filter list runs, Then it passes with the baseline counts and the same test names | `gate "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and `gate exit=0`, `gate_names \| diff - "$SC/gate-names-before.txt"` prints nothing and `git diff -U0 HEAD -- scripts/fork.sh \| grep -cE '^[-+]  [A-Za-z]+Tests$'` prints 0 | Met | - |
| AC-005 | REQ-005 | Given the tree after the phase, When the app folders and the delta check are compared with the baseline, Then nothing under `native/` or `scripts/` changed and the delta line is the same | `git diff --quiet HEAD -- muesli-app/native muesli-app/scripts` exits 0 and `tail -n 1 "$SC/delta-after.txt"` equals `tail -n 1 "$SC/delta-before.txt"` | Met | - |
| AC-006 | REQ-006 | Given the probe and the real build, When their times are written down, Then four labelled lines are on file | `grep -cE '^(before-warm\|xcodebuild-cold\|xcodebuild-warm\|fork-build-warm) seconds=[0-9]+ exit=0$' "$SC/build-time.txt"` prints 4 | Met | - |
| AC-007 | REQ-007 | Given the six documents, When they are searched for the old statement, Then no live statement is left and the new rule is named | `grep -rn 'without Shortcuts metadata\|The build of this fork carries none' muesli-app scripts \| grep -v 'Superseded by ADR-012' \| grep -v '^muesli-app/AGENTS.md' \| wc -l` prints 0, `grep -c 'MUESLI_USE_XCODE_BUILD=1' muesli-app/fork/README.md` prints 1 or more and `grep -c '^| ADR-012' muesli-app/ARCHITECTURE.md` prints 1 | Met | - |
| AC-008 | REQ-008 | Given the commit of this phase, When its files are listed, Then it holds the six files of the scope table and no other | `git show --stat --format= "$(cat specs/system/010-app-fork-improvements/029-app-intents-build/scratch/commit.txt)" \| wc -l` prints 7 and the six names are `scripts/fork.sh`, `muesli-app/fork/README.md`, `muesli-app/ARCHITECTURE.md`, the playbook file, the catalog file and `references/history-and-open-items.md` | Unmet | - |
| AC-009 | REQ-009 | Given the staged build and the sample of phase 026, When the operator runs MUE-228 by hand, Then the verdict is on file and the sample holds the scenario | `scratch/lane-check.txt` holds `MUE-228 PASS`, or `MUE-228 SKIP` with a named blocker, and `grep -c '^MUE-228$' specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt` prints 1 | Unmet | - |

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
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No. AC-001 to AC-007 are Met. AC-008 waits for the commit and AC-009 for the operator's run.

Built on 2026-12-09. The evidence of AC-001 to AC-007 is in `scratch/` and in the implementation summary. AC-008 needs the operator's go-ahead for the commit. AC-009 needs the operator's by-hand run of MUE-228, and the install belongs to phase 026.
<!-- /ANCHOR:closure -->
