---
title: "Feature Specification: Phase 003: rename code identifiers"
description: "Rename 351 distinct Oldname Swift identifiers across 114 files, 299 declared types, 11 module and product names, 17 test filter suites, 23 lowercase oldname_ identifiers and 227 OLDNAME_* environment names with reviewed collision-checked maps, and update every code, test, script, manifest and catalog anchor reference."
trigger_phrases:
  - "rename code identifiers"
  - "swift module rename"
  - "oldname identifier rename"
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
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `dad46969`, build and both gates green, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `identity-003` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 003 of 008, builds after 002-rename-paths-and-files |
| **Predecessor** | 002-rename-paths-and-files |
| **Successor** | 004-fold-ai-elements |
| **Handoff Criteria** | All 351 Oldname identifiers, 11 module, package, product and project names, 17 test filter suites, 23 lowercase `oldname_` identifiers and 227 `OLDNAME_*` names are renamed through reviewed collision maps. `Package.swift`, `project.yml`, app intents, CLI, tests, scripts and active docs use the new names. The renamed suites pass in both gates and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The app code still speaks the inherited name inside every layer. 351 distinct `Oldname`-prefixed Swift identifiers occur 12083 times in app Swift, including 299 declared types across 114 files and 92 distinct identifiers in the design system. 11 module, package, product, project and target names carry `Oldname`, 17 of 299 `TEST_FILTERS` suites start with `Oldname`, 23 lowercase `oldname_` identifiers and 227 `OLDNAME_*` environment names remain, and 681 Swift files import modules by the old names. The operator asked to get rid of the `oldname` prefix in code and the advisor suggested `TranscriberCore`, `TranscriberApp`, `Transcriber`, `transcriber-cli` and `TRANSCRIBER_*`, dropping redundant type prefixes where unambiguous.

### Purpose

Rename every code identity off `Oldname` and `oldname` in one reviewed, collision-checked change, update imports, tests, scripts, environment names, module manifests, app intents and catalog anchors, and leave on-disk data strings for child 007 so each migration input stays traceable.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ rg -o '\bOldname[A-Z][A-Za-z0-9_]*' app --glob '*.swift' | sort -u | wc -l
351
$ rg -o '\bOldname[A-Z][A-Za-z0-9_]*' app --glob '*.swift' | wc -l
12083
$ rg -o '(struct|class|enum|protocol|actor|typealias)\s+Oldname[A-Z][A-Za-z0-9_]*' app --glob '*.swift' | awk '{print $2}' | sort -u | wc -l
299
$ rg -l '(struct|class|enum|protocol|actor|typealias)\s+Oldname[A-Z]' app --glob '*.swift' | wc -l
114
$ rg -o '\bOLDNAME_[A-Z0-9_]+' app scripts local-skills references .github | sort -u | wc -l
227
$ rg -o '\boldname_[a-z0-9_]+' app scripts local-skills references .github | sort -u | wc -l
23
$ awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");if($0 ~ /Oldname/) print}' scripts/fork.sh | wc -l
17
$ rg -l '^(@testable )?import (OldnameCore|OldnameNativeApp|OldnameLLM|OldnameCLI|OldnameNativeAppShell)' app --glob '*.swift' | wc -l
681
```

```text
# At the child start head 099cc6bc, measured 2026-12-21 with the same commands,
# reading the suite filter from scripts/gate-config.sh now that fork.sh is gone
$ rg -o '\bOldname[A-Z][A-Za-z0-9_]*' app --glob '*.swift' --no-filename | sort -u | wc -l
447
$ rg -o '\bOldname[A-Z][A-Za-z0-9_]*' app --glob '*.swift' --no-filename | wc -l
17031
$ rg -o '(struct|class|enum|protocol|actor|typealias)\s+Oldname[A-Z][A-Za-z0-9_]*' app --glob '*.swift' --no-filename | awk '{print $2}' | sort -u | wc -l
392
$ rg -l '(struct|class|enum|protocol|actor|typealias)\s+Oldname[A-Z]' app --glob '*.swift' | wc -l
147
$ rg -o '\bOLDNAME_[A-Z0-9_]+' app scripts local-skills references .github --no-filename | sort -u | wc -l
225
$ rg -o '\boldname_[a-z0-9_]+' app scripts local-skills references .github --no-filename | sort -u | wc -l
21
$ awk over the GATE_TEST_FILTERS block of scripts/gate-config.sh naming Oldname | wc -l
19
$ rg -l '^(@testable )?import (OldnameCore|OldnameNativeApp|OldnameLLM|OldnameCLI|OldnameNativeAppShell)' app --glob '*.swift' | wc -l
678
```

Deviations from the planning counts, all recorded at close: the live tree at the child start head holds 447 distinct CamelCase identifiers over 17031 uses and 862 files, 392 declared types in 147 files, 225 OLDNAME_ names, 21 lowercase oldname_ names and 19 filter suites, against the planned 351, 12083, 299 in 114, 227, 23 and 17, because work landed between planning at fb963158 and the lane. Three further deviations surfaced during the apply and the first gate pair. The prefix-based inventory missed identifiers with the old name in the middle or at the end (isOldnameRunning, loadOldnameQwen3EmbeddingWeights and similar) and shell call sites inside lexed string regions, fixed in the follow-up commit a8f76519. The bare-token protect policy shielded pattern strings and assertions that match renamed identifiers, which the first gate pair caught as 21 issues in three design-system suites, fixed in dad46969. The lsregister call site in scripts/app.sh still named the old Xcode product, fixed in 2bdae3ec.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Rename the 11 module, package, product, project and target names: package `OldnameNative` to `TranscriberNative`, product and target `OldnameCore` to `TranscriberCore`, product `OldnameNativeAppCore` to `TranscriberAppCore`, target `OldnameNativeApp` to `TranscriberApp`, executable product `OldnameNativeApp` to `TranscriberApp`, target `OldnameNativeAppShell` to `TranscriberAppShell`, target `OldnameCLI` to `TranscriberCLI`, executable product `oldname-cli` to `transcriber-cli`, target `OldnameLLM` to `TranscriberLLM`, test target `OldnameTests` to `TranscriberTests`, Xcode project `OldnameXcode` to `TranscriberXcode`, Xcode target and scheme `Oldname` to `Transcriber`.
- Rename 351 distinct `Oldname` identifiers with a reviewed symbol map `scratch/symbol-rename-map.tsv`: default `Oldname<Name>` to `Transcriber<Name>`, and drop the redundant prefix where the bare name is collision-free after case and Unicode normalization and against standard, imported and generated names at the symbol's visibility. Update all 114 declaring files, 681 importing files, tests, extensions, labels, enum cases, notification constant names, type aliases and doc comments.
- Rename 17 `TEST_FILTERS` suites in `scripts/gate-config.sh` and any test class, `@Suite` display name, doc or done-check that names them, for example `OldnameActionPanelTests` to its new collision-free name, `OldnameCLITests`, `OldnameMetricsTests`, `OldnameTheme` mentions, and the test types declared inside renamed tests.
- Rename 227 `OLDNAME_*` environment names to `TRANSCRIBER_*` and 23 lowercase `oldname_*` shell and Swift identifiers such as `oldname_running`, `oldname_default_spm_cache_root`, `oldname_localvqe_runtime_is_complete`, `oldname_spm_artifacts_dir`, `oldname_utc_date`, `oldname_resolve_spm_scratch_path`, `oldname_worktree_spm_scratch_channel`, `oldnameBundleID`, `oldnameIsRunning`, `oldnameMarkdownStrong`, `oldnameSettingDefinitions` and `oldnameZoomExempt`. Keep env literals used for compatibility in the reviewed old-name list only.
- Update `Package.swift`, `project.yml`, `LocalVQE` and audio bridge symbol names that start lowercase `oldname_`, app intents types such as `OldnameAppShortcuts`, `OldnameShortcutsRuntime`, `OldnameShortcutsStore`, `OldnameShortcutsError` and `OldnameMain`, app entry `OldnameAppEntry`, controllers and design-system types, CLI help and error text naming `oldname-cli`, and generated test fixture references.
- Update all active docs and catalog anchors that name a renamed type or command, including `app/feature-catalog/**/*.md`, `app/manual-testing-playbook/**/*.md`, `references/**/*.md`, `app/ARCHITECTURE.md`, `app/README.md`, `README.md` and the local skill references, while leaving historical changelog and timeline entries as evidence.

**Ordering:** This child builds before child 006. At this child's head the agent skill still lives at the repository root (`SKILL.md`, `ROUTER.md`, `references/` and the library scripts) and the code skill at `local-skills/local-skilled-transcriber/`. The scans and paths in this child (`app scripts local-skills references .github`) name those pre-006 locations. Child 006 moves the agent skill to `sk-cli--skilled-transcriber/` and the code skill to `sk-code--skilled-transcriber/` at the repository root and updates the same paths.

### Out of Scope

- Renaming files and directories. Child 002 already did that.
- Changing string values that are on-disk identities: bundle IDs `com.oldname.app` and channels, defaults keys, Keychain service prefix, database and folder names, helper bundle names and socket path. Child 007 owns those.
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
| R-001 | Record a reviewed symbol map at `scratch/symbol-rename-map.tsv` covering all 351 distinct `Oldname` identifiers and 23 lowercase `oldname_` identifiers. Default map `Oldname<Name>` to `Transcriber<Name>`. Drop the prefix where the bare name is collision-free at its visibility after Unicode NFC normalization and case folding, checked against standard library, imported module and generated names. Reject any unresolved collision and record the chosen name and reason for each exception. | Map has at least 374 distinct identifier rows, a collision checker reports 0 unresolved collisions, and `rg -o '\\bOldname[A-Z][A-Za-z0-9_]*'` over app Swift returns only compatibility-map old literals | P0 |
| R-002 | Rename the 11 module, package, product, project and test target names to `TranscriberNative`, `TranscriberCore`, `TranscriberAppCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `transcriber-cli`, `TranscriberLLM`, `TranscriberTests` and `TranscriberXcode` as mapped in section 7. Update `Package.swift`, `project.yml`, every import across 681 files, `xcodebuild -scheme` and `-project` calls, `scripts/app.sh`, `scripts/build_native_app.sh`, `scripts/gate-config.sh` and app entry `OldnameMain` and `OldnameAppEntry`. | `swift build --package-path app/native` succeeds, `rg 'import Oldname\|OldnameNative\|OldnameCore\|OldnameCLI\|OldnameNativeApp\|OldnameLLM\|OldnameTests\|OldnameXcode'` outside review records returns no live code reference, and the preview and release build commands pass | P0 |
| R-003 | Rename 299 declared `Oldname` types and all their member references, extensions, enum cases, type aliases, labels and doc comments with the reviewed map. Class and struct names, test types such as `OldnameActionPanelTests`, `OldnameMetricsTests`, `OldnameCLITests`, `OldnameZoomPersistenceTests`, and design-system types from `OldnameTheme` through every atom, molecule, organism and token type follow the map with no duplicate declaration left. | `rg '\\bOldname[A-Z]' app --glob '*.swift'` returns no live declaration or use except reviewed old strings in compatibility and migration tests, and the package compiles | P0 |
| R-004 | Rename the 17 `TEST_FILTERS` suites and every `@Suite` or `final class` test declaration with `Oldname` in its name. Update `scripts/gate-config.sh`, any done-check or script naming a suite, and verify each new suite name resolves to a Swift test declaration. Keep all suites and their test functions, do not delete a test to avoid a rename. | The shared filter guard accepts all 299 or more suites with a missing-suite count of 0, both gate logs show the same equal test count or higher at zero failures, and every renamed suite has its pass line | P0 |
| R-005 | Rename 227 `OLDNAME_*` environment names to `TRANSCRIBER_*` and 23 lowercase `oldname_*` identifiers across Swift, shell, Python, C and Objective-C. Include `OLDNAME_INSTALL_DIR`, `OLDNAME_SUPPORT_DIR`, `OLDNAME_DB_PATH`, `OLDNAME_BUNDLE_ID`, `OLDNAME_EXECUTABLE_NAME`, `OLDNAME_SIGN_IDENTITY`, `OLDNAME_SKIP_SIGN`, `OLDNAME_USE_XCODE_BUILD`, `OLDNAME_SPARKLE_FEED_URL`, `OLDNAME_ALLOW_MISSING_LOCALVQE`, `OLDNAME_SWIFTPM_SCRATCH_PATH`, `OLDNAME_LOCALVQE_LIB_DIR`, `OLDNAME_MLX_METALLIB`, `OLDNAME_SCREENSHOT_ROOT`, `OLDNAME_SCREENSHOT_RENDER`, `OLDNAME_CLEANUP_EVALUATION_ONLY` and the rest of the verified list in `identifier-inventory.json`. Keep old names only in the reviewed compatibility map and migration reader. One marker-checked literal, `OLDNAME_MLX_METALLIB` in `app/maintenance/markers.json` and its matching source literal at `mlx-speech-backend.swift:62`, stays readable until child 008 rewrites `markers.json` and the five matching source sites in lockstep so build marker verification stays green. | A script enumerating all 227 old names finds 0 live occurrences outside the compatibility map, old-name test fixtures, historical records and the single marker-checked `OLDNAME_MLX_METALLIB` held for child 008, and every `TRANSCRIBER_` name is covered by a test or script invocation | P0 |
| R-006 | Update every active document and catalog anchor that names a renamed Swift type, module, command, suite or env name: `app/feature-catalog/` 280 entries, `app/manual-testing-playbook/` 280 scenarios, `references/`, root `README.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/design-system/DESIGN.md` and local skill references. Re-run `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py`. | `check_catalog_anchors.py` reports violations at or below 40, `check_playbook_scenarios.py` violations 0, `convention_check.py` violations 0 and README images no new missing or unlisted rows | P1 |
| R-007 | Preserve on-disk compatibility values while renaming code: the constants `"oldname"`, `"oldname-templates"`, `"oldname-history"`, `"oldname-cua-tools-v1"`, `"inspect_oldname_setting"`, `"set_oldname_setting"`, `"configure_oldname_setting"`, `"oldname_settings"`, `"oldname-citation"`, `"oldname-cleanup-v2-gemma-v10"`, `"oldname-cleanup-v2-gemma-v12"`, `com.oldname.*` literals, `oldname.db` and defaults keys stay unchanged until child 007 wraps or remaps them. This child renames the Swift identifiers and env names around them, not the stored string values. The marker-checked literals including `OLDNAME_MLX_METALLIB` also stay until child 008 rewrites `markers.json` and its source sites in lockstep. | `rg` checks in the child done-check prove the 11 stored strings and bundle identifiers are untouched at this step and listed as old values in `compatibility-map.tsv` for child 007 to migrate | P0 |
| R-008 | Build the app, previews, CLI and tests, run two full gate runs with equal counts at or above the recorded baseline, run shellcheck on changed scripts and validate. Record the per-suite test result lines for the renamed suites and confirm no Swift file or test was dropped. | Build prints its `ok` line, both gates end `gate exit=0 seconds=<n>` with zero failed tests and equal counts, `shellcheck` exits 0 on changed scripts and `validate.sh --strict --no-recursive` prints `RESULT: PASSED` | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: 351 `Oldname` identifiers and 23 lowercase `oldname_` identifiers are renamed with a reviewed collision map, and no live old Swift identifier remains.
- **SC-002**: 11 module, package, product, project and target names are renamed and all 681 importing files compile against the new module names.
- **SC-003**: 17 test filter suites are renamed, registered in the shared filter definition and pass with no dropped tests.
- **SC-004**: 227 `OLDNAME_*` environment names become `TRANSCRIBER_*` with old names only in the compatibility boundary.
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
| `OldnameNative` package | `TranscriberNative` |
| `OldnameCore` product and target | `TranscriberCore` |
| `OldnameNativeAppCore` product | `TranscriberAppCore` |
| `OldnameNativeApp` target | `TranscriberApp` |
| `OldnameNativeApp` executable product | `TranscriberApp` |
| `OldnameNativeAppShell` target | `TranscriberAppShell` |
| `OldnameCLI` target | `TranscriberCLI` |
| `oldname-cli` executable product | `transcriber-cli` |
| `OldnameLLM` target | `TranscriberLLM` |
| `OldnameTests` test target | `TranscriberTests` |
| `OldnameXcode`, `Oldname` Xcode project, target and scheme | `TranscriberXcode`, `Transcriber` |

### Symbol and env policy

The symbol map is generated from `rg` output, reviewed, sorted and committed to scratch before the rename commit. Every row has old name, new name, kind, file count and collision result. Environment names map by prefix `OLDNAME_` to `TRANSCRIBER_` with the remainder unchanged unless the name itself carries a stale component, for example `OLDNAME_FORK_CACHE` to `TRANSCRIBER_CACHE`. Lowercase helper names map to `transcriber_` or `Transcriber` equivalents chosen by the map. Stored strings listed in R-007 stay literal so child 007 can migrate on-disk values in one place.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Module, product, target and Xcode names follow the map in section 7 from the advisor suggestions.
2. Type prefix policy defaults to `Transcriber<Name>`, with prefix dropping allowed only on a recorded collision-free row. No name is invented per file by hand outside the map.
3. Test suite names follow the renamed type names, and `TEST_FILTERS` keeps all suites with new names.
4. Environment names map `OLDNAME_` to `TRANSCRIBER_` and keep any distinguishing suffix after the prefix.
5. On-disk string literals and compatibility values stay unchanged in this child and move in child 007.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
