---
title: "Implementation Plan: Phase 007: identity migration"
description: "Move bundle, channels, helper, defaults domain, Keychain service prefix, support folder, database, scratch and cache identifiers to com.skilled.transcriber and TRANSCRIBER_*, add the locked journaled first-launch bootstrap before every writer, copy existing user data, production-scoped defaults, credentials, models and scratch non-destructively from the confirmed production profile, migrate every former compatibility value stored on disk including export footers, render-time citations, stored model selections and marker modelIDs and cleared Hugging Face model IDs, create the one model source table with the 7 blocked model groups upstream repository IDs as the named A10 exception, update the moved skill library scripts under `sk-cli--skilled-transcriber/scripts/`, record the Codex OAuth originator client-side finding and apply the provider confirmation gate, drop cloud sync identifiers, handle Keychain ACLs and rollback, and add IdentityMigrationTests with Suite Identity migration in TEST_FILTERS and the gate, with child 012 deleting the migration code, encoded table and tests later."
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

Move every local on-disk identifier to com.skilled.transcriber, TRANSCRIBER_*, transcriber.db and the Skilled Transcriber support folder, add the locked journaled bootstrap before every writer, copy user data, production-scoped defaults, Keychain credentials, models and scratch non-destructively, create the one model source table holding every model repository ID with the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 zero-hit exception, migrate every former compatibility value stored on disk through one encoded legacy identity table including export footers, render-time citations, stored model selections and marker modelIDs and cleared Hugging Face model IDs, update the moved skill library scripts under `sk-cli--skilled-transcriber/scripts/`, keep companion links outbound only, rename the Codex OAuth originator only after client-side evidence and the provider confirmation gate, drop cloud sync identifiers, handle Keychain ACLs and rollback, and register IdentityMigrationTests with Suite Identity migration. Child 012 deletes the migration code, encoded legacy table and tests after operator confirmation.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Rename map rows for this child are recorded in `scratch/` and rechecked at head, including the originator freedom finding with path:line.
- [ ] Required tools and fixtures are present and the four checker baselines are recorded before editing.

### Definition of Done

- [ ] Every requirement R-001 to R-022 is met and proven by its verification command with observed exit status and output.
- [ ] Every former compatibility value stored on disk migrates with a named passing test and readback proof, including export footers, render-time citations, stored model selections and marker modelIDs and cleared Hugging Face model IDs.
- [ ] The one model source table holds every model repository ID, the 7 blocked model groups keep their upstream Hugging Face repository IDs as the named A10 exception and are mirrored for nothing, the moved skill library scripts under `sk-cli--skilled-transcriber/scripts/` use the new support paths, and the final helper identity alignment deferred by child 005 is applied.
- [ ] The Codex OAuth originator client-side finding is recorded and provider confirmation is recorded in scratch/originator-check.md before the value is renamed, or the build stopped and reported if confirmation is absent or the value was not free.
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
- IdentityMigration stages a same-volume copy, copies SQLite with backup API, translates typed paths, preserves unknown config, migrates the production defaults domain, Keychain and every former compatibility value with readback. The dev, canary and preprod channel defaults domains are documented as stranded by production-profile scoping.
- ModelSourceTable is the one tracked table of every model repository ID. The 7 blocked model groups' upstream Hugging Face repository IDs live there as the named A10 zero-hit exception and cleared Hugging Face repos hold their new mirror model IDs there for child 009.
- LegacyIdentityTable stores old values as encoded bytes and reconstructs them for migration readers, legacy export footer and render-time citation decoding and tests. No tracked source, test or fixture spells an old value as a readable literal except the named blocked model rows and the five marker-checked literals held for child 008. Child 012 deletes this table, its decoders and the migration tests after operator confirmation.
- Companion links are outbound only through iphone-bridge-links.swift and the QR renderer, with no Info.plist registration or inbound decoder because none exists in the repository.
- IdentityKeychainVault uses new service prefix plus hash of final support path, SecAccess trusted app and bundled CLI, WhenUnlockedThisDeviceOnly, no synchronizing and no group.
- IdentityMigrationTests covers state classification, data tree, defaults including per-channel stranded domains, models and scratch, stored model selections and marker modelIDs, credentials and ACLs, permissions, rollback, interruption matrix, legacy value migration including export footers and render-time citations, client-side originator evidence and provider gate and cloud drop cases.

### Data Flow

App, CLI, intent or helper launch calls the bootstrap first. The lock serializes one channel, the journal tells clean install, legacy-only, retry, complete or conflict. Legacy-only stages a copy, migrates files and database, translates owned paths, maps stored compatibility values from the encoded legacy table, maps cleared model selections and marker modelIDs to the model source table while blocked selections resolve unchanged, updates the moved skill library script paths, copies the production defaults with destination choices winning, drops cloud keys, copies credentials new-wins then old scoped then legacy, verifies readback and publishes. Legacy export footers and render-time citation schemes decode only through the encoded table, and outbound companion links use the new schemes with no registration or inbound decoding. Any ambiguity stops and keeps originals. Rollback restores old signed app and old selection. Child 012 later removes the bootstrap migration code, encoded table and tests.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Replace the active com.oldname strings, 47 queue labels and packaging identity with new values, hold the five marker-checked literals for child 008, set signing default to team PYJLSWYJ2N, apply the final helper identity alignment deferred by child 005, update the moved skill library scripts under `sk-cli--skilled-transcriber/scripts/`, and drop cloud sync identifiers and the cloud entitlement.
2. Record the Codex OAuth originator client-side evidence with path:line, complete the provider confirmation gate in scratch/originator-check.md, then rename the originator and User-Agent and update the four assertions.
3. Implement bootstrap with per-channel OS lock, private atomic journal, state classifier and gated app, CLI, intent, helper and login launches.
4. Implement migration of 42 support entries, 24 model and cache roots, 25 scratch prefixes and the non-cloud production defaults keys with original preservation and ambiguity stop, leaving the dev, canary and preprod channel domains stranded by design.
5. Create the one model source table with the 7 blocked model groups' upstream repository IDs as the named A10 exception, implement the encoded legacy identity table, and migrate every former compatibility value stored on disk: menu icon, template and export formats, export footers, support export file copies, skill id and config arrays, planner catalog version, tool names, trace kind, render-time citation links with legacy render decoding, cleanup model ids and cache folder at :88, stored model selections and marker modelIDs for cleared Hugging Face repos, and outbound-only companion link schemes.
6. Implement Keychain service migration, legacy accounts, ACL inspection and trust paths, new-wins order, no plaintext and no retired openrouter restore.
7. Implement permission recheck, helper re-registration, Unix path length check and regrant reporting.
8. Run build, previews, installed isolation, static path content plist scans, both gates and strict validation, and write the child 012 retirement handoff in scratch/retirement-handoff.md.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit and integration | @Suite("Identity migration") covers R-002 to R-011, R-016 to R-021 cases with synthetic homes, injected failures and signed fixtures | Swift Testing in both gates, individual test results recorded |
| Legacy values | One named test per value class in `IdentityMigrationTests.legacyValues`, including export footers, render-time citation decoding, model selections and marker modelIDs, reading old values only through the encoded legacy table | Swift Testing and scratch/migration-matrix.md |
| Model sources | `IdentityMigrationTests.modelSelections` maps stored selections and marker modelIDs for every cleared model family and resolves blocked selections to their unchanged upstream IDs, and `model-source-table.swift` is the only source carrying blocked upstream repository IDs | Swift Testing, `rg` and mirror host tests |
| Migration matrix | WAL-only records, offline models, non-ASCII paths, overrides, locked denied absent items, stale plaintext, concurrency, dev isolation, conflict, interruption, disk full, second launch, legacy values and rollback | IdentityMigrationTests and scratch/migration-matrix.md |
| Originator and cloud | Client-side evidence recorded with path:line, provider confirmation gate recorded before the rename, originator and User-Agent tests, cloud identifier absence and local-only entitlement checks | chatgpt-auth-tests, chatgpt-codex-transport-tests, plutil and codesign |
| Build and install | ok line, signing team, bundle and helper IDs including the final helper names, LocalVQE, disabled feed, Shortcuts metadata, install dry run and recovery | scripts/app.sh build and test_packaged_cli.sh |
| Static | Tracked path scan, symlink scan, readable old value scan over app sources, tests, scripts, xcode spec and entitlements, named blocked model exception check, compiled plist and entitlements checks | done-check scans and plutil and codesign output |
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
| Child 008 | `app/maintenance/markers.json` and matching source literal scrub | Later in order | 007 holds the five marker-checked literals readable so build marker verification stays green until 008 rewrites both sides in lockstep |
| Children 009 and 010 | mirror download move and final specs and docs scrub | Later in order | 007 retires old value keeps, creates the one model source table and encodes legacy values. 009 redirects downloads and gives cleared Hugging Face repos a mirror destination. 010 scrubs remaining readable old names from specs, docs, scripts and assets |
| Child 012 | migration retirement | Final child after operator confirmation | 007 records the retirement handoff in scratch/retirement-handoff.md. 012 deletes the migration code, encoded table and tests |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Stop all writers, preserve new state separately, restore verified old signed app and registration and select intact old paths, old com.oldname.app domain and old scoped vault. Once new writes exist reconcile or export them before downgrade. Retain recovery copies through signed acceptance and never auto-purge. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
