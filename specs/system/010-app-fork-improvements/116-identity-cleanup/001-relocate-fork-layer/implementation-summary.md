---
title: "Implementation Summary"
description: "The fork layer moved to scripts/checks and app/maintenance, the wrapper became scripts/app.sh with one shared gate definition, every active caller and both external runners followed, and the child closed in the identity lane on 2026-12-21 with the build and both gates run at the closing head."
trigger_phrases:
  - "relocate fork layer implementation summary"
  - "phase 001 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/001-relocate-fork-layer"
    last_updated_at: "2026-12-21T07:35:00Z"
    last_updated_by: "worker"
    recent_action: "Closed child 001 at head 16567a9d"
    next_safe_action: "Commit the closing records, then start child 002-rename-paths-and-files"
    blockers:
      - "Manual checks in the running app deferred to the operator"
      - "Previews and the unfiltered full test run not exercised in this lane"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/manual.md"
      - "scratch/caller-review.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-001-closing-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Feature count: 54 rows live, not the 50 planned at fb963158, because the Veil port landed before the lane start head dffacabf (2026-12-21)"
      - "Suite filter: 334 names, not 335, because c40384ce deleted MarkdownEditorZoomTests and the shared definition fails closed on a suite with no declaration (2026-12-21)"
      - "Readme images: the pre-existing stale failure was neutralized in a detached worktree per the integ-check.sh precedent (2026-12-21)"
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
| **Spec Folder** | 001-relocate-fork-layer |
| **Completed** | 2026-12-21, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `16567a9d`, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Child

- Head: `dffacabf285f1e743be7276a9432ad1c7c722a6e`, the identity lane start. The packet was planned at `fb963158`, see Key Decisions.
- Convention checker: `violations=0` over 1256 files.
- Catalog checker: `entries=264 anchors=1138 violations=0`.
- Playbook checker: `scenarios=264 entries=264 violations=0`.
- README images checker: `readme_images=15 missing=0 unlisted=0 moving=0 stale=1`, a pre-existing FAIL because the index Head `af039209` is unknown to this clone.
- Licence check: `pins=24 missing=0`.
- Checker unit tests: 119 passing from `app/fork/conversion`.
- Suite filter in the old wrapper: 335 names.
- Gate floor for this lane: both gate runs print zero failures, equal counts and at least 3125 tests.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The maintenance layer left the app tree. The four checkers, their four test files, `exclusions.txt` and the README moved from `app/fork/conversion/` to `scripts/checks/`. The three records `features.tsv`, `markers.json` and `settings.json` moved byte-identical to `app/maintenance/`, and the layer README became `app/maintenance/README.md` with rebuilt current-state sections and a verbatim history splice. `scripts/fork.sh` became `scripts/app.sh` with the `TRANSCRIBER_CACHE`, `TRANSCRIBER_BACKUP_DIR` and `TRANSCRIBER_SIGN_IDENTITY` inputs, the maintenance rsync exclusion and no remaining fork naming. The new `scripts/gate-config.sh` holds the single shared package path and the 334-name test filter with fail-closed guards for an empty filter and for a listed suite with no Swift test declaration, and both the wrapper and the external runners source it.

### The commits

| Commit | Subject | Change |
|--------|---------|--------|
| `3f6b1830` | `feat(scripts): relocate the fork layer to scripts/checks and app/maintenance` | The moves, the wrapper rewrite, the shared gate definition, every active caller, both external runners |
| `38283877` | `fix(scripts): name TRANSCRIBER_SIGN_IDENTITY in the signing refuse message` | The refuse message named the old env var the wrapper no longer reads |
| `16567a9d` | `docs(maintenance): drop two semicolons from new overview prose` | New prose in the rebuilt maintenance README violated the repo prose rule |

### Callers and runners

Every active caller moved to the new paths: the root README, AGENTS.md and workflows, the PR template, the app docs, the feature catalog and playbook rows, the references, the local skill docs including `graph-metadata.json`, and the checker fixtures. The reviewed exceptions that keep their original wording are listed with reasons in `scratch/caller-review.md`: the historical changelogs, the dated timeline in `references/history-and-open-items.md`, the frozen legal notice in `THIRD-PARTY-NOTICES` (child 010 owns), the verbatim history splice in the maintenance README, and the catalog origin tokens `fork-added` and `fork-changed` that the catalog checker validates. Two Swift test file names keep `fork` and move to child 002. Both external runners were updated and documented in `scratch/external-runners.md`: `gate.sh` sources the shared definition when present and keeps a documented awk bridge for pre-001 roots, and `integ-check.sh` detects the new wrapper. Cache directory names stay until the orchestrator renames them under amendment A9.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

A dispatched worker ran the identity lane non-interactively on 2026-12-21 with the gates pre-resolved in the brief. The worker made the moves with `git mv`, proved the data files byte-identical with `cmp` against the lane start head, rewrote the wrapper, generated the shared gate definition from the live Swift test declarations, updated every caller, and patched both external runners outside the repo. The closing build and both gates ran through `scratch/run-build-gates.sh`, which mirrors the repo's own `land/integ-check.sh`: a detached worktree of the closing commit with the two screenshot index Head lines pointed at that commit, the LocalVQE runtime seeded from the integration cache so the cold identity cache skipped the network build, and the shared build slot held across the build and both gates and released even on failure. Two earlier build attempts were stopped after a few minutes each to land two small fixes first, and `scratch/build-attempts.md` records them. Nothing was pushed and nothing was installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Deviations From the Plan

1. Feature count and hashes. The plan recorded 50 feature rows and hashes `e1cdaa4c...` and `8c5b0bbf...` at the planning head `fb963158`. The lane started at `dffacabf`, where the Veil port had added four `veil-*` rows and changed two marker strings. The moved files are byte-identical to `dffacabf`, so the records now name 54 rows and the hashes `4a863e5a...`, `a17d05f0...` and `49506439...`, and the done-check leg was corrected from 50 to 54.
2. Suite filter count. The old wrapper listed 335 suites. `MarkdownEditorZoomTests` was deleted from the Swift sources by commit `c40384ce` but stayed in the list, so the shared definition carries 334 names and fails closed on any listed suite with no declaration.
3. Pre-existing README images failure. The build wrapper runs the README images checker first, and it failed before this child because the screenshot index Head `af039209` is unknown to this clone while the newest UI commit `c68a6635` is an ancestor of the head. The build therefore ran in a detached worktree of the closing commit with the two index Head lines pointed at that commit, uncommitted and worktree-local, mirroring `land/integ-check.sh`. The checker still ran for missing, unlisted and moving images. The gates ran from the main clone, whose tree is exactly the committed head, and a gate runs only swift test with no README check.
4. Two fix commits during the build. The signing refuse message named `OLDNAME_SIGN_IDENTITY`, which the wrapper no longer reads, and the rebuilt maintenance README overview used two semicolons in new prose. Both were fixed and committed before the closing build.
5. Previews and the unfiltered full test run were not exercised. The dispatched brief defines the child gate as the build plus two filtered gate runs, and the done-check encodes the same.
6. The `OLDNAME_*` pass-through interface to the build scripts stays until child 003 owns the env rename completion, per the settled decision.
7. Historical records stayed verbatim. The changelogs, the dated timeline, the frozen legal notice, the verbatim README history splice and the catalog origin tokens keep their original wording, each classified in `scratch/caller-review.md`.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Checker unit tests | `Ran 119 tests` and `OK` from `scripts/checks`, before and after the caller edits |
| Convention checker after edits | `violations=0` |
| Catalog checker after edits | `entries=264 anchors=1138 violations=0` |
| Playbook checker after edits | `scenarios=264 entries=264 violations=0` |
| Licence check after edits | `pins=24 missing=0` |
| Data files | `cmp` against `git show dffacabf:app/fork/<file>` exits 0 for all three, counts 54, 32 and 2 |
| Caller scan | `rg -l 'app/fork\|fork/conversion\|scripts/fork\.sh'` outside `specs/` prints 5 files, all reviewed exceptions in `scratch/caller-review.md` |
| Workflow parse | All three workflow files parse with `python3 -c 'import yaml'` |
| Runner syntax | `bash -n` exits 0 on both external runners |
| Filter guards | Empty filter exits 1, missing suite exits 1 naming it, live source exits 0 with 334 names |
| Wrapper status | `bash scripts/app.sh status` prints `gate 334 suites in the shared filter, package app/oldname-native` |
| Build | `scratch/build.log` at head `16567a9d`: README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` with `RESULT: PASS`, the ok line `ok ... signature, com.oldname.app, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata`, and `build exit=0` after about 13 minutes |
| Gate run 1 | `scratch/gate1.log`: `Test run with 3883 tests in 334 suites passed after 60.921 seconds.` and `gate exit=0 seconds=217`, no failure line |
| Gate run 2 | `scratch/gate2.log`: `Test run with 3883 tests in 334 suites passed after 58.041 seconds.` and `gate exit=0 seconds=72`, equal counts with run 1, no failure line |
| Done-check | `scratch/done-check.log`: all seven legs OK and `RESULT: PASS` |
| Strict validation | `RESULT: PASSED` with 0 errors and 0 warnings at the final closure run, after the derived metadata repair |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Manual rows stay with the operator.** The installed-app and operator manual rows in `scratch/manual.md` are unticked. This child changed no Swift source and installed nothing.
2. **Previews and the unfiltered full test run were not exercised.** The dispatched brief defines the child gate as the build plus two filtered gate runs. The operator may run `bash scripts/app.sh previews`.
3. **The README images neutralization is worktree-local.** The committed tree still carries the unknown index Head `af039209`, so a build straight from the main clone still fails the README images checker until the screenshot renders are re-taken on a head this clone knows. This failure pre-existed the child.
4. **The `OLDNAME_*` build-script interface stays until child 003.** The wrapper reads the new `TRANSCRIBER_*` inputs and still passes the old names through to the build scripts.
5. **Two Swift test file names keep `fork`.** `fork-branding-tests.swift` and `fork-query-plan-tests.swift` move to child 002, which owns Swift file renames.
6. **A stale suite entry sits outside this child.** `MarkdownEditorZoomTests` is still listed in `app/scripts/run_ci_test_shard.sh`, flagged to children 003 and 010.
7. **Cache directory names keep their old names.** The orchestrator renames the local working folders at the end under amendment A9.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files-changed -->
## Files Changed

| Path | Action | Purpose |
|------|--------|---------|
| `app/fork/conversion/*` to `scripts/checks/*` | Move | 4 checkers, 4 test files, exclusions and README |
| `app/fork/{features.tsv,markers.json,settings.json}` to `app/maintenance/` | Move | Byte-identical records, 54 rows, 32 markers, 2 settings keys |
| `app/fork/README.md` to `app/maintenance/README.md` | Move and rebuild | Current-state sections plus verbatim history splice |
| `scripts/fork.sh` to `scripts/app.sh` | Move and rewrite | New inputs, cache and backup roots, shared filter read |
| `scripts/gate-config.sh` | Create | Shared package path and filter with fail-closed guards |
| About 45 active caller files | Modify | Path references to the new locations |
| `~/oldname-recovery/q061-work/bin/gate.sh`, `~/oldname-recovery/land/integ-check.sh` | Modify outside the repo | Shared definition read and wrapper detection, documented in scratch |
| This packet folder | Modify | Records, done-check count correction, this summary |
<!-- /ANCHOR:files-changed -->

---

<!-- ANCHOR:manual -->
## Manual Rows

The operator manual and installed-app rows stay unticked for the operator in `scratch/manual.md`. This child changed no Swift source and installed nothing, and the lane never launches or drives the installed app.
<!-- /ANCHOR:manual -->
