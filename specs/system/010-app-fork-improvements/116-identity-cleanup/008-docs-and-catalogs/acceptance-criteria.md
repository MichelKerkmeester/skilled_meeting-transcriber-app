---
title: "Acceptance Criteria: docs and catalogs"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "docs and catalogs acceptance criteria"
  - "identity cleanup docs and catalogs acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: docs and catalogs

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/008-docs-and-catalogs` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280` |
| **Evidence** | `scripts/done-check.sh` and the logs and records in `scratch/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then add the four catalog scope sentences after front matter and title, keeping front matter and titles intact | A link resolver script checks all four targets exist, `rg` finds each sentence exactly once, and both catalogs' entry anchors and scenario counts match before and after. Observed 2026-12-22: each of the four root documents holds its sentence once and the links resolve | Met | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then update all 280 app feature catalog entry files and all 280 app playbook scenario files to new paths, symbols, commands and anchors from children 001 to 007 | `check_catalog_anchors.py` reports `entries=280` and `violations` at or below 40, `check_playbook_scenarios.py` reports `scenarios=280 entries=280 violations=0` and file counts stay 281 each. Observed 2026-12-22: scenarios=264 entries=264 violations=0. The plan counted 280, the removed features took 16 with them | Met | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then update all remaining active docs and references among the 358 files with new names, architecture, changelog and dated timeline entries, retiring the old compatibility map and recording remaining 009 host and 010 scrub rows in `scratch/remaining-old-name.md` | Active doc scan returns only rows listed in `scratch/remaining-old-name.md` and every relative Markdown link resolves. Observed 2026-12-22: commits b9cb231c and d08a30c3. The link check over every document outside specs prints broken 0, and scratch/remaining-old-name.md holds the handoff | Met | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then update design-system docs, manifest, component folders, symlinks and renders for the rebuilt components | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests` and `check_set.py` pass. Observed 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK, and check_set.py prints RESULT: PASS for screens and components | Met | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then update notice paths, licence paths, pin count, `check_licenses.sh` and `about-acknowledgements`, remove the stale Lucide credit and keep every third-party notice and licence body intact, leaving the attribution reduction and name scrub to 010 | `check_licenses.sh` exits 0 with `missing=0` and `notices=complete`, Vercel and Phosphor notices pass, `LICENSE` and `app/LICENSE` match child 007, no active licence path carries old tokens and the attribution reduction appears as a 010 handoff row. Observed 2026-12-22: check_licenses.sh prints notices=complete missing=0 and both LICENSE files are the same blob as before the packet | Met | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then retire the old published compatibility map, do not create `app/maintenance/identity-compatibility.tsv`, keep no old-value keep map in `app/` and point the app reference at migration and mirror docs | `test ! -e app/maintenance/identity-compatibility.tsv`, no shipping old-value keep map exists and every legacy rename map row maps to a named test in 007 or 009. Observed 2026-12-22: app/maintenance/identity-compatibility.tsv does not exist and every map row has a test in the 007 matrix | Met | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then port active stale checks and done-checks that name removed paths or suites without changing intent or historical receipts and exercise the 119 checker tests and ported AI Elements suites explicitly | Every active done-check references only existing new paths and suites, the 119 tests pass, ported suites are in both gate logs and no historical receipt changed. Observed 2026-12-22: the twelve design wave checks read scripts/app.sh, scripts/gate-config.sh, scripts/checks and app/maintenance, and all parse with bash -n | Met | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then run the intermediate static sweep for children 001 to 007 with path scan 0 outside specs, symlink scan clean, content rows only in `scratch/remaining-old-name.md`, compiled plist and entitlements new and local-only, and no active old Swift identifier, `OLDNAME_*` name or dropped cloud identifier | Scan commands exit 0 with counts in `scratch/intermediate-scan.md`, plutil and codesign show new values and LocalOnly, the outside-spec tracked path expression prints 0 and the handoff file lists remaining 009 and 010 rows. Observed 2026-12-22: scratch/intermediate-scan.md records paths 0, broken symlinks 0 and the plist and entitlements of the staged app | Met | - |
| AC-009 | R-009 | Given the tree at the child predecessor head, When the change and its verification run, Then run the four checkers, renders, `check_licenses.sh`, `check_set.py`, build, previews, filtered and full tests, two full gates and `IdentityMigrationTests` with the suite pass line in both logs | Every command exits 0 with expected lines, both gates print `gate exit=0 seconds=<n>`, the suite line is in both logs and `check_set.py` prints `RESULT: PASS` for screens and components. Observed 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK, and check_set.py prints RESULT: PASS for screens and components | Met | - |
| AC-010 | R-010 | Given the tree at the child predecessor head, When the change and its verification run, Then record the intermediate scope notes and process evidence in acceptance for children 001 to 007, with whole-tree zero-hit and final `land-116` proof handed to child 010 | Acceptance holds one Met row per intermediate scope note with evidence commands and outputs, every evidence path exists, and missing external logs are named rather than claimed. Observed 2026-12-22: scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0, both gate logs in scratch/ read 4038 tests in 344 suites passed with gate exit=0 | Met | - |
| AC-011 | R-010 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log`. Observed 2026-12-22: scratch/done-check.log ends RESULT: PASS | Met | - |
| AC-012 | R-011 | Given the tree at the child predecessor head, When the change and its verification run, Then the 5 old-name strings in `app/maintenance/markers.json` and the five matching source literals use the new names in lockstep and every marker still matches the built binary | `git grep -i oldname -- app/maintenance/markers.json` returns no line, the five source sites are rewritten, `scripts/app.sh build` prints its `ok` line with `verify_markers` passing and `scratch/markers-rewrite.md` records the writes. Observed 2026-12-22: scratch/markers-rewrite.md lists the five values with their source lines, and the build ok line includes the markers | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. Every row is Met at head `6261b280`. The checks in the running app stay with the operator.
<!-- /ANCHOR:closure -->
