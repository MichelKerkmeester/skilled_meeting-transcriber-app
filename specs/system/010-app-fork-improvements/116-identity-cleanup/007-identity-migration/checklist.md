---
title: "Checklist: identity migration"
description: "The working checklist for packet 116 child 007: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "identity migration checklist"
  - "identity cleanup on-disk identity migration checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: identity migration

One line per thing that must be true before packet 007 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Replace active on-disk and packaging identity values, labels, flags, helper path, final helper names and signing default with the new values, holding the five marker-checked literals for child 008. Met when built: source scan returns 0 outside encoded bytes and the five held marker literals, `codesign -dv` reports team PYJLSWYJ2N and `test_build` verifies the new bundle and helper IDs.
- [ ] CHK-002 R-002: Add the gated locked journaled bootstrap before every writer with state classification and no silent merge. Met when built: `IdentityMigrationTests` state and lock cases pass, CLI-first creates no data and unsafe links or foreign owners are refused.
- [ ] CHK-003 R-003: Update `scripts/app.sh` install for quiescence, capture, disk space, backup, missing config tolerance, seed after migration, no precreated destination and rollback output. Met when built: install dry-run and fixture test pass.
- [ ] CHK-004 R-004: Stage a same-volume copy, copy quiescent SQLite with backup API including WAL, verify integrity and rows, translate owned paths, preserve unknown config and publish atomically with journaled reconciliation. Met when built: WAL-only and crash phase fixtures pass and readback is recorded.
- [ ] CHK-005 R-005: Migrate the 42 support-root entries including template, dictionary and auth files, with originals intact and retired openrouter not restored. Met when built: `IdentityMigrationTests.dataTree` passes.
- [ ] CHK-006 R-006: Migrate model, cache, scratch roots and markers, preserve shared caches, dev OAuth permissions and old backups, rename the 25 scratch prefixes for new scratch only. Met when built: modelsScratch fixture passes.
- [ ] CHK-007 R-007: Migrate the old production `com.muesli.app` non-cloud defaults keys with new names, copy unchanged keys, keep inspection off, never copy OS grants, drop cloud keys and state the per-channel domains stay stranded under A6 production-profile scoping. Met when built: defaults migration test passes with cloud keys absent and the stranded channel case passes.
- [ ] CHK-008 R-008: Migrate Keychain credentials to the new scoped service with new trust paths, new-wins order, legacy fallbacks, no plaintext export and no old deletion. Met when built: credential fixture passes.
- [ ] CHK-009 R-009: Handle Keychain ACL changes honestly per TN3137 and TN3127 with no weakened ACL and two signed client fixtures. Met when built: `IdentityMigrationTests.keychainAcl` passes.
- [ ] CHK-010 R-010: Re-check permission surfaces, helper re-registration, Unix socket path length and regrant reporting. Met when built: permission fixture passes and overlong home is rejected.
- [ ] CHK-011 R-011: Provide rollback documented in `scratch/rollback.md` and printed by install. Met when built: `IdentityMigrationTests.rollback` passes and no purge path exists.
- [ ] CHK-012 R-012: Add `@Suite("Identity migration")`, register it in `TEST_FILTERS` and run every required case with individual results. Met when built: both gate logs carry the suite pass line and `scratch/migration-matrix.md` maps every case.
- [ ] CHK-013 R-013: Close verification gaps with plist, entitlement, source scan and milestone evidence, leaving the final whole-tree scrub to child 010. Met when built: done-check scans, plutil, codesign and scratch evidence pass.
- [ ] CHK-014 R-014: Retire old-value compatibility keeps, publish no old-value map in app, route legacy reads through one encoded legacy identity table and keep no readable old literal in tracked source or tests outside the named blocked model rows and held marker literals. Met when built: `app/maintenance/identity-compatibility.tsv` absent, readable old value scan clean, named exception listed and every rename map row has a passing test.
- [ ] CHK-015 R-015: Prove build and install behavior end to end with new signature, bundle ID, no update feed, LocalVQE, maintenance data, Shortcuts metadata, previews, packaged CLI, dev isolation and two gates. Met when built: logs recorded in scratch.
- [ ] CHK-016 R-016: Migrate every former compatibility value stored on disk through the encoded legacy identity table including export footers, render-time citations, cleared model ids and outbound-only link schemes, with one named test per value class and originals intact. Met when built: `IdentityMigrationTests.legacyValues` passes, copied values equal new names and no readable old literal exists outside encoded bytes and named exceptions.
- [ ] CHK-017 R-017: Record the Codex OAuth originator client-side finding with path:line, apply the explicit provider confirmation gate and rename originator and User-Agent, stopping to report if confirmation is absent or bound. Met when built: `scratch/originator-check.md` records evidence and confirmation, old originator scan is empty only after confirmation and the auth test suites pass.
- [ ] CHK-019 R-019: Create the one model source table with the 7 blocked model groups' upstream repository IDs as the named A10 exception and migrate stored model selections and marker modelIDs and cleared Hugging Face model IDs before constants rename. Met when built: `IdentityMigrationTests.modelSelections` passes, the table is the only source carrying blocked repository IDs and the named exception scan lists the 7 groups.
- [ ] CHK-020 R-020: Update the moved skill library scripts under `sk-skilled-transcriber/scripts/` to the new support folder, database, CLI binary, process names and environment overrides. Met when built: the skill library script scan returns no old path or name and the smoke test passes.
- [ ] CHK-021 R-021: Apply the final helper identity alignment deferred by child 005. Met when built: final helper names appear in wiring and `test_packaged_cli.sh`, the staged helper signs and the packaged CLI test passes.
- [ ] CHK-022 R-022: Write the child 012 retirement handoff in `scratch/retirement-handoff.md`. Met when built: every file, table, test, fixture and the operator confirmation gate are listed.
- [ ] CHK-018 R-018: Drop cloud sync identifiers and cloud entitlement, keep local-only entitlements and migrate no cloud state. Met when built: entitlements show LocalOnly, plist and source scans show no dropped identifier and cloud drop tests pass.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual and installed-app checks stay unticked for the operator. Met when built: `scratch/manual.md`.
- [ ] CHK-210 [P0] The originator client-side finding with path:line and provider confirmation gate are recorded in spec and plan and every rename map row including model_ids_cleared, model_ids_blocked and export_footer maps to a test. Met when built: doc review and migration matrix.
