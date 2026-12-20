---
title: "Checklist: move and rename both root skills"
description: "The working checklist for packet 116 child 006: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "move and rename both root skills checklist"
  - "identity cleanup rename local code skill checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: move and rename both root skills

One line per thing that must be true before packet 006 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Move the 112 repository-root agent skill files into `sk-skilled-transcriber/` with `git mv`, keeping history and internal layout. Met when built: the new paths exist, the old root paths are gone, `git ls-files sk-skilled-transcriber | wc -l` prints 112 and the follow history shows earlier commits.
- [ ] CHK-002 R-002: Move `local-skills/local-skilled-transcriber/` to `sk-code-skilled-transcriber/` at the repository root with `git mv`, keeping 34 files and history, and remove `local-skills/`. Met when built: both new paths exist, `test ! -e local-skills`, the file count prints 34 and the follow history shows earlier commits.
- [ ] CHK-003 R-003: Rename the root agent skill to `sk-skilled-transcriber` across `sk-skilled-transcriber/SKILL.md`, `ROUTER.md`, catalogs, playbook, benchmark docs, references, `AGENTS.md`, `README.md`, history rows and the runtime skill links in `agent-terminal-folder-preparer.swift` and its test. Met when built: `name: sk-skilled-transcriber` is in `SKILL.md`, no active old name remains outside existing changelog entries, the app source and test carry the new name and links, and both gate logs carry the agent terminal suite pass line.
- [ ] CHK-004 R-004: Rename the code skill to `sk-code-skilled-transcriber` in `SKILL.md` with version `0.1.1.0`, `graph-metadata.json`, docs and the 17 referencing files, and add `changelog/v0.1.1.0.md`. Met when built: the name and version lines are present, the JSON skill id matches, the changelog file exists and no active old name remains outside existing changelog entries.
- [ ] CHK-005 R-005: Update every referencing file and relative link to the new skill paths, including the root README skill links, `AGENTS.md`, app docs, catalogs, playbooks, references, moved skill docs and `sk-skilled-transcriber/scripts/README.md`. Met when built: no `local-skills` path remains outside specs and changelogs, no root-relative moved library script path remains outside specs and changelogs, the skill link check records `broken=0`.
- [ ] CHK-006 R-006: Update `sk-code-skilled-transcriber/graph-metadata.json` skill id, trigger phrases, domains, key files and final app path and content markers, removing the old markers. Met when built: the old marker scan is empty, the new markers parse and `scratch/marker-check.md` records `fresh=matched` and `unrelated=rejected`.
- [ ] CHK-007 R-007: Update the moved library scripts, tests and README for repository-root and sibling path resolution. Met when built: the tests under `sk-skilled-transcriber/tests/` pass, the shell and Python syntax checks pass, and `status.sh` and `scripts/README.md` name the new layout.
- [ ] CHK-008 R-008: Update the GitHub workflow paths that run the skill tests or name a moved skill path and record the audit. Met when built: `scratch/workflow-paths.md` exists, no old skill path or bare `tests/` path remains in `.github` and every workflow YAML parses.
- [ ] CHK-009 R-009: Write `scratch/parent-repo-renames.md` with the parent repo `.claude/skills`, `.opencode/skills` and `.pi/skills` links pointing at the `sk-skilled-transcriber` folder instead of the repository root, the `AI Systems/AGENTS.md` line and the shared code-skill symlink rename. Met when built: the file exists and names every link and folder.
- [ ] CHK-010 R-010: Re-run `MU-002-advisor-route.md` under the new code skill name and path, record `scratch/advisor-route-rerun.md` with `MU-002` and `PASS`, update the MU-001 to MU-003 scenarios and add the dated 2026-12-20 timeline entry. Met when built: the rerun record and timeline line exist and the scenarios name `sk-code-skilled-transcriber`.
- [ ] CHK-011 R-011: Leave the repository root with repository-level paths and both root skill folders only. Met when built: no root `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, `local-settings.example.json`, `tests/`, `local-skills/` or `scripts/README.md` remains, no library script stays under `scripts/`, and both skill folders and the repository check scripts exist.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with the stage bundle identity before child 007, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass and the skill library tests in `sk-skilled-transcriber/tests` pass. Met when built: done-check checker and skill test legs.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual and installed-app checks stay unticked for the operator. Met when built: `scratch/manual.md`.
- [ ] CHK-210 [P0] The root path classification table in `spec.md` covers every repository-root path and matches the final layout. Met when built: table review and root path scan.
