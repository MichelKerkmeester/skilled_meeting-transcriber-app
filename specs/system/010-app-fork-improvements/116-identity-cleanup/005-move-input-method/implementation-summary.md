---
title: "Implementation Summary"
description: "The input method sources moved from app/cotypist-input-method to app/native/sources/cotypist-input-method with the clang build step, convention checker roots, docs, catalog entries, skill path markers and history reference updated, and the child closed in the identity lane on 2026-12-21 with the build, the packaged CLI smoke test and both gates green at head 5033fad3."
trigger_phrases:
  - "move input method implementation summary"
  - "phase 005 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/005-move-input-method"
    last_updated_at: "2026-12-21T12:50:00Z"
    last_updated_by: "worker"
    recent_action: "Closed child 005 at head 5033fad3"
    next_safe_action: "Amend the 116 plan, then start child 006-rename-local-code-skill"
    blockers:
      - "Manual checks in the running app deferred to the operator"
      - "Child 012 waits on the operator's migrated-library confirmation"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/packaged-cli.log"
      - "scratch/done-check.log"
      - "scratch/manual.md"
      - "scratch/rename-map.md"
      - "scratch/input-method-build.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-005-closing-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Live counts at 14b282a9 match the planning counts exactly: 3 files and 15 broad-pattern referencing files (2026-12-21)"
      - "The four helper wiring files name only the staged bundle and socket name, so R-003 needed no edit (2026-12-21)"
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
| **Spec Folder** | 005-move-input-method |
| **Completed** | 2026-12-21, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `5033fad3`, build and both gates green, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Child

- Head: `14b282a9`, the parent phase-map commit that recorded child 004 closed.
- Live inventory at `14b282a9`: three files in `app/cotypist-input-method` (main.m, CotypistController.m, README.md), the clang sources at `app/scripts/build_native_app.sh` line 439, 15 files matching the broad reference pattern and 10 matching the literal `cotypist-input-method` path. The planning counts matched exactly, so no deviation is recorded.
- Checker baselines at the child start head, inherited from child 004's closing records: convention `files=1262 skipped=13 violations=0`, catalog `entries=264 anchors=1138 violations=0`, playbook `scenarios=264 entries=264 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` with `RESULT: PASS`, and 119 checker tests passing.
- Gate floor for this lane: both gate runs print zero failures, equal counts and at least 3125 tests. Child 004 saw 3883 tests in 334 suites.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Commit `69ef17fa` moved the three input method source files from `app/cotypist-input-method/` to `app/native/sources/cotypist-input-method/` with `git mv`, updated the clang step in `app/scripts/build_native_app.sh` to compile from the new folder, removed the `cotypist-input-method` entry from the convention checker's APP_ROOTS so the moved files are checked under the native root, and updated the moved README's path text and relative link climbs. Commit `5033fad3` updated the app README packages table, the architecture tree, prose and link, the two typing suggestion catalog entries with their anchors, the local skill SKILL.md when-to-use line and the graph-metadata.json path marker. The dated history timeline row lands in the records commit.

### The commits

| Commit | Subject | Change |
|--------|---------|--------|
| `69ef17fa` | `refactor(app): move the input method sources into native sources` | 0000771, 5 files, the git mv, clang paths, convention roots, moved README |
| `5033fad3` | `docs(app): point the docs and catalogs at the moved input method` | 0000772, 6 files, README, architecture, catalog entries, skill metadata |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

A dispatched worker ran the identity lane non-interactively on 2026-12-21 as a continuation from head `14b282a9`. The worker re-measured every planning fact against the live tree, recorded the map in `scratch/rename-map.md`, applied the move and the reference updates in two commits, and ran the checkers at baseline after each pass. The build ran through the child scratch wrapper holding the land slot with an owner token and staged into the lane cache only. The packaged CLI smoke test built an isolated bundle in a mktemp root and passed. Both gates ran through the slot-holding wrapper with no heavy work beside them. Nothing was pushed and nothing was installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Deviations From the Plan

1. No deviation in counts. The live tree at `14b282a9` matched the planning counts exactly: three files, the clang sources at line 439 (the planning note named 437 before later children shifted lines), 15 broad-pattern referencing files and 10 literal path references.
2. R-003 needed no edit. The four helper wiring files (cotypist-service.swift, cotypist-setup.swift, cotypist-socket-server.swift, test_packaged_cli.sh) name only the staged helper bundle `Contents/Library/Input Methods/OldnameCotypist.app`, the executable name and the socket name `cotypist.sock`, never the source folder. The staged helper path does not move in this child, so the verification is that no source-folder reference exists in those files and the staged path matches the built helper, which the packaged CLI smoke test proves.
3. The moved README keeps its link targets. Its relative links climb one level more so they point at the same targets from the deeper location. The two fork README links were already stale at this head because child 001 removed `app/fork/`, and that pre-existing staleness stays flagged for child 008 rather than being redesigned here.
4. Helper identity names stay intermediate. OldnameCotypist.app, the executable, the bundle id `com.oldname.app.inputmethod.Cotypist`, the connection name and the support directory name are unchanged, owned by child 007.
5. No render was re-taken. The child moves Objective-C sources and updates paths, so no visible screen changes.
6. The packaged CLI smoke test ran in the release configuration to reuse the warm lane cache, building into a mktemp root, never the installed app.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Old folder gone | `test ! -e app/cotypist-input-method` exits 0 |
| New path resolves | `ls app/*/sources/cotypist-input-method/CotypistController.m` prints the path, both sources at 100 percent similarity in the move commit |
| Build script | `rg -n 'cotypist-input-method' app/scripts/build_native_app.sh` prints only the native/sources line 439, Package.swift prints no line |
| Convention checker | `files=1262 skipped=13 violations=0` after the APP_ROOTS entry removal |
| Catalog checker | `entries=264 anchors=1138 violations=0`, with and without `--features app/maintenance/features.tsv` |
| Playbook checker | `scenarios=264 entries=264 violations=0` |
| README images checker | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Checker unit tests | `Ran 119 tests` and `OK` from `scripts/checks` |
| Licence check | `bash scripts/check_licenses.sh` prints `notices=complete` and `missing=0` |
| Comment hygiene | exit 0 on the four changed code files |
| Prose scan | 0 em dashes and 0 semicolons in added markdown lines, 0 email-like patterns in added lines |
| Build | `scratch/build.log` at head `5033fad3`: the ok line naming com.oldname.app and `build exit=0` |
| Staged helper | `Contents/Library/Input Methods/OldnameCotypist.app` with executable, plist keys including InputMethodConnectionName com.oldname.app.inputmethod.Cotypist_Connection, codesign -dv TeamIdentifier PYJLSWYJ2N, `codesign --verify --deep --strict` exit 0 |
| Packaged CLI smoke test | `scratch/packaged-cli.log`: `Packaged CLI smoke test passed.` and `packaged-cli exit=0`, isolated mktemp bundle holding the helper |
| Gate run 1 | `scratch/gate1.log`: `Test run with 3883 tests in 334 suites passed after 80.242 seconds.` and `gate exit=0 seconds=100` |
| Gate run 2 | `scratch/gate2.log`: `Test run with 3883 tests in 334 suites passed after 75.586 seconds.` and `gate exit=0 seconds=85`, equal counts with run 1 |
| Done-check | `scratch/done-check.log`: all seven legs OK and `RESULT: PASS` |
| Strict validation | exactly one `RESULT: PASSED` with 0 errors and 0 warnings at the final closure run |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Manual rows stay with the operator.** Rows M1 to M5 and A1 to A4 in `scratch/manual.md` are unticked with reasons. The lane never launches or drives the installed app.
2. **The installed app predates the move.** The installed helper still runs from the old build until child 007 rebuilds and the operator reinstalls, which rows M5 and A4 cover.
3. **Pre-existing stale fork README links stay flagged.** The moved README and several app docs still link `fork/README.md`, removed by child 001. Child 008 owns the docs pass.
4. **Previews and the unfiltered full test run were not exercised.** The dispatched brief defines the child gate as the build plus two filtered gate runs, and the done-check encodes the same.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files-changed -->
## Files Changed

| Path | Action | Purpose |
|------|--------|---------|
| `app/cotypist-input-method/{main.m,CotypistController.m,README.md}` to `app/native/sources/cotypist-input-method/` | Move | The three input method source files, README path text and link climbs updated |
| `app/scripts/build_native_app.sh` | Modify | Clang source paths at line 439 |
| `scripts/checks/convention_check.py` | Modify | APP_ROOTS entry removed |
| `app/README.md`, `app/ARCHITECTURE.md` | Modify | Packages table, tree, prose and link |
| `app/feature-catalog/typing-suggestions/cotypist-shaping.md`, `cotypist-suggestions.md` | Modify | Source anchors to the new path |
| `local-skills/local-skilled-transcriber/SKILL.md`, `graph-metadata.json` | Modify | When-to-use line and path marker at the pre-006 location |
| `references/history-and-open-items.md` | Modify | Dated 2026-12-21 timeline row in the records commit |
| This packet folder | Modify | Records, this summary, scratch evidence (gitignored) |
<!-- /ANCHOR:files-changed -->

---

<!-- ANCHOR:manual -->
## Manual Rows

The operator manual and installed-app rows stay unticked for the operator in `scratch/manual.md` (rows M1 to M5 and A1 to A4). The lane never launches or drives the installed app, and nothing was installed.
<!-- /ANCHOR:manual -->
