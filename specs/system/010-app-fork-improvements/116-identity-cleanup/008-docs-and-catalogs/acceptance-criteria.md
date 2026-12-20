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
| **Status** | Planned: child planned in the identity lane on 2026-12-19, amended on 2026-12-20, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then add the four catalog scope sentences after front matter and title, keeping front matter and titles intact | A link resolver script checks all four targets exist, `rg` finds each sentence exactly once, and both catalogs' entry anchors and scenario counts match before and after | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then update all 280 app feature catalog entry files and all 280 app playbook scenario files to new paths, symbols, commands and anchors from children 001 to 007 | `check_catalog_anchors.py` reports `entries=280` and `violations` at or below 40, `check_playbook_scenarios.py` reports `scenarios=280 entries=280 violations=0` and file counts stay 281 each | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then update all remaining active docs and references among the 358 files with new names, architecture, changelog and dated timeline entries, retiring the old compatibility map and recording remaining 009 host and 010 scrub rows in `scratch/remaining-old-name.md` | Active doc scan returns only rows listed in `scratch/remaining-old-name.md` and every relative Markdown link resolves | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then update design-system docs, manifest, component folders, symlinks and renders for the rebuilt components | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests` and `check_set.py` pass | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then update notice paths, licence paths, pin count, `check_licenses.sh` and `about-acknowledgements`, remove the stale Lucide credit and keep every third-party notice and licence body intact, leaving the attribution reduction and name scrub to 010 | `check_licenses.sh` exits 0 with `missing=0` and `notices=complete`, Vercel and Phosphor notices pass, `LICENSE` and `app/LICENSE` match child 007, no active licence path carries old tokens and the attribution reduction appears as a 010 handoff row | Unmet | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then retire the old published compatibility map, do not create `app/maintenance/identity-compatibility.tsv`, keep no old-value keep map in `app/` and point the app reference at migration and mirror docs | `test ! -e app/maintenance/identity-compatibility.tsv`, no shipping old-value keep map exists and every legacy rename map row maps to a named test in 007 or 009 | Unmet | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then port active stale checks and done-checks that name removed paths or suites without changing intent or historical receipts and exercise the 119 checker tests and ported AI Elements suites explicitly | Every active done-check references only existing new paths and suites, the 119 tests pass, ported suites are in both gate logs and no historical receipt changed | Unmet | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then run the intermediate static sweep for children 001 to 007 with path scan 0 outside specs, symlink scan clean, content rows only in `scratch/remaining-old-name.md`, compiled plist and entitlements new and local-only, and no active old Swift identifier, `MUESLI_*` name or dropped cloud identifier | Scan commands exit 0 with counts in `scratch/intermediate-scan.md`, plutil and codesign show new values and LocalOnly, the outside-spec tracked path expression prints 0 and the handoff file lists remaining 009 and 010 rows | Unmet | - |
| AC-009 | R-009 | Given the tree at the child predecessor head, When the change and its verification run, Then run the four checkers, renders, `check_licenses.sh`, `check_set.py`, build, previews, filtered and full tests, two full gates and `IdentityMigrationTests` with the suite pass line in both logs | Every command exits 0 with expected lines, both gates print `gate exit=0 seconds=<n>`, the suite line is in both logs and `check_set.py` prints `RESULT: PASS` for screens and components | Unmet | - |
| AC-010 | R-010 | Given the tree at the child predecessor head, When the change and its verification run, Then record the intermediate scope notes and process evidence in acceptance for children 001 to 007, with whole-tree zero-hit and final `land-116` proof handed to child 010 | Acceptance holds one Met row per intermediate scope note with evidence commands and outputs, every evidence path exists, and missing external logs are named rather than claimed | Unmet | - |
| AC-011 | R-010 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
| AC-012 | R-011 | Given the tree at the child predecessor head, When the change and its verification run, Then the 5 old-name strings in `app/maintenance/markers.json` and the five matching source literals use the new names in lockstep and every marker still matches the built binary | `git grep -i muesli -- app/maintenance/markers.json` returns no line, the five source sites are rewritten, `scripts/app.sh build` prints its `ok` line with `verify_markers` passing and `scratch/markers-rewrite.md` records the writes | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
