---
title: "Implementation Plan: Phase 007: identity migration"
description: "Move bundle, channels, helper, defaults domain, Keychain service prefix, support folder, database, scratch and cache identifiers to com.skilled.transcriber and TRANSCRIBER_*, add the locked journaled first-launch bootstrap before every writer, copy existing user data, defaults, credentials, models and scratch non-destructively from the confirmed production profile, handle Keychain ACLs and rollback, and add IdentityMigrationTests with Suite Identity migration in TEST_FILTERS and the gate."
trigger_phrases:
  - "identity migration plan"
  - "identity cleanup on-disk identity migration plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 007: identity migration

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SQLite3, Security, Bash and Python test fixtures |
| **Paths** | app/native core bootstrap, config and credential stores, app/scripts, app/maintenance compatibility map |
| **Branch** | `identity-007`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` |

### Overview

Move every local on-disk identifier to com.skilled.transcriber, TRANSCRIBER_*, transcriber.db and the Skilled Transcriber support folder, add the locked journaled bootstrap before every writer, copy user data, defaults, Keychain credentials, models and scratch non-destructively, handle Keychain ACLs and rollback, and register IdentityMigrationTests with Suite Identity migration.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Inventory and compatibility rows for this child are recorded in `scratch/` and rechecked at head.
- [ ] Required tools and fixtures are present and the four checker baselines are recorded before editing.

### Definition of Done

- [ ] Every requirement R-001 to R-015 is met and proven by its verification command with observed exit status and output.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

A locked journaled bootstrap at the top of the launch path, a reviewed compatibility map at every old read, staged same-volume copies with SQLite backup API, Keychain trust paths on new identity, explicit readback and reversible publication.

### Key Components

- IdentityBootstrap.ensureReady(channel:) runs before controller, store, defaults, telemetry, recovery and auth. It takes an OS lock outside both roots, reads a private atomic journal and classifies state.
- IdentityMigration stages a same-volume copy, copies SQLite with backup API, translates typed paths, preserves unknown config, migrates defaults and Keychain with readback.
- IdentityKeychainVault uses new service prefix plus hash of final support path, SecAccess trusted app and bundled CLI, WhenUnlockedThisDeviceOnly, no synchronizing and no group.
- IdentityMigrationTests covers state classification, data tree, defaults, models and scratch, credentials and ACLs, permissions, rollback and interruption matrix.

### Data Flow

App, CLI, intent or helper launch calls the bootstrap first. The lock serializes one channel, the journal tells clean install, legacy-only, retry, complete or conflict. Legacy-only stages a copy, migrates files and database, translates owned paths, copies defaults with destination choices winning, copies credentials new-wins then old scoped then legacy, verifies readback and publishes. Any ambiguity stops and keeps originals. Rollback restores old signed app and old selection.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Replace 78 com.muesli strings and 47 queue labels and packaging identity with new values and set signing default to team PYJLSWYJ2N.
2. Implement bootstrap with per-channel OS lock, private atomic journal, state classifier and gated app, CLI, intent, helper and login launches.
3. Implement migration of 42 support entries, 24 model and cache roots, 25 scratch prefixes and 27 defaults keys with original preservation and ambiguity stop.
4. Run build, previews, installed isolation, static path content plist scans, both gates and strict validation.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit and integration | @Suite("Identity migration") covers R-002 to R-011 cases with synthetic homes, injected failures and signed fixtures | Swift Testing in both gates, individual test results recorded |
| Migration matrix | WAL-only records, offline models, non-ASCII paths, overrides, locked denied absent items, stale plaintext, concurrency, dev isolation, conflict, interruption, disk full, second launch and rollback | IdentityMigrationTests and scratch/migration-matrix.md |
| Build and install | ok line, signing team, bundle and helper IDs, LocalVQE, disabled feed, Shortcuts metadata, install dry run and recovery | scripts/app.sh build and test_packaged_cli.sh |
| Static | Tracked path scan, symlink scan, content scan, compiled plist and entitlements checks | done-check scans and plutil and codesign output |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Children 001 to 006 | new paths, types, tools and helper layout final | Green before 007 |
| Disposable signed macOS user and keychain fixtures | local test infrastructure | Create before migration proof |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Stop all writers, preserve new state separately, restore verified old signed app and registration and select intact old paths, old com.muesli.app domain and old scoped vault. Once new writes exist reconcile or export them before downgrade. Retain recovery copies through signed acceptance and never auto-purge. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
