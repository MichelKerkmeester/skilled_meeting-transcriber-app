---
title: "Implementation Summary"
description: "Both root skills moved into sk-cli--skilled-transcriber and sk-code--skilled-transcriber and renamed to sk-cli-skilled-transcriber and sk-code-skilled-transcriber with every referencing path, link, marker and runtime literal updated, and the child closed in the identity lane on 2026-12-21 with the build and both gates green at head 09d21191 and the advisor-route PASS verdict deferred to the operator wiring."
trigger_phrases:
  - "move and rename both root skills implementation summary"
  - "phase 006 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/006-rename-local-code-skill"
    last_updated_at: "2026-12-21T14:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed child 006 at head 09d21191"
    next_safe_action: "Start child 007-identity-migration next in order from this records head"
    blockers:
      - "Advisor-route PASS verdict waits on the operator Skilled symlink wiring"
      - "Manual checks in the running app deferred to the operator"
      - "Child 012 waits on the operator's migrated-library confirmation"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/done-check.log"
      - "scratch/manual.md"
      - "scratch/advisor-route-rerun.md"
      - "scratch/parent-repo-renames.md"
      - "scratch/marker-check.md"
      - "scratch/workflow-paths.md"
      - "scratch/check-links.py"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-006-closing-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Live counts at 497192fa: 111 root skill files against the 112 planned, one safety playbook file deleted in eb465e95 before the move (2026-12-21)"
      - "The code folder holds 35 tracked files at close, 34 moved plus the rename changelog entry (2026-12-21)"
      - "The advisor scanner follows only local-* symlinks inside trusted roots, so the wiring needs a local-* named link (2026-12-21)"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 006-rename-local-code-skill |
| **Completed** | 2026-12-21, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `09d21191`, build and both gates green at 3883 tests in 334 suites, the advisor-route PASS verdict deferred to the operator wiring in scratch/manual.md row M6, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Child

- Head: `497192fa`, the STEP 0 plan amendment commit that renamed the plan to the operator's amended skill names, done before this session.
- Live inventory at `497192fa`: 111 root agent skill files against the 112 measured at planning head cec9c84c, because `eb465e95` removed Time Turner and Vidshots and deleted `manual-testing-playbook/safety/time-turner-request.md` before this child ran, and 34 files in `local-skills/local-skilled-transcriber` as planned. The deviation is recorded in the spec measured behavior and every operational count names the live numbers.
- Checker baselines at the child start head, inherited from child 005's closing records: convention `files=1262 skipped=13 violations=0`, catalog `entries=264 anchors=1138 violations=0`, playbook `scenarios=264 entries=264 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` with `RESULT: PASS`, and 119 checker tests passing.
- Gate floor for this lane: both gate runs print zero failures, equal counts and at least 3125 tests. Child 005 saw 3883 tests in 334 suites.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Commit `927d43ee` moved both skills with pure `git mv` into `sk-cli--skilled-transcriber/` (111 files) and `sk-code--skilled-transcriber/` (34 files). Commit `5215c776` renamed both skills to `sk-cli-skilled-transcriber` and `sk-code-skilled-transcriber`, set the code skill version 0.1.1.0 with its dated changelog entry, set `skill_id` in the code skill graph metadata, and updated the runtime skill name and the three runtime link names in `agent-terminal-folder-preparer.swift` and its test. Commits `70dca14d` to `87fa6536` repointed every referencing link, script path, marker, app doc, workflow audit and pull request template at the moved folders. Commit `e02f2083` aligned the MU-001 marker count with the seven path markers. Commit `09d21191` re-pointed both screenshot index Head lines at the rename commit with the no-pixel-change proof, because the rename commit is the newest commit touching `app/native/sources/native-app` and the README images checker flags any older Head as stale. The dated history timeline row lands in the records commit.

### The commits

| Commit | Subject | Change |
|--------|---------|--------|
| `497192fa` | `docs(specs): amend the 116 plan to the operator's amended skill names` | 0000775, the STEP 0 plan amendment, done before this session |
| `927d43ee` | `refactor(skills): move both root skills into their root folders` | 0000776, the pure git mv moves, 111 and 34 files |
| `5215c776` | `refactor(skills): rename both skills to their amended names` | 0000777, both renames, runtime literals, changelog, graph metadata |
| `70dca14d` | `refactor(skills): repoint paths and links at the moved skill folders` | 0000778, link depths, script refs, root docs, app docs, 83 files |
| `00403b01` | `fix(skills): resolve library script paths from the moved skill folder` | 0000779, T007 script path resolution and status.sh export dir |
| `4df1b755` | `fix(skills): point code skill markers at the final renamed app` | 0000780, T005 path and content markers |
| `87fa6536` | `ci(github): repoint the pull request template at the moved conventions ref` | 0000781, T008 workflow audit |
| `e02f2083` | `docs(playbook): align the MU-001 marker count with the surface detection block` | 0000782, T010 scenario update |
| `09d21191` | `docs(screens): re-point the screenshot index Head at the skill rename commit` | 0000783, README images stale fix with no-pixel proof |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

A dispatched worker ran the identity lane non-interactively on 2026-12-21 as a continuation from head `497192fa`. The worker re-measured every planning fact against the live tree, applied the moves and the renames in coherent commits, and ran the checkers at baseline after each pass. The build ran through the child scratch wrapper holding the land slot with an owner token and staged into the lane cache only. Both gates ran through the slot-holding wrapper with no heavy work beside them. Nothing was pushed and nothing was installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Deviations From the Plan

1. One count deviation, recorded everywhere operational. The move moved 111 root skill files, not the 112 measured at planning head cec9c84c, because `eb465e95` deleted `manual-testing-playbook/safety/time-turner-request.md` before this child ran. The spec measured behavior, R-001, SC-001, the tasks, the checklist, the acceptance rows, the plan, the done-check and the parent records all name 111, and the per-directory count for `manual-testing-playbook/` names 31.
2. The code folder holds 35 tracked files at the close head. The move moved 34 files as planned and the rename commit added `changelog/v0.1.1.0.md` as R-004 requires, so every close-state count names 35 with the reason.
3. The advisor-route rerun is recorded with verdict SKIP, not PASS. The rerun ran both commands and the evidence is in `scratch/advisor-route-rerun.md`, but the advisor named only `sk-code` because the Skilled symlink wiring does not exist and creating it is outside this child's scope and the lane's write authority. The MU-002 contract says SKIP before that wiring, so the record states SKIP and the done-check advisor leg fails on it, reported exactly rather than worked around. The operator item is scratch/manual.md row M6.
4. The advisor scanner follows only `local-*` symlinks inside trusted roots. Verified in the scanner source, a symlink named `sk-code-skilled-transcriber` would still be skipped, so the operator wiring needs a `local-*` named link or a real directory inside the scanned skills root, with the lane path declared in `SPECKIT_PRIVATE_SKILL_ROOTS`.
5. No render was re-taken. The only native-app commit since the head the pictures were verified at changed two literals that no view renders, the skill name constant for on-disk symlinks and the guide text written into AGENTS.md on disk. Both screenshot index Head lines were re-pointed at the rename commit with that proof in the commit body, matching the lane pattern, and the README images checker prints stale=0.
6. The folder versus name mismatch stays deliberate. The folders carry two hyphens after the prefix while the SKILL.md name fields and link names stay single hyphen, per the operator's amendment.
7. The parent repo links are dangling. The three runtime links in the parent repos still point at the old root layout, recorded with the required landing changes in `scratch/parent-repo-renames.md`, operator item row M7.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Move counts | `git ls-files sk-cli--skilled-transcriber` prints 111 and `git ls-files sk-code--skilled-transcriber` prints 35 at the close head |
| Follow history | 6 commits for the CLI SKILL.md and 8 for the code SKILL.md, both at least 2 |
| Old-name scans | `git grep` for sk-oldname-meetings, local-skilled-transcriber and local-skills outside specs and changelogs returns no line |
| Name and version lines | `name: sk-cli-skilled-transcriber`, `name: sk-code-skilled-transcriber` and `version: 0.1.1.0` present, JSON skill_id matches |
| Runtime links | skillName and the three link names present in the preparer source and its test |
| Marker scan | old markers absent from the code skill graph metadata, JSON parses, scratch/marker-check.md records fresh=matched and unrelated=rejected |
| Link check | `python3 -I scratch/check-links.py` prints `broken=0 preexisting=6`, the 6 owned by later children |
| Convention checker | `files=1262 skipped=13 violations=0` |
| Catalog checker | `entries=264 anchors=1138 violations=0` |
| Playbook checker | `scenarios=264 entries=264 violations=0` |
| README images checker | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Checker unit tests | `Ran 119 tests` and `OK` from `scripts/checks` |
| Skill library tests | `Ran 28 tests` and `OK` from `sk-cli--skilled-transcriber/tests`, `bash -n status.sh` exits 0 |
| Licence check | `bash scripts/check_licenses.sh` prints `notices=complete` and `missing=0` |
| Workflow audit | .github scan empty, every workflow parses as YAML, scratch/workflow-paths.md recorded |
| Prose scan | 0 em dashes and 0 new semicolons in added markdown lines, 0 email-like patterns |
| Build | `scratch/build.log` at head `09d21191`: the ok line naming com.oldname.app, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata, and `build exit=0` |
| Gate run 1 | `scratch/gate1-09d21191.log`: `Test run with 3883 tests in 334 suites passed after 76.356 seconds.` and `gate exit=0 seconds=147` |
| Gate run 2 | `scratch/gate2-09d21191.log`: `Test run with 3883 tests in 334 suites passed after 77.386 seconds.` and `gate exit=0 seconds=87`, equal counts with run 1 |
| Gates after the review fixes | `scratch/gate1.log` and `scratch/gate2.log` at `ce4fe16a`: 4069 tests in 344 suites passed, `gate exit=0` in both, with the build at the same head in `scratch/build-ce4fe16a.log`. The later fix `ff2447b5` was covered by the identity suites only, 87 tests in 6 suites |
| Agent terminal suite | `Suite "Agent terminal folder preparer" passed` in both gate logs |
| Done-check | `scratch/done-check.log`: every automated leg OK, one `FAIL operator:` line for row M6 |
| Strict validation | exactly one `RESULT: PASSED` with 0 errors and 0 warnings at the final closure run |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The skipped part of the advisor route has run on 2026-12-22.** In a scratch copy of the Skilled skills folder with the `local-` link and the trusted root, the MU-002 prompt gives `sk-code-skilled-transcriber` first, score 0.723, before `sk-code`, score 0.550. Without the trusted root it gives `sk-code` only. The done-check now has a leg for that run, which passes, and a leg for the real checkout, which fails with an `operator:` line until row M6 is done. Its result therefore stays `RESULT: FAIL`.
2. **The app follows the move.** The stored filing hook and the stored skill folder of the Agent terminal named the old place. The app now finds the script and the skill in `sk-cli--skilled-transcriber/`, stores the new path once it exists and shows a notice on the Meetings page when the hook cannot run. The agent guide bars both library folders. An earlier app cannot follow the move, so the app has to be installed before the folder is updated.
3. **The advisor-route PASS verdict stays with the operator.** The wiring needs a `local-*` symlink in the Skilled skills root resolving to `sk-code--skilled-transcriber/` with the lane path declared in `SPECKIT_PRIVATE_SKILL_ROOTS`, then a re-run of the command recorded in `scratch/advisor-route-rerun.md`. Row M6 in `scratch/manual.md`.
4. **The parent repo links are dangling.** The three runtime links in `~/oldname-agent-folder` still point at the old root layout and `AI Systems/AGENTS.md` names the old skill. The landing changes are listed in `scratch/parent-repo-renames.md`, row M7.
5. **Manual rows stay with the operator.** Rows M1 to M5 and A1 to A4 carry forward from child 005 unticked with reasons. The lane never launches or drives the installed app.
6. **Pre-existing stale links stay flagged.** The link check reports 6 pre-existing breaks, 4 oldname-native links in `references/app/history-skills.md` and 2 app/fork links in `app/ARCHITECTURE.md` and `app/changelog/README.md`, owned by later children.
7. **The installed app predates the rename.** The installed binary still ships the old skill names until child 007 rebuilds and the operator reinstalls.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files-changed -->
## Files Changed

| Path | Action | Purpose |
|------|--------|---------|
| Root skill files to `sk-cli--skilled-transcriber/` | Move | 111 files moved with git mv, history kept |
| `local-skills/local-skilled-transcriber/` to `sk-code--skilled-transcriber/` | Move | 34 files moved with git mv, local-skills removed |
| Both SKILL.md, ROUTER.md, docs, catalogs, playbook, benchmark, references | Modify | Renames to sk-cli-skilled-transcriber and sk-code-skilled-transcriber |
| `sk-code--skilled-transcriber/graph-metadata.json`, `changelog/v0.1.1.0.md` | Modify and add | skill_id, markers, version 0.1.1.0 and the dated changelog entry |
| `app/native/sources/native-app/agent-terminal-folder-preparer.swift` and its test | Modify | Runtime skill name and the three runtime link names |
| Root README.md, AGENTS.md, app docs, .github/PULL_REQUEST_TEMPLATE.md | Modify | Repointed paths and links at the moved folders |
| `sk-cli--skilled-transcriber/scripts/*`, `tests/*` | Modify | Script path resolution from the moved folder |
| `app/assets/screenshots/screens/index.md`, `components/index.md` | Modify | Head lines re-pointed at the rename commit with no-pixel proof |
| `sk-cli--skilled-transcriber/references/history-and-open-items.md` | Modify | Dated 2026-12-20 timeline row in the records commit |
| This packet folder | Modify | Records, this summary, done-check counts, scratch evidence (gitignored) |
<!-- /ANCHOR:files-changed -->

---

<!-- ANCHOR:manual -->
## Manual Rows

The operator manual and installed-app rows stay unticked for the operator in `scratch/manual.md` (rows M1 to M7 and A1 to A4). M6 is the advisor wiring and M7 is the parent repo links, both new in this child. The lane never launches or drives the installed app, and nothing was installed.
<!-- /ANCHOR:manual -->
