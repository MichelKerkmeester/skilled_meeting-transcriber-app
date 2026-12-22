---
title: "Implementation Plan: Identity cleanup"
description: "How packet 116 lands under amendments A9 and A10: twelve sequential Level 2 children that relocate the fork layer, rename every path and Swift identifier, fold ai-elements-swift into the design system, move the input method, rename the local and root skills, migrate every on-disk identifier and former compatibility value with a tested non-destructive first-launch migration and rollback, mirror every cleared upstream download and cleared Hugging Face repo in the operator's GitHub releases with pinned SHA-256 checksums while the 7 blocked model groups keep their upstream Hugging Face repository IDs in one model source table as the named zero-hit exception, scrub every mention from specs, docs, notices, licences and tests, plan the public history rewrite after the final head, and delete the one-time migration code, encoded legacy table and tests in final child 012 after the operator confirms the migrated library."
trigger_phrases:
  - "identity cleanup plan"
  - "identity cleanup build order"
  - "first launch migration plan"
  - "own download mirror plan"
  - "specs and docs scrub plan"
  - "history rewrite plan"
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
| **Downloads** | Release files in `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` with manifests carrying pinned SHA-256 checksums for cleared models and cleared Hugging Face repos, upload waiting for the operator's fresh yes, and the 7 blocked model groups kept on their upstream Hugging Face repository IDs in one model source table as the named zero-hit exception |
| **Gate** | Shared package and filter definition read by `scripts/app.sh` and external runners, run twice, plus 119 checker tests, the ported AI Elements tests and `Suite "Identity migration" passed` for children 001 to 011, removed by child 012 at the final head |
| **Branch** | `identity`, built sequentially by one lane after 115 and the Veil port land |

### Overview

Retire the fork layer and the inherited name in twelve reviewable steps. Child 001 moves the four checkers, their 119 tests, the three maintenance data files and the build wrapper, and shares one package and filter definition. Child 002 applies a deterministic collision-checked rename to 9 directory names and 118 file basenames. Child 003 renames 351 Swift identifiers, 11 module names, 17 test suites, 23 lowercase `oldname_` identifiers and 227 `OLDNAME_*` names. Child 004 folds `ai-elements-swift` into our design system, rebuilding only the missing markdown renderer, icons, shimmer, disclosure, activity row and response, deleting unused pieces and keeping the notices. Child 005 moves the input method into `app/native/sources/cotypist-input-method/`. Child 006 moves the repository-root agent skill into `sk-cli--skilled-transcriber/` and `local-skills/local-skilled-transcriber/` into `sk-code--skilled-transcriber/` at the repository root with `git mv`, renames both skills to `sk-cli-skilled-transcriber` and `sk-code-skilled-transcriber`, updates every referencing file, the runtime skill links, the root README skill links, the workflow paths and the parent-repo link destinations and re-runs the advisor route. Child 007 moves every on-disk identifier and every former compatibility value to `com.skilled.transcriber` and its new names, including export footers, render-time citations, stored model selections and marker modelIDs, cleared Hugging Face model IDs and outbound-only companion links, records the client-side originator finding and applies the provider confirmation gate before renaming it, creates the one model source table holding the 7 blocked model groups' upstream repository IDs as the named A10 exception, updates the root meeting scripts, drops the cloud sync identifiers and implements the locked, journaled, non-destructive first-launch migration with Keychain ACL handling, rollback and `IdentityMigrationTests`. Child 008 updates catalogs, docs, notice paths, `app/maintenance/markers.json` and active checks for 001 to 007 and retires the old published compatibility map. Child 009 inventories every upstream download and host including bare `oldname.works` and `pHequals7.github.io/oldname`, audits redistribution licences, gives every cleared Hugging Face repo a mirror destination in the one model source table and prepares our own mirror release files with pinned checksums and code pointing at them while mirroring nothing for the 7 blocked groups. Child 010 renames the spec folders and files whose paths carry the name, rewrites every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks, assets, root scripts, `.gitignore` files, `app/maintenance` and tests, reduces the inherited attribution to the MIT copyright line plus permission text, keeps every other third-party notice intact and proves both whole-tree zero-hit commands with only the named A10 exception. Child 011 produces the history rewrite plan with `git filter-repo`, backup bundle and rollback tag, pinned hash remap landed as one new commit on top of the rewritten head with pin-resolution verification, `Commit-Id` re-minting including the trailer-less initial commit rule and the operator force-push gate without executing it. Child 012 runs after the operator confirms the migrated library and deletes the one-time migration code, encoded legacy table and migration tests so the final tree carries no encoded old names.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- 115 design review wave and the Veil port 097 to 106 have landed, and 113 loop goal records 116.
- The pre-116 frozen reference commit is recorded, signed fixture inputs exist and the four checker baselines are captured at the freeze head.
- Every advisor identifier has been re-inventoried by `rg` at the freeze head after 111, Veil and 115, especially new design-system files and new components. The A9 recount at `d0eb685a` is recorded in `identifier-inventory.json`.
- The reviewed legacy rename map, path map and symbol map exist before the first rename commit. The map has no keep rows.
- Each child folder validates strictly and its plan, tasks, checklist and done-check name exact commands and expected output.

### Definition of Done

- At the closing head both whole-tree zero-hit commands return no output over the tree except the named A10 exception: the upstream Hugging Face repository IDs of the 7 blocked model groups in the one model source table, listed by name in every zero-hit done-check. `specs/` included otherwise. `app/fork`, `app/ai-elements-swift`, `app/cotypist-input-method` and `local-skills/local-skilled-transcriber` are gone, and child 012 has deleted the migration code, encoded legacy table and migration tests.
- All 119 checker tests, the ported AI Elements tests, `IdentityMigrationTests` for children 001 to 011 and the full filtered and unfiltered suites pass, and child 012 removes the migration suite from the final gate. Two gate runs per child have zero failures and equal counts at or above baseline.
- Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers, and Shortcuts metadata. Previews, staging, packaged CLI and install recovery pass in isolation.
- Every former compatibility value stored on disk is migrated with readback and its test, including stored model selections and download-state marker modelIDs before cleared IDs rename, the per-channel defaults behavior is documented, the Codex OAuth originator client-side finding is recorded with path:line and the provider confirmation gate is satisfied before renaming, and cloud sync identifiers are dropped.
- Every cleared upstream download and cleared Hugging Face repo comes from the operator repo mirror with pinned SHA-256 checksums, the 7 blocked model groups keep their upstream Hugging Face repository IDs in the one model source table as the named exception and are mirrored for nothing, the licence audit names every model that may not be redistributed, a test proves no upstream host remains outside the named exception and the upload waits for the operator's fresh yes.
- `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, `convention_check.py`, `check_licenses.sh` and `check_set.py` pass at or below recorded baselines. All four catalog cross-links resolve. Notices carry only the MIT copyright line plus permission text for the inherited credit and every other third-party notice stays intact.
- `Suite "Identity migration" passed` appears in the `afteridentity` gate log. `scripts/done-check.sh` for every 116 folder has no automated FAIL and only operator manual and installed-app rows open.
- Each folder commit has a body and its `Spec:` trailer. Strict validation prints `RESULT: PASSED` for every 116 folder and the parent map registration is present.
- Child 011 holds the history rewrite plan and no rewrite has executed. Child 012 records the operator's migrated-library confirmation and deletes the migration code, encoded legacy table and tests with no encoded old names in the final tree. Acceptance records the scope notes and process evidence. No push, upload or install happens in the planning run.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Layered identity boundary over one source tree. Mechanical relocations and renames run first on a frozen tree. Semantic code renames follow. A single rename map drives packaging, the native core, the CLI, the helper, the tests and the migration. The runtime identity module sits at the top of the launch path and gates every writer before defaults, store, telemetry, recovery or auth initialization. Downloads flow through one mirror base with pinned SHA-256 manifests. A final scrub sweeps specs, docs, notices and tests, and a separate plan covers the history rewrite after the loop closes.

### Key Components

- **Maintenance layer**: `scripts/checks/` holds the four Python checkers and their tests plus the shared package and filter definition. `app/maintenance/` holds `features.tsv`, `settings.json` and `markers.json`. `scripts/app.sh` is the wrapper for `status`, `build`, `previews` and `install`.
- **Path and symbol maps**: a generator produces a deterministic map over the frozen tree, checks collisions after NFC normalization and case folding, performs intermediate `git mv` steps for case-only moves and writes parity evidence to scratch.
- **Design system**: `app/design-system` plus `app/native/sources/native-app/design-system/` owns the markdown renderer, icon set, shimmer, disclosure, activity row and response, with component folders, relative symlinks, gallery renders, manifest entries and tokens.
- **Input method**: `app/native/sources/cotypist-input-method/` holds `main.m`, `CotypistController.m` and `README.md`, compiled by clang from `scripts/build_native_app.sh` into the embedded helper inside the staged app.
- **Root skill folders**: `sk-cli--skilled-transcriber/` at the repository root holds the agent skill that teaches the CLI and app: `SKILL.md`, `ROUTER.md`, `references/`, `assets/`, `benchmark/`, `changelog/`, `feature-catalog/`, `manual-testing-playbook/`, its library scripts, tests and `local-settings.example.json`. `sk-code--skilled-transcriber/` at the repository root holds the code skill moved from `local-skills/local-skilled-transcriber/`, with updated `SKILL.md`, `graph-metadata.json`, references, playbook, benchmark docs and changelog. `local-skills/` is removed.
- **Identity bootstrap and migration**: a new module in the core opens a per-user and per-channel OS lock outside both roots, reads or creates a private atomic journal, classifies clean install, legacy-only, partial retry, completed or divergent stores, stages a same-volume copy with SQLite backup API, migrates defaults per production-profile scope, Keychain, templates, exports, export footers, skill and tool ids, traces, render-time citations, cleanup model ids, stored model selections and marker modelIDs, cleared Hugging Face model IDs and outbound-only companion links, verifies readback and publishes new state atomically. The original tree, old domain and old vault stay intact for rollback. Legacy values are decoded from one encoded legacy identity table so no tracked source spells the old token, and final child 012 deletes that table, the migration code and its tests after the operator confirms the migrated library. The one model source table holds every model repository ID, with the 7 blocked model groups' upstream Hugging Face repository IDs as the named A10 exception.
- **Legacy rename map**: `compatibility-map.tsv` in this packet lists every former compatibility value with old value, new value, where stored, migration step and test. There are no keep rows and no published old-value compatibility map in `app/`. Cloud sync identifiers are dropped. The one model source table is the only named zero-hit exception.
- **Download mirror**: child 009 stages new mirror manifests with pinned SHA-256 checksums and release files in the operator repo `github.com/MichelKerkmeester/skilled_meeting-transcriber-app`, gives every cleared Hugging Face repo a mirror destination in the one model source table, points the resolver, model plans, catalog and release scripts at the mirror, keeps the 7 blocked model groups on their upstream hosts with nothing mirrored, and leaves the upload to the operator's fresh yes.
- **Docs, specs and scrub**: root and app catalogs stay separate with reciprocal links. All 280 app catalog entries, 280 playbook scenarios, 358 docs, notices, licence files, changelogs, playbooks, assets, root scripts, `.gitignore` files, `app/maintenance` and tests use new names. Child 010 reduces the inherited attribution to the MIT copyright line plus permission text and proves both zero-hit commands with only the named A10 exception.
- **History rewrite plan**: child 011 holds the plan for `git filter-repo` after the closing head, with replacement rules, backup bundle and rollback tag, pinned hash remap landed as one new commit on top of the rewritten head with pin-resolution verification, `Commit-Id` re-minting including the trailer-less initial commit rule and the operator force-push gate.
- **Migration retirement**: final child 012 waits for the operator's migrated-library confirmation, deletes the one-time migration code, encoded legacy identity table and migration tests and fixtures, removes `IdentityMigrationTests` from `TEST_FILTERS` and the final gate line, keeps the new-identity runtime and the named model source table, and proves no encoded old names remain.

### Data Flow

A launch reaches the identity bootstrap before any writer. The bootstrap locks the channel, loads the journal, verifies sources and disk space, stages a copy of `~/Library/Application Support/Oldname` and the owned support caches, copies databases with SQLite backup API, migrates the production defaults domain from `com.oldname.app` to `com.skilled.transcriber` while leaving the dev, canary and preprod channel domains stranded by design, copies Keychain credentials from the old scoped service and legacy accounts into the new scoped service, maps stored compatibility values and encoded legacy aliases including model selections and marker modelIDs, verifies bytes and decode, then atomically publishes the new paths and domain. Writes then use `transcriber.db`, the `Skilled Transcriber` folder, the `com.skilled.transcriber` domain and new Keychain service. Model downloads resolve through the mirror manifests in the operator repo releases with per-file SHA-256 verification, while the 7 blocked model groups keep their upstream Hugging Face repository IDs in the one model source table as the named exception. Rollback stops writers and restores the old signed app and registration against the untouched old paths, domain and vault. After the operator confirms the migrated library, child 012 removes the bootstrap migration code, encoded legacy table and tests, leaving the new-identity runtime only.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state, and the child plans for detailed steps.

1. **Relocation**: child 001 moves the checkers, tests, data and wrapper, updates every caller and shares the package and filter definition.
2. **Mechanical rename**: child 002 renames directories, files and assets with collision-checked parity and updates path references.
3. **Code rename**: child 003 renames Swift identifiers, modules, test suites and environment variables with collision checks and catalog anchor updates.
4. **Package fold and relocation**: child 004 folds `ai-elements-swift` into the design system, child 005 moves the input method and child 006 moves both skills to root folders `sk-cli--skilled-transcriber/` and `sk-code--skilled-transcriber/` and renames both.
5. **Identity migration**: child 007 moves bundle, helper, defaults (production-profile scope), Keychain, data, model and scratch identifiers to new names, creates the one model source table with the 7 blocked model groups' upstream repository IDs as the named A10 exception, migrates every former compatibility value stored on disk including export footers, render-time citations, stored model selections and marker modelIDs and cleared Hugging Face model IDs, updates the root meeting scripts, records the client-side originator finding and applies the provider confirmation gate before renaming it, drops cloud sync identifiers and adds the locked non-destructive migration, rollback and `IdentityMigrationTests`.
6. **Docs and intermediate gate**: child 008 updates catalogs, docs, notice paths, `app/maintenance/markers.json` with its matching source strings and active checks for 001 to 007, retires the old published compatibility map, runs the intermediate verification sweep and closes before 009.
7. **Own download mirror**: child 009 inventories every upstream URL and file including bare `oldname.works` and `pHequals7.github.io/oldname`, audits redistribution licences, gives every cleared Hugging Face repo a mirror destination in the model source table, stages the mirror release files with pinned SHA-256 checksums, points code and tests at the operator repo, keeps the 7 blocked model groups on upstream hosts with nothing mirrored and records the upload as an operator step waiting for a yes.
8. **Specs and docs scrub**: child 010 renames the spec folders and files whose paths carry the name, rewrites every mention across specs, changelogs, notices, licence files, READMEs, catalogs, playbooks, assets, root scripts, `.gitignore` files, `app/maintenance` and tests, reduces the inherited attribution to the MIT copyright line plus permission text, keeps other third-party notices intact, covers local working folder names and closes on both whole-tree zero-hit commands with only the named A10 exception.
9. **History rewrite plan**: child 011 writes the plan for rewriting the public repository's full history after the final head with `git filter-repo`, backup bundle and rollback tag, pinned hash remap landed as one new commit on top of the rewritten head with pin-resolution verification, `Commit-Id` re-minting including the trailer-less initial commit rule and an operator force-push gate, without executing it.
10. **Migration retirement**: child 012 runs after the operator confirms the migrated library, deletes the migration code, encoded legacy table and migration tests, removes the migration suite from `TEST_FILTERS` and the final gate, and closes on the encoded-old-name absence and named-exception zero-hit checks.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Renamed suite coverage, design-system markdown, icon, shimmer, disclosure, activity and response tests ported from `ai-elements-swift`, and `IdentityMigrationTests` including legacy compatibility value migration | Swift Testing and XCTest in the filtered gate |
| Checker | 119 Python unit tests for the four moved checkers and all four checker runs over the renamed tree | `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` and the four checkers |
| Migration fixtures | Synthetic homes, injected vault failures, disposable signed macOS user and keychain fixtures, old to new builds with WAL, offline models, non-ASCII paths, locked denied absent items, stale plaintext, concurrency, dev isolation, conflicts, interruption, disk full, second launch, legacy value migration and rollback | `IdentityMigrationTests` with `@Suite("Identity migration")` in `TEST_FILTERS` and gate logs |
| Mirror | Manifest fetch from the mirror host, pinned SHA-256 checksums, licence audit record, no upstream host scan, checksum manifest verification and staged release file count and bytes | mirror tests, `ModelDownloadCoordinatorTests`, `rg` host scan and `sha256sum` over scratch staging |
| Scrub | Whole-tree zero-hit path and content commands with the named A10 exception rows in the one model source table, spec folder renames, licence credit reduction, third-party notice retention and local folder name scan | child 010 `scripts/done-check.sh`, `check_licenses.sh`, `rg` and `git ls-files` |
| History plan | Plan completeness, no execution, no rewritten refs in lane or remote, one-commit pinned hash landing and pin-resolution check | child 011 `scripts/done-check.sh` and `git rev-parse` checks |
| Migration retirement | Operator confirmation, deleted migration code, encoded legacy table and tests, removed migration suite, no encoded old names and named-exception zero-hit checks | child 012 `scripts/done-check.sh`, `rg` scans and strict validation |
| Build and install | App build, previews, staged app verification, helper build, packaged CLI check, markers, shortcuts metadata, signing team `PYJLSWYJ2N`, LocalVQE, disabled update feed, install and rollback in isolation | `scripts/app.sh`, `test_packaged_cli.sh`, `gate.sh` and disposable caches |
| Static and content | NUL-safe tracked path scan, symlink destination scan, case-insensitive whole-tree content scan, compiled plist and resource strings, collision checks, relocation parity, prose and comment hygiene | `rg`, Python scan scripts in child done-checks, validator |
| Docs and catalogs | Four cross-links, front matter, anchor and scenario counts, README images, licence notices and check_set | `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, `check_licenses.sh`, `check_set.py` |
| Manual | Installed app regrant checks: microphone, Accessibility, screen capture, calendars, contacts, automation, login item, input source, Shortcuts and LaunchServices, and the mirror release upload yes | Operator only, recorded in scratch manual rows, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 115 design review wave and Veil port 097 to 106 | Internal, build order | Pending | Wait for both before the rename freeze and re-inventory changed design-system files |
| 113 loop contract `plan-116`, `build-116`, `land-116` | Internal, verification | Present | The parent needs `plan.md` and `tasks.md`, the four old paths must go, tracks must pass the path scan and Identity migration gate. The A9 whole-tree rule is proved by child 010 and the orchestrator may widen `land-116` |
| External runners `land/integ-check.sh` and `q061-work/bin/gate.sh` | External recovery root | Present, reads old wrapper | Update in lockstep through the shared package and filter definition without editing historical receipts |
| Signing identities and provisioning profiles on team `PYJLSWYJ2N` | Local machine | Operator controlled | Default signing must resolve a `PYJLSWYJ2N` identity, otherwise stop and report, never fall back to the upstream author identity |
| Disposable signed macOS user and keychain fixtures | Local test infrastructure | To create in 007 | Migration and rollback proof cannot claim pass without them |
| Checker baselines at freeze head | Internal | To record | Catalog anchors at 40 violations, playbook 0, convention 0, README images and set state recorded before edits |
| Operator GitHub repo `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` releases and upload yes | External publish | Operator controlled | Child 009 stages all mirror release files with checksums and stops before upload. Missing yes keeps the upload pending and blocks no local code or test work |
| Model licence confirmations for blocked models | Legal and operator | Answered by A10 | The 7 blocked model groups (MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini) stay on their upstream Hugging Face repositories, their repository IDs live only in the one model source table as the named zero-hit exception and nothing is mirrored for them. Cleared Hugging Face repos get a mirror destination in child 009 |
| Operator migrated-library confirmation | Operator gate | Pending | Child 012 stays blocked until the operator runs the migration once on the Mac and records confirmation that the migrated library is correct. Without it the one-time migration code and encoded table stay and the final head is not claimed |
| Parent AI Systems repository pinned commit updates | External repo | Operator or orchestrator applied | Child 011 supplies the old to new commit map, one-commit pinned hash update and pin-resolution check plus parent update steps. It never edits that repo |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a rename breaks a build or check the lane cannot fix inside the child, the migration mutates original data, signed acceptance fails, a mirror test leaves an upstream host outside the named exception, the scrub breaks validation or history meaning, or a later child needs the old names.
- **Procedure**: each child is one or more local commits on branch `identity` and is never pushed, uploaded or installed. Revert that child's commits in reverse order on the lane. Keep the pre-116 frozen reference and fixtures. For the installed migration, stop all writers, preserve any new state separately, restore the verified old signed app and registration and select the intact old paths, old `com.oldname.app` domain and old scoped vault. Once new writes exist, reconcile or export them before downgrade. Retain recovery copies through signed acceptance and never auto-purge. For child 009 no release file or tag is published in the lane, so revert restores local code and the staged files never leave scratch. For child 010 every renamed spec folder and rewritten mention is one local commit series reverted in reverse order with strict validation rerun. For child 011 the plan names a backup bundle and rollback tag for the later execution. For child 012 the deletion is one local commit series and reverting it restores the migration code, encoded legacy table and tests while the new-identity runtime and migrated library stay intact. The same rollback expectation applies to the public history rewrite when the operator runs it.
<!-- /ANCHOR:rollback -->
