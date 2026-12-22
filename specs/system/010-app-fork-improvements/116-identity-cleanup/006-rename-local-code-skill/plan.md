---
title: "Implementation Plan: Phase 006: move and rename both root skills"
description: "Move the agent skill from the repository root into sk-cli--skilled-transcriber/ and the code skill from local-skills/local-skilled-transcriber/ into sk-code--skilled-transcriber/ with git mv, rename both to sk-cli-skilled-transcriber and sk-code-skilled-transcriber, update every referencing file, runtime skill links, root README skill links, GitHub workflow skill test paths and parent-repo link destinations, add the code skill changelog and re-run the advisor-route playbook scenario."
trigger_phrases:
  - "move and rename both root skills plan"
  - "two root skill folders plan"
  - "identity cleanup move root skill plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 006: move and rename both root skills

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Markdown, JSON skill metadata, Bash and Python 3 library scripts, Swift runtime links and YAML workflows |
| **Paths** | `sk-cli--skilled-transcriber/` (111 files), `sk-code--skilled-transcriber/` (35 files at close, 34 moved plus the rename changelog), root repository files, `scripts/app.sh`, `scripts/gate-config.sh`, `scripts/check_licenses.sh`, `scripts/checks/` |
| **Branch** | `identity-006`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` and rechecked at head `cec9c84c` |

### Overview

Move the repository-root agent skill files into `sk-cli--skilled-transcriber/` and `local-skills/local-skilled-transcriber/` into `sk-code--skilled-transcriber/` at the repository root with `git mv`, keeping history. Rename both skills to `sk-cli-skilled-transcriber` and `sk-code-skilled-transcriber`, update every referencing file, the runtime skill links in the app source and its test, the root README skill links, the GitHub workflow paths that run the skill tests and the parent-repo rename list, update the moved library script path resolution and tests, add the code skill changelog entry and re-run the advisor-route scenario. Leave the repository root with only repository-level files, the app, the specs, the build and repository check scripts and the two root skill folders.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Inventory rows, the root path classification table and the compatibility map rows for this child are recorded in `scratch/` and rechecked at head.
- [ ] Required tools and fixtures are present and the four checker baselines are recorded before editing.

### Definition of Done

- [ ] Every requirement R-001 to R-011 is met and proven by its verification command with observed exit status and output.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] No `SKILL.md` remains at the repository root, `local-skills/` is gone and both root skill folders hold their files.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Two root skill folders hold the two skill surfaces. `sk-cli--skilled-transcriber/` is the agent skill that teaches an AI to run the CLI and the app and carries the previous root skill's `SKILL.md`, router, references, assets, benchmark docs, changelog, feature catalog, manual testing playbook, library scripts, tests and settings example. `sk-code--skilled-transcriber/` is the code skill that teaches writing the app's code and carries the former `local-skills/local-skilled-transcriber/` tree. The repository root keeps only repository-level files, the app, the specs and the build and repository check scripts. Moves use `git mv`, then names and references change in a separate reviewable commit.

### Key Components

- `sk-cli--skilled-transcriber/SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `scripts/`, `tests/` and `local-settings.example.json` moved with history from the repository root.
- `sk-code--skilled-transcriber/` moved with history from `local-skills/local-skilled-transcriber/`: its `SKILL.md` takes `name: sk-code-skilled-transcriber` and version `0.1.1.0`, its `graph-metadata.json` takes `skill_id: sk-code-skilled-transcriber` and final app path and content markers, and `changelog/v0.1.1.0.md` records the rename.
- The runtime skill links in `agent-terminal-folder-preparer.swift` and its test use `sk-cli-skilled-transcriber` and the `sk-cli--skilled-transcriber` folder.
- Referencing files update to the new paths and names, including the root README skill links, `AGENTS.md`, app docs, catalogs, playbooks, references, the moved skill docs and `sk-cli--skilled-transcriber/scripts/README.md`.
- The moved library scripts preserve sibling layout and keep repository-root paths at the repository root, with the tests under `sk-cli--skilled-transcriber/tests/` passing unchanged in meaning.
- `.github/workflows/*.yml` paths that run the skill tests or name a moved skill path point at the new folders while the checker workflows stay at `scripts/checks`.
- `scratch/parent-repo-renames.md` records the parent repo `.claude/skills`, `.opencode/skills` and `.pi/skills` link destinations pointing at the `sk-cli--skilled-transcriber` folder instead of the repository root and the shared code-skill symlink rename.
- `changelog/v0.1.1.0.md`, `scratch/advisor-route-rerun.md` and a dated 2026-12-20 timeline entry record the code skill rename and the advisor-route scenario re-run.

### Data Flow

The build moves files with `git mv`, confirms counts and history, renames both skills across their metadata and docs, updates every referencing file and relative link, updates runtime links and path-resolution expressions in the moved library scripts, updates workflow paths and the parent-repo list, runs the skill library tests, re-runs the advisor-route scenario, records the marker and link checks, and closes on two gate runs, strict validation and the done-check.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. `git mv` the 111 repository-root agent skill files into `sk-cli--skilled-transcriber/` and `local-skills/local-skilled-transcriber/` into `sk-code--skilled-transcriber/`, preserving history and internal layout, and remove `local-skills/`.
2. Rename the root agent skill to `sk-cli-skilled-transcriber` across its metadata, catalogs, playbook, benchmark docs, references, root docs and runtime skill links, and rename the code skill to `sk-code-skilled-transcriber` with its version bump, graph metadata markers and changelog entry.
3. Update every referencing file and relative link, the root README skill links, the moved library script path resolution and tests, the GitHub workflow paths that run the skill tests and the parent-repo rename list, then re-run the advisor-route scenario and record the dated history entry.
4. Run the link check, JSON parse, skill library tests, build, previews, two full gate runs, strict validation and the done-check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Static | Old skill name and old path scans with specs and changelog exclusions, root layout presence and absence checks | `git grep`, `test`, `rg` |
| Links | Relative Markdown links in both root skill folders, `README.md`, `AGENTS.md` and changed app docs resolve | `PKT/scratch/check-links.py` with `broken=0` |
| Skill library | Moved Python, shell and test files compile and the tests under `sk-cli--skilled-transcriber/tests/` pass | `python3 -I -m unittest discover -s sk-cli--skilled-transcriber/tests -p 'test_*.py'`, `bash -n`, `py_compile` |
| Skill metadata | `SKILL.md` names and versions, `graph-metadata.json` parse and marker check | `grep`, `python3 -m json.tool`, `PKT/scratch/marker-check.md` |
| Workflows | Workflow path filters and commands name the new folders, YAML parses | `rg` over `.github`, `ruby -ryaml` |
| Playbook | MU-002 advisor-route scenario re-run and recorded | `PKT/scratch/advisor-route-rerun.md` records `PASS` |
| Validation | Strict validate and done-check | `RESULT: PASSED` |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 005 | app paths, types, tools and helper names final | Green before 006 | Build after 005 so app paths and symbols are final before runtime link and graph metadata updates |
| Children 001 and 002 | wrapper `scripts/app.sh`, checkers `scripts/checks/`, app path renames | Green before 006 | Workflow and docs path updates build on those final paths |
| Child 007 | identity migration after both skills are renamed | Later in order | 007 reads the new skill paths and updates the moved library scripts to the new support paths |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
| Parent repo link updates | Operator or orchestrator applied at landing | Recorded in `scratch/parent-repo-renames.md` | The parent repos are never edited in this lane |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test, link check, validation or done-check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 006 commits on branch `identity` in reverse order. The code skill returns to `local-skills/local-skilled-transcriber/`, the agent skill files return to the repository root, the rename edits in docs, runtime links, graph metadata and library scripts revert and the old names return. No app data changes. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
