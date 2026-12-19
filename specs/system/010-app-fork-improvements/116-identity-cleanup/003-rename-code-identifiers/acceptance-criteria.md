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
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Record a reviewed symbol map at `scratch/symbol-rename-map.tsv` covering all 351 distinct `Muesli` identifiers and 23 lowercase `muesli_` identifiers. Default map `Muesli<Name>` to `Transcriber<Name>`. Drop the prefix where the bare name is collision-free at its visibility after Unicode NFC normalization and case folding, checked against standard library, imported module and generated names. Reject any unresolved collision and record the chosen name and reason for each exception. | Map has at least 374 distinct identifier rows, a collision checker reports 0 unresolved collisions, and `rg -o '\\bMuesli[A-Z][A-Za-z0-9_]*'` over app Swift returns only compatibility-map old literals | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename the 11 module, package, product, project and test target names to `TranscriberNative`, `TranscriberCore`, `TranscriberAppCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `transcriber-cli`, `TranscriberLLM`, `TranscriberTests` and `TranscriberXcode` as mapped in section 7. Update `Package.swift`, `project.yml`, every import across 681 files, `xcodebuild -scheme` and `-project` calls, `scripts/app.sh`, `scripts/build_native_app.sh`, `scripts/gate-config.sh` and app entry `MuesliMain` and `M... | `swift build --package-path app/native` succeeds, `rg 'import Muesli\ | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename 299 declared `Muesli` types and all their member references, extensions, enum cases, type aliases, labels and doc comments with the reviewed map. Class and struct names, test types such as `MuesliActionPanelTests`, `MuesliMetricsTests`, `MuesliCLITests`, `MuesliZoomPersistenceTests`, and design-system types from `MuesliTheme` through every atom, molecule, organism and token type follow the map with no duplicate declaration left. | `rg '\\bMuesli[A-Z]' app --glob '*.swift'` returns no live declaration or use except reviewed old strings in compatibility and migration tests, and the package compiles | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename the 17 `TEST_FILTERS` suites and every `@Suite` or `final class` test declaration with `Muesli` in its name. Update `scripts/gate-config.sh`, any done-check or script naming a suite, and verify each new suite name resolves to a Swift test declaration. Keep all suites and their test functions, do not delete a test to avoid a rename. | The shared filter guard accepts all 299 or more suites with a missing-suite count of 0, both gate logs show the same equal test count or higher at zero failures, and every renamed suite has its pass line | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename 227 `MUESLI_*` environment names to `TRANSCRIBER_*` and 23 lowercase `muesli_*` identifiers across Swift, shell, Python, C and Objective-C. Include `MUESLI_INSTALL_DIR`, `MUESLI_SUPPORT_DIR`, `MUESLI_DB_PATH`, `MUESLI_BUNDLE_ID`, `MUESLI_EXECUTABLE_NAME`, `MUESLI_SIGN_IDENTITY`, `MUESLI_SKIP_SIGN`, `MUESLI_USE_XCODE_BUILD`, `MUESLI_SPARKLE_FEED_URL`, `MUESLI_ALLOW_MISSING_LOCALVQE`, `MUESLI_SWIFTPM_SCRATCH_PATH`, `MUESLI_LOCALVQE_LIB_DIR`, `MUESLI_MLX_METALLIB`, `MUESLI_SCREENSHOT_ROOT`, `MUESLI_SCREENSHO... | A script enumerating all 227 old names finds 0 live occurrences outside the compatibility map, old-name test fixtures and historical records, and every `TRANSCRIBER_` name is covered by a test or script invocation | Unmet | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Update every active document and catalog anchor that names a renamed Swift type, module, command, suite or env name: `app/feature-catalog/` 280 entries, `app/manual-testing-playbook/` 280 scenarios, `references/`, root `README.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/design-system/DESIGN.md` and local skill references. Re-run `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py`. | `check_catalog_anchors.py` reports violations at or below 40, `check_playbook_scenarios.py` violations 0, `convention_check.py` violations 0 and README images no new missing or unlisted rows | Unmet | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then Preserve on-disk compatibility values while renaming code: the constants `"muesli"`, `"muesli-templates"`, `"muesli-history"`, `"muesli-cua-tools-v1"`, `"inspect_muesli_setting"`, `"set_muesli_setting"`, `"configure_muesli_setting"`, `"muesli_settings"`, `"muesli-citation"`, `"muesli-cleanup-v2-gemma-v10"`, `"muesli-cleanup-v2-gemma-v12"`, `com.muesli.*` literals, `muesli.db` and defaults keys stay unchanged until child 007 wraps or remaps them. This child renames the Swift identifiers and env names around them,... | `rg` checks in the child done-check prove the 11 stored strings and bundle identifiers are untouched at this step and listed in `compatibility-map.tsv` | Unmet | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then Build the app, previews, CLI and tests, run two full gate runs with equal counts at or above the recorded baseline, run shellcheck on changed scripts and validate. Record the per-suite test result lines for the renamed suites and confirm no Swift file or test was dropped. | Build prints its `ok` line, both gates end `gate exit=0 seconds=<n>` with zero failed tests and equal counts, `shellcheck` exits 0 on changed scripts and `validate.sh --strict --no-recursive` prints `RESULT: PASSED` | Unmet | - |
| AC-009 | R-008 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
