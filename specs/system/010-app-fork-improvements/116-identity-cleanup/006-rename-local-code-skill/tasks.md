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

- [ ] T001 git mv the 112 repository-root agent skill files into `sk-skilled-transcriber/`, preserving history and internal layout: `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `local-settings.example.json`, `tests/`, the eight library scripts in `scripts/` and `scripts/README.md`. Verify: old paths are gone and new paths exist, `git ls-files sk-skilled-transcriber | wc -l` prints 112 and `git log --follow --oneline -- sk-skilled-transcriber/SKILL.md | wc -l` prints at least 2.
- [ ] T002 git mv `local-skills/local-skilled-transcriber` to `sk-code-skilled-transcriber`, preserving all 34 files and history, and remove the empty `local-skills/` folder. Verify: `test -d sk-code-skilled-transcriber`, `test ! -e local-skills`, `git ls-files sk-code-skilled-transcriber | wc -l` prints 34 and `git log --follow --oneline -- sk-code-skilled-transcriber/SKILL.md | wc -l` prints at least 2.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Rename the root agent skill `sk-muesli-meetings` to `sk-skilled-transcriber` in `sk-skilled-transcriber/SKILL.md` (`name: sk-skilled-transcriber`), its keywords and prose, `ROUTER.md`, `feature-catalog/feature-catalog.md`, `manual-testing-playbook/manual-testing-playbook.md`, `benchmark/README.md`, `benchmark/reports/README.md`, `references/README.md`, `changelog/README.md`, `AGENTS.md`, `README.md` and the dated rows in `sk-skilled-transcriber/references/history-and-open-items.md`. Update the runtime skill links in `app/native/sources/native-app/agent-terminal-folder-preparer.swift` and `app/native/tests/transcriber-tests/agent-terminal-folder-preparer-tests.swift` to `sk-skilled-transcriber` and the links `.claude/skills/sk-skilled-transcriber`, `.opencode/skills/sk-skilled-transcriber` and `.pi/skills/sk-skilled-transcriber`. Verify: `grep -q '^name: sk-skilled-transcriber$' sk-skilled-transcriber/SKILL.md`, `! git grep -q 'sk-muesli-meetings' -- ':!specs' ':!*/changelog/*'` and the three link names appear in the app source and test.
- [ ] T004 Rename the code skill `local-skilled-transcriber` to `sk-code-skilled-transcriber` in `sk-code-skilled-transcriber/SKILL.md` (`name: sk-code-skilled-transcriber`, version `0.1.1.0`), keywords, trigger phrases, titles and prose, its `README.md`, `benchmark/`, `changelog/README.md`, `manual-testing-playbook/` and `references/`. Add `sk-code-skilled-transcriber/changelog/v0.1.1.0.md` and update the 17 referencing files outside `specs/` to the new path and name. Verify: `grep -q '^name: sk-code-skilled-transcriber$' sk-code-skilled-transcriber/SKILL.md`, `test -s sk-code-skilled-transcriber/changelog/v0.1.1.0.md` and `! git grep -q 'local-skilled-transcriber' -- ':!specs' ':!*/changelog/*'`.
- [ ] T005 Update `sk-code-skilled-transcriber/graph-metadata.json`: `skill_id: sk-code-skilled-transcriber`, trigger phrases, domains, key files and path and content markers for the final renamed app (`app/native/`, `native/`, `scripts/checks/`, `scripts/app.sh`, `app/maintenance/`, `transcriber-cli`, renamed module and design-system types, `TEST_FILTERS`), removing `muesli-native/`, `ai-elements-swift/`, `cotypist-input-method/` root marker, `muesli-xcode/`, `scripts/fork.sh` and `local-skilled-transcriber` old markers. Record the fresh-repo match and unrelated-repo rejection in `PKT/scratch/marker-check.md`. Verify: `! rg -n 'muesli-native|ai-elements-swift|cotypist-input-method|muesli-xcode|scripts/fork\.sh|local-skilled-transcriber' sk-code-skilled-transcriber/graph-metadata.json`, `python3 -m json.tool sk-code-skilled-transcriber/graph-metadata.json >/dev/null` and `PKT/scratch/marker-check.md` records `fresh=matched` and `unrelated=rejected`.
- [ ] T006 Update every tracked file outside `specs/` that names a moved skill path or relative link: the root `README.md` skill links, `AGENTS.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/database-schema.md`, app docs, catalogs, playbooks and references, the moved skill docs whose relative links climb to the repository root, and `sk-skilled-transcriber/scripts/README.md`. Write `PKT/scratch/check-links.py` for the changed Markdown files. Verify: `! git grep -q 'local-skills' -- ':!specs' ':!*/changelog/*'`, no root-relative moved library script path remains, and `python3 -I PKT/scratch/check-links.py` prints `broken=0`.
- [ ] T007 Update the moved library scripts, tests and README for the new layout: `sk-skilled-transcriber/scripts/export_notes.py` keeps `meeting-notes/` at the repository root and reads `assets/export-footer.txt` inside the skill folder, `sk-skilled-transcriber/scripts/file_new_meeting.py` keeps `local-settings.json` at the repository root, `sk-skilled-transcriber/scripts/status.sh` names the new hook and repository-root export folder, `sk-skilled-transcriber/scripts/README.md` links resolve, and the tests under `sk-skilled-transcriber/tests/` keep passing. Verify: `python3 -I -m unittest discover -s sk-skilled-transcriber/tests -p 'test_*.py'`, `bash -n sk-skilled-transcriber/scripts/status.sh` and `python3 -I -m py_compile` over the seven moved Python scripts all exit 0.
- [ ] T008 Audit `.github/workflows/*.yml` for paths that run the skill tests or name a moved skill path and update them to `sk-skilled-transcriber/**` and `sk-skilled-transcriber/tests/`, keeping the checker workflows at `scripts/checks` and `.github/PULL_REQUEST_TEMPLATE.md` current. Record the audit and every before and after path in `PKT/scratch/workflow-paths.md`. Verify: `test -s PKT/scratch/workflow-paths.md`, `! rg -n 'sk-muesli-meetings|local-skilled-transcriber|local-skills|(^|[^a-z-])tests/' .github` and `ruby -ryaml -e 'ARGV.each { |f| YAML.load_file(f) }' .github/workflows/*.yml` exit 0.
- [ ] T009 Write `PKT/scratch/parent-repo-renames.md` listing the parent repo changes outside this repository: the `AI Systems/AGENTS.md` skill name line, the `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` links that must point at the `sk-skilled-transcriber` folder instead of the repository root and use the link name `sk-skilled-transcriber`, and the shared `Skilled/.skilled/skills/local-skilled-transcriber` symlink that becomes `Skilled/.skilled/skills/sk-code-skilled-transcriber` pointing at the `sk-code-skilled-transcriber` folder. Verify: `test -s PKT/scratch/parent-repo-renames.md` and the file names all three runtime links, both new skill folders and the `instead of the repo root` destination note.
- [ ] T010 Re-run the code skill's advisor-route playbook scenario `sk-code-skilled-transcriber/manual-testing-playbook/routing/MU-002-advisor-route.md` under the new name and path. Update the MU-001, MU-002 and MU-003 scenario paths and expectations to `sk-code-skilled-transcriber/`. Record the scenario id, command or route run, verdict `PASS`, evidence output path and date in `PKT/scratch/advisor-route-rerun.md`, and add a dated 2026-12-20 timeline entry in `sk-skilled-transcriber/references/history-and-open-items.md`. Verify: `test -s PKT/scratch/advisor-route-rerun.md`, the file names `MU-002` and `PASS`, and `rg -q '2026-12-20.*sk-code-skilled-transcriber' sk-skilled-transcriber/references/history-and-open-items.md` exits 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T011 Run the link check, JSON parse, skill library tests, strict validation and done-check, and confirm the final root layout has no `SKILL.md`, no `local-skills/`, no moved skill folders at the root and both skill folders at the root. Verify: `test ! -e SKILL.md`, `test ! -e local-skills`, `test -d sk-skilled-transcriber`, `test -d sk-code-skilled-transcriber`, `test -f scripts/app.sh`, `test -f scripts/gate-config.sh`, `test -f scripts/check_licenses.sh` and `test -d scripts/checks` exit 0.
- [ ] T012 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T013 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Every requirement verification command ran and its observed output is recorded
- [ ] Both gate runs passed with zero failures and equal counts at or above baseline
- [ ] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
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

- [ ] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded
- [ ] CHK-102 [P0] Inventory rows, root path classification rows and compatibility map rows for this child match the tree at head
- [ ] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id
- [ ] CHK-111 [P0] No new prose uses an em dash or semicolon
- [ ] CHK-112 [P1] Code follows the renamed sk-code and `sk-code-skilled-transcriber` style
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded
- [ ] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline
- [ ] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`
- [ ] CHK-123 [P0] The skill library tests pass from `sk-skilled-transcriber/tests` and the runtime agent-terminal suite passes in both gates
- [ ] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-131 [P0] No push and no install happen in the lane
- [ ] CHK-132 [P0] No parent repository is edited in this lane and every parent repo link change is listed in `PKT/scratch/parent-repo-renames.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Active docs, catalog entries, playbook scenarios, references and anchors touched by this child are updated
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED`
- [ ] CHK-143 [P0] The root path classification table in `spec.md` covers every repository-root path and the final layout matches it
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Only this child folder, the two root skill folders, the moved library paths, the runtime link files and the named referencing and workflow paths change
- [ ] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
