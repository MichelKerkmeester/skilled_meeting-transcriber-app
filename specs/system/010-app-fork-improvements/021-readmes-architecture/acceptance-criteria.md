---
title: "Acceptance Criteria: Phase 21: readmes-architecture"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "readmes architecture acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/021-readmes-architecture"
    last_updated_at: "2026-12-06T19:00:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-021-readmes-architecture"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 21: readmes-architecture

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/021-readmes-architecture
**Level:** 2
**Status:** In Review
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the 19 folders, When each README is validated, Then none reports a blocking error | `for d in $(cat specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/folders.txt); do python3 -I .skilled/skills/sk-doc/shared/scripts/validate_document.py "transcriber-app/$d/README.md" > /dev/null \|\| echo "$d"; done \| wc -l` prints 0. Observed: prints 0, in the auto mode and with `--type code_folder --no-exclude` | Met | - |
| AC-002 | REQ-002 | Given the architecture document, When its numbered sections are counted, Then there are eight in the template's order | `grep -c '^## [1-8]\. ' transcriber-app/ARCHITECTURE.md` prints 8 and `validate_document.py` exits 0. Observed: prints 8 and the validator exits 0 | Met | - |
| AC-003 | REQ-003 | Given every README, When each backticked code file name is looked up in its folder, Then every one exists | The name check prints nothing for all 19 folders, recorded in `scratch/baseline.txt`. Observed: `check_readme_references.py` prints `files=20 pass=20 fail=0`, recorded in `scratch/baseline.txt` | Met | - |
| AC-004 | REQ-004 | Given the commit of this phase, When its changes outside documents and the fork layer are listed, Then only two manifests changed and only `exclude` lines | `git show --name-status --format= "$(cat specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/commit.txt)" \| grep -v '\.md$' \| grep -vc 'fork/conversion/fork-delta.txt'` prints 2 and `python3 -I scratch/manifest_proof.py <old> <new>` prints `equal-after-strip` for each of the two manifests, old from the commit before and new from the commit. Reworded on 2026-12-08 on the operator's answer `Reword to the strip proof`, because three one-line targets changed in place. Observed at `6ac175b`: 2, then `equal-after-strip entries=9` and `equal-after-strip entries=2`. A control with one changed path prints `DIFFERS` | Met | - |
| AC-005 | REQ-005 | Given the tree after the phase, When the whole list and the build run, Then both pass | `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`, and the last line of `bash scripts/fork.sh build` starts with `ok`. Observed: 906 tests in 43 suites, `gate exit=0`, 904 equal names, and the build's last line starts with `ok` | Met | - |
| AC-006 | REQ-006 | Given the staged app, When it is searched for README files, Then the count equals the count before the phase | `find "$C/stage/Skilled Transcriber.app" -name README.md \| wc -l` prints the number in `scratch/baseline.txt`. Observed: prints 1, the number in `scratch/baseline.txt` | Met | - |
| AC-007 | REQ-007 | Given the new documents, When they are searched for an em dash, Then none is found | The voice check of `tasks.md` prints 0. Observed: prints 0, and `scratch/voice_check.py` prints `punctuation=0` | Met | - |
| AC-008 | REQ-008 | Given the review part of this phase, When its summary is read, Then it lists two lineages with three iterations each and a verdict | `review-report.md` of the new part in `specs/system/013-phase-reviews/review/` names a verdict and the merged counts. Observed: part `013-phase-reviews-pt-15`, two lineages with three iterations each, verdict FAIL with P0 0, P1 1, P2 11. The P1 is fixed (`scratch/review-triage.txt`) | Met | - |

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

**Closeable:** No. The phase is built in the working tree on 2026-12-07, unstaged. It is not committed and not pushed.

All eight rows are Met. AC-004 was observed after the commit `6ac175b` on 2026-12-08, with the strip proof the operator chose in place of the grep. No row is waived.
<!-- /ANCHOR:closure -->
