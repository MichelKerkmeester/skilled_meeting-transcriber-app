---
title: "Feature Specification: Identity cleanup"
description: "The identity cleanup of Skilled Transcriber: eight sequential Level 2 child phases that relocate the fork layer and checkers, rename every tracked path, file, module and Swift identifier off the inherited muesli and fork names, fold ai-elements-swift into our design system, move the input method into the native sources, rename the local code skill, migrate on-disk identifiers with a tested first-launch migration and rollback, and update every catalog and doc."
trigger_phrases:
  - "identity cleanup"
  - "identity cleanup phase parent"
  - "drop fork naming"
  - "drop muesli prefix"
  - "identity migration"
  - "first launch migration"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup"
    last_updated_at: "2026-12-19T18:20:00Z"
    last_updated_by: "identity-plan-parent"
    recent_action: "Planned the eight identity cleanup child packets and registered 116 in the parent map"
    next_safe_action: "Build children 001 to 008 in order after 115 lands"
    blockers: []
    key_files:
      - "spec.md"
      - "identifier-inventory.json"
      - "compatibility-map.tsv"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-plan-parent"
      parent_session_id: null
    completion_pct: 0
    open_questions:
      - "Each child records its own defaults and open questions in its spec.md"
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: phase-parent-spec | v2.3 -->

<!-- SPECKIT_LEVEL: phase -->

# Feature Specification: Identity cleanup

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator decisions of 2026-12-19 in amendments A2 to A6 and the addendum A7 |
| **Status** | Planned: parent authored in the identity lane on 2026-12-19, eight child plans exist and validate, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `identity` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements |
| **Predecessor** | 115-design-review-wave (the design wave lands before 116) |
| **Successor** | None. The meeting overlay follows the identity cleanup per goal decision D15 |
| **Handoff Criteria** | Eight Level 2 child packets exist and validate with Status `Planned: ...`. Children 001 to 008 build sequentially in number order on the identity lane, each closing on its own tests, two full gate runs, its automated done-check legs and strict validation. The finished tree has no tracked path outside `specs/` containing `muesli` or `fork`, no `app/fork`, no `app/ai-elements-swift`, no old input method folder and no `local-skills/local-skilled-transcriber`. Every on-disk identifier moves to `com.skilled.transcriber` or the new support folder and database name with a non-destructive first-launch migration, a reviewed compatibility map and rollback. `Suite "Identity migration" passed` appears in the `afteridentity` gate log |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Skilled Transcriber still carries the inherited fork's naming everywhere. 1119 tracked paths outside `specs/` contain `muesli` or `fork`, including the Swift package tree, the Xcode spec, assets, entitlements, the build wrapper `scripts/fork.sh`, the fork layer `app/fork/` and two test files. 351 distinct `Muesli` Swift identifiers appear 12083 times across 299 declared types in 114 files, 96 Swift file basenames start with `muesli-`, 227 `MUESLI_*` environment names and 78 `com.muesli` strings remain, and the app bundle, helper, defaults domain, Keychain service prefix, support folder and database file all use the upstream author's identity. The archive also keeps a separate local `ai-elements-swift` package whose components duplicate our design system, an input method source folder outside the native sources, and a local code skill named `local-skilled-transcriber`. The operator asked on 2026-12-19 to relocate and drop all fork naming, get rid of the `muesli-` prefix on every file, asset and code name, rename on-disk data with migration, move the input method into the native sources, fold `ai-elements-swift` into our design system, rename the local code skill to `sk-code-skilled-transcriber`, and adopt `com.skilled.transcriber` with signing team `PYJLSWYJ2N` as the build default.

### Purpose

Plan the identity cleanup as one phase parent with eight sequential Level 2 child packets. Each child owns one coherent, reviewable change, builds on the previous child's clean tree and closes with its own evidence and done-check. The finished tree drops the fork layer and inherited names while preserving every licence, attribution and remote contract, copies existing user data non-destructively on first launch, and passes the loop checks `plan-116`, `build-116` and `land-116`.

> **Phase-parent note:** This spec.md is the ONLY authored document at the parent level. All detailed planning, task breakdowns, checklists and decisions live in the child phase folders listed in the Phase Documentation Map below. This keeps the parent from drifting stale as phases execute and pivot.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Eight child phase folders under this parent, each a Level 2 packet with Status `Planned: ...`, planned from operator amendments A2 to A6 and the verified identifier inventory at head `fb963158`:
  - `001-relocate-fork-layer`: move `app/fork/conversion/` to `scripts/checks/`, `app/fork/{features.tsv,settings.json,markers.json}` to `app/maintenance/`, rename `scripts/fork.sh` to `scripts/app.sh`, update path discovery, checkers, cache variables, help, rsync exclusion, stale cache cleanup and every caller, and add the shared package and filter definition.
  - `002-rename-paths-and-files`: rename the package tree, folders, 118 file basenames and assets with a deterministic collision-checked map, using intermediate git moves for case-only changes and updating every path reference.
  - `003-rename-code-identifiers`: rename every Swift type, module, target, product, test suite, environment variable and code identifier off `Muesli` and `muesli`, including 351 identifiers, 299 declared types, 11 module and product names, 17 test filter suites and 227 `MUESLI_*` names.
  - `004-fold-ai-elements`: replace every `ai-elements-swift` call site with our own design-system component, rebuild only the pieces our system lacks (markdown renderer, icon set and shimmer) as design-system atoms, molecules and organisms on our tokens, delete the unused components and the separate package and test target, port its kept tests into `transcriber-tests`, and keep the Vercel Apache-2.0 and Phosphor MIT notices.
  - `005-move-input-method`: move `main.m`, `CotypistController.m` and `README.md` from `app/cotypist-input-method/` to `app/native/sources/cotypist-input-method/`, update the clang build step, convention checker exclusion, README, architecture, two typing suggestion catalog entries, local skill graph metadata and history reference.
  - `006-rename-local-code-skill`: rename `local-skills/local-skilled-transcriber` to `local-skills/sk-code-skilled-transcriber`, update `name:` in `SKILL.md` and `graph-metadata.json`, update the 17 referencing files, add the changelog entry and re-run the advisor-route playbook scenario.
  - `007-identity-migration`: rename every on-disk and packaging identifier to `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db`, the `Skilled Transcriber` support folder and the new helper, add the gated core bootstrap with an OS lock and atomic journal, stage a non-destructive copy with SQLite backup API, migrate defaults, Keychain ACLs, models, caches and temporary scratch, verify readback, provide rollback, and add `IdentityMigrationTests` with `Suite "Identity migration"` to `TEST_FILTERS` and the gate.
  - `008-docs-and-catalogs`: add the root and app catalog cross-links, update app catalogs and playbook source anchors, root docs, references, architecture, changelog, licence notices and `check_licenses.sh`, port stale active done-checks and checkers, publish the reviewed compatibility map and run the final path, content, compiled plist and verification sweep.
- Operator decisions A2 to A6 and the A7 addendum as binding requirements in the children.
- The reviewed compatibility map for remote contracts and historical text, recorded at `compatibility-map.tsv` in this packet and published at `app/maintenance/identity-compatibility.tsv` by child 007.
- The loop checks `plan-116`, `build-116` and `land-116` in `../113-loop-finish-all-open-and/scripts/verify.sh`, including `plan-116` requiring `plan.md` and `tasks.md` in this parent folder, `build-116` checking the four old paths at the closing head, and `land-116` checking the tracked path scan, the moved input method, the renamed skill, notices, no `ai-elements-swift` code references and `Suite "Identity migration" passed`.
- The verification gaps named in the advisor answer: NUL-safe tracked path and symlink scans, case-insensitive content and compiled plist and resource checks, scoped exceptions, relocation parity, the signed migration matrix, installer rollback, individual test-result checks, the 119 checker tests, and the four scope notes with process evidence in acceptance.
- A verified inventory ledger at `identifier-inventory.json` with every advisor identifier checked against the code by `rg` at head `fb963158`, plus the identifiers the advisor missed (68 distinct `com.muesli` literals, 47 queue labels, 9 directory names, 23 lowercase `muesli_` identifiers, 227 `MUESLI_*` names, 17 Muesli test filter suites, 19 unused AI Elements symbols and the stale Lucide notice check).

### Out of Scope
- Writing any app code or editing any tracked app file in this planning run. The parent planning run writes only this `116-identity-cleanup/` folder and the `../spec.md` and `../graph-metadata.json` registration lines.
- Building, installing, pushing or rendering in this planning run.
- Renaming remote contracts, model hosts, catalog URLs, signed payloads or the iCloud container and sync zone names. They stay under the reviewed compatibility map unless a real replacement service exists.
- Re-enabling cloud features, iCloud sync or Time Turner. Cloud stays disabled and local-only packaging stays the default.
- Rewriting a user's dictionary words, transcripts, custom prompts, stored enum values or old exports.
- Removing the Muesli name from licence, attribution and historical notice text. Licence files keep the Muesli name inside their text, never in their paths after this packet.
- Changing anything in packets 001 to 115 or earlier closed packets. Active stale checks in 115 or 116 may be ported to new names without changing their intent.

### Files to Change

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| `specs/system/010-app-fork-improvements/116-identity-cleanup/spec.md` | Create | Parent | Lean but complete phase parent spec with map, cross-cutting requirements, identity decisions and inventory totals |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/plan.md` | Create | Parent | Parent implementation plan and child build order |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/tasks.md` | Create | Parent | Parent task list, build children in order and final land checks |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/description.json` | Create | Parent | Parent identity, keywords and phase level |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/graph-metadata.json` | Create | Parent | Parent graph metadata with all eight child ids |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/identifier-inventory.json` | Create | Parent | Verified identifier inventory and totals |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/compatibility-map.tsv` | Create | Parent | Reviewed compatibility map with file, value, reason and test |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/001-relocate-fork-layer/` through `008-docs-and-catalogs/` | Create | Children | Eight Level 2 planned packets with spec, plan, tasks, acceptance criteria, checklist, metadata and done-check |
| `specs/system/010-app-fork-improvements/spec.md` | Modify | Parent | Register the 116 row in the parent phase map |
| `specs/system/010-app-fork-improvements/graph-metadata.json` | Modify | Parent | Add 116 to the parent children list |
| `app/fork/`, `scripts/fork.sh`, `scripts/checks/`, `app/maintenance/`, `app/muesli-native/` to `app/native/`, `app/muesli-xcode/` to `app/xcode/`, `app/ai-elements-swift/`, `app/cotypist-input-method/`, `local-skills/` | Move/Modify/Delete | 001 to 008 | App tree changes executed by the build lane per the child plans |
| `app/design-system/`, `app/assets/`, `app/scripts/`, `references/`, `README.md`, `ROUTER.md`, `AGENTS.md`, `THIRD-PARTY-NOTICES`, `NOTICE`, `app/NOTICE`, `app/ARCHITECTURE.md`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `feature-catalog/`, `manual-testing-playbook/`, `.github/` | Modify | 001 to 008 | Docs, design-system, assets, scripts, notices and catalogs updated by the children |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | `001-relocate-fork-layer/` | Retire `app/fork/`, move the four checkers and their 119 unit tests to `scripts/checks/`, move the three data files to `app/maintenance/`, rename `scripts/fork.sh` to `scripts/app.sh`, update all 65 referencing files, cache roots and stale cleanup, and share the package and filter definition with a non-empty filter and missing-suite guard | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 2 | `002-rename-paths-and-files/` | Apply a deterministic collision-checked rename over the frozen tree: 9 directory names, 118 file basenames, 96 Swift muesli-prefixed files, assets, entitlements, the design-system HTML and the SPM cache script, with intermediate git moves and all path references updated | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 3 | `003-rename-code-identifiers/` | Rename 351 `Muesli` identifiers across 114 files, 299 declared types, 11 module, package and product names, 17 test filter suites, 23 lowercase `muesli_` identifiers and 227 `MUESLI_*` environment names with a collision-checked Swift symbol map and updated catalog anchors | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 4 | `004-fold-ai-elements/` | Replace 22 `AIElementsSwift` importers with our own design-system components, rebuild only the markdown renderer, icons, shimmer, disclosure and activity row and response as atoms, molecules and organisms on our tokens, delete the unused components and the package, port the kept tests, and retain the Vercel Apache-2.0 and Phosphor MIT notices | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 5 | `005-move-input-method/` | Move `main.m`, `CotypistController.m` and `README.md` to `app/native/sources/cotypist-input-method/`, update the clang build step and helper wiring, the convention checker exclusion, docs, two catalog entries, local skill metadata and history reference, and prove the helper builds | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 6 | `006-rename-local-code-skill/` | Rename `local-skills/local-skilled-transcriber` to `local-skills/sk-code-skilled-transcriber`, set `name: sk-code-skilled-transcriber` in `SKILL.md` and `graph-metadata.json`, update the 17 referencing files, add the changelog entry and re-run the advisor-route playbook scenario | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 7 | `007-identity-migration/` | Move every on-disk identifier to `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db` and the `Skilled Transcriber` support folder, gate first launch on a locked journaled bootstrap, copy user data, defaults, Keychain credentials, models and scratch non-destructively, verify readback, keep rollback, register `IdentityMigrationTests` and add `Suite "Identity migration"` to the gate | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 8 | `008-docs-and-catalogs/` | Add the four catalog cross-links, update 358 docs, 280 catalog entries and 280 playbook scenarios, root docs, references, architecture, changelog, notices and `check_licenses.sh`, port stale active checks, publish the compatibility map and run the final path, content, compiled plist and process verification sweep | Planned: child planned in the identity lane on 2026-12-19, build not started |

### Phase Transition Rules

- Children build sequentially 001 to 008 in number order. Each child starts from the clean, committed tree of the previous child, passes `validate.sh` with `--strict --no-recursive`, its own tests and `scripts/done-check.sh` before the next starts. No parallel child writes the same files. The earlier advisor split keeps relocation, mechanical moves and references, semantic renames and migration as separate review units shipped together in one packet.
- Parse 001 first because it moves the checkers and build wrapper. Parse 002 before 003 so files and folders no longer carry old tokens before symbol rename. Parse 003 before 004, 005 and 006 so their call sites and docs use the new module names. Parse 007 after 001 to 006 because every new identifier must be in place before migration runs. Parse 008 last because it sweeps every doc, catalog, notice and check.
- Each child MUST pass `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh <child-folder> --strict --no-recursive` independently. The parent passes with `--no-recursive` too. The child `scripts/done-check.sh` prints no automated FAIL, only operator manual and installed-app rows stay open.
- Each child gets two full gate runs with equal counts at or above the recorded baseline, the app build `ok` line, and `scripts/app.sh` once child 001 lands it, with no stale cache merge.
- Parent spec tracks aggregate progress via this map. Use `/speckit:resume specs/system/010-app-fork-improvements/116-identity-cleanup/<NNN-child>/` to resume a child.
- Loop contract: `../113-loop-finish-all-open-and/scripts/verify.sh plan-116` requires this folder's `plan.md` and `tasks.md` and strict pass. `build-116` requires no `app/fork`, `app/ai-elements-swift`, `app/cotypist-input-method` or `local-skills/local-skilled-transcriber` at the lane summary head. `land-116` requires no tracked path outside `specs/` matching `muesli` or `fork` case-insensitively, `app/*/sources/cotypist-input-method/CotypistController.m`, `name: sk-code-skilled-transcriber`, no old skill name outside specs and changelogs, no `ai-elements-swift` or `import AIElementsSwift` in app Swift or `Package.swift`, `Vercel` and `phosphor` in `THIRD-PARTY-NOTICES`, and `Suite "Identity migration" passed` in the `afteridentity` gate log.

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| Parent plan | 001-relocate-fork-layer | Parent and all eight child folders exist, pass strict validation and record the verified inventory and compatibility map | `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/116-identity-cleanup --strict --no-recursive` prints `RESULT: PASSED` and each child prints it |
| 001-relocate-fork-layer | 002-rename-paths-and-files | `app/fork` is gone, checkers and tests live at `scripts/checks`, data lives at `app/maintenance`, `scripts/app.sh` is the build wrapper, all callers and the shared package-filter definition point at the new paths and the four checker suites pass | `scripts/done-check.sh` has no automated FAIL, `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes all 119 tests, and `rg` finds no stale active `scripts/fork.sh` or `app/fork` reference outside the compatibility map and historical records |
| 002-rename-paths-and-files | 003-rename-code-identifiers | The directory, file and asset rename map is applied with parity, 0 tracked paths outside `specs/` contain `muesli` or `fork`, no collision exists after case and Unicode normalization, and path references in code, manifests, scripts, docs and catalogs resolve | `git ls-files | grep -v '^specs/' | grep -iE 'muesli|fork' | wc -l` prints 0, relocation parity passes, and the four checkers hold their baselines |
| 003-rename-code-identifiers | 004-fold-ai-elements | All `Muesli` Swift identifiers, modules, products, test suites, lowercase identifiers and `MUESLI_*` names are renamed with a reviewed collision map, `Package.swift`, `project.yml`, test filters and docs compile and pass | The package builds, the renamed suites pass in both gates and `rg` finds no old Swift identifier or `MUESLI_*` outside the reviewed map and historical records |
| 004-fold-ai-elements | 005-move-input-method | `app/ai-elements-swift` is gone, no app Swift file or `Package.swift` references `AIElementsSwift` or `ai-elements-swift`, the markdown renderer, icon set, shimmer, disclosure, activity row and response live in the design system with folders, gallery renders and manifest entries, kept tests pass inside the native test target and Vercel and Phosphor notices are retained | `rg` returns no import, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, the ported suites and `scripts/check_licenses.sh` pass |
| 005-move-input-method | 006-rename-local-code-skill | The three input method files live at `app/native/sources/cotypist-input-method/`, `app/cotypist-input-method` is gone, the clang build step and helper wiring use the moved paths, docs and catalog entries point there and the staged app bundles the helper | Build prints its `ok` line with the helper present, `test_packaged_cli.sh` and the catalog anchor check pass |
| 006-rename-local-code-skill | 007-identity-migration | `local-skills/sk-code-skilled-transcriber` exists, `SKILL.md` carries `name: sk-code-skilled-transcriber`, `graph-metadata.json` matches, 17 referencing files are updated, old skill name is absent outside specs and changelogs, changelog entry exists and the advisor-route playbook scenario passed | `git grep` scan, graph metadata check, changelog file and recorded playbook result |
| 007-identity-migration | 008-docs-and-catalogs | All new bundle, helper, defaults, Keychain and data identifiers are in place, `IdentityMigrationTests` with `@Suite("Identity migration")` is in `TEST_FILTERS` and passes in the gate, migration matrix and rollback pass on disposable signed fixtures and no original data was mutated | `Suite "Identity migration" passed` in the gate log, test result lines for each required case, done-check migration legs pass |
| 008-docs-and-catalogs | Done | Root and app catalogs carry the four cross-links, 358 docs, 280 catalog entries and 280 playbook scenarios use the new names and anchors, notices and `check_licenses.sh` pass, the compatibility map is published, active stale checks are ported, and the final path, content, plist and process sweep passes | Each child `scripts/done-check.sh` has no automated FAIL, the `afteridentity` gate contains all child commits and `Suite "Identity migration" passed`, `validate.sh --recursive` on the parent prints `RESULT: PASSED`, and `land-116` conditions hold |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Children build sequentially 001 to 008, not in parallel. Each starts from the previous child's clean commit so a full-tree rename is never merged stale.
2. Naming targets: package tree `app/native/`, module paths `sources/native-app/`, `sources/native-app-shell/`, `sources/transcriber-core/`, `sources/transcriber-cli/`, `sources/transcriber-llm/`, tests `tests/transcriber-tests/`, Xcode spec `app/xcode/`, build wrapper `scripts/app.sh`, checkers `scripts/checks/`, data `app/maintenance/`, modules `TranscriberCore`, `TranscriberApp`, `TranscriberApp`, `TranscriberCLI`, `TranscriberLLM`, `TranscriberTests`, executable `Transcriber`, CLI `transcriber-cli`, environment prefix `TRANSCRIBER_`, database `transcriber.db`, support folder `Skilled Transcriber`, reverse-DNS `com.skilled.transcriber`.
3. Swift symbol map default is `Muesli<Name>` to `Transcriber<Name>`, dropping the prefix where the bare name is collision-free after case and Unicode normalization. Every identifier is recorded in a reviewed map before the rename commit. No name is chosen by guessing.
4. Existing on-disk data is copied non-destructively from the confirmed current production profile, never merged, and the migration stops on ambiguity. The old tree, old domain and old vault remain intact through acceptance.
5. Signing stays on team `PYJLSWYJ2N`, which becomes the build default in place of the upstream author's Developer ID and dev identity strings. No signing team change is made.
6. Remote contracts keep their names under the reviewed compatibility map in `compatibility-map.tsv` with file, exact value, reason and test. Local aliases map at the boundary.
7. No tracked path outside `specs/` may keep `muesli` or `fork`, with no exception list. Licence files keep the Muesli name inside their text, never their paths. If a path truly must keep the name, stop and ask the orchestrator to amend the loop contract.
8. Each folder commit on branch `identity` carries a body and its `Spec: system/010-app-fork-improvements/116-identity-cleanup...` trailer. No push, no install and no `--no-verify` in the planning run.
9. All child tasks, checklist rows and acceptance criteria start open. Operator manual, VoiceOver and installed-app checks stay the operator's. Build children run in their lane with the shared build slot and never install until the operator accepts.

10. Operator decision, 2026-12-20: rename the root agent skill `sk-muesli-meetings` to `sk-skilled-transcriber` in child 006, together with its router, catalog, playbook, runtime skill links and the parent `AI Systems/AGENTS.md` entry. It is no longer a compatibility value.

Open questions for the operator: none blocking. Items 1 to 9 are recorded as default, pending operator. Item 10 is the operator's own answer.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:requirements -->
## 5. CROSS-CUTTING REQUIREMENTS

These requirements bind the parent and every child they touch. Each child copies the rules that touch it into its own `spec.md` and its acceptance rows.

| ID | Requirement | Applies to |
|----|-------------|------------|
| CC-1 | Freeze a clean signed pre-116 reference and fixtures before the first rename. Keep originals and old paths intact until acceptance. Never mark a destination complete before readback. | 002, 003, 007 |
| CC-2 | One owner applies a deterministic, collision-checked rename over the frozen tree, recording the old and new path or symbol for every row and proving old set to new set parity. Check collisions after Unicode NFC normalization and case folding, including unprefixed files and Swift symbols. Use intermediate `git mv` commits for case-only changes. | 002, 003 |
| CC-3 | No tracked path outside `specs/` may contain `muesli` or `fork` after 116, case-insensitively, with no exception list. Licence, notice and attribution text keeps the Muesli name inside its text, never its path. | 001 to 008 |
| CC-4 | Preserve verbatim upstream licences, attribution, `NOTICE`, credits and historical evidence. Keep the Vercel AI Elements Apache-2.0 notice and Phosphor MIT notice in `THIRD-PARTY-NOTICES` and the licence folder after `ai-elements-swift` folds in. | 004, 008 |
| CC-5 | Remote contracts keep their exact names under the reviewed compatibility map in `compatibility-map.tsv`, each with file, exact value, reason and test: model hosts and manifests, catalog URLs, signed payloads, OAuth originator, companion links, exact remote artifact filenames and any iCloud container or sync zone. Never invent a replacement container or silently start a blank sync zone. | 007, 008 |
| CC-6 | New writes use new local identifiers. Old reads live only in the reviewed compatibility map, decoders, tests and fixtures. Never rewrite a user's dictionary words, transcripts, custom prompts, stored enum values or old exports. | 007, 008 |
| CC-7 | Cloud stays disabled. Local packaging uses the renamed local-only entitlements, never the cloud entitlement. Keep `iCloud.com.mueslihq.muesli`, `MuesliSyncZone`, `MuesliTextRecord`, `MuesliBridgeDevice`, `muesli-text-records-sync-zone-v1` and `muesli-cksyncengine-private-v1` only as compatibility-boundary contracts. | 007, 008 |
| CC-8 | First launch runs the identity bootstrap before the controller, store, defaults consumers, telemetry, recovery cleanup or auth initialize. Serialize via a per-user, per-channel OS lock outside both roots. Gate CLI-first, intent, helper and login launches or return an actionable "launch app first" without creating data. Journal is private, versioned and atomic and holds no secrets. | 007 |
| CC-9 | Existing data is copied non-destructively from the confirmed current production profile, never merged. Distinguish clean install, legacy-only, partial retry, completed and two independently populated stores. Never silently merge or overwrite divergent stores. Reject unsafe links and foreign ownership. | 007 |
| CC-10 | The Keychain migration follows TN3137 and TN3127: new vault uses trusted app and bundled CLI paths, `WhenUnlockedThisDeviceOnly`, no synchronizing and no explicit access group. Changing signed identity can break old ACLs even on the same team. Never weaken ACLs, export plaintext or treat denied or locked access as absent. | 007 |
| CC-11 | Every naming change updates code, tests, scripts, manifests, `Package.swift`, `project.yml`, CI workflows, checker exclusions, catalog anchors, playbook scenarios, READMEs, architecture and notices in the same child. Catalog anchors, playbook scenarios, convention violations, README images and check sets stay at or below the baseline recorded before the first edit. | 001 to 008 |
| CC-12 | Every child runs two full gate runs with zero failures and equal counts at or above the recorded baseline, prints the build `ok` line, passes `scripts/done-check.sh` with no automated FAIL and strict validation with `RESULT: PASSED`. Register `IdentityMigrationTests` in `TEST_FILTERS` and verify individual test result lines. | 001 to 008 |
| CC-13 | Code, comments and docs follow `sk-code` and the local `sk-code-skilled-transcriber` style. Comments explain the durable why only and never name a packet, task, requirement or acceptance id. No em dash and no semicolon in prose, docs, notes or copy. Fixtures use invented names only. | 001 to 008 |
| CC-14 | Verify gaps named by the advisor are closed: NUL-safe tracked path and symlink scans, case-insensitive content and compiled plist and resource checks, scoped exceptions with file and reason, relocation parity, signed migration matrix, installer rollback, individual test IDs and the 119 checker tests. Acceptance records the four scope notes and process evidence. | 004, 007, 008 |
| CC-15 | Loop contract: `113/scripts/verify.sh plan-116` requires this folder's `plan.md` and `tasks.md`. `build-116` requires the four old paths gone. `land-116` requires the path scan, moved input method, renamed skill, notices, no AI Elements code reference and `Suite "Identity migration" passed` in the `afteridentity` gate log. Never weaken or bypass the loop checks. | 001 to 008 |
| CC-16 | Scope lock per child: a child writes its own folder and the app paths its plan names. A child never edits another child packet, the parent phase map, the parent description or graph metadata, or pushes and installs. The parent owner updates the map status after a child closes. | 001 to 008 |
| CC-17 | Update active checkers and done-checks in specs that name renamed paths or suites to the new names without changing intent. Keep historical gate receipts untouched. Exercise the checker tests and the ported AI Elements suites explicitly, because the external gate only runs filtered native tests. | 004, 008 |

### 5.1 Identity decisions recorded

- Reverse-DNS prefix: `com.skilled.transcriber` for the app, channels (`dev`, `dev.a`, `dev.b`, `dev.c`, `canary`, `preprod`), helper (`com.skilled.transcriber.inputmethod.Cotypist`), defaults domain and Keychain service prefix (`com.skilled.transcriber.credentials.<digest>`).
- Support folder and database: `~/Library/Application Support/Skilled Transcriber` and `transcriber.db`. Support directory key `TranscriberSupportDirectoryName`.
- Executable and products: `Transcriber` installed executable, `transcriber-cli` CLI product, modules `TranscriberCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `TranscriberLLM`, test target `TranscriberTests`, Xcode project `TranscriberXcode`.
- Signing default: team `PYJLSWYJ2N`, replacing the upstream identity strings `58W55QJ567` and `59WTZW55XG` and the upstream author name in active build defaults. Attribution text keeps the upstream author name.
- Remote contracts: kept exact under `compatibility-map.tsv`, including `assets.muesli.works`, `muesli-hq.github.io/muesli`, `Muesli-HQ` repo IDs, remote artifact filenames, `muesli-r2-model-manifest-v1`, OAuth originator `muesli`, companion links `muesli://` and `mueslidev://`, and the iCloud and sync zone contracts.
- Compatibility values kept locally: `muesli` menu icon value, `muesli-templates` template format, `muesli-templates.json` and `muesli-dictionary.json` export defaults, `muesli-history` skill id, `muesli-cua-tools-v1` catalog version, the three `*_muesli_setting` tools, `muesli_settings` traces, `muesli-citation` links, `muesli-cleanup-v2-gemma-v10` and `muesli-cleanup-v2-gemma-v12` model IDs, and old stored enum values.

### 5.2 Verified identifier inventory totals

Every advisor identifier below was checked against tracked source at planning head `fb963158` with `rg`. The machine-readable ledger is `identifier-inventory.json` in this folder. Added misses are named in the Notes column.

| Area | Verified total | Notes |
|------|----------------|-------|
| Tracked paths marked | 1119 files (1104 muesli, 17 fork, 2 both) | Excludes `specs/` |
| Renamed file basenames | 118 files | 96 Swift, 2 fork tests, 10 design-system assets, 4 app assets, script, entitlements, HTML |
| Renamed directory names | 9 | `fork`, `muesli-native`, `muesli-native-app`, `muesli-native-app-shell`, `muesli-core`, `muesli-cli`, `muesli-llm`, `muesli-tests`, `muesli-xcode` |
| Fork layer files and data | 17 fork paths, 14 under `app/fork` | 4 checkers, 4 test files, exclusions, README, 3 data files, 2 fork tests, `scripts/fork.sh` |
| Fork feature and marker records | 50 features, 32 markers, 2 settings | `features.tsv` has 50 rows after the header, `markers.json` 32 entries, `settings.json` 2 keys, 65 files reference old fork paths |
| Checker unit tests | 119 tests | 71 convention, 19 catalog anchors, 23 playbook, 6 README images |
| Swift Muesli identifiers | 351 distinct identifiers, 12083 occurrences | 299 declared types across 114 files, 92 distinct identifiers in the design system |
| Module, product and project names | 11 | `MuesliNative`, `MuesliCore`, `MuesliNativeAppCore`, `MuesliNativeApp`, `muesli-cli`, `MuesliLLM`, `MuesliNativeAppShell`, `MuesliCLI`, `MuesliTests`, `MuesliXcode`, `Muesli` |
| Swift test filter suites | 17 of 299 filters | All 17 start `Muesli` |
| Environment names | 227 distinct `MUESLI_*` names | Plus 23 lowercase `muesli_*` identifiers |
| Bundle and reverse-DNS strings | 78 distinct `com.muesli*` literals | 68 with the `com.muesli.` prefix, 47 distinct queue labels all carrying `muesli` |
| AI Elements package | 19 component files, 24 Swift files, 23570 lines | 44 declared types, 22 importing files (16 source, 6 tests), 4 test files holding 26 test functions |
| AI Elements zero-call-site symbols | 19 of 44 declared symbols | Includes model selector, prompt input after replacement, thinking slider, showcase and unused helpers, with activity row kept as a molecule per A4 |
| Input method | 3 files, 15 referencing files | Compiled by clang in `app/scripts/build_native_app.sh:437`, not by SwiftPM |
| Local code skill | 34 files, 17 referencing files | `local-skills/local-skilled-transcriber` |
| Support and data identifiers | See `identifier-inventory.json` | 42 support entries, 24 model and cache entries, 25 scratch prefixes, 27 defaults keys, 8 Keychain account names, 78 `com.muesli` literals |
| Compatibility map | 33 rows in `compatibility-map.tsv` | Remote contracts, local aliases, licence text and historical evidence |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: All eight children exist, validate strictly and build in order on branch `identity`, each closing on two green gates, its automated done-check and its own proof.
- **SC-002**: No tracked path outside `specs/` contains `muesli` or `fork`, case-insensitively. `app/fork`, `app/ai-elements-swift`, `app/cotypist-input-method` and `local-skills/local-skilled-transcriber` do not exist at the closing head.
- **SC-003**: The four checkers and their 119 tests live at `scripts/checks/`, the three data files at `app/maintenance/`, and `scripts/app.sh` replaces `scripts/fork.sh` with the shared package and filter definition and non-empty filter and missing-suite guards.
- **SC-004**: 351 Swift `Muesli` identifiers, 11 module and product names, 17 test filter suites, 227 `MUESLI_*` names and 23 lowercase `muesli_*` identifiers are renamed with a reviewed collision map, and no old active identifier remains outside the compatibility map and historical records.
- **SC-005**: `ai-elements-swift` is gone, no app Swift or `Package.swift` references it, the markdown renderer, icon set, shimmer, disclosure, activity row and response are design-system components with folders, gallery renders and manifest entries, kept tests run in `TranscriberTests`, and Vercel and Phosphor notices are retained.
- **SC-006**: The input method lives at `app/native/sources/cotypist-input-method/`, builds into the staged app helper and is verified by the packaged CLI check. The local code skill is `sk-code-skilled-transcriber` with its changelog entry and re-run advisor-route scenario.
- **SC-007**: On-disk identifiers are `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db` and the `Skilled Transcriber` support folder. The first-launch bootstrap is locked, journaled, non-destructive and gated before consumers. `IdentityMigrationTests` with `Suite "Identity migration"` passes in the gate, and rollback restores the old signed app against intact old data.
- **SC-008**: 358 docs, 280 app catalog entries, 280 playbook scenarios, notices, licences, `check_licenses.sh`, the four catalog cross-links, the published compatibility map and the four loop checks pass. The four scope notes and process evidence are recorded in acceptance.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 115 design wave lands before 116 | High | Start 116 only after 115 lands. Re-inventory paths, types and call sites at the rename freeze because 115 changes design-system files and adds components |
| Dependency | External runners `land/integ-check.sh` and `q061-work/bin/gate.sh` read `scripts/fork.sh` and `TEST_FILTERS` | High | Child 001 adds a shared package and filter definition, updates callers in lockstep, fails on empty filters and missing suites, and preserves historical receipts |
| Risk | A missed path, symbol or content rename breaks a build, anchor or check | High | Deterministic collision-checked maps with parity proof, NUL-safe scans, case-insensitive content checks and the four checkers in every child gate |
| Risk | Changing signed identity breaks old Keychain ACLs even on the same team | High | Follow TN3137 and TN3127, inspect designated requirements and entitlements, test a real old to new signed fixture, offer foreground user-authorized access or reauthentication, never weaken ACLs or treat denied as absent |
| Risk | A migration merges two populated stores or silently starts a blank sync zone | High | Stop on ambiguity, distinguish clean install, legacy-only, partial retry, completed and two populated stores, preserve opaque sync state only for the same account, container and environment |
| Risk | Removing `ai-elements-swift` regresses markdown, icons, shimmer, disclosure, response or activity rows | High | Replace only what our design system lacks, rebuild on our tokens with component folders, gallery renders, manifest entries and ported tests, keep Vercel and Phosphor notices |
| Risk | Full-tree rename conflict or stale merge | High | Freeze a clean pre-116 reference, build children sequentially from clean commits, never merge stale full-tree branches, and keep relocation, mechanical renames and migration as separate review commits shipped together |
| Risk | Remote contract renamed by over-broad cleanup | High | Compatibility map with file, exact value, reason and test. Remote hosts, manifests, signed payloads, OAuth originator and iCloud contracts stay exact |
| Risk | The external gate runs only filtered native tests, so removed package tests or checker tests are skipped | Medium | Register ported and new suites in `TEST_FILTERS`, run the 119 checker tests explicitly in `scripts/app.sh` and the done-checks, verify individual test result lines |
| Risk | Prose or comment mentions an ephemeral packet id or uses banned punctuation | Medium | Convention and comment-hygiene checks in every gate, no em dashes or semicolons in new prose, comments explain the durable why only |
<!-- /ANCHOR:risks -->

---

## RELATED DOCUMENTS

- **Phase children**: See sub-folders `[0-9][0-9][0-9]-*/` for per-phase `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`
- **Parent Spec**: See `../spec.md` and its phase map row
- **Identifier inventory**: `identifier-inventory.json`
- **Compatibility map**: `compatibility-map.tsv`
- **Operator amendments**: `/Users/michelkerkmeester/muesli-recovery/lanes/design-briefs/amendments.md` sections A2 to A6 and the A7 addendum
- **Advisor inventory**: `/Users/michelkerkmeester/muesli-recovery/builds/astra-planner/answer-1.md` sections Retire the maintenance layer, Identity inventory, First launch and rollback and What 113/scripts/verify.sh can currently miss
- **Loop contract**: `../113-loop-finish-all-open-and/scripts/verify.sh` cases `plan-116`, `build-116` and `land-116`
- **Graph Metadata**: See `graph-metadata.json` for the eight child pointers
