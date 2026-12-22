---
title: "Feature Specification: Phase 001: relocate fork layer"
description: "Retire app/fork by moving its four checkers and 119 tests to scripts/checks, its three data files to app/maintenance, and scripts/fork.sh to scripts/app.sh, update every caller and cache path, and share one package and test-filter definition with non-empty filter and missing-suite guards."
trigger_phrases:
  - "relocate fork layer"
  - "retire app fork"
  - "app shell wrapper rename"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 001: relocate fork layer

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A2 and the advisor maintenance-layer retirement |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `16567a9d`, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `identity-001` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 001 of 008, builds first on the frozen pre-116 reference |
| **Predecessor** | 115-design-review-wave and the Veil port |
| **Successor** | 002-rename-paths-and-files |
| **Handoff Criteria** | `app/fork` is gone, the 10 checker files live at `scripts/checks/` with all 119 tests passing, `app/maintenance/{features.tsv,settings.json,markers.json}` preserves 54 features, 32 markers and 2 settings, `scripts/app.sh` replaces `scripts/fork.sh` with updated cache and backup roots, every active caller and both active runners use the shared package and filter definition with the reviewed historical exceptions listed in `scratch/caller-review.md`, build and both gates pass and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

`app/fork/` is the last maintenance layer inside the app tree. It holds four Python checkers, their four test files, `exclusions.txt`, a README, and the three records `features.tsv`, `markers.json` and `settings.json`. `scripts/fork.sh` mixes the build wrapper with inherited fork names, cache and backup roots under `oldname-fork`, and a hardcoded `TEST_FILTERS` list that external runners parse with `awk`. `scripts/check_licenses.sh`, `.github/workflows/`, `.github/PULL_REQUEST_TEMPLATE.md`, `README.md`, `app/README.md`, `app/ARCHITECTURE.md` and references all point at the old paths. 17 tracked paths carry `fork` in their name and 65 files reference the old fork layer.

### Purpose

Move the live checker code and its 119 tests to `scripts/checks/`, the data to `app/maintenance/`, and the wrapper to `scripts/app.sh`, update every caller and cache root, fail closed on an empty filter or a missing suite, and give external runners one shared package and filter definition without touching the recovery root's historical receipts.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ git ls-files | grep -v '^specs/' | grep -i fork | wc -l
17
$ find app/fork -type f | sort
app/fork/README.md
app/fork/conversion/README.md
app/fork/conversion/check_catalog_anchors.py
app/fork/conversion/check_playbook_scenarios.py
app/fork/conversion/check_readme_images.py
app/fork/conversion/convention_check.py
app/fork/conversion/exclusions.txt
app/fork/conversion/test_check_catalog_anchors.py
app/fork/conversion/test_check_playbook_scenarios.py
app/fork/conversion/test_check_readme_images.py
app/fork/conversion/test_convention_check.py
app/fork/features.tsv
app/fork/markers.json
app/fork/settings.json
$ tail -n +2 app/fork/features.tsv | wc -l
50
$ python3 -c 'import json; print(len(json.load(open("app/fork/markers.json"))))'
32
$ rg -l 'app/fork|fork/conversion|scripts/fork\.sh' . --hidden -g '!.git' -g '!specs/**' | wc -l
65
```

Deviation recorded at execution on 2026-12-21: the block above measured the planning head `fb963158`. The identity lane started at `dffacabf285f1e743be7276a9432ad1c7c722a6e`, where the Veil port had already landed. At that head the same commands print 54 feature rows (four `veil-*` rows added), 32 markers with two marker strings changed (`agent-terminal`, `call-end-detection`), settings unchanged, and 335 suite names in the old wrapper filter. The moved files are byte-identical to `dffacabf`, so the counts and hashes in R-002, the plan, the tasks, the acceptance criteria, the checklist and the done-check name the lane start head. The suite filter carries 334 names at this child because `MarkdownEditorZoomTests` was deleted from the Swift sources by commit `c40384ce` but stayed in the old list, and the shared definition fails closed on a listed suite with no declaration.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Move the 10 files under `app/fork/conversion/` to `scripts/checks/` with `git mv`, keeping the four checkers `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, the four `test_*.py` files, `exclusions.txt` and `README.md` with their CLI flags and exit codes.
- Move `app/fork/features.tsv`, `settings.json` and `markers.json` to `app/maintenance/` preserving exact contents, 54 feature rows, 32 marker entries, 2 settings keys and their unique markers. The marker values stay byte-identical at this child and are scrubbed together with their matching source literals in child 008, which owns the `app/maintenance/markers.json` string rewrite.
- Rename `scripts/fork.sh` to `scripts/app.sh` and update usage, help, status, error text, cache and backup defaults, rsync exclusion, stale cleanup and path discovery.
- Add one shared gate definition at `scripts/gate-config.sh` (or source it from `scripts/app.sh`) that names the package path and `TEST_FILTERS`, fails when the filter is empty, and fails when any listed suite name is absent from the Swift test sources. `scripts/app.sh` and external runners read it.
- Update all callers: `.github/workflows/`, `.github/PULL_REQUEST_TEMPLATE.md`, `scripts/README.md`, `scripts/check_licenses.sh`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `references/system-map.md`, `references/code-conventions.md`, `references/history-and-open-items.md`, `references/upstream-ideas.md`, `app/design-system/README.md`, `app/docs/`, `app/feature-catalog/feature-catalog.md`, `app/manual-testing-playbook/`, local skill references and checker self-tests.
- Update external active runners `~/oldname-recovery/land/integ-check.sh` and `~/oldname-recovery/q061-work/bin/gate.sh` in lockstep to call `scripts/app.sh` and read the shared package and filter definition, replacing stale PID, WAV, bundle, cache and recorded SHA assumptions. Never touch historical receipts or the recovery root itself beyond those runner scripts.
- Drop any repin-only tooling if found. At head `fb963158`, `UPSTREAM.json`, `upstream_merge.py`, `fork-delta.txt`, `renames.json` and `patches/` are already absent from packet 076. Record the verification in scratch and delete only what is present.

**Ordering:** This child builds before child 006. At this child's head the agent skill still lives at the repository root (`SKILL.md`, `ROUTER.md`, `references/`, `scripts/README.md` and the other library scripts) and the code skill at `local-skills/local-skilled-transcriber/`. The root skill paths in this child name those pre-006 locations. Child 006 moves the agent skill to `sk-cli--skilled-transcriber/` and the code skill to `sk-code--skilled-transcriber/` at the repository root and carries these references to the new paths.

### Out of Scope

- Renaming `app/oldname-native/`, Swift types, modules or files beyond the paths this child moves. Child 002 and 003 own those.
- Changing checker logic or test assertions except path references, exclusions and fixture path updates.
- Editing the `specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh` contract. It already resolves `scripts/checks` and `app/maintenance/features.tsv`.
- Adding a new `fork.sh` command or keeping a compatibility symlink at `scripts/fork.sh`. No tracked path outside specs may keep `fork`.
- Installing anything or pushing.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/fork/conversion/*` to `scripts/checks/*` | Move | 4 checkers, 4 test files, exclusions and README |
| `app/fork/features.tsv`, `markers.json`, `settings.json` to `app/maintenance/` | Move | Data records preserve exact bytes and IDs |
| `app/fork/README.md` | Move and split | Useful layer and checker instructions move to `scripts/checks/README.md` and record docs move to `app/maintenance/README.md` |
| `app/fork/` | Delete | Old folder gone after moves |
| `scripts/fork.sh` to `scripts/app.sh` | Move and modify | Wrapper name, help, cache and backup roots, path discovery, rsync exclusion, shared filter read |
| `scripts/gate-config.sh` | Create | Shared package and filter definition with empty filter and missing suite checks |
| `scripts/check_licenses.sh` | Modify | Paths to new locations for licence checks |
| `.github/workflows/*.yml`, `.github/PULL_REQUEST_TEMPLATE.md` | Modify | Paths to `scripts/checks`, `scripts/app.sh` and `app/maintenance` |
| `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `references/*.md` | Modify | Commands, links, table rows and skill references use new paths |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `scripts/README.md` | Modify | Path references to checkers, wrapper and data files |
| `scripts/checks/test_*.py`, `scripts/checks/exclusions.txt` | Modify | Updated fixture paths for renamed checkers and roots |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Move the four checkers `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, the four `test_*.py` files, `exclusions.txt` and `README.md` from `app/fork/conversion/` to `scripts/checks/` with `git mv`, preserving every CLI flag, exit code and output line. `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes all 119 tests (71 convention, 19 catalog anchors, 23 playbook, 6 README images). | `test -d scripts/checks && test ! -e app/fork && python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` exits 0 with 119 tests passing | P0 |
| R-002 | Move `app/fork/features.tsv`, `settings.json` and `markers.json` to `app/maintenance/` preserving exact bytes, 54 feature rows after the header, 32 markers and settings keys `auto_record_detected_meeting_platforms` and `meeting_recording_file_format` with values `["slack"]` and `wav`. The SHA-256 hashes stay `4a863e5a...` for features, `a17d05f0...` for markers and `49506439...` for settings, measured at the lane start head `dffacabf` (the planning head `fb963158` held 50 rows and hashes `e1cdaa4c...` and `8c5b0bbf...` before the Veil port landed, see the deviation note in section 2). Update every reader and checker flag default to `app/maintenance/`. The five marker strings that carry the old name stay byte-identical at this child and child 008 rewrites them with their matching source literals in lockstep so build marker verification stays green. | `cmp` against `git show dffacabf:app/fork/<file>` exits 0 for all three files, `tail -n +2 app/maintenance/features.tsv \| wc -l` prints 54, `python3 -c 'import json; print(len(json.load(open("app/maintenance/markers.json"))))'` prints 32 | P0 |
| R-003 | Rename `scripts/fork.sh` to `scripts/app.sh` with `git mv`. Change its component header, usage text, error prefix, `refuse` messages, status line and comments to `app.sh` and remove all `fork` naming from the wrapper. Update every active referencing file outside `specs/`. `rg -n 'scripts/fork\\.sh\|app/fork'` outside `specs/` and outside the reviewed historical and compatibility records returns no active reference. | `test -x scripts/app.sh && test ! -e scripts/fork.sh && rg` scan returns only reviewed exceptions | P0 |
| R-004 | Replace the wrapper's hardcoded cache and backup defaults: `OLDNAME_FORK_CACHE` path `~/Library/Caches/oldname-fork/<tree>` becomes `TRANSCRIBER_CACHE` at `~/Library/Caches/transcriber/<tree>`, `OLDNAME_FORK_BACKUP_DIR` at `~/Library/Application Support/oldname-fork/backups` becomes `TRANSCRIBER_BACKUP_DIR` at `~/Library/Application Support/Skilled Transcriber Backups`, and `OLDNAME_SIGN_IDENTITY` usage moves to `TRANSCRIBER_SIGN_IDENTITY`. The env renames are completed with child 003, and the old backup directory stays readable for rollback per the compatibility map. Keep the LocalVQE protection filter at the new package path `native/local-vqe/lib/` after child 002, use an exclusion that drops only non-runtime maintenance data, and make stale cache cleanup remove only the new wrapper's own stale staging, never user data. | `bash -n scripts/app.sh` exits 0, `rg -n 'oldname-fork\|OLDNAME_FORK' scripts/app.sh` prints no line, and the help text names `app.sh status\|build\|previews\|install` | P0 |
| R-005 | Add one shared package and filter definition that names the package path (`app/native` after 002, `app/oldname-native` until then) and the suite names in `TEST_FILTERS`, 334 at this child and never below the 299 floor. `scripts/app.sh` reads it, `scripts/checks` tests can source it, and external runners read it. Reject an empty filter with a nonzero exit and a clear message. Reject any suite name in the list that no Swift test declaration in the package provides. Keep the count equal to or above 299 across the packet and add every new suite. | Sourcing the definition with an empty filter exits nonzero, a deliberately missing suite name exits nonzero with the missing name, and `scripts/app.sh status` prints the suite count | P0 |
| R-006 | Update every path reference outside `specs/` to the moved checkers, wrapper and data: `.github/workflows/conversion-tools.yml`, `docs-check.yml`, `doc-checks.yml`, `.github/PULL_REQUEST_TEMPLATE.md`, `scripts/README.md`, `scripts/check_licenses.sh`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `references/system-map.md`, `references/code-conventions.md`, `references/upstream-ideas.md`, `app/design-system/README.md`, `app/docs/`, `app/feature-catalog/feature-catalog.md`, `app/manual-testing-playbook/manual-testing-playbook.md`, `local-skills/local-skilled-transcriber/` and `scripts/checks/test_*.py`. Update the two GitHub workflow working directories and commands to `scripts/checks` and `scripts/app.sh`. | `rg` for old paths returns only reviewed historical and compatibility entries. All workflows parse with `python3 -c 'import yaml'` or `ruby -ryaml` if available, otherwise syntax review recorded | P1 |
| R-007 | Update external active runners `~/oldname-recovery/land/integ-check.sh` and `~/oldname-recovery/q061-work/bin/gate.sh` to call `scripts/app.sh` and read the shared package and filter definition, with no fallback to a stale package path when `app/oldname-native` disappears. Replace stale install-when-idle assumptions about PID, WAV, bundle, cache and recorded SHA with the new wrapper checks and new bundle identity. Never alter historical receipts under the recovery root. Record before and after command excerpts in `scratch/external-runners.md`. | `rg -n 'fork\\.sh\|oldname-native\|oldname-fork'` in the two runner files shows only reviewed historical comments or none, and both scripts pass `bash -n` | P0 |
| R-008 | Record that repin-only tooling is already absent (`UPSTREAM.json`, `upstream_merge.py`, `fork-delta.txt`, `renames.json`, `patches/`), delete any that reappears, run a full build, previews, filtered and full tests in isolation with a temporary cache, and prove the checker and licence checks stay green. Run `bash -n` and `shellcheck` when present on `scripts/app.sh`, `scripts/gate-config.sh`, `scripts/check_licenses.sh`, and run both gate runs. | `bash scripts/app.sh build` prints its `ok` line, both gates print zero failures at equal counts at or above baseline, `dry-run` install or isolated staging leaves the installed app untouched | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `app/fork` is gone, its four checkers, four test files, exclusions and README live at `scripts/checks/` and all 119 tests pass.
- **SC-002**: `app/maintenance/{features.tsv,settings.json,markers.json}` preserves exact bytes and counts, and every reader uses the new path.
- **SC-003**: `scripts/app.sh` replaces `scripts/fork.sh`, carries no active fork naming, uses the new cache and backup roots and shares one package and filter definition.
- **SC-004**: An empty filter or missing suite fails closed, the suite list stays at 299 or more and every listed suite exists.
- **SC-005**: All 65 callers and both external runners are updated in lockstep without touching historical receipts.
- **SC-006**: Build, previews, checker tests, licence check and both gates pass and strict validation prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Moving `scripts/fork.sh` breaks external runners mid-flight | High | Update both active external runners in the same landing and share the package and filter definition before merge. Keep historical logs untouched |
| Risk | `TEST_FILTERS` silently becomes empty or misses a renamed suite | High | Parse the definition with set -u, reject empty and verify each name has a Swift test declaration in the package |
| Risk | Checker fixtures hardcode old `oldname-native` paths | Medium | Update fixtures and run all 119 tests under the new `scripts/checks` working directory |
| Risk | A copy of `app/maintenance` data drifts from the original | Medium | Use `git mv` and assert byte equality with `cmp` against the pre-116 blob |
| Dependency | `113/scripts/verify.sh` already expects `scripts/checks` and `app/maintenance/features.tsv` | Green | Keep those exact paths and do not edit the loop contract |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### File layout after this child

```text
scripts/app.sh                 build, previews, install and status wrapper
scripts/gate-config.sh         shared package path and TEST_FILTERS definition
scripts/checks/                4 checkers, 4 test files, exclusions.txt, README.md
app/maintenance/               features.tsv, settings.json, markers.json, README.md
```

The wrapper reads `app/maintenance/settings.json` and `markers.json` directly at runtime. `features.tsv` is read by the catalog checker and is not read directly by the wrapper. Build staging copies `app/` into a cache tree without the maintenance folder, and no runtime secret or user data enters it. Checkers stay stdlib-only and never write to the source tree.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Checker folder name `scripts/checks/` and data folder `app/maintenance/` follow the advisor answer and the 113 verify fallback paths.
2. The shared gate definition lives at `scripts/gate-config.sh` and is sourced by `scripts/app.sh` and external runners. Any equivalent single definition file is acceptable if both readers source it and no copy exists.
3. New cache and backup roots are `~/Library/Caches/transcriber/<tree>` and `~/Library/Application Support/Skilled Transcriber Backups`. Old backups stay readable only for rollback.
4. Checker self-tests run from `scripts/checks/` and also from the repository root with `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'`.
5. External runner edits are recorded with command excerpts in scratch, and historical receipts are never edited.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
