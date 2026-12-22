---
title: "Tasks: Skilled Transcriber Meetings system and operator skill"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "Skilled Transcriber meetings skill tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Skilled Transcriber Meetings system and operator skill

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`M` is the system folder `AI Systems/AI Systems/Skilled Transcriber Meetings`. `K` is the skill: `M/sk-cli-skilled-transcriber` until T021, then the root of `M`. `SK` is the Skilled repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Create the system folder with a local git and no remote (`M/`). Verify: `git -C M remote` prints nothing and `git -C M log` reports no commits.
- [x] T002 Ignore the folder in the AI Systems repository (`AI Systems/.gitignore`). Verify: `git check-ignore -v "AI Systems/Skilled Transcriber Meetings"` prints `.gitignore:117`.
- [x] T003 Write track metadata and scaffold this packet (`M/specs/personal/`). Verify: `ls` of the packet lists `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `goal.md`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Scaffold the skill with `init_skill.py` (`K/`). Verify: `ls K` lists `SKILL.md`, `ROUTER.md`, `graph-metadata.json`, `leaf-manifest.config.json`.
- [x] T005 Write the read-only status check (`K/scripts/status.sh`). Verify: `bash -n` exits 0 and a live run exits 0 with no `FAIL` line.
- [x] T006 Write the read-only meeting collector (`K/scripts/collect_meetings.py`). Verify: `--from 2026-11-24 --to 2026-11-28 --format json` returns 15 meetings; `--from 2026-13-01` exits 1.
- [x] T007 Write the guarded folder move (`K/scripts/move_meetings.py`). Verify: against the live library with Skilled Transcriber open it exits 1 with `Skilled Transcriber is running`; on a copy it moves one meeting and prints a backup path.
- [x] T008 Snapshot the templates and vocabulary (`K/assets/config-snapshot/`). Verify: the two files hold 2 templates and 34 words and `grep -c api_key` prints 0 for both.
- [x] T009 Write the six references, `SKILL.md`, `ROUTER.md`, `README.md` and the changelog (`K/`). Verify: `grep -rn TODO K` prints nothing.
- [x] T010 Write the playbook index and seven scenarios (`K/manual-testing-playbook/`). Verify: `find` lists seven scenario files under `operations/`, `filing/`, `safety/`.
- [x] T011 Write the system docs (`M/AGENTS.md`, `M/CLAUDE.md`, `M/README.md`, `M/USER-GUIDE.md`, `M/context/README.md`). Verify: `readlink M/CLAUDE.md` prints `AGENTS.md`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T012 Regenerate the leaf manifest and pass the class gate (`K/leaf-manifest.json`). Verify: `ci-skill-root-metadata.cjs --skills-dir <copy>` prints `OK [S] sk-cli-skilled-transcriber`.
- [x] T013 Pass the strict package validator (`K/`). Verify: `validate_skill_package.py K --strict` prints `PASS (exit 0)`.
- [x] T014 Run an independent DeepSeek review on a redacted copy and fix every confirmed finding (`K/`). Verify: `export.json` records `exit_code` 0 and `outcome` `finished`, and each finding is fixed or recorded as rejected with evidence in `goal.md` §4.
- [x] T015 Rerun the status check and the validators after the fixes (`K/`, this packet). Verify: `status.sh` exits 0, the package check prints `PASS (exit 0)` and `validate.sh --strict` prints `RESULT: PASSED`.

### Amendment: catalog alignment

- [x] T016 Write the feature catalog from the sk-doc templates (`K/feature-catalog/`). Verify: `validate_catalog_package.py --repo-root M --skills-root M --package sk-cli-skilled-transcriber` prints `PASS: 0 violations`.
- [x] T017 Rework the playbook: catalog links, notes and templates scenarios, filing moves on a copy, dateless prompts (`K/manual-testing-playbook/`). Verify: `validate-playbook-package.cjs --package K/manual-testing-playbook --repo-root M` prints `PASS` with `violations=0`.
- [x] T018 Rewrite the README to the skill README model and fix the `SKILL.md` frontmatter (`K/README.md`, `K/SKILL.md`, `K/changelog/v1.1.0.0.md`). Verify: `validate_document.py` reports 0 issues for both and the Human Voice greps report no hits.
- [x] T019 Cross-check alignment and links (`K/`). Verify: every catalog feature has a scenario, every scenario links one catalog entry, README rows equal the catalog features and 112 relative links resolve.
- [x] T020 Run a DeepSeek review of the doc claims on a redacted copy and fix each confirmed finding (`K/`). Verify: `export.json` records `exit_code` 0 and `outcome` `finished`.

### Amendment: skill at the folder root

- [x] T021 Move every skill file from `M/sk-cli-skilled-transcriber/` to `M/` and merge the two READMEs (`M/README.md`). Verify: `ls M` lists `SKILL.md`, `ROUTER.md`, `scripts/` and no `sk-cli-skilled-transcriber/`, and `validate_document.py M/README.md` reports 0 issues.
- [x] T022 Fix every path to the old folder (`M/AGENTS.md`, `M/USER-GUIDE.md`, catalog, playbook, `SKILL.md`, this packet). Verify: `grep -rn sk-cli-skilled-transcriber/ M --exclude-dir=specs` prints nothing and 117 relative links resolve.
- [x] T023 Rerun the scripts and validators from the new layout (`M/`). Verify: `status.sh` exits 0, the catalog and playbook validators pass on `M`, the skill check passes on a named copy and `validate.sh --strict` prints `RESULT: PASSED`.

### Amendment: review fixes

- [x] T024 Add a `STATUS` intent, "still open", "tick it off" and the Time Turner keywords to the router (`M/ROUTER.md`). Verify: the router's own code routes the nine playbook prompts and "status" with 0 failures.
- [x] T025 Restore the three packet lines the path rewrite emptied (this packet). Verify: `grep -rn '``' .` prints only code fences.
- [x] T026 Record the move as v1.1.1.0 and fix the layout wording (`M/changelog/`, `M/SKILL.md`, `M/README.md`, `M/USER-GUIDE.md`, `M/benchmark/README.md`, `M/references/history-and-open-items.md`). Verify: `validate_document.py` reports 0 issues on each, apart from the user guide's document-type notice.
- [x] T027 Rerun the gates (`M/`). Verify: skill `PASS (exit 0)`, catalog `PASS: 0 violations`, playbook `PASS`, root metadata `passed=2 failed=0`, 117 links with 0 broken, `status.sh` exit 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed: the status check, the collector and a move on a copy
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance**: See `acceptance-criteria.md`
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

A blocked task is marked `[B]` with its blocker named on the line.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified and available: Skilled Transcriber 0.8.6, `python3`, `sqlite3`, `vibe` 3.1.2
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `bash -n status.sh` exits 0 and `python3 -m py_compile` passes for both Python scripts
- [x] CHK-011 [P0] The scripts print errors to stderr with exit 1, and nothing else on a clean run
- [x] CHK-012 [P1] Error handling for a running app, an unknown folder, an unknown id and a bad date
- [x] CHK-013 [P1] Files follow the sk-code header, numbered sections and docstring pattern
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met: AC-001 to AC-007 `Met`
- [x] CHK-021 [P0] Manual testing of the three scripts against the live library and a copy
- [x] CHK-022 [P1] Edge cases: empty range, bad date, ambiguous and unknown folder, unknown id
- [x] CHK-023 [P1] Error scenario: a move with Skilled Transcriber open is refused
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No script reads or prints an API key: `status.sh` reads six named keys only
- [x] CHK-031 [P0] Input validation: ids are integers, folders resolve against the live tree, SQL uses bound parameters
- [x] CHK-032 [P1] The review copy sent to DeepSeek was redacted: no team names, email domain, home path or company name
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks name the same files and scripts
- [x] CHK-041 [P1] Script comments explain why (the running-app guard, the schema check), not what
- [x] CHK-042 [P2] README and USER-GUIDE written for the operator
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Test copies of the database live under the session scratchpad, not the system folder
- [x] CHK-051 [P1] Session scratch output removed before completion: database copies, the transcript dump and the review run folder deleted
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 7 | 7/7 |
| P1 Items | 11 | 11/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-11-28
<!-- /ANCHOR:summary -->

---
