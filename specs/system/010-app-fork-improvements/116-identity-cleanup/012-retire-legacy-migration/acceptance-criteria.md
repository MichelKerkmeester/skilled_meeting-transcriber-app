---
title: "Acceptance Criteria: retire legacy migration"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "migration retirement acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: retire legacy migration

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/012-retire-legacy-migration` |
| **Level** | 2 |
| **Status** | Planned: child planned for amendment A10 on 2026-12-20, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the final child predecessor head, When the operator has run the migration and confirmed the migrated library is correct on the operator's Mac, Then the confirmation is recorded in `implementation-summary.md` with date, checked library and words before any deletion | The confirmation file exists and records the operator confirmation, date and checked support folder and database, and no deletion commit predates it | Unmet | - |
| AC-002 | R-002 | Given the recorded operator confirmation, When the deletion runs, Then `identity-bootstrap.swift`, `identity-migration*.swift`, `legacy-identity-table.swift`, `identity-migration-tests.swift` and every migration-only decoder, helper and fixture are deleted, with every path in `PKT/scratch/retirement-delete-list.tsv` | `test ! -e app/native/sources/transcriber-core/legacy-identity-table.swift`, no migration module file remains, no `LegacyIdentityTable` or migration decoder symbol remains in app sources or tests and the delete list matches the deletions | Unmet | - |
| AC-003 | R-003 | Given the deletion, When the filter definition and final gate run, Then `IdentityMigrationTests` is out of `TEST_FILTERS` and the final gate logs carry no migration suite line while `PKT/scratch/afteridentity-binding.md` records the earlier head and log that satisfies `land-116` | `rg -n 'IdentityMigrationTests' scripts/gate-config.sh` returns no line, both gate logs end `gate exit=0 seconds=<n>` with zero failures and no migration suite line, and the afteridentity binding names the head and log | Unmet | - |
| AC-004 | R-004 | Given the deletion, When the kept runtime and table are checked, Then the new-identity runtime and the one model source table remain with the cleared Hugging Face mirror destinations and the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 exception, listing MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini | `test -s app/native/sources/transcriber-core/model-source-table.swift` exits 0, `rg -q 'com\\.skilled\\.transcriber' app/native/sources/native-app/app-identity.swift` exits 0 and `PKT/scratch/encoded-name-scan.md` lists the named exception rows and the 7 group names | Unmet | - |
| AC-005 | R-005 | Given the final tree, When the encoded-name scan and both whole-tree zero-hit commands run, Then no encoded legacy table, encoder helper or migration decoder remains and both commands return only the named A10 blocked model rows in the one model source table, with the 7 group names listed | `rg` finds no encoding helper or migration decoder, both commands return only the named rows in `model-source-table.swift`, the done-check output lists the 7 group names and `PKT/scratch/final-zero-hit.md` records both commands, exit statuses and filtered rows | Unmet | - |
| AC-007 | R-007 | Given the deletion, When an export that an earlier version wrote is read, Then its footer comes off and other endings stay | `ForkBrandingTests` passes in both gate logs with the test `a footer an earlier version wrote comes off, and other endings stay` | Unmet | - |
| AC-006 | R-006 | Given the finished child tree, When build, previews, checker tests, remaining suites, both gates, strict validation and done-check run, Then all pass without the migration suite | Build prints its `ok` line, both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts, all checker tests pass, `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED` and `PKT/scripts/done-check.sh` has no automated FAIL | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Child 012 stays blocked until the operator confirms the migrated library on the operator's Mac.
<!-- /ANCHOR:closure -->
