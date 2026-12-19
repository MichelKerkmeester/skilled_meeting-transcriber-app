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
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Add the four catalog scope sentences after front matter and title, keeping front matter and titles intact. Root `feature-catalog/feature-catalog.md`: `This catalog covers the agent skill. See the [native app catalog](../app/feature-catalog/feature-catalog.md).` App `app/feature-catalog/feature-catalog.md`: `This catalog covers the native app. See the [agent skill catalog](../../feature-catalog/feature-catalog.md).` Root `manual-testing-playbook/manual-testing-playbook.md`: `This playbook covers the agent skill.... | A link resolver script checks all four targets exist, `rg` finds each sentence exactly once, and both catalogs' entry anchors and scenario counts match before and after | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Update all 280 app feature catalog entry files and all 280 app playbook scenario files to new paths, symbols, commands and anchors: `app/native/`, `transcriber-cli`, `transcriber.db`, `Skilled Transcriber` support folder, `scripts/app.sh`, `scripts/checks/`, `app/maintenance/features.tsv`, `Transcriber*` type names, design-system component folder names and `app/design-system/design-system.html`. Preserve every feature row, origin line and scenario id. Do not change the separation between app catalogs and root sk... | `check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv` reports `entries=280 anchors=` equal or higher and `violations` at or below 40, `check_playbook_scenarios.py` reports `scenarios=... | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Update all remaining active docs and references among the 358 files: `README.md`, `ROUTER.md`, `SKILL.md`, `AGENTS.md`, `references/system-map.md`, `references/code-conventions.md`, `references/history-and-open-items.md`, `references/user-guide.md`, `references/data-model.md`, `references/cli-capabilities.md`, `references/templates-and-vocabulary.md`, `references/improving-meetings.md`, `references/upstream-ideas.md`, `references/app/*.md`, `app/README.md`, `app/ARCHITECTURE.md` (one Swift package, design system... | `rg -l` old active path and symbol pattern over docs returns only reviewed historical and compatibility records listed in `scratch/content-exceptions.tsv`, and every relative Markdown link in changed docs resolves | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Update design-system docs and manifest: `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, component folders and symlinks, screenshot index and contact sheet text use the renamed design-system components from child 004 and the 115 component folders. Ensure every rebuilt component has a folder, five-heading README, relative Swift and gallery symlinks and gallery render. | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests` and `check_set.py` components and screens pass | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Update licences, notices and acknowledgements: rewrite `THIRD-PARTY-NOTICES` paths to the renamed tree, keep every verbatim Muesli licence and attribution block byte-identical, keep Vercel AI Elements and Phosphor notices, update pin count and credit every `Package.resolved` pin, update `app/NOTICE` source paths, keep `LICENSE` and `app/LICENSE` byte-identical, update `scripts/check_licenses.sh` expected paths and remove the stale `Lucide-LICENSE` and `Lucide` credit, and update `about-acknowledgements.swift` pa... | `bash scripts/check_licenses.sh` exits 0 and prints `missing=0` and `notices=complete`, `grep -q Vercel THIRD-PARTY-NOTICES && grep -qi phosphor THIRD-PARTY-NOTICES` exits 0, `cmp` proves `LICENSE` and `app/LICENSE` unchanged, and no tra... | Unmet | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Publish `app/maintenance/identity-compatibility.tsv` with every row from `compatibility-map.tsv` and columns `item`, `value`, `file`, `reason`, `test`, `disposition`, update file paths to the final tree and link it from the app reference. Keep old reads confined to this map, decoders, tests and fixtures. | File exists with 33 data rows, every row has non-empty file, exact value, reason and test, every row has a passing test name in `IdentityMigrationTests` or another named suite, and `rg` finds old remote and compatibility literals only in... | Unmet | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then Port active stale checks and done-checks that name removed paths or suites, including `specs/system/010-app-fork-improvements/115-*/scripts/done-check.sh` and any active checkers in the repo, to new paths, suites and licence allowlists without changing intent. Keep historical gate receipts untouched. Exercise the 119 tests under `scripts/checks/` and the ported AI Elements suites explicitly in the build or done-check, because the external gate only runs filtered native tests. | Every active done-check references only existing new paths and suites, `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes 119 tests, ported suites are in both gate logs, and no historical receipt file changed | Unmet | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then Run the final static sweep: NUL-safe tracked path scan case-insensitive for `muesli` or `fork` outside `specs/` prints 0, NUL-safe symlink scan proves every symlink resolves and points inside the repo or approved path, case-insensitive content scan over tracked non-spec files prints only rows in `scratch/content-exceptions.tsv`, compiled Info.plist and resource checks on the staged app prove new bundle ID, executable, support key, icons, helper ID and no cloud entitlement in local packaging, and a source scan pr... | All scan commands exit 0 with recorded counts in `scratch/final-scan.md`, `plutil -p` and `codesign -d --entitlements` outputs show new values and LocalOnly, and the tracked path expression `git ls-files \ | Unmet | - |
| AC-009 | R-009 | Given the tree at the child predecessor head, When the change and its verification run, Then Run the full checkers, renders and gates: `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py`, `check_readme_images.py` (with index Head aligned to the final head or the render sweep as existing practice), `check_licenses.sh`, `check_set.py` screens and components with plain `python3`, build, previews, filtered and full tests, two full gate runs with zero failures and equal counts at or above baseline, and `IdentityMigrationTests` with `Suite "Identity migration" passed` in both gate... | Every command exits 0 and expected line is present, both gates print `gate exit=0 seconds=<n>`, `Suite "Identity migration" passed` is in both logs, and `check_set.py` prints `RESULT: PASS` for screens and components | Unmet | - |
| AC-010 | R-010 | Given the tree at the child predecessor head, When the change and its verification run, Then Record the four scope notes and process evidence in `acceptance-criteria.md`: (1) path scope with `muesli` and `fork` absent from tracked paths outside specs and Muesli name allowed only inside licence and attribution text, (2) remote compatibility boundaries with exact values and tests, (3) non-destructive user data migration with original tree, defaults and vault intact and rollback, (4) verification process evidence with commands, exit status, logs, individual test IDs and the four loop checks `plan-116`, `bu... | Acceptance criteria hold one Met row per scope note with evidence commands and outputs, and every process evidence path exists and is readable | Unmet | - |
| AC-011 | R-010 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
