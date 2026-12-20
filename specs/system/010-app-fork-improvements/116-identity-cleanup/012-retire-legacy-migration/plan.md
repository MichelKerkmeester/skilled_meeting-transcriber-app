---
title: "Implementation Plan: Phase 012: retire legacy migration"
description: "After the operator confirms the migrated library on the operator's Mac, delete the one-time identity migration code, encoded legacy identity table, decoders, tests and fixtures, remove IdentityMigrationTests from TEST_FILTERS and the final gate requirement, keep the new-identity runtime and the named A10 model source table, and prove no encoded old names remain with both whole-tree zero-hit commands returning only the named exception."
trigger_phrases:
  - "migration retirement plan"
  - "retire legacy migration plan"
  - "delete encoded legacy table plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 012: retire legacy migration

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, Bash, Python checkers and Markdown |
| **Paths** | `app/native/sources/transcriber-core/`, `app/native/tests/transcriber-tests/`, `scripts/gate-config.sh` |
| **Branch** | `identity-012`, final child in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs without the migration suite and child `scripts/done-check.sh` |
| **Precondition** | Operator confirms the migrated library in `PKT/scratch/operator-confirmation.md` |

### Overview

Retire the one-time migration after the operator confirms the migrated library. Delete the migration module, the encoded legacy identity table, its decoders, the migration tests and fixtures, remove `IdentityMigrationTests` from `TEST_FILTERS` and the final gate requirement, keep the new-identity runtime and the named A10 model source table, and prove no encoded old names remain and both zero-hit commands return only the named blocked model rows with the 7 group names listed.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] Children 001 to 011 closed on strict validation, done-checks and two gate runs and the tree is clean.
- [ ] The operator recorded confirmation that the migrated library is correct in `PKT/scratch/operator-confirmation.md`.
- [ ] The earlier `afteridentity` gate log and head carrying `Suite "Identity migration" passed` are recorded in `PKT/scratch/afteridentity-binding.md`.
- [ ] `PKT/scratch/retirement-handoff.md` from child 007 and `PKT/scratch/migration-matrix.md` list every migration file, table, test and fixture to delete.

### Definition of Done

- [ ] Every requirement R-001 to R-006 is met and proven by its verification command with observed exit status and output.
- [ ] The operator confirmation exists before any deletion.
- [ ] The migration code, encoded legacy identity table, decoders, tests and fixtures are deleted and the delete list names every path.
- [ ] `IdentityMigrationTests` is out of `TEST_FILTERS` and both final gate logs pass without the migration suite line.
- [ ] The new-identity runtime and the named A10 model source table remain, no encoded old names exist and both whole-tree zero-hit commands return only the named exception with the 7 group names listed.
- [ ] `scripts/done-check.sh` prints no automated FAIL and `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

A gated deletion child. The operator confirmation opens the deletion, the migration module and encoded table are removed, the migration suite leaves the filter definition, the new-identity runtime and model source table stay, and scans prove no encoded old names and only the named zero-hit exception remain.

### Key Components

- Operator gate in `PKT/scratch/operator-confirmation.md`.
- Delete list in `PKT/scratch/retirement-delete-list.tsv`.
- Deletion of `identity-bootstrap.swift`, `identity-migration*.swift`, `legacy-identity-table.swift`, `identity-migration-tests.swift` and migration-only decoders and fixtures.
- `scripts/gate-config.sh` loses `IdentityMigrationTests` from `TEST_FILTERS`.
- New-identity runtime stays at `app-identity.swift`, `credential-vault.swift` and the renamed identity paths.
- Named A10 exception stays in `app/native/sources/transcriber-core/model-source-table.swift`, listing the 7 blocked model groups' upstream Hugging Face repository IDs and the cleared Hugging Face mirror destinations.
- Proof files `PKT/scratch/encoded-name-scan.md`, `PKT/scratch/afteridentity-binding.md` and `PKT/scratch/final-zero-hit.md`.

### Data Flow

The operator confirms the migrated library, the child records the confirmation, deletes the migration code and encoded table, folds any remaining new-identity launch check into the runtime, removes the test suite from `TEST_FILTERS`, runs build, previews, the 119 checker tests, the remaining native suites and two full gates, scans for encoded old names, runs both zero-hit commands with only the named exception filter, validates and closes. No pushes and no installs happen in the lane.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Record the operator confirmation and the `afteridentity` binding before any deletion.
2. Delete the migration code, encoded legacy table, decoders, tests and fixtures and fold any remaining new-identity launch check into the runtime.
3. Remove `IdentityMigrationTests` from `TEST_FILTERS` and the final gate requirement.
4. Run build, previews, checker tests, remaining suites, both gates, encoded-name scan, named-exception zero-hit scans, strict validation and the done-check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Operator gate | Confirmation recorded before deletion | `PKT/scratch/operator-confirmation.md` and done-check |
| Deletion | Migration files, encoded table, decoders, tests and fixtures absent | `test ! -e`, `rg` scans and delete list |
| Filter definition | `IdentityMigrationTests` absent, remaining suites resolve | `scripts/gate-config.sh` guard, gate logs |
| Zero-hit scans | No encoded old names, both whole-tree commands return only the named A10 blocked model rows and list the 7 group names | done-check scans and `PKT/scratch/final-zero-hit.md` |
| Build and gate | Build `ok` line, previews, 119 checker tests, remaining native suites, two full gates without the migration suite | `scripts/app.sh`, `gate1.log`, `gate2.log` and checker tests |
| Validation | Level 2 packet structure and metadata | `validate.sh --strict --no-recursive` and `repair-derived.cjs --apply` |
| Manual | Operator migrated-library confirmation and installed-app checks | Operator only, recorded in `PKT/scratch/operator-confirmation.md` and `manual.md` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Children 001 to 011 | identity migration, scrub, mirror and history rewrite plan closed | Green before 012 | Build last from the clean 011 head |
| Operator migrated-library confirmation | Operator gate | Pending | Blocks every deletion. Child 012 stays open without it |
| Earlier `afteridentity` gate log | External recovery log | Record at build | Record the head and log in `PKT/scratch/afteridentity-binding.md` so `land-116` keeps its migration suite line after the suite is removed |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | Never edit the 113 contract. Record the binding rather than weakening the check |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a deletion breaks a build, test, gate or validation the lane cannot fix, or the operator withdraws confirmation.
- **Procedure**: Revert the 012 commit series on branch `identity` to restore the migration code, encoded legacy identity table, decoders, tests and `TEST_FILTERS` entry. The new-identity runtime and the migrated library stay untouched. Never push or install from the lane. Keep the pre-116 reference and scratch evidence.
<!-- /ANCHOR:rollback -->
