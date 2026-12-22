---
title: "Acceptance Criteria: history rewrite plan"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "history rewrite plan acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: history rewrite plan

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/011-history-rewrite-plan` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280` |
| **Evidence** | `scripts/done-check.sh` and the logs and records in `scratch/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the child predecessor head, When the plan is written, Then it names the public repo, the closing head precondition, the pinned `git filter-repo` tool and the mirror clone method and runs nothing | The plan files contain the repo name, tool name, version pin, mirror method and precondition, lane head and remote refs are unchanged and no rewritten ref exists in lane or remote. Observed 2026-12-22: plan.md, spec.md and scratch/history-rewrite-plan.md name the repository, git filter-repo a40bce548d2c with its checksum and the mirror clone | Met | - |
| AC-002 | R-002 | Given the plan, When replacement rules are written, Then path, content, message and metadata rule classes, longest-match ordering, collision check and fixed point tree rule are in the plan and scratch template, with concrete old tokens only in build-time scratch | Plan and template list every rule class with ordering and collision checks, dry run expects only pinned hash changes, and tracked 011 docs carry no readable old token. Observed 2026-12-22: scratch/history-replacement-rules.tsv holds 1989 rules in order, path collisions 0 | Met | - |
| AC-003 | R-003 | Given the plan, When backup and rollback are written, Then the full backup bundle with SHA-256, off-machine copy, annotated rollback tag `backup/pre-history-rewrite`, restore drill and rollback steps are named | Plan names the bundle command, tag, SHA-256 record, restore drill and rollback steps and `scratch/history-rewrite-plan.md` template records the paths. Observed 2026-12-22: the plan names the bundle, its checksum, the tag, the restore drill and the rollback | Met | - |
| AC-004 | R-004 | Given the plan, When pinned hash remap is written, Then the tree inventory, the parent AI Systems inventory including the Claude Project Sync Loop and nested mirror, the commit map file, the one-new-commit pinned hash landing rule that closes the map, the pin-resolution check and parent remap steps are recorded, with the AI Systems own-history rewrite as a separate operator question | Plan lists both inventories with paths and hash forms, remap columns and one-commit rule, pin-resolution check, parent steps and the separate question, and the parent repo is never edited. Observed 2026-12-22: scratch/commit-hash-remap.tsv lists 208 pinned forms of 184 commits, scratch/parent-hash-references.tsv 342 in the parent repository | Met | - |
| AC-005 | R-005 | Given the plan, When Commit-Id reminting is written, Then the seven digit format, example `0000571`, topological re-mint from `0000001`, the trailer-less initial commit rule (gains `0000001` or is excluded) with counts re-verified at the freeze head, preserved `Spec:` trailers and bodies, old to new map file and proof checks are recorded | Plan names the format, example, rule, initial commit `7a448893` handling, map file and uniqueness, ordering, format and count checks. Observed 2026-12-22: scratch/commit-id-remap.tsv maps all 916 commits, 61 of them without a number today | Met | - |
| AC-006 | R-006 | Given the plan, When verification and operator gate are written, Then every post-rewrite check on a fresh clone is listed including the pin-resolution check and the post-012 gate without the migration suite, and the force-push waits for the operator fresh yes in `scratch/operator-push-yes.md` with no push in the lane | Plan lists the verification commands, pin-resolution check, force-push commands, yes record file and fresh clone check, and the done-check confirms no push or rewrite happened. Observed 2026-12-22: scratch/history-rewrite-command-sequence.md lists every check, both gates and the operator yes | Met | - |
| AC-007 | R-007 | Given the finished child folder, When strict validation and done-check run, Then the Level 2 plan set is complete, every required term is present, the 011 folder carries no readable old token and nothing executed | `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`, `done-check.sh` exits 0 with `RESULT: PASS`, term checks pass, zero-token scan returns no line and lane and remote refs are unchanged. Observed 2026-12-22: scratch/done-check.log ends RESULT: PASS | Met | - |
| AC-008 | R-007 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log`. Observed 2026-12-22: scratch/done-check.log ends RESULT: PASS | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. Every row is Met at head `6261b280`. Running the rewrite and the force-push each need a fresh yes of the operator.
<!-- /ANCHOR:closure -->
