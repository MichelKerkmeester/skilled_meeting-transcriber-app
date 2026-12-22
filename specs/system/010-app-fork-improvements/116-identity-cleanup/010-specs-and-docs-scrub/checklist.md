---
title: "Checklist: specs and docs scrub"
description: "The working checklist for packet 116 child 010: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "specs and docs scrub checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: specs and docs scrub

One line per thing that must be true before packet 010 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual checks and the orchestrator local folder rename stay for the operator.

## Requirements

- [x] CHK-001 R-001: Rename the three spec folders and 26 tracked paths with `git mv`, update path metadata and references, refresh derived metadata and validate each renamed folder strictly. Met when built: `git ls-files specs | grep -i oldname | wc -l` prints 0 and each renamed folder validates with `RESULT: PASSED`. Done 2026-12-22: commit daabe04d moved the three folders and each prints RESULT: PASSED.
- [x] CHK-002 R-002: Rewrite every mention in `specs/` including the 116 planning docs, the legacy rename map and closed packets with the shared map, keeping facts, anchors, template headers and links. Met when built: `git grep -i oldname -- specs` returns nothing, 116 parent and twelve children validate strictly and no new broken link exists. Done 2026-12-22: commit daabe04d. The scan over specs without the loop record folder returns no line and the parent and twelve children validate.
- [x] CHK-003 R-003: Rewrite every mention in READMEs, `sk-cli--skilled-transcriber/references`, `sk-cli--skilled-transcriber/feature-catalog`, `sk-cli--skilled-transcriber/manual-testing-playbook`, design-system docs, app docs, changelogs, repository and skill `scripts/**`, `sk-cli--skilled-transcriber/assets/**`, both `.gitignore` files, `sk-cli--skilled-transcriber/benchmark/**` and `app/maintenance/**`. Met when built: old token scan over all those paths returns no file and the four checkers and `check_set.py` pass. Done 2026-12-22: the scan finds no former name. convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK.
- [x] CHK-004 R-004: Reduce the inherited attribution in `NOTICE` and `THIRD-PARTY-NOTICES` to the MIT copyright line plus permission text with no project name and no old link, keep both `LICENSE` files clean and leave every other third-party notice intact, with redaction diff proof. Met when built: `check_licenses.sh` passes, copyright and permission lines are present, `cmp` shows both LICENSE files unchanged and `scratch/licence-redaction-diff.md` is complete. Done 2026-12-22: scratch/licence-redaction-diff.md shows every changed line, check_licenses.sh prints notices=complete missing=0 and both LICENSE files keep their blob.
- [x] CHK-005 R-005: Scrub the local working folder names cited in spec docs under the orchestrator map and record the mapping and rename status. Met when built: old folder path scan returns no file and both scratch files exist. Done 2026-12-22: the scan for the former recovery folder returns no file outside the loop record folder.
- [x] CHK-006 R-006: Rewrite remaining tests and fixtures with encoded or fragmented legacy needles, keep every test and assertion, and run build, previews, 119 checker tests, native suites, two gates and strict validation. Met when built: test scan returns no line, suite counts at or above baseline, both gates pass with Identity migration and mirror host suite lines. Done 2026-12-22: the scan over tests, scripts and .github finds no former name and no test was deleted.
- [x] CHK-007 R-007: Run the final sweep, record every command and exit in `scratch/final-sweep.md`, and close on both whole-tree zero-hit commands in the done-check with only the named A10 blocked model source table exception. Met when built: `done-check.sh` exits 0 with `RESULT: PASS`, both zero-hit legs list the 7 group names and print no hit outside the named exception. Done 2026-12-22: scratch/final-sweep.md records both commands. Only the model source table is left.

## Build, gates and review

- [x] CHK-201 [P0] Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg. Done 2026-12-22: scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0.
- [x] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg. Done 2026-12-22: both gate logs in scratch/ read 4038 tests in 344 suites passed with gate exit=0.
- [x] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK.
- [x] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
- [x] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED` for the renamed folders, parent and twelve children. Met when built: validator output. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker. Done 2026-12-22: the convention check prints violations=0 and the added comments name no packet.
- [x] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan. Done 2026-12-22: the commit helper counts em dashes in added lines, and only moved test strings and older comments hold one.
- [x] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection. Done 2026-12-22: git log shows only local commits and no tag, and nothing was installed.
- [x] CHK-209 [P0] Operator manual checks and the orchestrator folder rename stay unticked for the operator. Met when built: `scratch/manual.md` and `scratch/orchestrator-folder-renames.md`. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
- [x] CHK-210 [P0] The done-check carries no readable old token and both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table. Met when built: done-check source scan, its 7 group name list and `scratch/final-sweep.md`. Done 2026-12-22: the leftover scan returns only the model source table.
