---
title: "Acceptance Criteria: move and rename both root skills"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "move and rename both root skills acceptance criteria"
  - "identity cleanup rename local code skill acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: move and rename both root skills

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/006-rename-local-code-skill` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `09d21191`, build and both gates green, AC-010 and AC-012 deferred to the operator |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all recorded on 2026-12-21 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the repository root at the child predecessor head, When the moves run, Then the 111 agent skill files move to `sk-cli--skilled-transcriber/` with `git mv`, history follows and no moved item remains at the root | `test -f sk-cli--skilled-transcriber/SKILL.md` and the other new paths exist, `git ls-files sk-cli--skilled-transcriber \| wc -l` prints 111 and `git log --follow --oneline -- sk-cli--skilled-transcriber/SKILL.md \| wc -l` prints at least 2 | Met | - |
| AC-002 | R-002 | Given the child predecessor head, When the move runs, Then `local-skills/local-skilled-transcriber/` moves to `sk-code--skilled-transcriber/` at the repository root with the 34 moved files plus the rename changelog entry and history and `local-skills/` is gone | `test -d sk-code--skilled-transcriber`, `test ! -e local-skills`, `git ls-files sk-code--skilled-transcriber \| wc -l` prints 35 at the close head and `git log --follow --oneline -- sk-code--skilled-transcriber/SKILL.md \| wc -l` prints at least 2 | Met | - |
| AC-003 | R-003 | Given the child predecessor head, When the root skill rename runs, Then `sk-cli--skilled-transcriber/SKILL.md` declares `name: sk-cli-skilled-transcriber`, the router, catalog, playbook, benchmark docs, references, `AGENTS.md`, `README.md`, history rows and runtime skill links use the new name and link paths, and no active mention of `sk-oldname-meetings` remains outside existing changelog entries | `grep -q '^name: sk-cli-skilled-transcriber$' sk-cli--skilled-transcriber/SKILL.md`, `git grep -q 'sk-oldname-meetings'` returns no line outside `specs` and changelogs, the app source and test name `sk-cli-skilled-transcriber` and both gate logs carry `Suite "Agent terminal folder preparer" passed` | Met | - |
| AC-004 | R-004 | Given the child predecessor head, When the code skill rename runs, Then `sk-code--skilled-transcriber/SKILL.md` declares `name: sk-code-skilled-transcriber` and version `0.1.1.0`, `graph-metadata.json` declares `skill_id: sk-code-skilled-transcriber`, `changelog/v0.1.1.0.md` exists, the 17 referencing files use the new path and name, and no active mention of `local-skilled-transcriber` remains outside existing changelog entries | `grep -q '^name: sk-code-skilled-transcriber$' sk-code--skilled-transcriber/SKILL.md`, `grep -q '^version: 0.1.1.0$' sk-code--skilled-transcriber/SKILL.md`, `test -s sk-code--skilled-transcriber/changelog/v0.1.1.0.md`, the JSON `skill_id` check prints `sk-code-skilled-transcriber` and the old-name scan exits empty | Met | - |
| AC-005 | R-005 | Given the child predecessor head, When the referencing files update, Then `README.md` skill links, `AGENTS.md`, app docs, catalogs, playbooks, references, moved skill docs and `sk-cli--skilled-transcriber/scripts/README.md` use the new paths and all changed relative Markdown links resolve | The root README contains the new skill links, `git grep -q 'local-skills'` returns no active line outside specs and changelogs, `python3 -I PKT/scratch/check-links.py` exits 0 and prints `broken=0` | Met | - |
| AC-006 | R-006 | Given the child predecessor head, When the graph metadata update runs, Then `sk-code--skilled-transcriber/graph-metadata.json` points at the final renamed app paths and content markers, removes the old markers and keeps surface detection working | `rg` old markers over the graph metadata returns no line, the new marker lines are present, `python3 -m json.tool` exits 0 and `PKT/scratch/marker-check.md` records `fresh=matched` and `unrelated=rejected` | Met | - |
| AC-007 | R-007 | Given the child predecessor head, When the moved library scripts are updated, Then `export_notes.py` keeps `meeting-notes/` at the repository root and reads the export footer inside the skill, `file_new_meeting.py` keeps `local-settings.json` at the repository root, `status.sh` names the new hook and export paths, and the tests under `sk-cli--skilled-transcriber/tests/` pass | `python3 -I -m unittest discover -s sk-cli--skilled-transcriber/tests -p 'test_*.py'` exits 0, `bash -n sk-cli--skilled-transcriber/scripts/status.sh` exits 0, `python3 -I -m py_compile` over the moved Python scripts exits 0 and `status.sh` and the README name `sk-cli-skilled-transcriber` | Met | - |
| AC-008 | R-008 | Given the child predecessor head, When the GitHub workflow paths update, Then `.github/workflows/*.yml` paths and commands that run the skill tests or name a moved skill path use `sk-cli--skilled-transcriber/**` and `sk-cli--skilled-transcriber/tests/`, the checker workflows stay at `scripts/checks`, and the audit is recorded | `test -s PKT/scratch/workflow-paths.md`, `rg` old skill paths and bare `tests/` over `.github` returns no line, and `ruby -ryaml` parses every workflow file | Met | - |
| AC-009 | R-009 | Given the child predecessor head, When the parent-repo list is written, Then `PKT/scratch/parent-repo-renames.md` records the `AI Systems/AGENTS.md` skill line, the `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` links pointing at the `sk-cli--skilled-transcriber` folder instead of the repository root and the shared code-skill symlink rename, and no parent repo is edited | `test -s PKT/scratch/parent-repo-renames.md` and the file names all three runtime links, both new skill folders and the `instead of the repo root` note | Met | - |
| AC-010 | R-010 | Given the child predecessor head, When the advisor-route scenario re-run and timeline entry run, Then `PKT/scratch/advisor-route-rerun.md` records `MU-002` and `PASS`, the MU-001 to MU-003 scenarios name `sk-code--skilled-transcriber/` and a dated 2026-12-20 entry exists in `sk-cli--skilled-transcriber/references/history-and-open-items.md` | `test -s PKT/scratch/advisor-route-rerun.md`, it names `MU-002` and `PASS`, the scenario files name `sk-code-skilled-transcriber` and the timeline line matches `2026-12-20.*sk-code-skilled-transcriber` | Deferred to the operator | The rerun ran and recorded SKIP per the MU-002 contract because the Skilled symlink wiring is operator-owned and out of scope for this child, see scratch/advisor-route-rerun.md and scratch/manual.md row M6 |
| AC-011 | R-011 | Given the finished child tree, When the root layout check runs, Then the repository root has no `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `local-settings.example.json`, `tests/`, `local-skills/` or `scripts/README.md`, no library script stays under `scripts/`, and both root skill folders and the repository check scripts exist | `test ! -e` for each removed root path, `test -d sk-cli--skilled-transcriber`, `test -d sk-code--skilled-transcriber`, `test -f scripts/app.sh`, `test -f scripts/gate-config.sh`, `test -f scripts/check_licenses.sh` and `test -d scripts/checks` all exit 0 | Met | - |
| AC-012 | R-001 to R-011 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`, done-check exits 0 with `RESULT: PASS` and both gate logs pass with equal counts | Deferred to the operator | Strict validation prints RESULT: PASSED and both gate logs pass with equal counts, but the done-check has one automated FAIL, the advisor-route leg, which root-causes to the same operator wiring in scratch/manual.md row M6 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes, with two rows deferred to the operator. AC-001 to AC-009 and AC-011 are Met with the observed output recorded in the tasks and scratch. AC-010 and AC-012 are Deferred to the operator with reasons: the advisor-route PASS verdict waits on the Skilled symlink wiring that only the operator can create, and the single done-check FAIL is that same leg, marked `operator:` since 2026-12-22 when the scenario passed in a wired scratch copy, captured in scratch/done-check.log and reported in the lane summary. The move landed in commits 927d43ee and 5215c776 with the repointing in 70dca14d to 09d21191, the build at head 09d21191 printed its ok line with build exit=0, and both gates passed 3883 tests in 334 suites with equal counts and zero failures. Strict validation prints exactly one RESULT: PASSED. No render was re-taken because no visible screen changed, and the screenshot index Head re-point carries its proof in commit 09d21191. Manual operator checks stay the operator to run after an install, listed unticked in scratch/manual.md.
<!-- /ANCHOR:closure -->
