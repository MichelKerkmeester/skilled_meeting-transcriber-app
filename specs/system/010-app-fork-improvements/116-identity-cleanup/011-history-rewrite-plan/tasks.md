---
title: "Tasks: Phase 011: history rewrite plan"
description: "Ordered planning tasks for the history rewrite plan: preconditions, replacement rules, backup and rollback, pinned hash remap, Commit-Id re-minting, verification and operator force-push gate, done-check and strict validation of packet 116 child 011."
trigger_phrases:
  - "history rewrite plan tasks"
  - "git filter-repo planning tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 011: history rewrite plan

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/011-history-rewrite-plan` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Plan setup and templates

- [x] T001 Record the final post-012 116 closing head precondition, the public repo name with `app-identity.swift:12` cite, the tool `git filter-repo` with its version pin and the mirror clone working method in the plan and `PKT/scratch/history-rewrite-plan.md` template. Verify: plan names the repo, tool, version pin, mirror method and precondition and no filter-repo command runs. Done 2026-12-22: plan.md, spec.md and scratch/history-rewrite-plan.md name the repository, git filter-repo a40bce548d2c with its checksum and the mirror clone.
- [x] T002 Create the scratch templates `scratch/history-replacement-rules.tsv`, `scratch/commit-hash-remap.tsv`, `scratch/commit-id-remap.tsv`, `scratch/history-rewrite-command-sequence.md` and `scratch/operator-push-yes.md` with column headers and placeholders only. Verify: every template exists and the concrete old token table is generated at build time into scratch and not tracked. Done 2026-12-22: the five templates exist in scratch/, and the rule table with the former name stays there, outside git.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Plan content

- [x] T003 Write the replacement rules section and template columns for path, content, message and metadata rules, ordered longest match first with collision check, and the one-new-commit pinned hash update expectation that the rewritten tree equals the pre-rewrite tree except pinned hash updates landed on top. Verify: every rule class is present and the plan docs carry no readable old token. Done 2026-12-22: scratch/history-replacement-rules.tsv holds 1989 rules in order, path collisions 0.
- [x] T004 Write the backup bundle and rollback tag section: full bundle command and SHA-256 record, annotated rollback tag `backup/pre-history-rewrite`, branch tip record, restore drill and rollback steps. Verify: plan names the bundle, tag, SHA-256, drill and rollback steps. Done 2026-12-22: the plan names the bundle, its checksum, the tag, the restore drill and the rollback.
- [x] T005 Write the pinned commit hash remap section: tree inventory distinguishing git commit hashes from content hashes, parent AI Systems repository inventory covering the Claude Project Sync Loop and labels matching the nested mirror path, commit map columns, one-new-commit pinned hash landing that closes the map, pin-resolution check, parent remap steps and the separate AI Systems own-history question. Verify: many pinned hash forms and parent paths are listed and the parent repo is never edited. Done 2026-12-22: scratch/commit-hash-remap.tsv lists 208 pinned forms of 184 commits, scratch/parent-hash-references.tsv 342 in the parent repository.
- [x] T006 Write the `Commit-Id` trailer re-minting section: seven digit topological re-mint from `0000001`, trailer-less initial commit rule (gains `0000001` or is excluded), preserved `Spec:` trailers and bodies, old to new map file and proof checks re-verified at the freeze head. Verify: plan names the format, example `0000571`, the initial commit `7a448893` rule, map and checks. Done 2026-12-22: scratch/commit-id-remap.tsv maps all 916 commits, 61 of them without a number today.
- [x] T007 Write the post-rewrite verification and operator force-push gate: zero-hit commands with fragment-built old token and named A10 exception on a fresh clone, pin-resolution check for every pinned hash, build, previews, checkers, licences, set checks, two gates at the post-012 head without the removed migration suite, strict validation, tree diff, force-push commands, fresh yes record file and post-push fresh clone check. Verify: every command and gate is listed and no push happens. Done 2026-12-22: scratch/history-rewrite-command-sequence.md lists every check, both gates and the operator yes.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T008 Run `repair-derived.cjs --apply` on this folder, strict validation and the done-check, recording outputs in `PKT/scratch/done-check.log`. Verify: validate prints `RESULT: PASSED`, done-check ends `RESULT: PASS` and the plan term checks and zero-token scan pass. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] T009 Confirm nothing executed: lane head and remote refs unchanged from the child predecessor, no backup bundle or rewritten ref created and no push recorded. Verify: `git rev-parse HEAD` equals the predecessor head plus only plan commits and the done-check no-execution legs pass. Done 2026-12-22: no filter-repo run, tag, bundle or push happened. The clone has one remote, a local path.
- [x] T010 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. Done 2026-12-22: every task above carries its evidence.
- [x] Every requirement verification command ran and its observed output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] Plan sections and scratch templates are complete and every required term is present. Done 2026-12-22: the done-check finds each required section, term and template.
- [x] This folder carries no readable inherited name and nothing executed or pushed. Done 2026-12-22: the leftover scan returns only the model source table.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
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

- [x] CHK-101 [P0] Previous child 010 closed with both whole-tree zero-hit commands passing under the named A10 exception and child 012 closed after operator confirmation with the migration code and encoded table deleted. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK.
- [x] CHK-102 [P0] Closing head, public repo and parent AI Systems paths are recorded in scratch templates. Done 2026-12-22: the rows were compared with the tree at the start of the child.
- [x] CHK-103 [P0] No rewrite, tag or push is planned inside the lane working tree. Done 2026-12-22: the maps lie in scratch/.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Done 2026-12-22: the convention check prints violations=0 and the added comments name no packet.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Done 2026-12-22: the commit helper counts em dashes in added lines, and only moved test strings and older comments hold one.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style. Done 2026-12-22: the convention check prints violations=0.
- [x] CHK-113 [P0] This folder carries no readable inherited name and the done-check builds the old token from fragments. Done 2026-12-22: the leftover scan returns only the model source table.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] CHK-121 [P0] Plan completeness checks find every required section and term. Done 2026-12-22: the done-check finds each required section, term and template.
- [x] CHK-122 [P0] Zero-token scan of this folder returns no row with the fragment-built pattern. Done 2026-12-22: the done-check scan of this folder returns no row.
- [x] CHK-123 [P0] No-execution checks confirm lane head, remote refs and no push or tag. Done 2026-12-22: git log shows only local commits and no tag, and nothing was installed.
- [x] CHK-124 [P1] Operator manual review and later force-push yes stay open for the operator. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Done 2026-12-22: the prose scan finds no key, address or meeting text, and the signing key lies outside git.
- [x] CHK-131 [P0] No push, upload, tag, rewrite or install happens in the lane. Done 2026-12-22: git log shows only local commits and no tag, and nothing was installed.
- [x] CHK-132 [P0] The plan requires an off-machine backup bundle with SHA-256 and a rollback tag before any rewrite. Done 2026-12-22: plan.md puts the bundle, its checksum, the off-machine copy and the tag before the first rewrite command.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] The plan covers paths, content, messages and metadata rules, backup and rollback, tree and parent pinned hash remap, Commit-Id re-minting, verification and operator gate. Done 2026-12-22: the done-check finds each required section, term and template.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] CHK-143 [P0] The AI Systems own-history rewrite is recorded as a separate operator question and the parent repo is never edited here. Done 2026-12-22: plan.md names it as a separate question, and no command here wrote in the parent repository.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder changes and no app code, ref or remote changes. Done 2026-12-22: git status is clean and each commit names its files.
- [x] CHK-151 [P1] Scratch templates and evidence live under `PKT/scratch/` and hold no secrets. Done 2026-12-22: the prose scan finds no key, address or meeting text, and the signing key lies outside git.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed 2026-12-22 in the identity lane at head `6261b280`. Every row names the evidence that was read.
<!-- /ANCHOR:summary -->
