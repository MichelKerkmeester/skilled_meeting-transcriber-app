---
title: "Tasks: Phase 36: merge-and-land"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "merge and land tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 36: merge-and-land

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
| `[S]` | Skipped, with the reason |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`C` is the merge clone `~/transcriber-recovery/merge-036`, cloned from the main repo at `a46e415`. The older `~/transcriber-recovery/merge` from 2026-12-10 was left alone rather than overwritten. `W` is the work folder `~/transcriber-recovery/036-work`, which holds the resolver, the name extractor, the commit groups, the commit messages and the logs. The gate is `~/transcriber-recovery/035-work/bin/gate.sh` with `TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-036`. No workers were dispatched.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Check both inputs (`034.patch`, `035.patch`). Verify: `git diff --binary a46e415` in each source clone reproduces its patch byte for byte (`cmp` silent), 120 and 156 files, and both clones have `a46e415` as merge base.
- [x] T002 Clone and apply 034 (`C`). Verify: `git apply --index 034.patch` exits 0, committed locally as `f903a36`.
- [x] T003 Scaffold this packet. Verify: `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md` and `implementation-summary.md` exist and were filled by hand.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Apply 035 three way (`C`). Verify: 26 files reported `U`; `settings-view.swift` merged cleanly.
- [x] T005 Resolve the conflicts (`W/bin/resolve.py`). Verify: `resolved 26 unresolved []`; no conflict marker left in any staged path. Append conflicts in `scripts/fork.sh` TEST_FILTERS, `features.tsv`, `markers.json`, the catalog feature table and the history rows keep 034's lines then 035's; `fork-delta.txt` keeps the sorted union; `fork/README.md` keeps 034's settings sentence with the WAV default; the 19 catalog entries differed only in `line N` and took 034's side.
- [x] T006 Recompute anchors (`~/transcriber-recovery/032z/bin/fix_anchors3.py`). Verify: `fixed 21 skipped 0`.
- [x] T007 Recount the marker sentence (`transcriber-app/fork/README.md`). Verify: `markers.json` parses with 24 entries, `features.tsv` names 30 features and 6 have none, the sentence reads "Today twenty-four features have an entry, and six have none".
- [x] T008 Write the hand-back (`scratch/merge.patch`, `scratch/merge.files.txt`). Verify: 243 files, `git apply --check` on the main tree at `a46e415` exits 0.
- [x] T009 Land on main. Verify: `git apply` exits 0, `git diff --name-only` equals `merge.files.txt` (243 paths), and after the commits the main tree hash `76b7680` equals the merge clone's.
- [x] T010 Commit the series with trailers. Verify: `7b4fd17` recording and `a5873c6` models (Spec 034), `4e91cfa` notes and capabilities and `105fe1a` UI polish (Spec 035), `86611c6` docs (Spec 036), Commit-Id 0000094 to 0000098.
- [x] T011 Push the Skilled Transcriber repo. Verify: `git ls-remote origin main` prints `86611c6`, later `62dd209`.
- [x] T012 Mirror into AI Systems (`git update-index --add --remove -z --stdin`). Verify: 243 staged paths, none outside the Skilled Transcriber folder; commit `a6d8f8e8d` (Commit-Id 0001276, no Spec trailer); its Skilled Transcriber subtree equals nested `76b7680`.
- [x] T013 Push AI Systems. Blocked at first: the pre-push route gate refused because the Skilled hub `cli-external-orchestration` has a stale manifest, which this packet did not touch. Resolved on 2026-12-11 with the operator-approved one-push route gate override. Evidence: AC-008 records `99f459709..b4a18d139 main -> main`.
- [x] T014 Install from the main tree. Verify: the newest meeting from `transcriber-cli meetings list --limit 1` is `completed` (a live meeting is stored as `recording`), Skilled Transcriber quit through `osascript`, `fork.sh build` printed `ok`, `fork.sh install` wrote `Skilled Transcriber-2026-12-11-0809.app` and `config-backup-2026-12-11-0809.json`.
- [x] T015 Record the install (`references/history-and-open-items.md`). Verify: Skilled Transcriber commit `62dd209` (Spec 036, Commit-Id 0000099) pushed; AI Systems commit `b4a18d139` (Commit-Id 0001277) local, subtree equals nested `588d294`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Gate twice on the merged tree. Verify: `W/logs/gate-1.log` and `gate-2.log` print `1954 tests in 164 suites passed`, gate exit 0. 034 alone had 1853 in 151 and 035 alone 1886 in 153 over a base of 1785 in 140, so the sum is exact.
- [x] T021 Names of both builds present. Verify: the union of the names in 034's `gate-final-2.log` and 035's `refine/gate-final2.log` is 2486; both merged runs print `missing 0 new 0`.
- [x] T022 Build in the merge cache. Verify: `W/logs/build.log` ends with `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`.
- [x] T023 Checkers. Verify: anchors `violations=1` (the `agent-terminal` line in both source clones too), playbook `violations=0`, convention sources `violations=21`, tests `violations=0`.
- [x] T024 No em dashes. Verify: added lines of the merged diff and every commit message hold 0.
- [x] T025 Installed app. Verify: `codesign --verify --deep --strict` passes; `scripts/status.sh` exits 0 with every line `ok`; `transcriber-cli transcribe --help` lists `granite-speech-4.1` and `voxtral-mini`; `find /Applications/Skilled Transcriber.app -name '*.metallib'` finds 0.
- [S] T026 Metal Toolchain before install. Skipped: `xcodebuild -showComponent MetalToolchain` still said `uninstalled` at 08:00 after polling from about 07:28, so the install went ahead without it, as the brief allows.
- [S] T027 Playbook scenarios on the installed app. Not run: no scenario was in this packet's scope.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] Every task is `[x]`, `[S]` with its reason, or `[B]` with its blocker
- [x] No `[B]` blocked task remains. Evidence: T013 was blocked on the route gate, then closed on 2026-12-11 with the operator-approved one-push override, and AC-008 records the push `99f459709..b4a18d139 main -> main`
- [x] The full gate passed twice on the merged tree
- [x] The verification checklist below is marked with evidence
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Closure**: See `implementation-summary.md` and `acceptance-criteria.md`
- **Inputs**: See `../034-recording-and-models/` and `../035-ui-build/`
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

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: REQ-001 to REQ-008.
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: the resolution rules in section 3.
- [x] CHK-003 [P1] Dependencies identified and available. Evidence: plan.md section 6.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Convention checks pass. Evidence: 21 for sources and 0 for tests, the baseline.
- [x] CHK-011 [P0] No build errors. Evidence: both `fork.sh build` runs printed `ok`.
- [x] CHK-012 [P1] Conflicts keep both sides. Evidence: T005, T007, T021.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The full gate passes twice. Evidence: T020.
- [x] CHK-021 [P0] No test of either build lost. Evidence: T021.
- [x] CHK-022 [P1] The installed app reads back. Evidence: T025.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No private data read. Evidence: no file under `meeting-notes/`, `config.json`, `local-settings.json` or the app data folder was opened; the recording check read only id, status and start time through `transcriber-cli`.
- [x] CHK-031 [P0] Only owned paths staged. Evidence: the peer's untracked `specs/system/014-competitor-research/` stayed untracked; the AI Systems commits hold only Skilled Transcriber paths.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks synchronized. Evidence: the same 243 paths and gate counts in all three.
- [x] CHK-041 [P1] History updated. Evidence: T015.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working files stay out of the source tree. Evidence: scripts, messages and logs are under `~/transcriber-recovery/036-work/`.
- [x] CHK-051 [P1] scratch/ holds only hand-back material. Evidence: `merge.patch` and `merge.files.txt`.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 7 | 7/7 |
| P1 Items | 8 | 8/8 |

**Verification Date**: 2026-12-11, records closed 2026-12-18 in the recB lane. The AI Systems push (T013) closed on 2026-12-11 with the operator-approved override and is tracked in `acceptance-criteria.md` AC-008.
<!-- /ANCHOR:summary -->
