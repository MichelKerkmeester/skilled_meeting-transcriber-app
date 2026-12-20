---
title: "Acceptance Criteria: identity migration"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "identity migration acceptance criteria"
  - "identity cleanup on-disk identity migration acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: identity migration

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/007-identity-migration` |
| **Level** | 2 |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, widened on 2026-12-20, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then replace all on-disk and packaging identity values with `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db`, `Skilled Transcriber`, `TranscriberCotypist`, `transcriber-cli`, signing team `PYJLSWYJ2N`, new labels, notification names, window and accessibility IDs, permission flag, helper wiring and process probes | `rg -o 'com\\.muesli[A-Za-z0-9._-]*'` outside the encoded legacy table, fixtures and historical docs returns 0, `rg '58W55QJ567\|59WTZW55XG\|Pranav Hari Guruvayurappan' app/scripts scripts/app.sh` returns only attribution docs, `codesign -dv` reports team `PYJLSWYJ2N` | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then add the gated locked journaled bootstrap before every writer with state classification and no silent merge | `IdentityMigrationTests` covers each state, concurrent launches serialize, CLI-first returns the actionable message with no file, unsafe links and foreign owners are refused | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then update `scripts/app.sh` install for quiescence, capture, disk space, backup, missing config tolerance, seed after migration, no precreated destination and rollback output | install dry-run and fixture test pass with missing config tolerated, quiescence refusal, backup and rollback printed and settings seeded only after migration | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then stage a same-volume copy, copy quiescent SQLite with backup API including WAL, verify integrity and rows, translate owned paths, preserve unknown config and publish atomically with journaled reconciliation | WAL-only rows preserved, sidecars never paired with new DB, unknown config keys survive, crash interruption resumes and readback is recorded | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then migrate the 42 support-root entries including templates, dictionary and auth files, path translations, retired openrouter removal from the copy and originals kept | `IdentityMigrationTests.dataTree` covers every entry, originals unchanged, unknown files preserved, openrouter not copied and divergent destination stops | Unmet | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then migrate model, cache and scratch roots and markers, preserve shared caches, dev OAuth permissions and old backups, and rename the 25 scratch prefixes for new scratch only | Fixture covers offline model tree, hash mismatch, resume marker, shared FluidAudio cache, dev OAuth 0600, old backup app and all scratch prefixes with no unrelated removal | Unmet | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then migrate the old `com.muesli.app` persistent domain non-cloud keys with renamed names (`transcriber.privateMode`, `TranscriberChatSkillsTipDismissed`, `TranscriberUIInspection`, `transcriber.tableSort.*`), copy the eight unchanged non-cloud names, keep inspection off, do not copy OS grants and drop the cloud keys | Fixture writes every key in old domain, asserts new keys and values, old domain unchanged, explicit destination wins, cloud keys absent, clean install empty and OS permissions never copied | Unmet | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then migrate Keychain credentials to the new scoped service with new trust paths, new-wins order, legacy fallbacks, no plaintext export, no retired openrouter restore and no old deletion | Fixture covers old scoped vault, legacy files, orphan legacy service, locked, denied, new-wins, byte readback, no old deletion, no infinite prompt and channel isolation | Unmet | - |
| AC-009 | R-009 | Given the tree at the child predecessor head, When the change and its verification run, Then handle Keychain ACL changes honestly per TN3137 and TN3127 with explicit user authorization or transition build and no weakened ACL | `IdentityMigrationTests.keychainAcl` records old and new requirements, trust list, denied and locked outcomes, foreground retry and two signed clients with no explicit access group | Unmet | - |
| AC-010 | R-010 | Given the tree at the child predecessor head, When the change and its verification run, Then re-check permission surfaces, helper re-registration, Unix socket path length and regrant reporting | Fixture checks each surface, input source not auto-enabled, old socket not copied, overlong home rejected and regrants listed | Unmet | - |
| AC-011 | R-011 | Given the tree at the child predecessor head, When the change and its verification run, Then provide rollback documented in `scratch/rollback.md` and printed by install with old app, old paths, old domain and old vault intact | `IdentityMigrationTests.rollback` passes, install prints rollback command and no purge path exists | Unmet | - |
| AC-012 | R-012 | Given the tree at the child predecessor head, When the change and its verification run, Then add `@Suite("Identity migration")` in `identity-migration-tests.swift`, register it in `TEST_FILTERS` and run every required case with individual result lines | Both gate logs contain `Suite "Identity migration" passed` and individual lines, and `scratch/migration-matrix.md` maps every required case | Unmet | - |
| AC-013 | R-013 | Given the tree at the child predecessor head, When the change and its verification run, Then close the verification gaps in repo checks and acceptance with plist, entitlement, source scan and milestone evidence, leaving the final whole-tree scrub to child 010 | Done-check scans pass, staged plist shows new identifiers, entitlements show LocalOnly and no cloud, acceptance links scope notes to output | Unmet | - |
| AC-014 | R-014 | Given the tree at the child predecessor head, When the change and its verification run, Then retire old-value compatibility keeps, publish no old-value compatibility map in `app/`, route all legacy reads through one encoded legacy identity table and keep no readable old literal in tracked source, tests or fixtures | `test ! -e app/maintenance/identity-compatibility.tsv`, `rg` finds no readable old compatibility value in app sources and tests outside encoded bytes, and every rename map row has a named passing test | Unmet | - |
| AC-015 | R-015 | Given the tree at the child predecessor head, When the change and its verification run, Then prove build and install behavior end to end with new signature, bundle ID, no update feed, LocalVQE, maintenance data, Shortcuts metadata, previews, packaged CLI, dev isolation and two gates | Build, previews, `test_packaged_cli.sh`, isolated install dry-run and both gates pass with logs recorded in scratch | Unmet | - |
| AC-016 | R-016 | Given the tree at the child predecessor head, When the change and its verification run, Then migrate every former compatibility value stored on disk from the rename map: menu icon, template format and export defaults, support export file copies, skill id and config arrays, planner catalog version, tool names, trace kind, citation links with count and digest proof, cleanup model ids and cache folder, and URL scheme registrations, through one encoded legacy identity table | `IdentityMigrationTests.legacyValues` passes with one named result line per value class in both gates, copied values equal the new names, originals unchanged and `rg` finds no readable old literal in app sources or tests outside encoded bytes | Unmet | - |
| AC-017 | R-017 | Given the tree at the child predecessor head, When the change and its verification run, Then record the Codex OAuth originator freedom finding with path:line and rename the originator to `skilled-transcriber` and User-Agent to `Skilled Transcriber/<appVersion>`, stopping to report if bound | `scratch/originator-check.md` and spec section 7 hold the finding with path:line, `rg` finds no old originator value in the two source files, and `chatgpt-auth-tests` and `chatgpt-codex-transport-tests` pass | Unmet | - |
| AC-018 | R-018 | Given the tree at the child predecessor head, When the change and its verification run, Then drop the cloud sync identifiers and cloud entitlement from code, scripts, plists and local packaging, keep local-only entitlements, invent no replacement container or zone and migrate no cloud state | `codesign -d --entitlements` shows LocalOnly with no cloud, `plutil -p` shows no cloud identifier, `rg` finds no dropped cloud identifier in app sources, scripts or tests, cloud drop cases pass in both gates and defaults migration asserts cloud keys absent | Unmet | - |
| AC-019 | R-015 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
