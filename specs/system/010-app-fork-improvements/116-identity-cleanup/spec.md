---
title: "Feature Specification: Identity cleanup"
description: "The identity cleanup of Skilled Transcriber, widened by amendment A9: eleven sequential Level 2 child phases that relocate the fork layer and checkers, rename every tracked path, file, module and Swift identifier off the inherited muesli and fork names, fold ai-elements-swift into our design system, move the input method into the native sources, rename the local code skill and root agent skill, migrate every on-disk identifier and former compatibility value with a tested first-launch migration and rollback, mirror every upstream download in the operator's GitHub releases with pinned SHA-256 checksums, scrub every mention from specs, docs, notices, licences and tests, and plan the public history rewrite so both zero-hit commands return nothing over the whole tree."
trigger_phrases:
  - "identity cleanup"
  - "identity cleanup phase parent"
  - "drop fork naming"
  - "drop muesli prefix"
  - "identity migration"
  - "first launch migration"
  - "own download mirror"
  - "specs and docs scrub"
  - "history rewrite plan"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup"
    last_updated_at: "2026-12-20T07:30:00Z"
    last_updated_by: "identity-plan2-parent"
    recent_action: "Widened 116 to eleven children under A9"
    next_safe_action: "Build children 001 to 011 in order after 115"
    blockers: []
    key_files:
      - "spec.md"
      - "identifier-inventory.json"
      - "compatibility-map.tsv"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-plan2-parent"
      parent_session_id: null
    completion_pct: 0
    open_questions:
      - "Each child records its own defaults and open questions in its spec.md"
      - "Child 009 records models that may not be redistributed as an operator question"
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
| **Priority** | P1, operator decisions of 2026-12-19 and 2026-12-20 in amendments A2 to A9 |
| **Status** | Planned: parent authored in the identity lane on 2026-12-19, widened on 2026-12-20 to eleven children and validating, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `identity` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements |
| **Predecessor** | 115-design-review-wave (the design wave lands before 116) |
| **Successor** | None. The meeting overlay follows the identity cleanup per goal decision D15 |
| **Handoff Criteria** | Eleven Level 2 child packets exist and validate with Status `Planned: ...`. Children 001 to 011 build sequentially in number order on the identity lane, each closing on its own tests, two full gate runs, its automated done-check legs and strict validation. At the closing head `git grep -i muesli` and `git ls-files | grep -i muesli` both return no output over the whole tree, `specs/` included. No `app/fork`, no `app/ai-elements-swift`, no old input method folder and no `local-skills/local-skilled-transcriber` remain. Every on-disk identifier and every former compatibility value moves to `com.skilled.transcriber` or its new name with a non-destructive first-launch migration, former cloud sync identifiers are dropped, every upstream download comes from the operator's own release mirror with pinned SHA-256 checksums, notices and licences carry only the MIT copyright line and permission text, and child 011 holds a history rewrite plan for after the closing head with its force-push waiting for a fresh operator yes. `Suite "Identity migration" passed` appears in the `afteridentity` gate log |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Skilled Transcriber still carries the inherited fork's naming everywhere. At head `fb963158`, 1119 tracked paths outside `specs/` contained `muesli` or `fork`, 351 distinct `Muesli` Swift identifiers appeared 12083 times across 299 declared types in 114 files, 96 Swift file basenames started with `muesli-`, 227 `MUESLI_*` environment names and 78 `com.muesli` strings remained, and the app bundle, helper, defaults domain, Keychain service prefix, support folder and database file all used the upstream author's identity. At head `d0eb685a` the wider count is 1130 tracked paths carrying `muesli` over the whole tree, 1104 outside `specs/` and 26 inside three spec folders, and 50578 case-insensitive content occurrences on 34070 lines in 2911 files, 28089 occurrences in 1744 files outside `specs/` and 22489 occurrences in 1167 files inside `specs/`. The archive also keeps a separate local `ai-elements-swift` package whose components duplicate our design system, an input method source folder outside the native sources, a local code skill named `local-skilled-transcriber`, a root agent skill named `sk-muesli-meetings`, a compatibility map whose keep rows preserve old values, and upstream downloads from `assets.muesli.works`, `muesli-hq.github.io` and `Muesli-HQ/muesli` releases. The operator decided on 2026-12-19 to relocate and drop all fork naming, remove the `muesli-` prefix on every file, asset and code name, rename on-disk data with migration, move the input method, fold `ai-elements-swift` into our design system, rename the local code skill and adopt `com.skilled.transcriber` with signing team `PYJLSWYJ2N`. On 2026-12-20 the operator widened the cleanup in amendment A9 to remove the name from the repository completely, bundle ID and `specs/` included, with no exception list.

### Purpose

Plan the identity cleanup as one phase parent with eleven sequential Level 2 child packets. Each child owns one coherent, reviewable change, builds on the previous child's clean tree and closes with its own evidence and done-check. The finished tree drops the fork layer and the inherited name from paths, content, specs, notices, licences and tests, renames every former compatibility value and migrates stored values non-destructively on first launch, points every download at our own mirror in the operator's GitHub repo releases, and carries a plan to rewrite the public history after the closing head. The finished packet passes the loop checks `plan-116`, `build-116` and `land-116` and the two whole-tree zero-hit commands.

> **Phase-parent note:** This spec.md is the ONLY authored document at the parent level. All detailed planning, task breakdowns, checklists and decisions live in the child phase folders listed in the Phase Documentation Map below. This keeps the parent from drifting stale as phases execute and pivot.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Eleven child phase folders under this parent, each a Level 2 packet with Status `Planned: ...`, planned from operator amendments A2 to A9 and the verified identifier inventory at heads `fb963158` and `d0eb685a`:
  - `001-relocate-fork-layer`: move `app/fork/conversion/` to `scripts/checks/`, `app/fork/{features.tsv,settings.json,markers.json}` to `app/maintenance/`, rename `scripts/fork.sh` to `scripts/app.sh`, update path discovery, checkers, cache variables, help, rsync exclusion, stale cache cleanup and every caller, and add the shared package and filter definition.
  - `002-rename-paths-and-files`: rename the package tree, folders, 118 file basenames and assets with a deterministic collision-checked map, using intermediate git moves for case-only changes and updating every path reference.
  - `003-rename-code-identifiers`: rename every Swift type, module, target, product, test suite, environment variable and code identifier off `Muesli` and `muesli`, including 351 identifiers, 299 declared types, 11 module and product names, 17 test filter suites and 227 `MUESLI_*` names.
  - `004-fold-ai-elements`: replace every `ai-elements-swift` call site with our own design-system component, rebuild only the pieces our system lacks (markdown renderer, icon set and shimmer) as design-system atoms, molecules and organisms on our tokens, delete the unused components and the separate package and test target, port its kept tests into `transcriber-tests`, and keep the Vercel Apache-2.0 and Phosphor MIT notices.
  - `005-move-input-method`: move `main.m`, `CotypistController.m` and `README.md` from `app/cotypist-input-method/` to `app/native/sources/cotypist-input-method/`, update the clang build step, convention checker exclusion, README, architecture, two typing suggestion catalog entries, local skill graph metadata and history reference.
  - `006-rename-local-code-skill`: rename `local-skills/local-skilled-transcriber` to `local-skills/sk-code-skilled-transcriber`, rename the root agent skill `sk-muesli-meetings` to `sk-skilled-transcriber`, update referencing files, add the changelog entry and re-run the advisor-route playbook scenario.
  - `007-identity-migration`: rename every on-disk and packaging identifier to `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db`, the `Skilled Transcriber` support folder and the new helper, add the gated core bootstrap with an OS lock and atomic journal, stage a non-destructive copy with SQLite backup API, migrate defaults, Keychain ACLs, models, caches and temporary scratch, migrate every former compatibility value stored on disk (menu icon, template and export formats, skill and tool ids, trace and citation values, cleanup model ids, the Codex OAuth originator after the recorded freedom check, and URL scheme registration), drop the cloud sync identifiers, verify readback, provide rollback, and add `IdentityMigrationTests` with `Suite "Identity migration"` to `TEST_FILTERS` and the gate.
  - `008-docs-and-catalogs`: add the root and app catalog cross-links, update app catalogs and playbook source anchors, root docs, references, architecture, changelog and the active notice paths for children 001 to 007, fix the stale Lucide notice, port stale active done-checks and checkers, retire the old published compatibility map and run the intermediate path, content, compiled plist and verification sweep before handing to 009.
  - `009-own-download-mirror`: inventory every upstream URL and file fetched from `assets.muesli.works`, `muesli-hq.github.io` and `Muesli-HQ` GitHub releases with `rg` and path:line, audit each model's licence for redistribution, plan and prepare our own mirror as release files in `github.com/MichelKerkmeester/skilled_meeting_transcriber-app` with manifests carrying pinned SHA-256 checksums, point code at the mirror, add the test that no upstream host remains, and mark the release file upload as an operator step that waits for a yes.
  - `010-specs-and-docs-scrub`: rename the spec folders and files whose paths carry the name, rewrite every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks and tests, reduce the inherited attribution in `NOTICE`, `THIRD-PARTY-NOTICES` and both `LICENSE` files to the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full permission text with no project name and no `Muesli-HQ` link, keep every other third-party notice intact, rewrite the local working folder names that spec docs cite, and close with a done-check running both whole-tree zero-hit commands.
  - `011-history-rewrite-plan`: a plan, not an execution, for rewriting the public repository's full history after the loop's final head with `git filter-repo`, naming the replacement rules, the backup bundle and rollback tag, the remap of every pinned commit hash inside the tree and in the parent AI Systems repository, the re-minting of `Commit-Id` trailers, and the force-push as an operator step that waits for a fresh yes, with rewriting the AI Systems repository's own history recorded as a separate operator question.
- Operator decisions A2 to A9 as binding requirements in the children.
- The legacy rename map at `compatibility-map.tsv` in this packet. Every keep row is retired. Each row records item, old value, new value, where stored, migration step and test, and drives 007 for on-disk values and 009 for upstream downloads. No published compatibility map of old values ships in `app/`.
- The loop checks `plan-116`, `build-116` and `land-116` in `../113-loop-finish-all-open-and/scripts/verify.sh`, including `plan-116` requiring `plan.md` and `tasks.md` in this parent folder, `build-116` checking the four old paths at the closing head, and `land-116` checking the tracked path scan outside specs, the moved input method, the renamed skill, notices, no `ai-elements-swift` code references and `Suite "Identity migration" passed`. The whole-tree zero-hit rule of A9 is enforced by the 010 done-check and the parent handoff criteria. The orchestrator may widen `land-116` to the whole tree at landing, and no child edits the 113 contract.
- The verification gaps named in the advisor answer: NUL-safe tracked path and symlink scans, case-insensitive content checks over the whole tree, compiled plist and resource checks, relocation parity, the signed migration matrix, installer rollback, individual test-result checks, the 119 checker tests, and the process evidence in acceptance.
- A verified inventory ledger at `identifier-inventory.json` with every advisor identifier checked against the code by `rg` at head `fb963158`, plus the A9 recount at head `d0eb685a`: 1130 tracked paths carrying the name over the whole tree, 50578 content occurrences in 2911 files, 9 upstream model manifest URLs holding 166 files and 4843962785 bytes, 27 appcast DMG URLs, and the named non-redistributable or unconfirmed models recorded in child 009.

### Out of Scope
- Writing any app code or editing any tracked app file in this planning run. The planning run writes only the `116-identity-cleanup/` folder and the `../spec.md` registration line.
- Building, installing, uploading, pushing or rendering in this planning run.
- Re-enabling cloud features, iCloud sync or Time Turner. Cloud stays disabled, local-only packaging stays the default and the former cloud sync identifiers are dropped rather than migrated or renamed.
- Rewriting a user's dictionary words, transcripts or custom prompts. Stored enum and settings values, export format headers in copied files and equivalent owned metadata migrate. Original user content and old originals stay intact.
- Executing the history rewrite. Child 011 produces the plan only. The rewrite runs after 116 closes and after the operator's fresh yes. Rewriting the parent AI Systems repository's own history is a separate operator question and not part of the plan.
- Editing the 113 loop verify contract. Whole-tree zero-hit evidence lives in child 010 and the parent handoff criteria until the orchestrator decides to widen `land-116`.
- Changing the documented facts of packets 001 to 115. Child 010 rewrites their mentions of old names to the new names without changing what happened, and keeps the 113 contract and historical gate receipts as they are outside the name scrub.

### Files to Change

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| `specs/system/010-app-fork-improvements/116-identity-cleanup/spec.md` | Create | Parent | Lean but complete phase parent spec with map, cross-cutting requirements, identity decisions and inventory totals widened to A9 |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/plan.md` | Create | Parent | Parent implementation plan and eleven-child build order |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/tasks.md` | Create | Parent | Parent task list, build children in order and final land checks |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/description.json` | Create | Parent | Parent identity, keywords and phase level |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/graph-metadata.json` | Create | Parent | Parent graph metadata with all eleven child ids |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/identifier-inventory.json` | Create | Parent | Verified identifier inventory, totals and A9 recount |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/compatibility-map.tsv` | Create | Parent | Retired keep rows replaced by the legacy rename map with old value, new value, where stored, migration step and test |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/001-relocate-fork-layer/` through `011-history-rewrite-plan/` | Create | Children | Eleven Level 2 planned packets with spec, plan, tasks, acceptance criteria, checklist, metadata and done-check |
| `specs/system/010-app-fork-improvements/spec.md` | Modify | Parent | Register the widened 116 row in the parent phase map |
| `specs/system/010-app-fork-improvements/graph-metadata.json` | Modify | Parent | Add 116 to the parent children list |
| `app/fork/`, `scripts/fork.sh`, `scripts/checks/`, `app/maintenance/`, `app/muesli-native/` to `app/native/`, `app/muesli-xcode/` to `app/xcode/`, `app/ai-elements-swift/`, `app/cotypist-input-method/`, `local-skills/` | Move/Modify/Delete | 001 to 007 | App tree changes executed by the build lane per the child plans |
| `app/design-system/`, `app/assets/`, `app/scripts/`, `references/`, `README.md`, `ROUTER.md`, `AGENTS.md`, `THIRD-PARTY-NOTICES`, `NOTICE`, `app/NOTICE`, `app/ARCHITECTURE.md`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `feature-catalog/`, `manual-testing-playbook/`, `.github/`, `specs/` | Modify | 001 to 010 | Docs, design-system, assets, scripts, notices, catalogs and specs updated by the children |
| Upstream download mirror release files in `github.com/MichelKerkmeester/skilled_meeting_transcriber-app` | Create on operator yes | 009 | Mirror manifests and model files as release assets with pinned SHA-256 checksums, upload waiting for the operator's fresh yes |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions and continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | `001-relocate-fork-layer/` | Retire `app/fork/`, move the four checkers and their 119 unit tests to `scripts/checks/`, move the three data files to `app/maintenance/`, rename `scripts/fork.sh` to `scripts/app.sh`, update all 65 referencing files, cache roots and stale cleanup, and share the package and filter definition with a non-empty filter and missing-suite guard | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 2 | `002-rename-paths-and-files/` | Apply a deterministic collision-checked rename over the frozen tree: 9 directory names, 118 file basenames, 96 Swift muesli-prefixed files, assets, entitlements, the design-system HTML and the SPM cache script, with intermediate git moves and all path references updated | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 3 | `003-rename-code-identifiers/` | Rename 351 `Muesli` identifiers across 114 files, 299 declared types, 11 module, package and product names, 17 test filter suites, 23 lowercase `muesli_` identifiers and 227 `MUESLI_*` environment names with a collision-checked Swift symbol map and updated catalog anchors | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 4 | `004-fold-ai-elements/` | Replace 22 `AIElementsSwift` importers with our own design-system components, rebuild only the markdown renderer, icons, shimmer, disclosure and activity row and response as atoms, molecules and organisms on our tokens, delete the unused components and the package, port the kept tests, and retain the Vercel Apache-2.0 and Phosphor MIT notices | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 5 | `005-move-input-method/` | Move `main.m`, `CotypistController.m` and `README.md` to `app/native/sources/cotypist-input-method/`, update the clang build step and helper wiring, the convention checker exclusion, docs, two catalog entries, local skill metadata and history reference, and prove the helper builds | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 6 | `006-rename-local-code-skill/` | Rename `local-skills/local-skilled-transcriber` to `local-skills/sk-code-skilled-transcriber`, set `name: sk-code-skilled-transcriber` in `SKILL.md` and `graph-metadata.json`, rename the root agent skill `sk-muesli-meetings` to `sk-skilled-transcriber`, update referencing files, add the changelog entry and re-run the advisor-route playbook scenario | Planned: child planned in the identity lane on 2026-12-19, build not started |
| 7 | `007-identity-migration/` | Move every on-disk identifier to `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db` and the `Skilled Transcriber` support folder, gate first launch on a locked journaled bootstrap, copy user data, defaults, Keychain credentials, models and scratch non-destructively, migrate every former compatibility value stored on disk including templates, exports, skill and tool ids, traces, citations, cleanup model ids and URL schemes, record the free-to-change Codex OAuth originator finding and rename it, drop the cloud sync identifiers, verify readback, keep rollback, register `IdentityMigrationTests` and add `Suite "Identity migration"` to the gate | Planned: child planned in the identity lane on 2026-12-19, widened on 2026-12-20, build not started |
| 8 | `008-docs-and-catalogs/` | Add the four catalog cross-links, update 358 docs, 280 catalog entries and 280 playbook scenarios, root docs, references, architecture, changelog and active notice paths for 001 to 007, fix the Lucide notice, port stale active checks, retire the old published compatibility map and run the intermediate path, content, plist and process sweep before handing to 009 | Planned: child planned in the identity lane on 2026-12-19, amended on 2026-12-20, build not started |
| 9 | `009-own-download-mirror/` | Inventory every URL and file fetched from `assets.muesli.works`, `muesli-hq.github.io` and `Muesli-HQ` GitHub releases with `rg` and path:line, audit redistribution licences and name blocked models, plan our own mirror as release files in `github.com/MichelKerkmeester/skilled_meeting_transcriber-app` with pinned SHA-256 checksum manifests, point code at the mirror, add the no-upstream-host test and mark upload as an operator step waiting for a yes | Planned: child planned in the identity lane on 2026-12-20, build not started |
| 10 | `010-specs-and-docs-scrub/` | Rename the three spec folders and 26 tracked spec paths carrying the name, rewrite every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks and tests, reduce the inherited attribution in `NOTICE`, `THIRD-PARTY-NOTICES` and both `LICENSE` files to the MIT copyright line with the full permission text and no project name or `Muesli-HQ` link, keep every other third-party notice intact, scrub local working folder names and close with both whole-tree zero-hit commands | Planned: child planned in the identity lane on 2026-12-20, build not started |
| 11 | `011-history-rewrite-plan/` | Produce the plan for rewriting the public repository's full history after the final head with `git filter-repo`, replacement rules, backup bundle and rollback tag, pinned commit hash remap inside the tree and in the parent AI Systems repository, `Commit-Id` trailer re-minting, and the force-push as an operator step waiting for a fresh yes, without executing any of it | Planned: child planned in the identity lane on 2026-12-20, build not started |

### Phase Transition Rules

- Children build sequentially 001 to 011 in number order. Each child starts from the clean, committed tree of the previous child, passes `validate.sh` with `--strict --no-recursive`, its own tests and `scripts/done-check.sh` before the next starts. No parallel child writes the same files.
- Parse 001 first because it moves the checkers and build wrapper. Parse 002 before 003 so files and folders no longer carry old tokens before symbol rename. Parse 003 before 004, 005 and 006 so their call sites and docs use the new module names. Parse 007 after 001 to 006 because every new identifier must be in place before migration runs. Parse 008 after 007 because it updates docs, catalogs, notices and checks for the new names. Parse 009 after 008 because it redirects every remaining upstream download and touch the release scripts and catalog. Parse 010 after 009 because it scrubs every remaining mention across specs, docs, notices, licence files, catalogs, playbooks and tests, including this packet's own planning docs and the legacy rename map. Parse 011 last because it plans the history rewrite over the zero-hit final head of 010.
- Each child MUST pass `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh <child-folder> --strict --no-recursive` independently. The parent passes with `--no-recursive` too. The child `scripts/done-check.sh` prints no automated FAIL, only operator manual and installed-app rows stay open.
- Each child gets two full gate runs with equal counts at or above the recorded baseline, the app build `ok` line, and `scripts/app.sh` once child 001 lands it, with no stale cache merge.
- Parent spec tracks aggregate progress via this map. Use `/speckit:resume specs/system/010-app-fork-improvements/116-identity-cleanup/<NNN-child>/` to resume a child.
- Loop contract: `../113-loop-finish-all-open-and/scripts/verify.sh plan-116` requires this folder's `plan.md` and `tasks.md` and strict pass. `build-116` requires no `app/fork`, `app/ai-elements-swift`, `app/cotypist-input-method` or `local-skills/local-skilled-transcriber` at the lane summary head. `land-116` requires no tracked path outside `specs/` matching `muesli` or `fork` case-insensitively, `app/*/sources/cotypist-input-method/CotypistController.m`, `name: sk-code-skilled-transcriber`, no old skill name outside specs and changelogs, no `ai-elements-swift` or `import AIElementsSwift` in app Swift or `Package.swift`, `Vercel` and `phosphor` in `THIRD-PARTY-NOTICES`, and `Suite "Identity migration" passed` in the `afteridentity` gate log. Amendment A9 adds the wider closing rule that `git grep -i muesli` and `git ls-files | grep -i muesli` both return nothing over the whole tree, `specs/` included. Child 010 proves it in its done-check and the orchestrator may widen `land-116` at landing.

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| Parent plan | 001-relocate-fork-layer | Parent and all eleven child folders exist, pass strict validation and record the verified inventory and legacy rename map | `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/116-identity-cleanup --strict --no-recursive` prints `RESULT: PASSED` and each child prints it |
| 001-relocate-fork-layer | 002-rename-paths-and-files | `app/fork` is gone, checkers and tests live at `scripts/checks`, data lives at `app/maintenance`, `scripts/app.sh` is the build wrapper, all callers and the shared package-filter definition point at the new paths and the four checker suites pass | `scripts/done-check.sh` has no automated FAIL, `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes all 119 tests, and `rg` finds no stale active `scripts/fork.sh` or `app/fork` reference outside the rename map and historical records |
| 002-rename-paths-and-files | 003-rename-code-identifiers | The directory, file and asset rename map is applied with parity, 0 tracked paths outside `specs/` contain `muesli` or `fork`, no collision exists after case and Unicode normalization, and path references in code, manifests, scripts, docs and catalogs resolve | `git ls-files | grep -v '^specs/' | grep -iE 'muesli|fork' | wc -l` prints 0, relocation parity passes, and the four checkers hold their baselines |
| 003-rename-code-identifiers | 004-fold-ai-elements | All `Muesli` Swift identifiers, modules, products, test suites, lowercase identifiers and `MUESLI_*` names are renamed with a reviewed collision map, `Package.swift`, `project.yml`, test filters and docs compile and pass | The package builds, the renamed suites pass in both gates and `rg` finds no old Swift identifier or `MUESLI_*` outside the reviewed map and historical records |
| 004-fold-ai-elements | 005-move-input-method | `app/ai-elements-swift` is gone, no app Swift file or `Package.swift` references `AIElementsSwift` or `ai-elements-swift`, the markdown renderer, icon set, shimmer, disclosure, activity row and response live in the design system with folders, gallery renders and manifest entries, kept tests pass inside the native test target and Vercel and Phosphor notices are retained | `rg` returns no import, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, the ported suites and `scripts/check_licenses.sh` pass |
| 005-move-input-method | 006-rename-local-code-skill | The three input method files live at `app/native/sources/cotypist-input-method/`, `app/cotypist-input-method` is gone, the clang build step and helper wiring use the moved paths, docs and catalog entries point there and the staged app bundles the helper | Build prints its `ok` line with the helper present, `test_packaged_cli.sh` and the catalog anchor check pass |
| 006-rename-local-code-skill | 007-identity-migration | `local-skills/sk-code-skilled-transcriber` exists, `SKILL.md` carries `name: sk-code-skilled-transcriber`, the root agent skill is `sk-skilled-transcriber`, `graph-metadata.json` matches, referencing files are updated, old skill name is absent outside specs and changelogs, changelog entry exists and the advisor-route playbook scenario passed | `git grep` scan, graph metadata check, changelog file and recorded playbook result |
| 007-identity-migration | 008-docs-and-catalogs | All new bundle, helper, defaults, Keychain and data identifiers are in place, every former compatibility value stored on disk is migrated (menu icon, template and export formats, skill and tool ids, trace and citation values, cleanup model ids, URL scheme registration), the Codex OAuth originator finding is recorded and renamed, cloud sync identifiers are dropped, `IdentityMigrationTests` with `@Suite("Identity migration")` is in `TEST_FILTERS` and passes in the gate, migration matrix and rollback pass on disposable signed fixtures and no original data was mutated | `Suite "Identity migration" passed` in the gate log, test result lines for each required case, done-check migration legs pass |
| 008-docs-and-catalogs | 009-own-download-mirror | Root and app catalogs carry the four cross-links, 358 docs, 280 catalog entries and 280 playbook scenarios use new names and anchors for 001 to 007, active notice paths and `check_licenses.sh` pass, the old published compatibility map is retired, active stale checks are ported, and the intermediate path, content, plist and process sweep passes | Each child `scripts/done-check.sh` has no automated FAIL, `Suite "Identity migration" passed` is in both gate logs, strict validation prints `RESULT: PASSED`, and the 009 handoff notes the remaining upstream fetches to redirect |
| 009-own-download-mirror | 010-specs-and-docs-scrub | The download inventory with size, checksum source, licence and redistribution verdict exists for every URL and file fetched from the three named upstream hosts, the licence audit names every model that may not be redistributed, the mirror release file set is staged in scratch with new manifests carrying pinned SHA-256 checksums, code and tests point at the operator repo mirror and no upstream host remains, and the upload is recorded as an operator step waiting for a fresh yes | `rg` upstream host scan returns no hit in app sources, scripts and tests, mirror checksum verification and mirror manifest tests pass, `ModelDownloadCoordinatorTests` passes and the staged mirror file count and bytes match the inventory |
| 010-specs-and-docs-scrub | 011-history-rewrite-plan | The three spec folders and 26 tracked spec paths are renamed and validate, every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks and tests is rewritten, the inherited attribution is reduced to the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full permission text without project name or `Muesli-HQ` link while every other third-party notice stays intact, local working folder names are scrubbed, and both `git grep -i muesli` and `git ls-files | grep -i muesli` return nothing over the whole tree | Child 010 `scripts/done-check.sh` passes both zero-hit legs, licence and notice checks pass, 119 checker tests and both gates pass with `Suite "Identity migration" passed` |
| 011-history-rewrite-plan | Done | The history rewrite plan names `git filter-repo`, the replacement rules, the backup bundle and rollback tag, the remap of every pinned commit hash inside the tree and in the parent AI Systems repository, the `Commit-Id` trailer re-minting, the force-push as an operator step waiting for a fresh yes, and the AI Systems own-history question as separate, with no rewrite executed | Child 011 `scripts/done-check.sh` passes and the plan files contain every required section, no history in the lane or remote is rewritten |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPERATOR DECISIONS AND DEFAULTS

### Operator decisions recorded (binding, not defaults)

1. 2026-12-19, A2: relocate and drop all fork naming, get rid of the `muesli-` prefix on every file, asset and code name, and for on-disk data rename with migration. Lanes keep using `scripts/fork.sh` and the current names until 116 lands.
2. 2026-12-19, A3: move `app/cotypist-input-method` into the native sources at `app/muesli-native/sources/cotypist-input-method/`, compiled by clang, with build script, checker exclusion and docs updated.
3. 2026-12-19, A4: fold `app/ai-elements-swift` into our own design system. Replace, do not port, every call site with our components or 115-planned ones. Rebuild only the markdown renderer, icon set, shimmer, disclosure, activity row and response as our components on our tokens. Delete unused components and the package, port kept tests and keep the Vercel Apache-2.0 and Phosphor MIT notices.
4. 2026-12-19, A5: rename `local-skills/local-skilled-transcriber` to `local-skills/sk-code-skilled-transcriber`, update all references, add the changelog entry and re-run the advisor-route playbook scenario.
5. 2026-12-19, A6: reverse-DNS prefix `com.skilled.transcriber` for app, channels, helper, defaults domain and Keychain service prefix. Signing stays on team `PYJLSWYJ2N`, which becomes the build default. Existing data is copied non-destructively from the confirmed current production profile, never merged, and migration stops on ambiguity.
6. 2026-12-20: rename the root agent skill `sk-muesli-meetings` to `sk-skilled-transcriber` in child 006, together with its router, catalog, playbook, runtime skill links and the parent `AI Systems/AGENTS.md` entry. It is no longer a compatibility value.
7. 2026-12-20, A9: remove the name from the repository completely, bundle ID included. Finish rule: `git grep -i muesli` and `git ls-files | grep -i muesli` both return nothing at the final head, `specs/`, changelogs, notices, licence files, tests and fixtures included. No exception list.
8. 2026-12-20, A9 credit: keep the MIT copyright line `Copyright (c) 2026 Pranav Hari` and the full permission text, without naming the upstream project and without the `Muesli-HQ` repo link. Keep every other third-party notice intact.
9. 2026-12-20, A9 values: every former compatibility value is renamed, including URL schemes, stored enum and settings values, template and export formats, skill ids, tool names, trace names, citation links, catalog versions, model IDs and queue labels. Stored values on disk migrate in the first-launch migration. Cloud sync identifiers are dropped because cloud stays disabled. The Codex OAuth originator is renamed only after a code check records whether it is free to change, and the check is recorded with path:line in child 007.
10. 2026-12-20, A9 downloads: every manifest and file the app fetches from upstream hosts (`assets.muesli.works`, `muesli-hq.github.io`, `Muesli-HQ` release files) moves to our own mirror in the operator's GitHub repo releases, with pinned checksums. Check each model's licence allows redistribution before mirroring it and name any that does not. Uploading release files is an outward publish and waits for the operator's yes at build time.
11. 2026-12-20, A9 local folders: local working folders named after the old name (`~/muesli-recovery`, cache and support folders) are renamed at the end by the orchestrator so spec docs do not cite them.
12. 2026-12-20, A9 history: after the final head, rewrite the public repo's whole history so no commit path, content or message carries the name, remap every pinned hash, keep a backup bundle and rollback tag, then force-push only on the operator's fresh yes. Whether the AI Systems repo mirror history is rewritten too is asked separately.

### Defaults taken pending the operator

1. Children build sequentially 001 to 011, not in parallel. Each starts from the previous child's clean commit so a full-tree rename is never merged stale.
2. Naming targets from A2 to A6 and A9: package tree `app/native/`, module paths `sources/native-app/`, `sources/native-app-shell/`, `sources/transcriber-core/`, `sources/transcriber-cli/`, `sources/transcriber-llm/`, tests `tests/transcriber-tests/`, Xcode spec `app/xcode/`, build wrapper `scripts/app.sh`, checkers `scripts/checks/`, data `app/maintenance/`, modules `TranscriberCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `TranscriberLLM`, `TranscriberTests`, executable `Transcriber`, CLI `transcriber-cli`, environment prefix `TRANSCRIBER_`, database `transcriber.db`, support folder `Skilled Transcriber`, reverse-DNS `com.skilled.transcriber`, root skill `sk-skilled-transcriber`.
3. Swift symbol map default is `Muesli<Name>` to `Transcriber<Name>`, dropping the prefix where the bare name is collision-free after case and Unicode normalization. Every identifier is recorded in a reviewed map before the rename commit. No name is chosen by guessing.
4. New values for former compatibility values follow the legacy rename map in `compatibility-map.tsv`: menu icon `transcriber`, template format `transcriber-templates`, export defaults `transcriber-templates.json` and `transcriber-dictionary.json`, skill id `transcriber-history`, catalog version `transcriber-cua-tools-v1`, tool names `inspect_transcriber_setting`, `set_transcriber_setting`, `configure_transcriber_setting`, trace kind `transcriber_settings`, citation scheme `transcriber-citation`, cleanup model id `transcriber-cleanup-v2-gemma-v12`, OAuth originator `skilled-transcriber`, manifest format `transcriber-model-manifest-v1`, schemes `transcriber://` and `transcriberdev://`. The operator may change any new value before build and the map is the single place to record it.
5. Stored legacy values are matched through one encoded legacy identity table so no tracked source line spells the old token at the final head. The table decodes at runtime, is used only by migration readers and tests and is removed when migration support is retired.
6. Existing on-disk data is copied non-destructively from the confirmed current production profile, never merged, and the migration stops on ambiguity. The old tree, old domain and old vault remain intact through acceptance.
7. Signing stays on team `PYJLSWYJ2N`, which becomes the build default in place of the upstream author's Developer ID and dev identity strings. No signing team change is made.
8. No tracked path or file content may keep the old name anywhere after 116, with no exception list. The licence credit is reduced to the MIT copyright line plus permission text. Implementation default for the root `LICENSE`: it is the project's own Apache-2.0 text and carries no old name, so it stays unchanged while `app/LICENSE`, `NOTICE` and `THIRD-PARTY-NOTICES` carry the reduced MIT credit. The operator may direct a different treatment before build.
9. Each folder commit on branch `identity` carries a body and its `Spec: system/010-app-fork-improvements/116-identity-cleanup...` trailer. No push, no install, no upload and no `--no-verify` in the planning run.
10. All child tasks, checklist rows and acceptance criteria start open. Operator manual, VoiceOver and installed-app checks stay the operator's. Build children run in their lane with the shared build slot and never install until the operator accepts.
11. Proposed local working folder replacements for the orchestrator rename: `~/muesli-recovery` to `~/transcriber-recovery`, `~/Developer/muesli` to `~/Developer/transcriber`, `~/Developer/muesli-build` to `~/Developer/transcriber-build`, support and cache folders to the new names in `compatibility-map.tsv`. The orchestrator confirms the exact replacements before child 010 runs.
12. Child 009 never uploads. It stages the mirror release files and prints the upload command. The operator's fresh yes is required before any release file or tag is published.

Open questions for the operator: one from child 009, which models whose licence does not clearly allow redistribution must move, be dropped or stay where they are. Everything else is decided or defaulted above.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:requirements -->
## 5. CROSS-CUTTING REQUIREMENTS

These requirements bind the parent and every child they touch. Each child copies the rules that touch it into its own `spec.md` and its acceptance rows.

| ID | Requirement | Applies to |
|----|-------------|------------|
| CC-1 | Freeze a clean signed pre-116 reference and fixtures before the first rename. Keep originals and old paths intact until acceptance. Never mark a destination complete before readback. | 002, 003, 007 |
| CC-2 | One owner applies a deterministic, collision-checked rename over the frozen tree, recording the old and new path or symbol for every row and proving old set to new set parity. Check collisions after Unicode NFC normalization and case folding, including unprefixed files and Swift symbols. Use intermediate `git mv` commits for case-only changes. | 002, 003 |
| CC-3 | At the 116 closing head `git grep -i muesli` and `git ls-files | grep -i muesli` both return no output over the whole tree, `specs/`, changelogs, notices, licence files, tests and fixtures included, with no exception list. No tracked path or content keeps the old name. The licence credit is reduced to the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full permission text with no project name and no `Muesli-HQ` link. | 001 to 011 |
| CC-4 | Keep every third-party notice intact, including Vercel AI Elements Apache-2.0, Phosphor MIT, FluidAudio, SwiftTerm, package pins and model terms. Reduce only the inherited project attribution in `NOTICE`, `THIRD-PARTY-NOTICES`, `app/LICENSE` and related licence text to the MIT copyright line plus the full permission text, with no project name and no `Muesli-HQ` link. The project's own Apache-2.0 `LICENSE` carries no old name and stays unchanged unless the operator directs otherwise. | 004, 008, 010 |
| CC-5 | Every former compatibility value is renamed per `compatibility-map.tsv`, which is a rename map with old value, new value, where stored, migration step and test. No keep rows remain. Remote downloads move to our own mirror in the operator's GitHub repo releases with manifests carrying pinned SHA-256 checksums. Cloud sync identifiers are dropped. | 007, 008, 009, 010 |
| CC-6 | New writes use new identifiers. Old reads live only in one encoded legacy identity table inside the migration module, its decoders, tests and fixtures that reconstruct old values from encoded bytes. Never rewrite a user's dictionary words, transcripts or custom prompts. Stored enum and settings values, export formats, skill and tool ids, trace and citation values, model ids and URL scheme registrations migrate in the first-launch migration. Old originals stay intact. | 007, 009, 010 |
| CC-7 | Cloud stays disabled. Local packaging uses the renamed local-only entitlements, never the cloud entitlement. The former cloud sync identifiers (`iCloud.com.mueslihq.muesli`, `MuesliSyncZone`, `MuesliTextRecord`, `MuesliBridgeDevice`, `muesli-text-records-sync-zone-v1`, `muesli-cksyncengine-private-v1` and the `muesli.icloud.*`, `muesli.sync.bridge.*` and `cksyncengine.private.*` defaults keys) are dropped, not migrated and not renamed into a replacement container or zone. | 007, 008, 010 |
| CC-8 | First launch runs the identity bootstrap before the controller, store, defaults consumers, telemetry, recovery cleanup or auth initialize. Serialize via a per-user, per-channel OS lock outside both roots. Gate CLI-first, intent, helper and login launches or return an actionable "launch app first" without creating data. Journal is private, versioned and atomic and holds no secrets. | 007 |
| CC-9 | Existing data is copied non-destructively from the confirmed current production profile, never merged. Distinguish clean install, legacy-only, partial retry, completed and two independently populated stores. Never silently merge or overwrite divergent stores. Reject unsafe links and foreign ownership. | 007 |
| CC-10 | The Keychain migration follows TN3137 and TN3127: new vault uses trusted app and bundled CLI paths, `WhenUnlockedThisDeviceOnly`, no synchronizing and no explicit access group. Changing signed identity can break old ACLs even on the same team. Never weaken ACLs, export plaintext or treat denied or locked access as absent. | 007 |
| CC-11 | Every naming change updates code, tests, scripts, manifests, `Package.swift`, `project.yml`, CI workflows, checker exclusions, catalog anchors, playbook scenarios, READMEs, architecture and notices in the same child. Catalog anchors, playbook scenarios, convention violations, README images and check sets stay at or below the baseline recorded before the first edit. | 001 to 010 |
| CC-12 | Every child runs two full gate runs with zero failures and equal counts at or above the recorded baseline, prints the build `ok` line, passes `scripts/done-check.sh` with no automated FAIL and strict validation with `RESULT: PASSED`. Register `IdentityMigrationTests` in `TEST_FILTERS` and verify individual test result lines. | 001 to 011 |
| CC-13 | Code, comments and docs follow `sk-code` and the local `sk-code-skilled-transcriber` style. Comments explain the durable why only and never name a packet, task, requirement or acceptance id. No em dash and no semicolon in prose, docs, notes or copy. Fixtures use invented names only. | 001 to 011 |
| CC-14 | Verify gaps named by the advisor are closed: NUL-safe tracked path and symlink scans, case-insensitive whole-tree content checks, compiled plist and resource checks, relocation parity, signed migration matrix, installer rollback, individual test IDs and the 119 checker tests. Acceptance records the scope notes and process evidence with commands, exit status and excerpts. | 004, 007, 008, 010 |
| CC-15 | Loop contract: `113/scripts/verify.sh plan-116` requires this folder's `plan.md` and `tasks.md`. `build-116` requires the four old paths gone. `land-116` requires the path scan outside specs, moved input method, renamed skill, notices, no AI Elements code reference and `Suite "Identity migration" passed` in the `afteridentity` gate log. The A9 whole-tree rule is proved by child 010's done-check. Never weaken or bypass the loop checks and never edit the 113 contract in this packet. | 001 to 011 |
| CC-16 | Scope lock per child: a child writes its own folder and the app paths its plan names. A child never edits another child packet, the parent phase map, the parent description or graph metadata, or pushes, uploads or installs. The parent owner updates the map status after a child closes. | 001 to 011 |
| CC-17 | Update active checkers and done-checks in specs that name renamed paths or suites to the new names without changing intent. Keep historical gate receipts untouched. Exercise the checker tests and the ported AI Elements suites explicitly, because the external gate only runs filtered native tests. | 004, 008, 010 |
| CC-18 | The download mirror lives as release files in `github.com/MichelKerkmeester/skilled_meeting_transcriber-app`. Manifests carry pinned SHA-256 checksums for every file. Check each model's licence allows redistribution before mirroring it and name any that does not. Uploading release files is an operator step that waits for a fresh yes. Code and tests point at the mirror and a test proves no upstream host remains. | 009 |
| CC-19 | The scrub renames the three spec folders and 26 tracked spec paths carrying the old name, rewrites every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks and tests, covers the local working folder names that spec docs cite, and closes with both whole-tree zero-hit commands. The done-check and migration tests build the old token from fragments or encoded bytes so they do not match themselves. | 010 |
| CC-20 | The history rewrite is planned, not executed. The plan names `git filter-repo`, the replacement rules, a backup bundle and rollback tag, the remap of every pinned commit hash inside the tree and in the parent AI Systems repository, the re-minting of `Commit-Id` trailers, and the force-push as an operator step that waits for a fresh yes. Rewriting the AI Systems repository's own history is a separate operator question. | 011 |
| CC-21 | No tracked source file, test or fixture spells the old token as a readable literal at the final head. Migration readers and tests reconstruct legacy values from the encoded legacy identity table or from fragments. No test is deleted to hide a hit and no file is exempted from the zero-hit scan. | 007, 009, 010 |

### 5.1 Identity decisions recorded

- Reverse-DNS prefix: `com.skilled.transcriber` for the app, channels (`dev`, `dev.a`, `dev.b`, `dev.c`, `canary`, `preprod`), helper (`com.skilled.transcriber.inputmethod.Cotypist`), defaults domain and Keychain service prefix (`com.skilled.transcriber.credentials.<digest>`).
- Support folder and database: `~/Library/Application Support/Skilled Transcriber` and `transcriber.db`. Support directory key `TranscriberSupportDirectoryName`.
- Executable and products: `Transcriber` installed executable, `transcriber-cli` CLI product, modules `TranscriberCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `TranscriberLLM`, test target `TranscriberTests`, Xcode project `TranscriberXcode`.
- Signing default: team `PYJLSWYJ2N`, replacing the upstream identity strings `58W55QJ567` and `59WTZW55XG` and the upstream author name in active build defaults. Attribution text keeps the copyright line only.
- Retired compatibility values: none kept. Every row of the former compatibility map is renamed per `compatibility-map.tsv`. Remote downloads move to the operator repo mirror in child 009. Cloud sync identifiers are dropped.
- Root agent skill: `sk-skilled-transcriber` (operator decision, 2026-12-20).
- Legacy rename map: `compatibility-map.tsv` holds item, old value, new value, where stored, migration step and test for directory-backed values, template and export formats, menu icon, skill id, catalog version, tool names, trace kind, citation scheme, cleanup model ids, OAuth originator, URL schemes, defaults keys, support and cache paths, Keychain services, cloud identifiers to drop, licence text and historical records.
- Codex OAuth originator finding recorded in child 007: `originator` is a descriptive label sent as an auth URL query item at `app/muesli-native/sources/muesli-native-app/chatgpt-auth-manager.swift:170` and an HTTP header at `app/muesli-native/sources/muesli-native-app/chatgpt-responses-client.swift:87`, with the constant at `:46` and the User-Agent at `:88`. It is separate from the OAuth `client_id` constant `app_EMoamEEZ73f0CkXaXp7hrann` at `chatgpt-auth-manager.swift:38` and is not stored on disk, so it is free to rename to `skilled-transcriber`. Four test assertions at `chatgpt-auth-tests.swift:78`, `chatgpt-codex-transport-tests.swift:58,82` and `:139` follow the code.
- Download mirror: child 009 inventories 9 model manifest URLs on `assets.muesli.works` holding 166 files and 4843962785 bytes, the `muesli-hq.github.io` cleanup catalog and appcast URLs, and the 27 `Muesli-HQ/muesli` release DMG URLs in the stable and preprod appcasts. Our mirror lives as release files in `github.com/MichelKerkmeester/skilled_meeting_transcriber-app` with manifests carrying pinned SHA-256 checksums.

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
| Rename map rows | 39 rows in `compatibility-map.tsv` | Old value, new value, where stored, migration step and test, no keep rows |

### 5.3 A9 recount at head d0eb685a

| Area | Verified total | Command evidence |
|------|----------------|------------------|
| Tracked paths carrying the name | 1130 paths | `git ls-files | grep -ic muesli` prints 1130, 1104 outside `specs/` and 26 inside `specs/` in three folders |
| Content occurrences carrying the name | 50578 occurrences on 34070 lines in 2911 files | `git grep -oi muesli | wc -l` prints 50578, `git grep -i muesli | wc -l` prints 34070, `git grep -il muesli | wc -l` prints 2911 |
| Outside specs | 28089 occurrences on 21321 lines in 1744 files | `git grep -oi muesli -- . ':!specs'` |
| Inside specs | 22489 occurrences on 12749 lines in 1167 files | `git grep -oi muesli -- specs` |
| Spec folders whose paths carry the name | 3 folders, 26 files | `001-muesli-meetings-skill`, `058-muesli-cli-ui-inspection`, `077-sk-code-muesli-local-mode` |
| Upstream model manifests on `assets.muesli.works` | 9 manifest URLs, 166 files, 4843962785 bytes | Three FluidAudio Parakeet manifests (21, 21 and 14 files, CC-BY-4.0) and six WhisperKit manifests (19, 19, 19, 19, 17 and 17 files, MIT) |
| Upstream catalog and update hosts | 4 URLs on `muesli-hq.github.io` | `appcast.xml` 34307 bytes, 12 items. `appcast-preprod.xml` 32000 bytes, 15 items. `models/cleanup-models.json` live 5103 bytes, 3 releases. `models/cleanup-models.json.sig` returned 404 at planning head |
| Upstream release DMG URLs | 27 URLs | 12 stable and 15 preprod enclosures on `github.com/Muesli-HQ/muesli/releases` with sizes 70087020 to 166809678 bytes |
| Muesli-HQ Hugging Face model repos | 21 repos | Referenced by model stores and catalogs, outside the three named hosts, listed with licence verdicts in child 009 |
| Named models that may not be redistributed or are unconfirmed | 7 groups | Google MedASR, Cohere Transcribe conversion, Gemma 4, LFM 2.5, Bodhan, SenseVoice Small and s1-mini, detailed in child 009 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: All eleven children exist, validate strictly and build in order on branch `identity`, each closing on two green gates, its automated done-check and its own proof.
- **SC-002**: At the closing head `git grep -i muesli` and `git ls-files | grep -i muesli` both return no output over the whole tree, `specs/`, changelogs, notices, licence files, tests and fixtures included. `app/fork`, `app/ai-elements-swift`, `app/cotypist-input-method` and `local-skills/local-skilled-transcriber` do not exist.
- **SC-003**: The four checkers and their 119 tests live at `scripts/checks/`, the three data files at `app/maintenance/`, and `scripts/app.sh` replaces `scripts/fork.sh` with the shared package and filter definition and non-empty filter and missing-suite guards.
- **SC-004**: 351 Swift `Muesli` identifiers, 11 module and product names, 17 test filter suites, 227 `MUESLI_*` names, 23 lowercase `muesli_*` identifiers, the root agent skill and the local code skill are renamed with reviewed maps, and no old active identifier remains outside encoded legacy readers.
- **SC-005**: `ai-elements-swift` is gone, no app Swift or `Package.swift` references it, the markdown renderer, icon set, shimmer, disclosure, activity row and response are design-system components with folders, gallery renders and manifest entries, kept tests run in `TranscriberTests`, and Vercel and Phosphor notices are retained.
- **SC-006**: The input method lives at `app/native/sources/cotypist-input-method/`, builds into the staged app helper and is verified by the packaged CLI check. The local code skill is `sk-code-skilled-transcriber` and the root skill is `sk-skilled-transcriber` with its changelog entry and re-run advisor-route scenario.
- **SC-007**: On-disk identifiers are `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db` and the `Skilled Transcriber` support folder. Every former compatibility value stored on disk is migrated non-destructively (menu icon, template and export formats, skill and tool ids, trace and citation values, cleanup model ids and URL scheme registration), the Codex OAuth originator finding is recorded with path:line and renamed, and cloud sync identifiers are dropped. The first-launch bootstrap is locked, journaled, non-destructive and gated before consumers. `IdentityMigrationTests` with `Suite "Identity migration"` passes in the gate, and rollback restores the old signed app against intact old data.
- **SC-008**: Every upstream download comes from our own mirror in `github.com/MichelKerkmeester/skilled_meeting_transcriber-app` releases with manifests carrying pinned SHA-256 checksums, the licence audit names every model that may not be redistributed, no upstream host remains in code, scripts or tests, and the upload waits for the operator's fresh yes.
- **SC-009**: The three spec folders and 26 tracked spec paths are renamed, every mention across `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks and tests is rewritten, the inherited attribution is reduced to `Copyright (c) 2026 Pranav Hari` plus the full permission text with no project name and no `Muesli-HQ` link, every other third-party notice stays intact, and child 010 proves both zero-hit commands.
- **SC-010**: Child 011 holds a history rewrite plan naming `git filter-repo`, replacement rules, backup bundle and rollback tag, pinned commit hash remap inside the tree and in the parent AI Systems repository, `Commit-Id` re-minting and the operator force-push gate, with no rewrite executed. 358 docs, 280 app catalog entries, 280 playbook scenarios, notices, `check_licenses.sh`, the four catalog cross-links, ported active checks, the four 116 loop checks and `Suite "Identity migration" passed` all hold.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 115 design wave lands before 116 | High | Start 116 only after 115 lands. Re-inventory paths, types and call sites at the rename freeze because 115 changes design-system files and adds components |
| Dependency | External runners `land/integ-check.sh` and `q061-work/bin/gate.sh` read `scripts/fork.sh` and `TEST_FILTERS` | High | Child 001 adds a shared package and filter definition, updates callers in lockstep, fails on empty filters and missing suites, and preserves historical receipts |
| Risk | A missed path, symbol or content rename breaks a build, anchor or check | High | Deterministic collision-checked maps with parity proof, NUL-safe scans, case-insensitive whole-tree content checks and the four checkers in every child gate |
| Risk | Changing signed identity breaks old Keychain ACLs even on the same team | High | Follow TN3137 and TN3127, inspect designated requirements and entitlements, test a real old to new signed fixture, offer foreground user-authorized access or reauthentication, never weaken ACLs or treat denied as absent |
| Risk | A migration merges two populated stores or silently starts a blank sync zone | High | Stop on ambiguity, distinguish clean install, legacy-only, partial retry, completed and two populated stores, drop cloud sync identifiers and never create a replacement container |
| Risk | The zero-hit rule collides with migration code and tests that must name old values | High | One encoded legacy identity table inside the migration module, tests and done-checks rebuild the old token from encoded bytes or fragments, no readable old token in tracked files |
| Risk | Removing `ai-elements-swift` regresses markdown, icons, shimmer, disclosure, response or activity rows | High | Replace only what our design system lacks, rebuild on our tokens with component folders, gallery renders, manifest entries and ported tests, keep Vercel and Phosphor notices |
| Risk | Full-tree rename conflict or stale merge | High | Freeze a clean pre-116 reference, build children sequentially from clean commits, never merge stale full-tree branches, and keep relocation, mechanical renames and migration as separate review commits shipped together |
| Risk | A mirrored model licence does not allow redistribution | High | Audit every manifest and model licence before mirroring, name blocked models, upload only cleared files and wait for the operator's fresh yes |
| Risk | A stale upstream host or redirect stays in code, scripts or tests | High | One base URL constant in the mirror module, host scan test over app sources, scripts and tests, and done-check scans for each upstream host |
| Risk | Scrubbing specs and changelogs breaks anchors, validation or historical meaning | High | Rewrite names deterministically with the same maps as code, run repair-derived and strict validation on the renamed and 116 folders, keep facts intact and run all four checkers |
| Risk | The external gate runs only filtered native tests, so removed package tests or checker tests are skipped | Medium | Register ported and new suites in `TEST_FILTERS`, run the 119 checker tests explicitly in `scripts/app.sh` and the done-checks, verify individual test result lines |
| Risk | Prose or comment mentions an ephemeral packet id or uses banned punctuation | Medium | Convention and comment-hygiene checks in every gate, no em dashes or semicolons in new prose, comments explain the durable why only |
| Risk | Rewriting public history destroys pinned commit hashes and breaks the sync loop | Medium | Child 011 plans the backup bundle, rollback tag, old to new hash map, pinned hash remap inside the tree and in the parent AI Systems repository, and an operator force-push gate after the final head |
<!-- /ANCHOR:risks -->

---

## RELATED DOCUMENTS

- **Phase children**: See sub-folders `[0-9][0-9][0-9]-*/` for per-phase `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`
- **Parent Spec**: See `../spec.md` and its phase map row
- **Identifier inventory**: `identifier-inventory.json`
- **Legacy rename map**: `compatibility-map.tsv`
- **Operator amendments**: `/Users/michelkerkmeester/muesli-recovery/lanes/design-briefs/amendments.md` sections A2 to A9
- **Advisor inventory**: `/Users/michelkerkmeester/muesli-recovery/builds/astra-planner/answer-1.md` sections Retire the maintenance layer, Identity inventory, First launch and rollback and What 113/scripts/verify.sh can currently miss
- **Loop contract**: `../113-loop-finish-all-open-and/scripts/verify.sh` cases `plan-116`, `build-116` and `land-116`
- **Graph Metadata**: See `graph-metadata.json` for the eleven child pointers
