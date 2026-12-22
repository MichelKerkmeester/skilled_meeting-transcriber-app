---
title: "Implementation Summary"
description: "The merge tool and the new fork.sh repin were built and verified on 2026-12-09, landed as 9fb527b7 and retired by 076-retire-upstream-repin on 2026-12-14. The records closed on 2026-12-18 in the recB lane as superseded."
trigger_phrases:
  - "upstream update implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/025-upstream-update"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 025 records in the recB lane on 2026-12-18"
    next_safe_action: "None: superseded by 076-retire-upstream-repin, records closed"
    packet_purpose: "Purpose: `fork.sh repin` takes an upstream release into the converted and renamed tree as a rehearsed three-way merge, names new files by the rule, proves that no upstream change was lost and leaves only real conflicts to a person."
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-025-upstream-update"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 025-upstream-update |
| **Completed** | Built on 2026-12-09, landed as 9fb527b7 the same day, retired by 076-retire-upstream-repin on 2026-12-14, records closed on 2026-12-18 in the recB lane |
| **Status** | Superseded: replaced by 076-retire-upstream-repin, closed on 2026-12-18 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 25: upstream-update

`fork.sh repin` takes an upstream release into the converted and renamed tree as a rehearsed three-way merge, names new files by the rule, checks file by file that no upstream change was lost and leaves only real conflicts to a person. No upstream release was taken in and no file of the app changed.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `transcriber-app/fork/conversion/upstream_merge.py` | Created | The merge and the fidelity check |
| `transcriber-app/fork/conversion/test_upstream_merge.py` | Created | 28 tests on synthetic repositories |
| `scripts/fork.sh` | Modified | The new `repin`, `swap_tree`, offline `status`, one comment |
| `transcriber-app/fork/conversion/logic_diff.py` | Modified | Finds the pin file under `fork/`, builds its rename matcher once |
| `transcriber-app/fork/conversion/test_logic_diff.py` | Modified | One test for the pin file |
| `transcriber-app/fork/conversion/fork-delta.txt` | Modified | 15 `only-old` lines gone |
| `transcriber-app/fork/README.md` | Modified | The procedure and the new command |
| `transcriber-app/fork/conversion/README.md` | Modified | The new tool |
| `USER-GUIDE.md` | Modified | One paragraph on a new release |
| `references/history-and-open-items.md` | Modified | One dated line |
All of these files were deleted on purpose by 076-retire-upstream-repin (the operator's decision of 2026-12-14). At the recB head `grep -nE 'repin|UPSTREAM\.json|upstream_merge' scripts/fork.sh` prints nothing, `scripts/fork.sh:589-592` dispatches only `status`, `build` and `install`, `app/fork/conversion/` holds only the four checkers, their tests, `exclusions.txt` and the README, and `app/fork/README.md:185-187` carries "UPSTREAM AS AN IDEAS REFERENCE" instead of the procedure.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

`codex` wrote the tool and a `vibe` worker wrote its tests from one contract, without sight of each other. A `go` worker wrote the new `repin`. The orchestrator fixed six points in it, drove it end to end against a synthetic upstream, had two read-only DeepSeek reads, ran a trial merge of `v0.8.5` in a scratch clone and ran the two-lineage review. Defects found by those steps were each shown by a failing check before the fix, among them: a failed move of the old tree reported as success, a failed copy into the build folder followed by tests of the earlier source, a case-only rename that kept the old spelling and a second retry that deleted a hand-resolved rehearsal.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Merge per file, not a rewritten patch | A three-way merge conflicts only where both sides changed the same lines |
| A fidelity check against upstream at the target | It shows that no file outside the conflicts and the fork's own changes differs from upstream |
| Tests written without sight of the tool | They then check the contract |
| The decisions of the night | Listed in section 10 of `spec.md` |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Tool tests | `Ran 289 tests` before, `Ran 318 tests` after, `OK` |
| `bash -n` and `shellcheck` | No output |
| End to end, synthetic upstream | 36 checks, `failures=0` |
| Trial `repin v0.8.5` in a clone | `merged=182 conflicts=104 added=2 deleted=440 renamed=0 skipped=17`, exit 1, nothing changed |
| `--resume` on that trial after taking upstream's side | `fidelity=ok left=12`, swap done in the clone. Run before the review fixes |
| Delta | `delta=same files=71` before, `delta=same files=56` after |
| Gate | 906 tests in 43 suites, exit 0, the same 904 names as the baseline |
| Build | `ok` line ending `fork settings, fork markers` |
| Checkers | `violations=0` for conventions, `entries=229 anchors=510 violations=0`, `scenarios=229 entries=229 violations=0` |
| RecB lane re-check 2026-12-18 | Goal criterion 6 re-run against 9fb527b7 exits 0, and no repin reference remains in scripts/fork.sh. The validator on this folder prints RESULT: PASSED |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The fidelity check judges whole files.** A change lost while a conflict is resolved in a file the fork had already changed passes it.
2. **No release has been taken in.** The trial merged backwards to an older tag and resolved crudely, so the result was never built.
3. **Many conflicts to expect.** The trial reported 104 conflicted files. Phase 026 measures a forward update.
4. **The review fixes were not reviewed again.** Tests and end-to-end runs cover them.
5. **Landed, then retired.** The work landed as 9fb527b7 on 2026-12-09 and 076-retire-upstream-repin deleted it on the operator's decision of 2026-12-14. The push proof no longer resolves after the 2026-12-17 fresh-history rewrite (108), and a push is the operator's step, so the goal's push criterion stays unticked. No operator action remains for this packet.
6. **Seen and left, because they predate this phase.** `verify_app` passes when the settings file cannot be parsed, and `status` prints a blank count for an unsafe remove entry.
7. **The scratch evidence is local by design.** `scratch/` is gitignored (`.gitignore:41`), so `rehearsal.txt` and `commit.txt` are absent from a fresh clone. Their observed values are preserved in acceptance-criteria.md and goal.md.
<!-- /ANCHOR:limitations -->

---
