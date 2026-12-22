---
title: "Implementation Plan: Phase 011: history rewrite plan"
description: "Plan, not execute, the public repository full history rewrite after the 116 closing head with git filter-repo, replacement rules for paths, content and commit messages, a backup bundle and rollback tag, the remap of every pinned commit hash inside the tree and in the parent AI Systems repository, Commit-Id trailer re-minting, and the force-push as an operator step that waits for a fresh yes."
trigger_phrases:
  - "history rewrite plan sequence"
  - "git filter-repo plan steps"
  - "pinned hash remap steps"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 011: history rewrite plan

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Tool** | `git filter-repo` pinned by version and checksum, run on a fresh `git clone --mirror` in scratch |
| **Public repo** | `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` named at `README.md:183` and `app-identity.swift:12` after path moves |
| **Precondition** | Final 116 head after child 010 passes both whole-tree zero-hit commands with the named A10 exception and child 012 closes after operator migrated-library confirmation |
| **Backup** | Full bundle with all refs, tags and notes copied off machine with SHA-256 and annotated rollback tag `backup/pre-history-rewrite` |
| **Trailers** | Seven digit `Commit-Id` trailers re-minted in topological order, head `d0eb685a` at `0000571`, initial commit `7a448893` gains `0000001` or is excluded, counts re-verified at freeze head |
| **Operator gate** | Force-push waits for the operator's fresh yes in `scratch/operator-push-yes.md` |
| **Branch** | `identity-011`, builds last in packet 116 and executes no rewrite |

### Overview

Write and verify the ten-section history rewrite plan as a plan only. The plan names the tool and working method, the replacement rules held in a build-time scratch table, the backup bundle, rollback tag and restore drill, the pinned commit hash remap inside the tree landed as one new commit on top of the rewritten head with a pin-resolution check and in the parent AI Systems repository, the `Commit-Id` trailer re-minting with the trailer-less initial commit rule, the post-rewrite verification at the post-012 head and the operator force-push gate, and it records the AI Systems own-history rewrite as a separate operator question. Nothing executes and nothing is pushed.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] Child 010 closed both whole-tree zero-hit commands with the named A10 exception, child 012 closed after the operator confirmed the migrated library, and the 116 parent and twelve children validate strictly.
- [ ] The 116 closing head SHA and the pre-rewrite final head are recorded in the plan templates.
- [ ] The parent AI Systems repository path and the Claude Project Sync Loop location are verified read-only and listed in the pinned hash inventory.

### Definition of Done

- [ ] Every requirement R-001 to R-007 is met and proven by its verification command with observed exit status and output.
- [ ] The plan set contains all ten plan sections, the one-new-commit pinned hash landing and pin-resolution check, the trailer-less initial commit rule, the post-012 head precondition, the scratch templates and every required term.
- [ ] This folder carries no readable inherited name with a fragment-built scan returning no row.
- [ ] No `git filter-repo` run happened, no ref changed in the lane or remote, and no push, tag or upload happened.
- [ ] `scripts/done-check.sh` prints no automated FAIL and `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

A plan-only child with a documented execution sequence for a mirror clone, rule tables generated from the encoded legacy table into scratch, a rollback path, hash and trailer remap maps, verification steps and an operator gate.

### Key Components

- Plan docs in this folder: `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`.
- Scratch templates at build: `scratch/history-replacement-rules.tsv`, `scratch/commit-hash-remap.tsv`, `scratch/commit-id-remap.tsv`, `scratch/history-rewrite-command-sequence.md`, `scratch/history-rewrite-plan.md`, `scratch/operator-push-yes.md`.
- Tooling plan: `git filter-repo` on a fresh `git clone --mirror`, never on the lane clone.
- Backups: full bundle with SHA-256 and annotated rollback tag `backup/pre-history-rewrite`.
- Remap maps: old to new full and short commit hashes and old to new `Commit-Id` numbers.
- Operator gates: fresh yes before the rewrite and a fresh yes before the force-push.

### Data Flow

No data flows in this child. The plan describes the later flow: close 116 at the post-012 head where child 010's zero-hit commands return only the named A10 exception and child 012 has deleted the migration code and encoded legacy table, clone public repo as mirror, record backup bundle and rollback tag, generate rule tables from the build-time scratch rule table, run filter-repo once, land pinned hash updates as one new commit on top of the rewritten head (the tree otherwise differs only in the loop record folder of packet 113), re-mint `Commit-Id` trailers with the initial commit rule, verify on a fresh clone including pin resolution, update parent AI Systems pinned references through the operator, request the fresh push yes and push only after it.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Confirm the 010 closing state and write the plan set and scratch templates.
2. Write replacement rules, backup bundle and rollback tag, pinned hash remap landed as one new commit on top of the rewritten head with pin-resolution check, and `Commit-Id` re-minting including the trailer-less initial commit rule sections and tables.
3. Write post-rewrite verification at the post-012 head and operator force-push gate sections, run strict validation and close the done-check with no execution.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Plan completeness | Required sections and terms in spec and plan, scratch templates present | child done-check term checks |
| Zero old token in this folder | Fragment-built old token scan of the 011 folder | `rg` over `PKT` with shell fragments |
| No execution | Lane head, remote refs, no rewritten refs, no push | `git rev-parse`, `git reflog` and done-check |
| Validation | Level 2 packet structure and metadata | `validate.sh --strict --no-recursive` and `repair-derived.cjs --apply` |
| Manual | Operator reviews the plan and later gives fresh yes for execution and for the force-push | Operator only, recorded in `scratch/operator-push-yes.md` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 010 zero-hit head and child 012 retirement head | Internal, build order | Pending | 011 plans from the final post-012 head and records it when 012 closes |
| Public repo `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` and push access | Operator controlled | Present per root README | Plan only. The operator supplies the fresh yes and runs or authorizes the push after 116 |
| Parent AI Systems repository at `/Users/michelkerkmeester/MEGA/Development/AI Systems` | External repo, read-only here | Present | The plan lists its Claude Project Sync Loop and nested mirror pinned hash references and supplies remap steps. This repo never edits it |
| Rewriting AI Systems repository own history | Separate operator question | Not part of this plan | Recorded as a separate question with no action |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: none during this child because nothing executes. This section documents the rollback the later execution must have ready.
- **Procedure**: the later rewrite keeps a full bundle of all refs, tags and notes copied off machine with its SHA-256 and an annotated rollback tag `backup/pre-history-rewrite` at the pre-rewrite final head. Rollback restores all refs from the bundle or the tag and force-pushes the old refs back only on the operator's fresh yes, then verifies the pre-rewrite tree and history. For this child, reverting the 011 commits removes the plan docs and scratch templates and changes no history or remote state.
<!-- /ANCHOR:rollback -->
