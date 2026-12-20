---
title: "Checklist: retire legacy migration"
description: "The working checklist for packet 116 child 012: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "migration retirement checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: retire legacy migration

One line per thing that must be true before packet 012 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and the operator migrated-library confirmation and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Record the operator migrated-library confirmation in `PKT/scratch/operator-confirmation.md` with date, checked library and words before any deletion. Met when built: the confirmation exists before the deletion commits and the done-check passes its leg.
- [ ] CHK-002 R-002: Delete the migration code, encoded legacy identity table, decoders, tests and fixtures and record every deleted path in `PKT/scratch/retirement-delete-list.tsv`. Met when built: no migration module, encoded table, decoder or test file remains and the delete list matches.
- [ ] CHK-003 R-003: Remove `IdentityMigrationTests` from `TEST_FILTERS` and the final gate requirement and record the earlier `afteridentity` head and log in `PKT/scratch/afteridentity-binding.md`. Met when built: the filter definition has no match, both final gates pass without the migration suite line and the binding is recorded.
- [ ] CHK-004 R-004: Keep the new-identity runtime and the one model source table with cleared Hugging Face mirror destinations and the 7 blocked groups' upstream repository IDs as the named A10 exception. Met when built: the runtime and table exist and the named rows stay only in that table.
- [ ] CHK-005 R-005: Prove no encoded old names remain and both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table. Met when built: scans record no encoded table or decoder, both commands return only the named rows and the 7 group names are listed.
- [ ] CHK-006 R-006: Run build, previews, the 119 checker tests, remaining suites, two full gates without the migration suite, strict validation and the done-check. Met when built: every command exits 0 with expected lines and evidence is recorded in `PKT/scratch/`.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline without the migration suite line. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator migrated-library confirmation and installed-app checks stay unticked for the operator until recorded. Met when built: `PKT/scratch/operator-confirmation.md` and `PKT/scratch/manual.md`.
- [ ] CHK-210 [P0] The final tree carries no encoded old names and every zero-hit check names the 7 blocked model groups. Met when built: `PKT/scratch/encoded-name-scan.md` and `PKT/scratch/final-zero-hit.md`.
