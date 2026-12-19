---
title: "Implementation Plan: Identity cleanup"
description: "How packet 116 lands: eight sequential Level 2 children that relocate the fork layer, rename every path and Swift identifier, fold ai-elements-swift into the design system, move the input method, rename the local code skill, migrate on-disk identifiers with a tested non-destructive first-launch migration and rollback, and update all docs, catalogs and notices."
trigger_phrases:
  - "identity cleanup plan"
  - "identity cleanup build order"
  - "first launch migration plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Identity cleanup

<!-- SPECKIT_LEVEL: phase -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Objective-C and C bridges, shell, Python checkers, Markdown |
| **Packages** | One Swift package at `app/native` after rename (modules `TranscriberCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `TranscriberLLM`, `TranscriberTests`). `ai-elements-swift` removed |
| **Build wrapper** | `scripts/app.sh` replaces `scripts/fork.sh`, checkers at `scripts/checks/`, data at `app/maintenance/` |
| **Identity** | `com.skilled.transcriber`, signing team `PYJLSWYJ2N`, support folder `~/Library/Application Support/Skilled Transcriber`, database `transcriber.db`, environment prefix `TRANSCRIBER_` |
| **Gate** | Shared package and filter definition read by `scripts/app.sh` and external runners, run twice, plus 119 checker tests and the ported AI Elements tests |
| **Branch** | `identity`, built sequentially by one lane after 115 lands |

### Overview

Retire the fork layer and inherited naming in eight reviewable steps. Child 001 moves the four checkers, their 119 tests, the three maintenance data files and the build wrapper, and shares one package and filter definition. Child 002 applies a deterministic collision-checked rename to 9 directory names and 118 file basenames. Child 003 renames 351 Swift identifiers, 11 module names, 17 test suites, 23 lowercase `muesli_` identifiers and 227 `MUESLI_*` names. Child 004 folds `ai-elements-swift` into our design system, rebuilding only the missing markdown renderer, icons, shimmer, disclosure, activity row and response, deleting unused pieces and keeping the notices. Child 005 moves the input method into `app/native/sources/cotypist-input-method/`. Child 006 renames the local code skill and re-runs its advisor route. Child 007 moves every on-disk identifier to `com.skilled.transcriber` and implements the locked, journaled, non-destructive first-launch migration with Keychain ACL handling, rollback and `IdentityMigrationTests`. Child 008 updates all catalogs, docs, notices and active checks and runs the final path, content, plist and process verification sweep.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- 115 design review wave has landed, and 113 loop goal records 116.
- The pre-116 frozen reference commit is recorded, signed fixture inputs exist and the four checker baselines are captured at the freeze head.
- Every advisor identifier has been re-inventoried by `rg` at the freeze head after 111 and 115, especially new design-system files and new components.
- The reviewed compatibility map and the reviewed path and symbol maps exist before the first rename commit.
- Each child folder validates strictly and its plan, tasks, checklist and done-check name exact commands and expected output.

### Definition of Done

- No tracked path outside `specs/` contains `muesli` or `fork`, case-insensitively. `app/fork`, `app/ai-elements-swift`, `app/cotypist-input-method` and `local-skills/local-skilled-transcriber` are gone.
- All 119 checker tests, the ported AI Elements tests, `IdentityMigrationTests` and the full filtered and unfiltered suites pass. Two gate runs per child have zero failures and equal counts at or above baseline.
- Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers, and Shortcuts metadata. Previews, staging, packaged CLI and install recovery pass in isolation.
- `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, `convention_check.py`, `check_licenses.sh` and `check_set.py` pass at or below recorded baselines. All four catalog cross-links resolve.
- `Suite "Identity migration" passed` appears in the `afteridentity` gate log. `scripts/done-check.sh` for every 116 folder has no automated FAIL and only operator manual and installed-app rows open.
- Each folder commit has a body and its `Spec:` trailer. Strict validation prints `RESULT: PASSED` for every 116 folder and the parent map registration is present.
- Acceptance records the four scope notes and process evidence. No push and no install happen in the planning run.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Layered identity boundary over one source tree. Mechanical relocations and renames run first on a frozen tree. Semantic code renames follow. A single rename map and a single compatibility map drive packaging, the native core, the CLI, the helper and the tests. The runtime identity module sits at the top of the launch path and gates every writer before defaults, store, telemetry, recovery or auth initialization.

### Key Components

- **Maintenance layer**: `scripts/checks/` holds the four Python checkers and their tests plus the shared package and filter definition. `app/maintenance/` holds `features.tsv`, `settings.json` and `markers.json`. `scripts/app.sh` is the wrapper for `status`, `build`, `previews` and `install`.
- **Path and symbol maps**: a generator produces a deterministic map over the frozen tree, checks collisions after NFC normalization and case folding, performs intermediate `git mv` steps for case-only moves and writes parity evidence to scratch.
- **Design system**: `app/design-system` plus `app/native/sources/native-app/design-system/` owns the markdown renderer, icon set, shimmer, disclosure, activity row and response, with component folders, relative symlinks, gallery renders, manifest entries and tokens.
- **Input method**: `app/native/sources/cotypist-input-method/` holds `main.m`, `CotypistController.m` and `README.md`, compiled by clang from `scripts/build_native_app.sh` into the embedded helper inside the staged app.
- **Local code skill**: `local-skills/sk-code-skilled-transcriber/` with updated `SKILL.md`, `graph-metadata.json`, references, playbook, benchmark docs and changelog.
- **Identity bootstrap and migration**: a new module in the core opens a per-user and per-channel OS lock outside both roots, reads or creates a private atomic journal, classifies clean install, legacy-only, partial retry, completed or divergent stores, stages a same-volume copy with SQLite backup API, migrates defaults and Keychain with explicit trust paths, verifies readback and publishes new state atomically. The original tree, old domain and old vault stay intact for rollback.
- **Compatibility map**: `app/maintenance/identity-compatibility.tsv` lists every preserved remote contract and local compatibility value with file, exact value, reason and test. Runtime decoders read old values only through this map.
- **Docs and catalogs**: root and app catalogs stay separate with reciprocal links. All 280 app catalog entries, 280 playbook scenarios, 358 docs and notices use new names and anchors, and active checks in specs are ported.

### Data Flow

A launch reaches the identity bootstrap before any writer. The bootstrap locks the channel, loads the journal, verifies sources and disk space, stages a copy of `~/Library/Application Support/Muesli` and the owned support caches, copies databases with SQLite backup API, migrates defaults from `com.muesli.app` to `com.skilled.transcriber`, copies Keychain credentials from the old scoped service and legacy accounts into the new scoped service, verifies bytes and decode, then atomically publishes the new paths and domain. Writes then use `transcriber.db`, the `Skilled Transcriber` folder, the `com.skilled.transcriber` domain and new Keychain service. Rollback stops writers and restores the old signed app and registration against the untouched old paths, domain and vault.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state, and the child plans for detailed steps.

1. **Relocation**: child 001 moves the checkers, tests, data and wrapper, updates every caller and shares the package and filter definition.
2. **Mechanical rename**: child 002 renames directories, files and assets with collision-checked parity and updates path references.
3. **Code rename**: child 003 renames Swift identifiers, modules, test suites and environment variables with collision checks and catalog anchor updates.
4. **Package fold and relocation**: child 004 folds `ai-elements-swift` into the design system, child 005 moves the input method and child 006 renames the local code skill.
5. **Identity migration**: child 007 moves bundle, helper, defaults, Keychain, data, model and scratch identifiers to new names and adds the locked non-destructive migration, rollback and `IdentityMigrationTests`.
6. **Docs and final gate**: child 008 updates catalogs, docs, notices and active checks, publishes the compatibility map, runs the full verification sweep and closes the packet.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Renamed suite coverage, design-system markdown, icon, shimmer, disclosure, activity and response tests ported from `ai-elements-swift`, and `IdentityMigrationTests` | Swift Testing and XCTest in the filtered gate |
| Checker | 119 Python unit tests for the four moved checkers and all four checker runs over the renamed tree | `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` and the four checkers |
| Migration fixtures | Synthetic homes, injected vault failures, disposable signed macOS user and keychain fixtures, old to new builds with WAL, offline models, non-ASCII paths, locked denied absent items, stale plaintext, concurrency, dev isolation, conflicts, interruption, disk full, second launch and rollback | `IdentityMigrationTests` with `@Suite("Identity migration")` in `TEST_FILTERS` and gate logs |
| Build and install | App build, previews, staged app verification, helper build, packaged CLI check, markers, shortcuts metadata, signing team `PYJLSWYJ2N`, LocalVQE, disabled update feed, install and rollback in isolation | `scripts/app.sh`, `test_packaged_cli.sh`, `gate.sh` and disposable caches |
| Static and content | NUL-safe tracked path scan, symlink destination scan, case-insensitive content scan with scoped exceptions, compiled plist and resource strings, collision checks, relocation parity, prose and comment hygiene | `rg`, Python scan scripts in child done-checks, validator |
| Docs and catalogs | Four cross-links, front matter, anchor and scenario counts, README images, licence notices and check_set | `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, `check_licenses.sh`, `check_set.py` |
| Manual | Installed app regrant checks: microphone, Accessibility, screen capture, calendars, contacts, automation, login item, input source, Shortcuts and LaunchServices | Operator only, recorded in scratch manual rows, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 115 design review wave | Internal, build order | Pending | Wait for it before the rename freeze and re-inventory changed design-system files |
| 113 loop contract `plan-116`, `build-116`, `land-116` | Internal, verification | Present | The parent needs `plan.md` and `tasks.md`, the four old paths must go, tracks must pass the path scan and Identity migration gate |
| External runners `land/integ-check.sh` and `q061-work/bin/gate.sh` | External recovery root | Present, reads old wrapper | Update in lockstep through the shared package and filter definition without editing historical receipts |
| Signing identities and provisioning profiles on team `PYJLSWYJ2N` | Local machine | Operator controlled | Default signing must resolve a `PYJLSWYJ2N` identity, otherwise stop and report, never fall back to the upstream author identity |
| Disposable signed macOS user and keychain fixtures | Local test infrastructure | To create in 007 | Migration and rollback proof cannot claim pass without them |
| Checker baselines at freeze head | Internal | To record | Catalog anchors at 40 violations, playbook 0, convention 0, README images and set state recorded before edits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a rename breaks a build or check the lane cannot fix inside the child, the migration mutates original data, signed acceptance fails, or a later child needs the old names.
- **Procedure**: each child is one or more local commits on branch `identity` and is never pushed or installed. Revert that child's commits in reverse order on the lane. Keep the pre-116 frozen reference and fixtures. For the installed migration, stop all writers, preserve any new state separately, restore the verified old signed app and registration and select the intact old paths, old `com.muesli.app` domain and old scoped vault. Once new writes exist, reconcile or export them before downgrade. Retain recovery copies through signed acceptance and never auto-purge.
<!-- /ANCHOR:rollback -->
