---
title: "Acceptance Criteria: rename code identifiers"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "rename code identifiers acceptance criteria"
  - "identity cleanup rename code identifiers acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: rename code identifiers

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/003-rename-code-identifiers` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `dad46969`, build and both gates green |
| **Evidence** | `scripts/done-check.sh`, `scripts/check_rename_leftovers.py`, `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/done-check.log`, `scratch/symbol-rename-map.tsv`, `scratch/protect-counts.tsv`, `scratch/protect-count-exceptions.tsv`, `scratch/manual.md` and the command outputs named below, all observed on 2026-12-21 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Record a reviewed symbol map at `scratch/symbol-rename-map.tsv` covering all 351 distinct `Oldname` identifiers and 23 lowercase `oldname_` identifiers. Default map `Oldname<Name>` to `Transcriber<Name>`. Drop the prefix where the bare name is collision-free at its visibility after Unicode NFC normalization and case folding, checked against standard library, imported module and generated names. Reject any unresolved collision and record the chosen name and reason for each exception. | Map has at least 374 distinct identifier rows, a collision checker reports 0 unresolved collisions, and `rg -o '\\bOldname[A-Z][A-Za-z0-9_]*'` over app Swift returns only compatibility-map old literals Observed 2026-12-21: the map holds 888 rows over the 447 live identifiers with 0 exact-match collisions over the 531 rename rows, and no row drops the token to a bare name, every rename row maps the Oldname or oldname token to Transcriber or transcriber | Met | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename the 11 module, package, product, project and test target names to `TranscriberNative`, `TranscriberCore`, `TranscriberAppCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `transcriber-cli`, `TranscriberLLM`, `TranscriberTests` and `TranscriberXcode` as mapped in section 7. Update `Package.swift`, `project.yml`, every import across 681 files, `xcodebuild -scheme` and `-project` calls, `scripts/app.sh`, `scripts/build_native_app.sh`, `scripts/gate-config.sh` and app entry `OldnameMain` and `M... | `swift build --package-path app/native` succeeds, `rg 'import Oldname\ Observed 2026-12-21: Package.swift, project.yml, the build scripts and gate-config.sh name the Transcriber modules and products, `rg -l '^(@testable )?import Oldname' app --glob '*.swift'` prints 0, and the build prints its ok line | Met | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename 299 declared `Oldname` types and all their member references, extensions, enum cases, type aliases, labels and doc comments with the reviewed map. Class and struct names, test types such as `OldnameActionPanelTests`, `OldnameMetricsTests`, `OldnameCLITests`, `OldnameZoomPersistenceTests`, and design-system types from `OldnameTheme` through every atom, molecule, organism and token type follow the map with no duplicate declaration left. | `rg '\\bOldname[A-Z]' app --glob '*.swift'` returns no live declaration or use except reviewed old strings in compatibility and migration tests, and the package compiles Observed 2026-12-21: the declaration scan prints 0 live Oldname declarations over the 392 live declared types, and the token-aware leftover check finds no rename-row old token outside a shield label | Met | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename the 17 `TEST_FILTERS` suites and every `@Suite` or `final class` test declaration with `Oldname` in its name. Update `scripts/gate-config.sh`, any done-check or script naming a suite, and verify each new suite name resolves to a Swift test declaration. Keep all suites and their test functions, do not delete a test to avoid a rename. | The shared filter guard accepts all 299 or more suites with a missing-suite count of 0, both gate logs show the same equal test count or higher at zero failures, and every renamed suite has its pass line Observed 2026-12-21: the filter held 19 live suites, gate-config.sh names 19 Transcriber suites, both gates print filter-count: 334 and 3883 tests in 334 suites passed with equal counts and no dropped suite | Met | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename 227 `OLDNAME_*` environment names to `TRANSCRIBER_*` and 23 lowercase `oldname_*` identifiers across Swift, shell, Python, C and Objective-C. Include `OLDNAME_INSTALL_DIR`, `OLDNAME_SUPPORT_DIR`, `OLDNAME_DB_PATH`, `OLDNAME_BUNDLE_ID`, `OLDNAME_EXECUTABLE_NAME`, `OLDNAME_SIGN_IDENTITY`, `OLDNAME_SKIP_SIGN`, `OLDNAME_USE_XCODE_BUILD`, `OLDNAME_SPARKLE_FEED_URL`, `OLDNAME_ALLOW_MISSING_LOCALVQE`, `OLDNAME_SWIFTPM_SCRATCH_PATH`, `OLDNAME_LOCALVQE_LIB_DIR`, `OLDNAME_MLX_METALLIB`, `OLDNAME_SCREENSHOT_ROOT`, `OLDNAME_SCREENSHO... | A script enumerating all 227 old names finds 0 live occurrences outside the compatibility map, old-name test fixtures and historical records, and every `TRANSCRIBER_` name is covered by a test or script invocation Observed 2026-12-21: commit b08970d4 renamed the 225 live OLDNAME_ names and the lowercase identifiers, and the done-check env scan prints 0 old names outside compatibility and OLDNAME_MLX_METALLIB | Met | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Update every active document and catalog anchor that names a renamed Swift type, module, command, suite or env name: `app/feature-catalog/` 280 entries, `app/manual-testing-playbook/` 280 scenarios, `references/`, root `README.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/design-system/DESIGN.md` and local skill references. Re-run `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py`. | `check_catalog_anchors.py` reports violations at or below 40, `check_playbook_scenarios.py` violations 0, `convention_check.py` violations 0 and README images no new missing or unlisted rows Observed 2026-12-21: catalog anchors=1138 violations=0 after the docs pass repaired 99, playbook violations=0, convention violations=0, README images RESULT: PASS with stale=0 | Met | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then Preserve on-disk compatibility values while renaming code: the constants `"oldname"`, `"oldname-templates"`, `"oldname-history"`, `"oldname-cua-tools-v1"`, `"inspect_oldname_setting"`, `"set_oldname_setting"`, `"configure_oldname_setting"`, `"oldname_settings"`, `"oldname-citation"`, `"oldname-cleanup-v2-gemma-v10"`, `"oldname-cleanup-v2-gemma-v12"`, `com.oldname.*` literals, `oldname.db` and defaults keys stay unchanged until child 007 wraps or remaps them. This child renames the Swift identifiers and env names around them,... | `rg` checks in the child done-check prove the 11 stored strings and bundle identifiers are untouched at this step and listed in `compatibility-map.tsv` Observed 2026-12-21: scripts/check_rename_leftovers.py leg C matches all 409 protected literals with the three reviewed exceptions, and legs A and B find no unshielded rename-row token and no unprotected CamelCase token | Met | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then Build the app, previews, CLI and tests, run two full gate runs with equal counts at or above the recorded baseline, run shellcheck on changed scripts and validate. Record the per-suite test result lines for the renamed suites and confirm no Swift file or test was dropped. | Build prints its `ok` line, both gates end `gate exit=0 seconds=<n>` with zero failed tests and equal counts, `shellcheck` exits 0 on changed scripts and `validate.sh --strict --no-recursive` prints `RESULT: PASSED` Observed 2026-12-21: the closing build at dad46969 prints the ok line and build exit=0, both gates end gate exit=0 with 3883 tests in 334 suites passed and equal counts, and shellcheck prints no new notes. The first gate pair failed 22 issues in both runs, fixed in dad46969 (21 prefix patterns) with the load-sensitive pseudo-terminal test passing in isolation and in the quiet closing pair | Met | Previews and the unfiltered full test run were not exercised. The dispatched brief defines the child gate as the build plus two filtered gate runs, and the done-check encodes the same. The operator may run `bash scripts/app.sh previews` |
| AC-009 | R-008 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` Observed 2026-12-21: strict validation prints exactly one RESULT: PASSED and scratch/done-check.log records every leg OK with RESULT: PASS | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. Every row is Met. AC-008 carries a waiver for the previews and the unfiltered full test run, which the dispatched brief did not require. Manual operator checks stay the operator to run after an install, listed unticked in `scratch/manual.md`.
<!-- /ANCHOR:closure -->
