---
title: "Tasks: Phase 006: move and rename both root skills"
description: "Ordered tasks for moving and renaming both root skills: setup and git mv moves, both skill renames, referencing file and link updates, runtime links, library script path resolution, workflow paths, parent-repo list, advisor-route re-run, done-check and strict validation of packet 116 child 006."
trigger_phrases:
  - "move and rename both root skills tasks"
  - "two root skill folders tasks"
  - "identity cleanup rename local code skill tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 006: move and rename both root skills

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/006-rename-local-code-skill` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and moves

- [x] T001 git mv the 111 repository-root agent skill files into `sk-cli--skilled-transcriber/`, preserving history and internal layout: `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `local-settings.example.json`, `tests/`, the eight library scripts in `scripts/` and `scripts/README.md`. Verify: old paths are gone and new paths exist, `git ls-files sk-cli--skilled-transcriber | wc -l` prints 111 and `git log --follow --oneline -- sk-cli--skilled-transcriber/SKILL.md | wc -l` prints at least 2. Done 2026-12-21: commit 927d43ee moved 111 files, one fewer than the 112 measured at planning head cec9c84c because eb465e95 deleted manual-testing-playbook/safety/time-turner-request.md before this child ran, the count prints 111 at the close head and the follow history prints 6.
- [x] T002 git mv `local-skills/local-skilled-transcriber` to `sk-code--skilled-transcriber`, preserving all 34 files and history, and remove the empty `local-skills/` folder. Verify: `test -d sk-code--skilled-transcriber`, `test ! -e local-skills`, `git ls-files sk-code--skilled-transcriber | wc -l` prints 35 at the close head and `git log --follow --oneline -- sk-code--skilled-transcriber/SKILL.md | wc -l` prints at least 2. Done 2026-12-21: commit 927d43ee moved 34 files and the rename commit 5215c776 added changelog/v0.1.1.0.md as R-004 requires, so the folder holds 35 tracked files at the close head and the follow history prints 8.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Rename the root agent skill `sk-oldname-meetings` to `sk-cli-skilled-transcriber` in `sk-cli--skilled-transcriber/SKILL.md` (`name: sk-cli-skilled-transcriber`), its keywords and prose, `ROUTER.md`, `feature-catalog/feature-catalog.md`, `manual-testing-playbook/manual-testing-playbook.md`, `benchmark/README.md`, `benchmark/reports/README.md`, `references/README.md`, `changelog/README.md`, `AGENTS.md`, `README.md` and the dated rows in `sk-cli--skilled-transcriber/references/history-and-open-items.md`. Update the runtime skill links in `app/native/sources/native-app/agent-terminal-folder-preparer.swift` and `app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift` to `sk-cli-skilled-transcriber` and the links `.claude/skills/sk-cli-skilled-transcriber`, `.opencode/skills/sk-cli-skilled-transcriber` and `.pi/skills/sk-cli-skilled-transcriber`. Verify: `grep -q '^name: sk-cli-skilled-transcriber$' sk-cli--skilled-transcriber/SKILL.md`, `! git grep -q 'sk-oldname-meetings' -- ':!specs' ':!*/changelog/*'` and the three link names appear in the app source and test. Done 2026-12-21: commit 5215c776 renamed the skill, the runtime skill name and the three runtime links, the name line grep passes, the old-name scan outside specs and changelogs is empty and both gate logs carry the agent terminal folder preparer suite pass line.
- [x] T004 Rename the code skill `local-skilled-transcriber` to `sk-code-skilled-transcriber` in `sk-code--skilled-transcriber/SKILL.md` (`name: sk-code-skilled-transcriber`, version `0.1.1.0`), keywords, trigger phrases, titles and prose, its `README.md`, `benchmark/`, `changelog/README.md`, `manual-testing-playbook/` and `references/`. Add `sk-code--skilled-transcriber/changelog/v0.1.1.0.md` and update the 17 referencing files outside `specs/` to the new path and name. Verify: `grep -q '^name: sk-code-skilled-transcriber$' sk-code--skilled-transcriber/SKILL.md`, `test -s sk-code--skilled-transcriber/changelog/v0.1.1.0.md` and `! git grep -q 'local-skilled-transcriber' -- ':!specs' ':!*/changelog/*'`. Done 2026-12-21: commit 5215c776 set name sk-code-skilled-transcriber with version 0.1.1.0, added changelog/v0.1.1.0.md and updated the referencing files, the name and version greps pass, the changelog file exists and the old-name scan is empty.
- [x] T005 Update `sk-code--skilled-transcriber/graph-metadata.json`: `skill_id: sk-code-skilled-transcriber`, trigger phrases, domains, key files and path and content markers for the final renamed app (`app/native/`, `native/`, `scripts/checks/`, `scripts/app.sh`, `app/maintenance/`, `transcriber-cli`, renamed module and design-system types, `TEST_FILTERS`), removing `oldname-native/`, `ai-elements-swift/`, `cotypist-input-method/` root marker, `oldname-xcode/`, `scripts/fork.sh` and `local-skilled-transcriber` old markers. Record the fresh-repo match and unrelated-repo rejection in `PKT/scratch/marker-check.md`. Verify: `! rg -n 'oldname-native|ai-elements-swift|cotypist-input-method|oldname-xcode|scripts/fork\.sh|local-skilled-transcriber' sk-code--skilled-transcriber/graph-metadata.json`, `python3 -m json.tool sk-code--skilled-transcriber/graph-metadata.json >/dev/null` and `PKT/scratch/marker-check.md` records `fresh=matched` and `unrelated=rejected`. Done 2026-12-21: commit 4df1b755 set skill_id sk-code-skilled-transcriber with the seven path markers and four content markers, the old marker scan is empty, the JSON parses and scratch/marker-check.md records fresh=matched and unrelated=rejected.
- [x] T006 Update every tracked file outside `specs/` that names a moved skill path or relative link: the root `README.md` skill links, `AGENTS.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/database-schema.md`, app docs, catalogs, playbooks and references, the moved skill docs whose relative links climb to the repository root, and `sk-cli--skilled-transcriber/scripts/README.md`. Write `PKT/scratch/check-links.py` for the changed Markdown files. Verify: `! git grep -q 'local-skills' -- ':!specs' ':!*/changelog/*'`, no root-relative moved library script path remains, and `python3 -I PKT/scratch/check-links.py` prints `broken=0`. Done 2026-12-21: commits 70dca14d and 00403b01 repointed the referencing files and links, the local-skills scan outside specs and changelogs is empty and the link check prints broken=0 with 6 pre-existing breaks owned by later children.
- [x] T007 Update the moved library scripts, tests and README for the new layout: `sk-cli--skilled-transcriber/scripts/export_notes.py` keeps `meeting-notes/` at the repository root and reads `assets/export-footer.txt` inside the skill folder, `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` keeps `local-settings.json` at the repository root, `sk-cli--skilled-transcriber/scripts/status.sh` names the new hook and repository-root export folder, `sk-cli--skilled-transcriber/scripts/README.md` links resolve, and the tests under `sk-cli--skilled-transcriber/tests/` keep passing. Verify: `python3 -I -m unittest discover -s sk-cli--skilled-transcriber/tests -p 'test_*.py'`, `bash -n sk-cli--skilled-transcriber/scripts/status.sh` and `python3 -I -m py_compile` over the seven moved Python scripts all exit 0. Done 2026-12-21: commit 00403b01 resolved the script paths from the moved folder, the 28 skill tests pass, bash -n status.sh exits 0 and py_compile over the seven moved Python scripts exits 0.
- [x] T008 Audit `.github/workflows/*.yml` for paths that run the skill tests or name a moved skill path and update them to `sk-cli--skilled-transcriber/**` and `sk-cli--skilled-transcriber/tests/`, keeping the checker workflows at `scripts/checks` and `.github/PULL_REQUEST_TEMPLATE.md` current. Record the audit and every before and after path in `PKT/scratch/workflow-paths.md`. Verify: `test -s PKT/scratch/workflow-paths.md`, `! rg -n 'sk-oldname-meetings|local-skilled-transcriber|local-skills|(^|[^a-z-])tests/' .github` and `ruby -ryaml -e 'ARGV.each { |f| YAML.load_file(f) }' .github/workflows/*.yml` exit 0. Done 2026-12-21: commit 87fa6536 repointed the pull request template, no workflow ever ran the root tests, scratch/workflow-paths.md records the audit, the .github scan is empty and every workflow parses as YAML.
- [x] T009 Write `PKT/scratch/parent-repo-renames.md` listing the parent repo changes outside this repository: the `AI Systems/AGENTS.md` skill name line, the `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` links that must point at the `sk-cli--skilled-transcriber` folder instead of the repository root and use the link name `sk-cli-skilled-transcriber`, and the shared `Skilled/.skilled/skills/local-skilled-transcriber` symlink that becomes `Skilled/.skilled/skills/sk-code-skilled-transcriber` pointing at the `sk-code--skilled-transcriber` folder. Verify: `test -s PKT/scratch/parent-repo-renames.md` and the file names all three runtime links, both new skill folders and the `instead of the repo root` destination note. Done 2026-12-21: scratch/parent-repo-renames.md names all three runtime links, both new skill folders and the instead of the repo root note, and records that the three parent runtime links are dangling at the old layout.
- [ ] T010 Re-run the code skill's advisor-route playbook scenario `sk-code--skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` under the new name and path. Update the MU-001, MU-002 and MU-003 scenario paths and expectations to `sk-code--skilled-transcriber/`. Record the scenario id, command or route run, verdict `PASS`, evidence output path and date in `PKT/scratch/advisor-route-rerun.md`, and add a dated 2026-12-20 timeline entry in `sk-cli--skilled-transcriber/references/history-and-open-items.md`. Verify: `test -s PKT/scratch/advisor-route-rerun.md`, the file names `MU-002` and `PASS`, and `rg -q '2026-12-20.*sk-code-skilled-transcriber' sk-cli--skilled-transcriber/references/history-and-open-items.md` exits 0. Open 2026-12-21: the rerun ran and is recorded in scratch/advisor-route-rerun.md with the scenario id, both commands, the evidence paths and the date, but the verdict is SKIP per the MU-002 contract because the Skilled symlink wiring is operator-owned and out of scope for this child, so the PASS verdict this task names is not recorded. The MU-001 to MU-003 scenario updates landed in commits 5215c776 and e02f2083 and the timeline entry lands with the closing records. The PASS verdict stays with the operator wiring in scratch/manual.md row M6. Update 2026-12-22: the scenario passes in a scratch copy of the Skilled skills folder with the approved link and trusted root, recorded as `Scratch verdict: PASS`. The real checkout stays operator row M6.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T011 Run the link check, JSON parse, skill library tests, strict validation and done-check, and confirm the final root layout has no `SKILL.md`, no `local-skills/`, no moved skill folders at the root and both skill folders at the root. Verify: `test ! -e SKILL.md`, `test ! -e local-skills`, `test -d sk-cli--skilled-transcriber`, `test -d sk-code--skilled-transcriber`, `test -f scripts/app.sh`, `test -f scripts/gate-config.sh`, `test -f scripts/check_licenses.sh` and `test -d scripts/checks` exit 0. Done 2026-12-21: every removed root path is gone, both skill folders and the repository check scripts exist, the link check prints broken=0, the JSON parses and the skill tests pass.
- [x] T012 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-21: strict validation with --strict --no-recursive prints exactly one RESULT: PASSED with 0 errors and 0 warnings after the records update and the metadata re-derivation.
- [ ] T013 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Open 2026-12-21: the done-check ran and every leg status is captured in scratch/done-check.log, but one automated leg fails, the advisor-route record grep for the PASS verdict, because the record honestly states SKIP. The failing leg root-causes to the operator wiring in scratch/manual.md row M6 and is reported in the lane summary, not worked around. Update 2026-12-22: the leg is split. Every automated leg passes and the one FAIL line starts with `operator:` and names row M6.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. Open 2026-12-21: T001 to T009, T011 and T012 are ticked with observed output, T010 and T013 stay open on the operator-owned advisor wiring and no task is blocked
- [ ] Every requirement verification command ran and its observed output is recorded. Open 2026-12-21: every command ran and its output is recorded above and in scratch, except the R-010 PASS grep, which cannot pass while the record honestly states SKIP
- [x] Both gate runs passed with zero failures and equal counts at or above baseline. Done 2026-12-21: both runs printed 3883 tests in 334 suites passed with equal counts, above the 3125 floor and equal to the child 005 baseline, gate exit=0 seconds=147 and seconds=87
- [ ] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`. Open 2026-12-21: strict validation prints exactly one RESULT: PASSED and the done-check has one automated FAIL, the advisor-route leg, deferred to the operator wiring in scratch/manual.md row M6
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded. Done 2026-12-21: child 005 closed at dd914cc6 with done-check RESULT: PASS and the baselines convention files=1262 skipped=13 violations=0, catalog entries=264 anchors=1138 violations=0, playbook scenarios=264 entries=264 violations=0 and README images PASS are recorded in identity-summary-prev.md
- [x] CHK-102 [P0] Inventory rows, root path classification rows and compatibility map rows for this child match the tree at head. Done 2026-12-21: the live re-measurement at move head 497192fa found the one count deviation recorded in the spec measured behavior, 111 root skill files against the 112 planned, and every other row matched
- [x] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit. Done 2026-12-21: scratch/rename-skills.py, scratch/fix-link-depths.py, scratch/fix-script-refs.py, scratch/fix-root-docs.py and scratch/fix-app-docs.py were written in scratch before the edits they drove
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Done 2026-12-21: the convention checker prints violations=0 over app and the rename commit changed two string literals in the preparer and no comment
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Done 2026-12-21: the pre-commit prose scan over every added Markdown line finds 0 em dashes and 0 new semicolons
- [x] CHK-112 [P1] Code follows the renamed sk-code and `sk-code-skilled-transcriber` style. Done 2026-12-21: the renamed skill docs and metadata follow the sk-code style and both gates pass
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Open 2026-12-21: every command passes except the R-010 PASS grep, which cannot pass while the advisor record honestly states SKIP
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline. Done 2026-12-21: 3883 tests in 334 suites in both runs, equal counts, zero failures, gate exit=0 seconds=147 and seconds=87
- [x] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`. Done 2026-12-21: Ran 119 tests OK
- [x] CHK-123 [P0] The skill library tests pass from `sk-cli--skilled-transcriber/tests` and the runtime agent-terminal suite passes in both gates. Done 2026-12-21: Ran 28 tests OK and both gate logs carry the agent terminal folder preparer suite pass line
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator. Done 2026-12-21: scratch/manual.md holds every row unticked
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Done 2026-12-21: the prose scan finds no email-like string in added lines and no meeting content was touched
- [x] CHK-131 [P0] No push and no install happen in the lane. Done 2026-12-21: nothing was pushed or installed and every commit stays local on the identity branch
- [x] CHK-132 [P0] No parent repository is edited in this lane and every parent repo link change is listed in `PKT/scratch/parent-repo-renames.md`. Done 2026-12-21: no file outside this clone was written and the parent repo changes are listed in scratch/parent-repo-renames.md
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios, references and anchors touched by this child are updated. Done 2026-12-21: the catalog checker prints entries=264 anchors=1138 violations=0 and the playbook checker prints scenarios=264 entries=264 violations=0
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Done 2026-12-21: all packet files are present, the counts name the live numbers and the derived metadata was re-derived
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Done 2026-12-21: exactly one RESULT: PASSED with 0 errors and 0 warnings
- [x] CHK-143 [P0] The root path classification table in `spec.md` covers every repository-root path and the final layout matches it. Done 2026-12-21: the root layout scan finds every removed root path gone and both skill folders plus the repository check scripts present
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder, the two root skill folders, the moved library paths, the runtime link files and the named referencing and workflow paths change. Done 2026-12-21: the commit diff inspection shows only those paths plus the screenshot index Head lines, which the no-pixel-change proof in commit 09d21191 covers
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets. Done 2026-12-21: the scratch folder is gitignored, git status shows no scratch file and no secret was written
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed 2026-12-21 in the identity lane at head 09d21191: every task, checklist row and acceptance row carries its observed command output and exit status above and in scratch, except T010, T013 and the rows that depend on the advisor-route PASS verdict, which stay open on the operator wiring in scratch/manual.md row M6. Only the operator manual and installed-app rows remain for the operator.
<!-- /ANCHOR:summary -->
