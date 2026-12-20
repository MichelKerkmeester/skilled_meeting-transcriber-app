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

- [ ] CHK-001 R-001: Rename the three spec folders and 26 tracked paths with `git mv`, update path metadata and references, refresh derived metadata and validate each renamed folder strictly. Met when built: `git ls-files specs | grep -i muesli | wc -l` prints 0 and each renamed folder validates with `RESULT: PASSED`.
- [ ] CHK-002 R-002: Rewrite every mention in `specs/` including the 116 planning docs, the legacy rename map and closed packets with the shared map, keeping facts, anchors, template headers and links. Met when built: `git grep -i muesli -- specs` returns nothing, 116 parent and twelve children validate strictly and no new broken link exists.
- [ ] CHK-003 R-003: Rewrite every mention in READMEs, `sk-skilled-transcriber/references`, `sk-skilled-transcriber/feature-catalog`, `sk-skilled-transcriber/manual-testing-playbook`, design-system docs, app docs, changelogs, repository and skill `scripts/**`, `sk-skilled-transcriber/assets/**`, both `.gitignore` files, `sk-skilled-transcriber/benchmark/**` and `app/maintenance/**`. Met when built: old token scan over all those paths returns no file and the four checkers and `check_set.py` pass.
- [ ] CHK-004 R-004: Reduce the inherited attribution in `NOTICE` and `THIRD-PARTY-NOTICES` to the MIT copyright line plus permission text with no project name and no old link, keep both `LICENSE` files clean and leave every other third-party notice intact, with redaction diff proof. Met when built: `check_licenses.sh` passes, copyright and permission lines are present, `cmp` shows both LICENSE files unchanged and `scratch/licence-redaction-diff.md` is complete.
- [ ] CHK-005 R-005: Scrub the local working folder names cited in spec docs under the orchestrator map and record the mapping and rename status. Met when built: old folder path scan returns no file and both scratch files exist.
- [ ] CHK-006 R-006: Rewrite remaining tests and fixtures with encoded or fragmented legacy needles, keep every test and assertion, and run build, previews, 119 checker tests, native suites, two gates and strict validation. Met when built: test scan returns no line, suite counts at or above baseline, both gates pass with Identity migration and mirror host suite lines.
- [ ] CHK-007 R-007: Run the final sweep, record every command and exit in `scratch/final-sweep.md`, and close on both whole-tree zero-hit commands in the done-check with only the named A10 blocked model source table exception. Met when built: `done-check.sh` exits 0 with `RESULT: PASS`, both zero-hit legs list the 7 group names and print no hit outside the named exception.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED` for the renamed folders, parent and twelve children. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual checks and the orchestrator folder rename stay unticked for the operator. Met when built: `scratch/manual.md` and `scratch/orchestrator-folder-renames.md`.
- [ ] CHK-210 [P0] The done-check carries no readable old token and both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table. Met when built: done-check source scan, its 7 group name list and `scratch/final-sweep.md`.
