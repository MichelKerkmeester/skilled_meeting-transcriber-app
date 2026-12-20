---
title: "Feature Specification: Phase 003: rename code identifiers"
description: "Rename 351 distinct Muesli Swift identifiers across 114 files, 299 declared types, 11 module and product names, 17 test filter suites, 23 lowercase muesli_ identifiers and 227 MUESLI_* environment names with reviewed collision-checked maps, and update every code, test, script, manifest and catalog anchor reference."
trigger_phrases:
  - "rename code identifiers"
  - "swift module rename"
  - "muesli identifier rename"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 003: rename code identifiers

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A2 and the advisor name suggestions |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `identity-003` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 003 of 008, builds after 002-rename-paths-and-files |
| **Predecessor** | 002-rename-paths-and-files |
| **Successor** | 004-fold-ai-elements |
| **Handoff Criteria** | All 351 Muesli identifiers, 11 module, package, product and project names, 17 test filter suites, 23 lowercase `muesli_` identifiers and 227 `MUESLI_*` names are renamed through reviewed collision maps. `Package.swift`, `project.yml`, app intents, CLI, tests, scripts and active docs use the new names. The renamed suites pass in both gates and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The app code still speaks the inherited name inside every layer. 351 distinct `Muesli`-prefixed Swift identifiers occur 12083 times in app Swift, including 299 declared types across 114 files and 92 distinct identifiers in the design system. 11 module, package, product, project and target names carry `Muesli`, 17 of 299 `TEST_FILTERS` suites start with `Muesli`, 23 lowercase `muesli_` identifiers and 227 `MUESLI_*` environment names remain, and 681 Swift files import modules by the old names. The operator asked to get rid of the `muesli` prefix in code and the advisor suggested `TranscriberCore`, `TranscriberApp`, `Transcriber`, `transcriber-cli` and `TRANSCRIBER_*`, dropping redundant type prefixes where unambiguous.

### Purpose

Rename every code identity off `Muesli` and `muesli` in one reviewed, collision-checked change, update imports, tests, scripts, environment names, module manifests, app intents and catalog anchors, and leave on-disk data strings for child 007 so each migration input stays traceable.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ rg -o '\bMuesli[A-Z][A-Za-z0-9_]*' app --glob '*.swift' | sort -u | wc -l
351
$ rg -o '\bMuesli[A-Z][A-Za-z0-9_]*' app --glob '*.swift' | wc -l
12083
$ rg -o '(struct|class|enum|protocol|actor|typealias)\s+Muesli[A-Z][A-Za-z0-9_]*' app --glob '*.swift' | awk '{print $2}' | sort -u | wc -l
299
$ rg -l '(struct|class|enum|protocol|actor|typealias)\s+Muesli[A-Z]' app --glob '*.swift' | wc -l
114
$ rg -o '\bMUESLI_[A-Z0-9_]+' app scripts local-skills references .github | sort -u | wc -l
227
$ rg -o '\bmuesli_[a-z0-9_]+' app scripts local-skills references .github | sort -u | wc -l
23
$ awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");if($0 ~ /Muesli/) print}' scripts/fork.sh | wc -l
17
$ rg -l '^(@testable )?import (MuesliCore|MuesliNativeApp|MuesliLLM|MuesliCLI|MuesliNativeAppShell)' app --glob '*.swift' | wc -l
681
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Rename the 11 module, package, product, project and target names: package `MuesliNative` to `TranscriberNative`, product and target `MuesliCore` to `TranscriberCore`, product `MuesliNativeAppCore` to `TranscriberAppCore`, target `MuesliNativeApp` to `TranscriberApp`, executable product `MuesliNativeApp` to `TranscriberApp`, target `MuesliNativeAppShell` to `TranscriberAppShell`, target `MuesliCLI` to `TranscriberCLI`, executable product `muesli-cli` to `transcriber-cli`, target `MuesliLLM` to `TranscriberLLM`, test target `MuesliTests` to `TranscriberTests`, Xcode project `MuesliXcode` to `TranscriberXcode`, Xcode target and scheme `Muesli` to `Transcriber`.
- Rename 351 distinct `Muesli` identifiers with a reviewed symbol map `scratch/symbol-rename-map.tsv`: default `Muesli<Name>` to `Transcriber<Name>`, and drop the redundant prefix where the bare name is collision-free after case and Unicode normalization and against standard, imported and generated names at the symbol's visibility. Update all 114 declaring files, 681 importing files, tests, extensions, labels, enum cases, notification constant names, type aliases and doc comments.
- Rename 17 `TEST_FILTERS` suites in `scripts/gate-config.sh` and any test class, `@Suite` display name, doc or done-check that names them, for example `MuesliActionPanelTests` to its new collision-free name, `MuesliCLITests`, `MuesliMetricsTests`, `MuesliTheme` mentions, and the test types declared inside renamed tests.
- Rename 227 `MUESLI_*` environment names to `TRANSCRIBER_*` and 23 lowercase `muesli_*` shell and Swift identifiers such as `muesli_running`, `muesli_default_spm_cache_root`, `muesli_localvqe_runtime_is_complete`, `muesli_spm_artifacts_dir`, `muesli_utc_date`, `muesli_resolve_spm_scratch_path`, `muesli_worktree_spm_scratch_channel`, `muesliBundleID`, `muesliIsRunning`, `muesliMarkdownStrong`, `muesliSettingDefinitions` and `muesliZoomExempt`. Keep env literals used for compatibility in the reviewed old-name list only.
- Update `Package.swift`, `project.yml`, `LocalVQE` and audio bridge symbol names that start lowercase `muesli_`, app intents types such as `MuesliAppShortcuts`, `MuesliShortcutsRuntime`, `MuesliShortcutsStore`, `MuesliShortcutsError` and `MuesliMain`, app entry `MuesliAppEntry`, controllers and design-system types, CLI help and error text naming `muesli-cli`, and generated test fixture references.
- Update all active docs and catalog anchors that name a renamed type or command, including `app/feature-catalog/**/*.md`, `app/manual-testing-playbook/**/*.md`, `references/**/*.md`, `app/ARCHITECTURE.md`, `app/README.md`, `README.md` and the local skill references, while leaving historical changelog and timeline entries as evidence.

**Ordering:** This child builds before child 006. At this child's head the agent skill still lives at the repository root (`SKILL.md`, `ROUTER.md`, `references/` and the library scripts) and the code skill at `local-skills/local-skilled-transcriber/`. The scans and paths in this child (`app scripts local-skills references .github`) name those pre-006 locations. Child 006 moves the agent skill to `sk-skilled-transcriber/` and the code skill to `sk-code-skilled-transcriber/` at the repository root and updates the same paths.

### Out of Scope

- Renaming files and directories. Child 002 already did that.
- Changing string values that are on-disk identities: bundle IDs `com.muesli.app` and channels, defaults keys, Keychain service prefix, database and folder names, helper bundle names and socket path. Child 007 owns those.
- Renaming remote contracts or compatibility values in `compatibility-map.tsv`.
- Changing app behavior, adding features or altering test assertions beyond renamed symbols and names.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/Package.swift`, `app/xcode/project.yml` | Modify | Target, product, package, scheme and test target names |
| `app/native/sources/**/*.swift`, `app/native/tests/transcriber-tests/*.swift` | Modify | 351 identifiers across 114 declaring and 681 importing files |
| `app/native/sources/native-app-shell/**/*.swift` | Modify | App intent, runtime, store, error and entry type names |
| `app/native/sources/../local-vqe-bridge`, `audio-graph-exception-bridge` | Modify | Lowercase helper symbols if exported to Swift and docs |
| `scripts/app.sh`, `scripts/gate-config.sh`, `app/scripts/*.sh` | Modify | Env names, suite list, process and helper names |
| `app/feature-catalog/**/*.md`, `app/manual-testing-playbook/**/*.md`, `references/**/*.md`, `README.md`, `app/ARCHITECTURE.md`, `app/README.md` | Modify | Renamed type, command and anchor text |
| `app/native/tests/transcriber-tests/design-system-*` and docs | Modify | Renamed type references and anchors |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Record a reviewed symbol map at `scratch/symbol-rename-map.tsv` covering all 351 distinct `Muesli` identifiers and 23 lowercase `muesli_` identifiers. Default map `Muesli<Name>` to `Transcriber<Name>`. Drop the prefix where the bare name is collision-free at its visibility after Unicode NFC normalization and case folding, checked against standard library, imported module and generated names. Reject any unresolved collision and record the chosen name and reason for each exception. | Map has at least 374 distinct identifier rows, a collision checker reports 0 unresolved collisions, and `rg -o '\\bMuesli[A-Z][A-Za-z0-9_]*'` over app Swift returns only compatibility-map old literals | P0 |
| R-002 | Rename the 11 module, package, product, project and test target names to `TranscriberNative`, `TranscriberCore`, `TranscriberAppCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `transcriber-cli`, `TranscriberLLM`, `TranscriberTests` and `TranscriberXcode` as mapped in section 7. Update `Package.swift`, `project.yml`, every import across 681 files, `xcodebuild -scheme` and `-project` calls, `scripts/app.sh`, `scripts/build_native_app.sh`, `scripts/gate-config.sh` and app entry `MuesliMain` and `MuesliAppEntry`. | `swift build --package-path app/native` succeeds, `rg 'import Muesli\|MuesliNative\|MuesliCore\|MuesliCLI\|MuesliNativeApp\|MuesliLLM\|MuesliTests\|MuesliXcode'` outside review records returns no live code reference, and the preview and release build commands pass | P0 |
| R-003 | Rename 299 declared `Muesli` types and all their member references, extensions, enum cases, type aliases, labels and doc comments with the reviewed map. Class and struct names, test types such as `MuesliActionPanelTests`, `MuesliMetricsTests`, `MuesliCLITests`, `MuesliZoomPersistenceTests`, and design-system types from `MuesliTheme` through every atom, molecule, organism and token type follow the map with no duplicate declaration left. | `rg '\\bMuesli[A-Z]' app --glob '*.swift'` returns no live declaration or use except reviewed old strings in compatibility and migration tests, and the package compiles | P0 |
| R-004 | Rename the 17 `TEST_FILTERS` suites and every `@Suite` or `final class` test declaration with `Muesli` in its name. Update `scripts/gate-config.sh`, any done-check or script naming a suite, and verify each new suite name resolves to a Swift test declaration. Keep all suites and their test functions, do not delete a test to avoid a rename. | The shared filter guard accepts all 299 or more suites with a missing-suite count of 0, both gate logs show the same equal test count or higher at zero failures, and every renamed suite has its pass line | P0 |
| R-005 | Rename 227 `MUESLI_*` environment names to `TRANSCRIBER_*` and 23 lowercase `muesli_*` identifiers across Swift, shell, Python, C and Objective-C. Include `MUESLI_INSTALL_DIR`, `MUESLI_SUPPORT_DIR`, `MUESLI_DB_PATH`, `MUESLI_BUNDLE_ID`, `MUESLI_EXECUTABLE_NAME`, `MUESLI_SIGN_IDENTITY`, `MUESLI_SKIP_SIGN`, `MUESLI_USE_XCODE_BUILD`, `MUESLI_SPARKLE_FEED_URL`, `MUESLI_ALLOW_MISSING_LOCALVQE`, `MUESLI_SWIFTPM_SCRATCH_PATH`, `MUESLI_LOCALVQE_LIB_DIR`, `MUESLI_MLX_METALLIB`, `MUESLI_SCREENSHOT_ROOT`, `MUESLI_SCREENSHOT_RENDER`, `MUESLI_CLEANUP_EVALUATION_ONLY` and the rest of the verified list in `identifier-inventory.json`. Keep old names only in the reviewed compatibility map and migration reader. One marker-checked literal, `MUESLI_MLX_METALLIB` in `app/maintenance/markers.json` and its matching source literal at `mlx-speech-backend.swift:62`, stays readable until child 008 rewrites `markers.json` and the five matching source sites in lockstep so build marker verification stays green. | A script enumerating all 227 old names finds 0 live occurrences outside the compatibility map, old-name test fixtures, historical records and the single marker-checked `MUESLI_MLX_METALLIB` held for child 008, and every `TRANSCRIBER_` name is covered by a test or script invocation | P0 |
| R-006 | Update every active document and catalog anchor that names a renamed Swift type, module, command, suite or env name: `app/feature-catalog/` 280 entries, `app/manual-testing-playbook/` 280 scenarios, `references/`, root `README.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/design-system/DESIGN.md` and local skill references. Re-run `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py`. | `check_catalog_anchors.py` reports violations at or below 40, `check_playbook_scenarios.py` violations 0, `convention_check.py` violations 0 and README images no new missing or unlisted rows | P1 |
| R-007 | Preserve on-disk compatibility values while renaming code: the constants `"muesli"`, `"muesli-templates"`, `"muesli-history"`, `"muesli-cua-tools-v1"`, `"inspect_muesli_setting"`, `"set_muesli_setting"`, `"configure_muesli_setting"`, `"muesli_settings"`, `"muesli-citation"`, `"muesli-cleanup-v2-gemma-v10"`, `"muesli-cleanup-v2-gemma-v12"`, `com.muesli.*` literals, `muesli.db` and defaults keys stay unchanged until child 007 wraps or remaps them. This child renames the Swift identifiers and env names around them, not the stored string values. The marker-checked literals including `MUESLI_MLX_METALLIB` also stay until child 008 rewrites `markers.json` and its source sites in lockstep. | `rg` checks in the child done-check prove the 11 stored strings and bundle identifiers are untouched at this step and listed as old values in `compatibility-map.tsv` for child 007 to migrate | P0 |
| R-008 | Build the app, previews, CLI and tests, run two full gate runs with equal counts at or above the recorded baseline, run shellcheck on changed scripts and validate. Record the per-suite test result lines for the renamed suites and confirm no Swift file or test was dropped. | Build prints its `ok` line, both gates end `gate exit=0 seconds=<n>` with zero failed tests and equal counts, `shellcheck` exits 0 on changed scripts and `validate.sh --strict --no-recursive` prints `RESULT: PASSED` | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: 351 `Muesli` identifiers and 23 lowercase `muesli_` identifiers are renamed with a reviewed collision map, and no live old Swift identifier remains.
- **SC-002**: 11 module, package, product, project and target names are renamed and all 681 importing files compile against the new module names.
- **SC-003**: 17 test filter suites are renamed, registered in the shared filter definition and pass with no dropped tests.
- **SC-004**: 227 `MUESLI_*` environment names become `TRANSCRIBER_*` with old names only in the compatibility boundary.
- **SC-005**: Catalog anchors, playbook scenarios, convention and README checks stay at or below baseline, and build and both gates pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A dropped type prefix collides with a SwiftUI, Foundation or app type | High | Check every candidate at its visibility after Unicode NFC and casefold before editing, and record exceptions in the map |
| Risk | Env names shared between shell and Swift drift in one side | High | Generate the old and new name lists from `identifier-inventory.json`, replace all sides in one change and scan for leftovers |
| Risk | A test class or function is lost during the rename | High | Compare test declarations and test counts before and after, require equal or higher counts and verify each renamed suite result line |
| Risk | Doc anchors point at old symbol names after rename | Medium | Rewrite catalog and playbook references in the same child and run all four checkers |
| Dependency | Child 002 path renames land first | Green | Work only after 002 is clean and use the new paths in maps and scripts |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Module and product map

| Old | New |
|-----|-----|
| `MuesliNative` package | `TranscriberNative` |
| `MuesliCore` product and target | `TranscriberCore` |
| `MuesliNativeAppCore` product | `TranscriberAppCore` |
| `MuesliNativeApp` target | `TranscriberApp` |
| `MuesliNativeApp` executable product | `TranscriberApp` |
| `MuesliNativeAppShell` target | `TranscriberAppShell` |
| `MuesliCLI` target | `TranscriberCLI` |
| `muesli-cli` executable product | `transcriber-cli` |
| `MuesliLLM` target | `TranscriberLLM` |
| `MuesliTests` test target | `TranscriberTests` |
| `MuesliXcode`, `Muesli` Xcode project, target and scheme | `TranscriberXcode`, `Transcriber` |

### Symbol and env policy

The symbol map is generated from `rg` output, reviewed, sorted and committed to scratch before the rename commit. Every row has old name, new name, kind, file count and collision result. Environment names map by prefix `MUESLI_` to `TRANSCRIBER_` with the remainder unchanged unless the name itself carries a stale component, for example `MUESLI_FORK_CACHE` to `TRANSCRIBER_CACHE`. Lowercase helper names map to `transcriber_` or `Transcriber` equivalents chosen by the map. Stored strings listed in R-007 stay literal so child 007 can migrate on-disk values in one place.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Module, product, target and Xcode names follow the map in section 7 from the advisor suggestions.
2. Type prefix policy defaults to `Transcriber<Name>`, with prefix dropping allowed only on a recorded collision-free row. No name is invented per file by hand outside the map.
3. Test suite names follow the renamed type names, and `TEST_FILTERS` keeps all suites with new names.
4. Environment names map `MUESLI_` to `TRANSCRIBER_` and keep any distinguishing suffix after the prefix.
5. On-disk string literals and compatibility values stay unchanged in this child and move in child 007.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
