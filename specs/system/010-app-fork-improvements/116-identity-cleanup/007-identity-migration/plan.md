---
title: "Implementation Plan: Phase 007: identity migration"
description: "Move bundle, channels, helper, defaults domain, Keychain service prefix, support folder, database, scratch and cache identifiers to com.skilled.transcriber and TRANSCRIBER_*, add the locked journaled first-launch bootstrap before every writer, copy existing user data, defaults, credentials, models and scratch non-destructively from the confirmed production profile, migrate every former compatibility value stored on disk, record and apply the Codex OAuth originator finding, drop cloud sync identifiers, handle Keychain ACLs and rollback, and add IdentityMigrationTests with Suite Identity migration in TEST_FILTERS and the gate."
trigger_phrases:
  - "identity migration plan"
  - "identity cleanup on-disk identity migration plan"
  - "legacy compatibility value migration plan"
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
| **Paths** | app/native core bootstrap, config and credential stores, app/scripts, legacy rename map input |
| **Branch** | `identity-007`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315`, A9 recount at `d0eb685a` |

### Overview

Move every local on-disk identifier to com.skilled.transcriber, TRANSCRIBER_*, transcriber.db and the Skilled Transcriber support folder, add the locked journaled bootstrap before every writer, copy user data, defaults, Keychain credentials, models and scratch non-destructively, migrate every former compatibility value stored on disk through one encoded legacy identity table, rename the Codex OAuth originator after recording the freedom finding, drop cloud sync identifiers, handle Keychain ACLs and rollback, and register IdentityMigrationTests with Suite Identity migration.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Rename map rows for this child are recorded in `scratch/` and rechecked at head, including the originator freedom finding with path:line.
- [ ] Required tools and fixtures are present and the four checker baselines are recorded before editing.

### Definition of Done

- [ ] Every requirement R-001 to R-018 is met and proven by its verification command with observed exit status and output.
- [ ] Every former compatibility value stored on disk migrates with a named passing test and readback proof.
- [ ] The Codex OAuth originator finding is recorded and the value is renamed, or the build stopped and reported if it was not free.
- [ ] Cloud sync identifiers are dropped and local packaging carries no cloud entitlement.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

A locked journaled bootstrap at the top of the launch path, one encoded legacy identity table at every old read, staged same-volume copies with SQLite backup API, Keychain trust paths on new identity, explicit readback and reversible publication.

### Key Components

- IdentityBootstrap.ensureReady(channel:) runs before controller, store, defaults, telemetry, recovery and auth. It takes an OS lock outside both roots, reads a private atomic journal and classifies state.
- IdentityMigration stages a same-volume copy, copies SQLite with backup API, translates typed paths, preserves unknown config, migrates defaults, Keychain and every former compatibility value with readback.
- LegacyIdentityTable stores old values as encoded bytes and reconstructs them for migration readers, URL scheme decoding and tests. No tracked source, test or fixture spells an old value as a readable literal.
- IdentityKeychainVault uses new service prefix plus hash of final support path, SecAccess trusted app and bundled CLI, WhenUnlockedThisDeviceOnly, no synchronizing and no group.
- IdentityMigrationTests covers state classification, data tree, defaults, models and scratch, credentials and ACLs, permissions, rollback, interruption matrix, legacy value migration, originator rename and cloud drop cases.

### Data Flow

App, CLI, intent or helper launch calls the bootstrap first. The lock serializes one channel, the journal tells clean install, legacy-only, retry, complete or conflict. Legacy-only stages a copy, migrates files and database, translates owned paths, maps stored compatibility values from the encoded legacy table, copies defaults with destination choices winning, drops cloud keys, copies credentials new-wins then old scoped then legacy, verifies readback and publishes. URL scheme registration is refreshed with the new schemes while old inbound links decode through the encoded table. Any ambiguity stops and keeps originals. Rollback restores old signed app and old selection.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Replace 78 com.muesli strings, 47 queue labels and packaging identity with new values, set signing default to team PYJLSWYJ2N, and drop cloud sync identifiers and the cloud entitlement.
2. Record the Codex OAuth originator finding with path:line, rename the originator and User-Agent, and update the four assertions.
3. Implement bootstrap with per-channel OS lock, private atomic journal, state classifier and gated app, CLI, intent, helper and login launches.
4. Implement migration of 42 support entries, 24 model and cache roots, 25 scratch prefixes and the non-cloud defaults keys with original preservation and ambiguity stop.
5. Implement the encoded legacy identity table and migrate every former compatibility value stored on disk: menu icon, template and export formats, support export file copies, skill id and config arrays, planner catalog version, tool names, trace kind, citation links in copied database answers, cleanup model ids and cache folder, and URL scheme registration.
6. Implement Keychain service migration, legacy accounts, ACL inspection and trust paths, new-wins order, no plaintext and no retired openrouter restore.
7. Implement permission recheck, helper re-registration, Unix path length check and regrant reporting.
8. Run build, previews, installed isolation, static path content plist scans, both gates and strict validation.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit and integration | @Suite("Identity migration") covers R-002 to R-011 and R-016 to R-018 cases with synthetic homes, injected failures and signed fixtures | Swift Testing in both gates, individual test results recorded |
| Legacy values | One named test per value class in `IdentityMigrationTests.legacyValues`, reading old values only through the encoded legacy table | Swift Testing and scratch/migration-matrix.md |
| Migration matrix | WAL-only records, offline models, non-ASCII paths, overrides, locked denied absent items, stale plaintext, concurrency, dev isolation, conflict, interruption, disk full, second launch, legacy values and rollback | IdentityMigrationTests and scratch/migration-matrix.md |
| Originator and cloud | Freedom finding recorded with path:line, originator and User-Agent tests, cloud identifier absence and local-only entitlement checks | chatgpt-auth-tests, chatgpt-codex-transport-tests, plutil and codesign |
| Build and install | ok line, signing team, bundle and helper IDs, LocalVQE, disabled feed, Shortcuts metadata, install dry run and recovery | scripts/app.sh build and test_packaged_cli.sh |
| Static | Tracked path scan, symlink scan, readable old value scan, compiled plist and entitlements checks | done-check scans and plutil and codesign output |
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
| Children 009 and 010 | mirror download move and final specs and docs scrub | Later in order | 007 retires old value keeps and encodes legacy values. 009 redirects downloads and 010 removes remaining readable old names from specs and docs |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Stop all writers, preserve new state separately, restore verified old signed app and registration and select intact old paths, old com.muesli.app domain and old scoped vault. Once new writes exist reconcile or export them before downgrade. Retain recovery copies through signed acceptance and never auto-purge. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
