---
title: "Checklist: history rewrite plan"
description: "The working checklist for packet 116 child 011: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "history rewrite plan checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: history rewrite plan

One line per thing that must be true before packet 011 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed, uploaded, rewritten or installed, and the rewrite execution and force-push yes stay for the operator after 116 closes.

## Requirements

- [x] CHK-001 R-001: Write the plan as a plan only, naming the public repo, closing head precondition, pinned `git filter-repo` and mirror clone method and running nothing. Met when built: plan names every item, lane head and remote refs unchanged and no rewritten ref exists. Done 2026-12-22: plan.md, spec.md and scratch/history-rewrite-plan.md name the repository, git filter-repo a40bce548d2c with its checksum and the mirror clone.
- [x] CHK-002 R-002: Write path, content, message and metadata replacement rule classes with longest-match ordering, collision check and fixed point tree rule, with concrete old tokens only in build-time scratch. Met when built: plan and template list every class and tracked 011 docs carry no readable old token. Done 2026-12-22: scratch/history-replacement-rules.tsv holds 1989 rules in order, path collisions 0.
- [x] CHK-003 R-003: Write the backup bundle with SHA-256, off-machine copy, annotated rollback tag `backup/pre-history-rewrite`, restore drill and rollback steps. Met when built: plan names the bundle, tag, SHA-256, drill and steps. Done 2026-12-22: the plan names the bundle, its checksum, the tag, the restore drill and the rollback.
- [x] CHK-004 R-004: Write the pinned hash remap for the tree and the parent AI Systems repository including the Claude Project Sync Loop and nested mirror, the commit map file, one-new-commit pinned hash landing that closes the map, the pin-resolution check, parent remap steps and the AI Systems own-history rewrite as a separate operator question. Met when built: both inventories and steps are recorded and the parent repo is never edited. Done 2026-12-22: scratch/commit-hash-remap.tsv lists 208 pinned forms of 184 commits, scratch/parent-hash-references.tsv 342 in the parent repository.
- [x] CHK-005 R-005: Write `Commit-Id` trailer re-minting: seven digit topological re-mint from `0000001`, the trailer-less initial commit rule (gains `0000001` or is excluded) with freeze-head count re-verification, preserved `Spec:` trailers and bodies, old to new map file and proof checks. Met when built: plan names format, example `0000571`, rule, initial commit `7a448893` handling, map and checks. Done 2026-12-22: scratch/commit-id-remap.tsv maps all 916 commits, 61 of them without a number today.
- [x] CHK-006 R-006: Write post-rewrite verification including pin resolution and the post-012 gate without the migration suite, and operator force-push gate with fresh yes in `scratch/operator-push-yes.md`. Met when built: every verification command and gate is listed and no push happens. Done 2026-12-22: scratch/history-rewrite-command-sequence.md lists every check, both gates and the operator yes.
- [x] CHK-007 R-007: Build the complete Level 2 plan set and done-check, pass strict validation, term checks, zero-token scan and no-execution checks. Met when built: validate prints `RESULT: PASSED`, done-check ends `RESULT: PASS` and the folder carries no readable old token. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.

## Build, gates and review

- [x] CHK-201 [P0] Plan completeness checks find every required section and term. Met when built: done-check term leg. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] CHK-202 [P0] Zero-token scan of this folder returns no row with the fragment-built pattern. Met when built: done-check scan leg. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] CHK-203 [P0] No rewrite, push, tag or install happens in the lane. Met when built: done-check no-execution leg. Done 2026-12-22: git log shows only local commits and no tag, and nothing was installed.
- [x] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
- [x] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker. Done 2026-12-22: the convention check prints violations=0 and the added comments name no packet.
- [x] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan. Done 2026-12-22: the commit helper counts em dashes in added lines, and only moved test strings and older comments hold one.
- [x] CHK-208 [P0] No unrelated file changes. Met when built: `git status --porcelain` and diff inspection. Done 2026-12-22: git status is clean and each commit names its files.
- [x] CHK-209 [P0] Operator manual review, later rewrite execution and force-push fresh yes stay unticked for the operator. Met when built: `scratch/manual.md`. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
