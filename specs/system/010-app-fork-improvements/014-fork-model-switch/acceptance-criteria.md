---
title: "Acceptance Criteria: Phase 14: fork-model-switch"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "fork model switch acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/014-fork-model-switch"
    last_updated_at: "2026-12-06T23:30:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Recorded commit 7170b88, pushed. All 12 criteria are Met"
    next_safe_action: "Start phase 015 015-file-names"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-014-fork-model-switch"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 14: fork-model-switch

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/014-fork-model-switch
**Level:** 2
**Status:** Built, committed as `7170b88` and pushed
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the pinned tag and the patches, When a fresh clone applies them and drops the removed paths, Then it equals the tree | `grep -c 'diff lines: 0' specs/system/010-app-fork-improvements/014-fork-model-switch/scratch/provenance.txt` prints 1 and the file holds a 40 character commit id Observed 2026-12-06: 1, and the file holds `c5f9dd3a445c022dee38649e7e7ab648b611831b`. 16 patches, no `failed` line | Met | - |
| AC-002 | REQ-002 | Given the edited script, When `repin` is called with `latest` and with a tag, Then it exits 2 both times and no file changes | `bash scripts/fork.sh repin latest; echo "exit=$?"` prints `exit=2`, the same for `repin v0.8.5`, and `git status --short` is the same before and after Observed 2026-12-06: `exit=2` for `repin latest` and for `repin v0.8.5`, and `untouched` | Met | - |
| AC-003 | REQ-003 | Given the edited script, When the build runs and five functions are compared with the commit before, Then the build ends with the same `ok` line and the functions are identical | The last line of `bash scripts/fork.sh build` ends with `fork settings, fork markers` and the byte check prints 0 Observed 2026-12-06: the build's last line is the unchanged `ok` line, `build exit=0`, and the byte check prints 0 | Met | - |
| AC-004 | REQ-004 | Given the upstream base and the tree, When the delta is written and checked, Then it matches the files the patches name | `delta_check \| tail -n 1` starts with `delta=same` and `specs/system/010-app-fork-improvements/014-fork-model-switch/scratch/provenance.txt` explains each exception Observed 2026-12-06: `delta=same files=54`. The two exceptions, `README.md` and one `only-old` line, each have a reason in the file | Met | - |
| AC-005 | REQ-005 | Given the edited script, When `status` runs, Then its first line names the base and the model | `bash scripts/fork.sh status \| head -n 1 \| grep -c 'tree is the source'` prints 1 Observed 2026-12-06: 1. Exit 0 | Met | - |
| AC-006 | REQ-006 | Given the pin file, When it is parsed, Then the old keys hold their values and the three new keys exist | The `python3 -c` command of the pin file task prints `source-tree v0.8.6 2 40` Observed 2026-12-06: `source-tree v0.8.6 2 40`. `patches_last_commit` is there too | Met | - |
| AC-007 | REQ-007 | Given the fork README, When it is read, Then it states the model and holds the hand procedure for an upstream release | `grep -c 'never the tree' transcriber-app/fork/README.md` prints 0 and `grep -c 'TAKING AN UPSTREAM RELEASE' transcriber-app/fork/README.md` prints 1 Observed 2026-12-06: 0 and 1. The overview states the model and section 4 holds the hand procedure | Met | - |
| AC-008 | REQ-008 | Given the commit of this phase, When its files and the marker literals are compared with the commit before, Then no app file changed and the literals are the same list | `git diff --quiet HEAD~1 HEAD -- transcriber-app/native transcriber-app/scripts transcriber-app/fork/settings.json` exits 0 after the commit, and `diff <(git show HEAD~1:transcriber-app/fork/markers.json \| python3 -c 'import json,sys; print("\n".join(sorted(json.load(sys.stdin).values())))') <(python3 -c 'import json; print("\n".join(sorted(json.load(open("transcriber-app/fork/markers.json")).values())))')` prints nothing Observed 2026-12-06: before the commit: `git status --short -- transcriber-app/native transcriber-app/scripts transcriber-app/fork/settings.json` prints nothing and the literal comparison against `HEAD` prints nothing. After commit `7170b88`, run against `7170b88~1` and `7170b88`: the `git diff --quiet` exits 0 and the literal comparison prints nothing | Met | - |
| AC-009 | REQ-009 | Given the review part of this phase, When its summary is read, Then it lists two lineages with three iterations each and a verdict | `review-report.md` of the new part in `specs/system/013-phase-reviews/review/` names a verdict and the merged counts Observed 2026-12-06: part `013-phase-reviews-pt-08` holds 2 lineages with 3 iterations each. Verdict FAIL on the coverage gate of one lineage, P0 0, P1 2, P2 17. One P1 is fixed and one is answered | Met | - |
| AC-010 | REQ-010 | Given the landed phase, When the folder, the feature list and the recorded commit are read, Then the folder is gone and history holds every patch | `test ! -e transcriber-app/fork/patches && echo gone` prints `gone`, `tail -n +2 transcriber-app/fork/features.tsv \| wc -l` prints the `patches=` value of `specs/system/010-app-fork-improvements/013-code-conventions/scratch/counts.txt`, and `git ls-tree --name-only "$(python3 -c 'import json; print(json.load(open("transcriber-app/fork/UPSTREAM.json"))["patches_last_commit"])')" transcriber-app/fork/patches/ \| wc -l` prints the same number Observed 2026-12-06: `gone`, 16 and 16 | Met | - |
| AC-011 | REQ-011 | Given the landed phase, When the repository is searched for readers of the folder, Then only the README's history line names it | `git grep -lE 'fork/patches\|PATCH_DIR\|patch_files' -- . ':!specs' ':!references/history-and-open-items.md'` prints `transcriber-app/fork/README.md` only, `grep -c 'fork/patches' transcriber-app/fork/README.md` prints 1, `grep -cE 'PATCH_DIR\|patch_files' scripts/fork.sh` prints 0 and `bash scripts/fork.sh status` exits 0 Observed 2026-12-06: the grep prints `transcriber-app/fork/README.md` only, 1, 0, and status exits 0 | Met | - |
| AC-012 | REQ-012 | Given the rekeyed marker file, When its keys are compared with the feature list and the build runs, Then every key is a feature name and the build ends with `fork markers` | `python3 -c 'import json,csv; f={r[0] for r in csv.reader(open("transcriber-app/fork/features.tsv"),delimiter="\t")}; print(sorted(set(json.load(open("transcriber-app/fork/markers.json")))-f))'` prints `[]` and the build's last line ends with `fork settings, fork markers` Observed 2026-12-06: `[]`, and the build's last line ends with `fork settings, fork markers` | Met | - |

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

**Closeable:** Yes. Every row above is Met on 2026-12-06. The commit task, T025, is done: commit `7170b88`, pushed to `origin/main`. The fan-out review ran and its verdict is FAIL: the coverage gate failed in one lineage and stays failed, and no further review part ran. Of its two P1 findings one is fixed and one is answered, because `HEAD` has the same defect. AC-008 was checked in its form before the commit and ran again after it.

The build ran on 2026-12-06 at commit `c5f9dd3`. Nothing was installed.
<!-- /ANCHOR:closure -->
