---
title: "Checklist: rename code identifiers"
description: "The working checklist for packet 116 child 003: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "rename code identifiers checklist"
  - "identity cleanup rename code identifiers checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: rename code identifiers

One line per thing that must be true before packet 003 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Record a reviewed symbol map at `scratch/symbol-rename-map.tsv` covering all 351 distinct `Muesli` identifiers and 23 lowercase `muesli_` identifiers. Default map `Muesli<Name>` to `Transcriber<Name>`. Drop the prefix where the bare name is collision-free at its visibility after Unicode NFC normalization and case folding, checked against standard library,... Met when built: Map has at least 374 distinct identifier rows, a collision checker reports 0 unresolved collisions, and `rg -o '\\bMuesli[A-Z][A-Za-z0-9_]*'` over app Swift returns only compatibility-map old literals.
- [ ] CHK-002 R-002: Rename the 11 module, package, product, project and test target names to `TranscriberNative`, `TranscriberCore`, `TranscriberAppCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `transcriber-cli`, `TranscriberLLM`, `TranscriberTests` and `TranscriberXcode` as mapped in section 7. Update `Package.swift`, `project.yml`, every import across 6... Met when built: `swift build --package-path app/native` succeeds, `rg 'import Muesli\.
- [ ] CHK-003 R-003: Rename 299 declared `Muesli` types and all their member references, extensions, enum cases, type aliases, labels and doc comments with the reviewed map. Class and struct names, test types such as `MuesliActionPanelTests`, `MuesliMetricsTests`, `MuesliCLITests`, `MuesliZoomPersistenceTests`, and design-system types from `MuesliTheme` through every atom, mo... Met when built: `rg '\\bMuesli[A-Z]' app --glob '*.swift'` returns no live declaration or use except reviewed old strings in compatibility and migration tests, and the package compiles.
- [ ] CHK-004 R-004: Rename the 17 `TEST_FILTERS` suites and every `@Suite` or `final class` test declaration with `Muesli` in its name. Update `scripts/gate-config.sh`, any done-check or script naming a suite, and verify each new suite name resolves to a Swift test declaration. Keep all suites and their test functions, do not delete a test to avoid a rename. Met when built: The shared filter guard accepts all 299 or more suites with a missing-suite count of 0, both gate logs show the same equal test count or higher at zero failures, and every renamed suite has its pas....
- [ ] CHK-005 R-005: Rename 227 `MUESLI_*` environment names to `TRANSCRIBER_*` and 23 lowercase `muesli_*` identifiers across Swift, shell, Python, C and Objective-C. Include `MUESLI_INSTALL_DIR`, `MUESLI_SUPPORT_DIR`, `MUESLI_DB_PATH`, `MUESLI_BUNDLE_ID`, `MUESLI_EXECUTABLE_NAME`, `MUESLI_SIGN_IDENTITY`, `MUESLI_SKIP_SIGN`, `MUESLI_USE_XCODE_BUILD`, `MUESLI_SPARKLE_FEED_URL... Met when built: A script enumerating all 227 old names finds 0 live occurrences outside the compatibility map, old-name test fixtures and historical records, and every `TRANSCRIBER_` name is covered by a test or s....
- [ ] CHK-006 R-006: Update every active document and catalog anchor that names a renamed Swift type, module, command, suite or env name: `app/feature-catalog/` 280 entries, `app/manual-testing-playbook/` 280 scenarios, `references/`, root `README.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/design-system/DESIGN.md` and local skill references. Re-run `check_catalog_ancho... Met when built: `check_catalog_anchors.py` reports violations at or below 40, `check_playbook_scenarios.py` violations 0, `convention_check.py` violations 0 and README images no new missing or unlisted rows.
- [ ] CHK-007 R-007: Preserve on-disk compatibility values while renaming code: the constants `"muesli"`, `"muesli-templates"`, `"muesli-history"`, `"muesli-cua-tools-v1"`, `"inspect_muesli_setting"`, `"set_muesli_setting"`, `"configure_muesli_setting"`, `"muesli_settings"`, `"muesli-citation"`, `"muesli-cleanup-v2-gemma-v10"`, `"muesli-cleanup-v2-gemma-v12"`, `com.muesli.*`... Met when built: `rg` checks in the child done-check prove the 11 stored strings and bundle identifiers are untouched at this step and listed in `compatibility-map.tsv`.
- [ ] CHK-008 R-008: Build the app, previews, CLI and tests, run two full gate runs with equal counts at or above the recorded baseline, run shellcheck on changed scripts and validate. Record the per-suite test result lines for the renamed suites and confirm no Swift file or test was dropped. Met when built: Build prints its `ok` line, both gates end `gate exit=0 seconds=<n>` with zero failed tests and equal counts, `shellcheck` exits 0 on changed scripts and `validate.sh --strict --no-recursive` print....

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with the stage bundle identity before child 007, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual and installed-app checks stay unticked for the operator. Met when built: `scratch/manual.md`.
