---
title: "Feature Specification: Phase 008: docs and catalogs"
description: "Add the four root and app catalog cross-links, update 358 docs, 280 app catalog entries, 280 playbook scenarios, root references, architecture, changelog, licences and notices, publish the reviewed compatibility map, port stale active checks, and run the final path, content, compiled plist, migration and rollback verification sweep."
trigger_phrases:
  - "identity docs and catalogs"
  - "catalog cross links"
  - "identity cleanup verification sweep"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 008: docs and catalogs

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendments A2 to A6 and the advisor docs and verification rules |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `identity-008` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 008 of 008, builds last after 007-identity-migration |
| **Predecessor** | 007-identity-migration |
| **Successor** | None |
| **Handoff Criteria** | All four catalog cross-links resolve, all 358 docs, 280 app catalog entries and 280 playbook scenarios use the new names and anchors, root docs, references, architecture, changelog, notices and `check_licenses.sh` pass, the compatibility map is published at `app/maintenance/identity-compatibility.tsv`, active stale checks are ported without touching historical receipts, the final path, content, compiled plist, migration and rollback sweep passes, all four checkers and `check_set.py` pass, `Suite "Identity migration" passed` is in both gate logs, and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

After children 001 to 007 the code and on-disk identity use new names but thousands of documents still describe the old tree. At head `fb963158`, 358 Markdown files name old paths such as `app/muesli-native`, `app/fork`, `scripts/fork.sh`, `local-skilled-transcriber`, `ai-elements-swift` and `cotypist-input-method`. 280 app feature catalog entries and 280 app playbook scenarios carry those paths and renamed symbols. The root catalogs `feature-catalog/feature-catalog.md` and `manual-testing-playbook/manual-testing-playbook.md` overlap the app catalogs without a scope note or reciprocal link. `scripts/check_licenses.sh` currently reports `missing app/ai-elements-swift/licenses/Lucide-LICENSE`, `about acknowledgements missing Lucide` and `notices=missing1`, and `references/history-and-open-items.md`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/AGENTS.md` and `app/CONTRIBUTING.md` still point at old names. Active done-checks and checkers can name removed paths or suites if not ported.

### Purpose

Finish the identity cleanup with accurate docs, catalogs, notices and checks: add the four cross-links, update every active doc and catalog, publish the compatibility map, port active stale checks, retain verbatim licence and historical text, run the four checkers and final verification sweep, and satisfy the loop `land-116` contract and the four scope notes.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ rg -l --hidden -g '!.git' -g '!specs/**' -g '*.md' 'muesli-native|muesli-xcode|app/fork|scripts/fork\.sh|local-skilled-transcriber|ai-elements-swift|cotypist-input-method|muesli\.icns|muesli-design-system|muesli_spm_cache|MuesliLocalOnly|Muesli\.entitlements|MuesliCotypist' . | wc -l
358
$ find app/feature-catalog -name '*.md' | wc -l
281
$ find app/manual-testing-playbook -name '*.md' | wc -l
281
$ find feature-catalog -name '*.md' | wc -l
19
$ find manual-testing-playbook -name '*.md' | wc -l
32
$ python3 -I -B app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/fork/features.tsv | tail -1
entries=280 anchors=1114 violations=40
$ python3 -I -B app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog | tail -1
scenarios=280 entries=280 violations=0
$ python3 -I -B app/fork/conversion/check_readme_images.py --root . | tail -1
RESULT: FAIL
$ bash scripts/check_licenses.sh | tail -2
missing=1
$ rg -n 'feature-catalog/feature-catalog.md|manual-testing-playbook/manual-testing-playbook.md' feature-catalog/feature-catalog.md app/feature-catalog/feature-catalog.md manual-testing-playbook/manual-testing-playbook.md app/manual-testing-playbook/manual-testing-playbook.md
(no reciprocal native app or agent skill scope sentence at head)
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Root catalog scope sentences:
  - In `feature-catalog/feature-catalog.md` after front matter and title add exactly: `This catalog covers the agent skill. See the [native app catalog](../app/feature-catalog/feature-catalog.md).`
  - In `app/feature-catalog/feature-catalog.md` after front matter and title add exactly: `This catalog covers the native app. See the [agent skill catalog](../../feature-catalog/feature-catalog.md).`
  - In `manual-testing-playbook/manual-testing-playbook.md` after front matter and title add: `This playbook covers the agent skill. See the [native app testing playbook](../app/manual-testing-playbook/manual-testing-playbook.md).`
  - In `app/manual-testing-playbook/manual-testing-playbook.md` after front matter and title add: `This playbook covers the native app. See the [agent skill testing playbook](../../manual-testing-playbook/manual-testing-playbook.md).`
  Keep front matter titles and front matter fields intact. Verify all four links resolve and anchor and scenario counts stay correct.
- Update all 358 docs that name old paths and symbols: `README.md`, `ROUTER.md`, `SKILL.md`, `AGENTS.md`, `references/system-map.md`, `references/code-conventions.md`, `references/history-and-open-items.md`, `references/user-guide.md`, `references/data-model.md`, `references/cli-capabilities.md`, `references/templates-and-vocabulary.md`, `references/improving-meetings.md`, `references/upstream-ideas.md`, `references/app/*.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/database-schema.md`, `app/CHANGELOG` and `app/changelog/*.md` new entry only, `app/docs/*.md`, `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, `app/scripts/README.md`, `scripts/README.md`, `scripts/checks/README.md`, `app/maintenance/README.md`, `local-skills/sk-code-skilled-transcriber/**`, root catalogs and playbooks.
- Update all 280 app feature catalog entries and 280 app playbook scenario files for renamed paths, symbols, commands (`transcriber-cli`), support folder `Skilled Transcriber`, database `transcriber.db`, `scripts/app.sh`, `scripts/checks`, `app/maintenance/features.tsv`, design-system component renames and module names. Keep the catalog and playbook separate from root skill catalogs.
- Update `app/changelog/v0.1.2.0.md` (or the next open app changelog entry) with the identity cleanup, and update `references/history-and-open-items.md` timeline with dated 2026-12-19 entries for each child outcome and settled open items. Do not rewrite old history facts.
- Update licences, notices and acknowledgements: `THIRD-PARTY-NOTICES`, `NOTICE`, `app/NOTICE`, `app/LICENSE` (keep byte-identical), `LICENSE` (keep), `scripts/check_licenses.sh`, `app/native/sources/native-app/about-acknowledgements.swift`. Keep every verbatim Muesli licence and attribution text. Retain Vercel AI Elements and Phosphor notices. Fix the stale `Lucide-LICENSE` and `Lucide` credit so `check_licenses.sh` prints `missing=0` and `notices=complete`. Update pin count after `Package.resolved` changes and credit every remaining pin.
- Publish the reviewed compatibility map at `app/maintenance/identity-compatibility.tsv` from `compatibility-map.tsv` and link it from `references/app/credential-storage.md` or the appropriate app reference.
- Port active stale checks and done-checks in `specs/system/010-app-fork-improvements/115-*` and in-active 116 children that name renamed paths or suites, preserving historical gate receipts and intent. Never edit `113-loop-finish-all-open-and/scripts/verify.sh` contract. Ensure active checks use new paths, new suite names, new licence allowlist and new data paths. Exercise `scripts/checks` unit tests and ported AI Elements tests explicitly (the external gate only runs filtered native tests).
- Run the final verification sweep: NUL-safe tracked path and symlink scan, case-insensitive content scan with scoped exceptions, compiled Info.plist and resource checks, the 119 checker tests, all four checkers, `check_licenses.sh`, `check_set.py`, build, previews, two full gates and the signed migration and rollback evidence.

### Out of Scope

- Changing app behavior or redesigning any UI beyond the component folding from child 004.
- Rewriting historical changelog facts or old timeline entries as if they always used new names. Add dated entries instead.
- Renaming remote contracts or compatibility values in `app/maintenance/identity-compatibility.tsv`.
- Editing the 113 loop verify contract or the external recovery root beyond the runner updates in child 001.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `feature-catalog/feature-catalog.md`, `app/feature-catalog/feature-catalog.md`, `manual-testing-playbook/manual-testing-playbook.md`, `app/manual-testing-playbook/manual-testing-playbook.md` | Modify | Four scope sentences and reciprocal relative links |
| `app/feature-catalog/**/*.md` (280 entries), `app/manual-testing-playbook/**/*.md` (280 scenarios) | Modify | New paths, symbols, commands and anchors |
| `README.md`, `ROUTER.md`, `SKILL.md`, `AGENTS.md`, `references/**/*.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/database-schema.md`, `app/docs/**/*.md` | Modify | New names, commands, paths and architecture |
| `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, `components/**/README.md` | Modify | New design-system component names, folders and links |
| `app/changelog/v0.1.2.0.md`, `references/history-and-open-items.md` | Create/Modify | Identity cleanup changelog and dated timeline |
| `THIRD-PARTY-NOTICES`, `NOTICE`, `app/NOTICE`, `scripts/check_licenses.sh`, `about-acknowledgements.swift` | Modify | Notices, paths, pin count and Lucide fix |
| `app/maintenance/identity-compatibility.tsv` | Create | Published reviewed compatibility map |
| `specs/system/010-app-fork-improvements/115-*/scripts/done-check.sh`, `scripts/checks/**`, active 116 done-checks | Modify | Port stale paths and suite names without changing intent |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Add the four catalog scope sentences after front matter and title, keeping front matter and titles intact. Root `feature-catalog/feature-catalog.md`: `This catalog covers the agent skill. See the [native app catalog](../app/feature-catalog/feature-catalog.md).` App `app/feature-catalog/feature-catalog.md`: `This catalog covers the native app. See the [agent skill catalog](../../feature-catalog/feature-catalog.md).` Root `manual-testing-playbook/manual-testing-playbook.md`: `This playbook covers the agent skill. See the [native app testing playbook](../app/manual-testing-playbook/manual-testing-playbook.md).` App `app/manual-testing-playbook/manual-testing-playbook.md`: `This playbook covers the native app. See the [agent skill testing playbook](../../manual-testing-playbook/manual-testing-playbook.md).` Verify every relative link resolves and both front matter titles stay. | A link resolver script checks all four targets exist, `rg` finds each sentence exactly once, and both catalogs' entry anchors and scenario counts match before and after | P0 |
| R-002 | Update all 280 app feature catalog entry files and all 280 app playbook scenario files to new paths, symbols, commands and anchors: `app/native/`, `transcriber-cli`, `transcriber.db`, `Skilled Transcriber` support folder, `scripts/app.sh`, `scripts/checks/`, `app/maintenance/features.tsv`, `Transcriber*` type names, design-system component folder names and `app/design-system/design-system.html`. Preserve every feature row, origin line and scenario id. Do not change the separation between app catalogs and root skill catalogs. | `check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv` reports `entries=280 anchors=` equal or higher and `violations` at or below 40, `check_playbook_scenarios.py` reports `scenarios=280 entries=280 violations=0`, and file counts stay 281 including the root file each | P0 |
| R-003 | Update all remaining active docs and references among the 358 files: `README.md`, `ROUTER.md`, `SKILL.md`, `AGENTS.md`, `references/system-map.md`, `references/code-conventions.md`, `references/history-and-open-items.md`, `references/user-guide.md`, `references/data-model.md`, `references/cli-capabilities.md`, `references/templates-and-vocabulary.md`, `references/improving-meetings.md`, `references/upstream-ideas.md`, `references/app/*.md`, `app/README.md`, `app/ARCHITECTURE.md` (one Swift package, design system owns markdown icons shimmer disclosure activity row response, input method under native sources, no ai-elements package, new build commands and ADR updates), `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/database-schema.md`, `app/docs/*.md`, `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, `app/scripts/README.md`, `scripts/README.md`, `scripts/checks/README.md`, `app/maintenance/README.md` and local skill docs. Keep historical changelog and timeline entries unchanged. Add dated 2026-12-19 entries for the cleanup outcome and settled open items. | `rg -l` old active path and symbol pattern over docs returns only reviewed historical and compatibility records listed in `scratch/content-exceptions.tsv`, and every relative Markdown link in changed docs resolves | P0 |
| R-004 | Update design-system docs and manifest: `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, component folders and symlinks, screenshot index and contact sheet text use the renamed design-system components from child 004 and the 115 component folders. Ensure every rebuilt component has a folder, five-heading README, relative Swift and gallery symlinks and gallery render. | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests` and `check_set.py` components and screens pass | P0 |
| R-005 | Update licences, notices and acknowledgements: rewrite `THIRD-PARTY-NOTICES` paths to the renamed tree, keep every verbatim Muesli licence and attribution block byte-identical, keep Vercel AI Elements and Phosphor notices, update pin count and credit every `Package.resolved` pin, update `app/NOTICE` source paths, keep `LICENSE` and `app/LICENSE` byte-identical, update `scripts/check_licenses.sh` expected paths and remove the stale `Lucide-LICENSE` and `Lucide` credit, and update `about-acknowledgements.swift` paths. | `bash scripts/check_licenses.sh` exits 0 and prints `missing=0` and `notices=complete`, `grep -q Vercel THIRD-PARTY-NOTICES && grep -qi phosphor THIRD-PARTY-NOTICES` exits 0, `cmp` proves `LICENSE` and `app/LICENSE` unchanged, and no tracked licence path carries `muesli` or `fork` | P0 |
| R-006 | Publish `app/maintenance/identity-compatibility.tsv` with every row from `compatibility-map.tsv` and columns `item`, `value`, `file`, `reason`, `test`, `disposition`, update file paths to the final tree and link it from the app reference. Keep old reads confined to this map, decoders, tests and fixtures. | File exists with 33 data rows, every row has non-empty file, exact value, reason and test, every row has a passing test name in `IdentityMigrationTests` or another named suite, and `rg` finds old remote and compatibility literals only in it, decoders and fixtures | P0 |
| R-007 | Port active stale checks and done-checks that name removed paths or suites, including `specs/system/010-app-fork-improvements/115-*/scripts/done-check.sh` and any active checkers in the repo, to new paths, suites and licence allowlists without changing intent. Keep historical gate receipts untouched. Exercise the 119 tests under `scripts/checks/` and the ported AI Elements suites explicitly in the build or done-check, because the external gate only runs filtered native tests. | Every active done-check references only existing new paths and suites, `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes 119 tests, ported suites are in both gate logs, and no historical receipt file changed | P0 |
| R-008 | Run the final static sweep: NUL-safe tracked path scan case-insensitive for `muesli` or `fork` outside `specs/` prints 0, NUL-safe symlink scan proves every symlink resolves and points inside the repo or approved path, case-insensitive content scan over tracked non-spec files prints only rows in `scratch/content-exceptions.tsv`, compiled Info.plist and resource checks on the staged app prove new bundle ID, executable, support key, icons, helper ID and no cloud entitlement in local packaging, and a source scan proves no active old Swift identifier or `MUESLI_*` name remains. | All scan commands exit 0 with recorded counts in `scratch/final-scan.md`, `plutil -p` and `codesign -d --entitlements` outputs show new values and LocalOnly, and the tracked path expression `git ls-files \| grep -v '^specs/' \| grep -i -E 'muesli\|fork' \| wc -l` prints 0 | P0 |
| R-009 | Run the full checkers, renders and gates: `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py`, `check_readme_images.py` (with index Head aligned to the final head or the render sweep as existing practice), `check_licenses.sh`, `check_set.py` screens and components with plain `python3`, build, previews, filtered and full tests, two full gate runs with zero failures and equal counts at or above baseline, and `IdentityMigrationTests` with `Suite "Identity migration" passed` in both gate logs. Record all outputs in `scratch/final-gate.md`. | Every command exits 0 and expected line is present, both gates print `gate exit=0 seconds=<n>`, `Suite "Identity migration" passed` is in both logs, and `check_set.py` prints `RESULT: PASS` for screens and components | P0 |
| R-010 | Record the four scope notes and process evidence in `acceptance-criteria.md`: (1) path scope with `muesli` and `fork` absent from tracked paths outside specs and Muesli name allowed only inside licence and attribution text, (2) remote compatibility boundaries with exact values and tests, (3) non-destructive user data migration with original tree, defaults and vault intact and rollback, (4) verification process evidence with commands, exit status, logs, individual test IDs and the four loop checks `plan-116`, `build-116` and `land-116` conditions. Record any external log missing rather than claiming it passed. Save immutable milestone evidence per child with production diff, clean tree state, exact gate SHA, fresh single-run build and test logs, nonzero required tests and individual test IDs, then repeat the current invariants at final HEAD. | Acceptance criteria hold one Met row per scope note with evidence commands and outputs, and every process evidence path exists and is readable | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All four catalog and playbook cross-links are present, resolve and keep titles and front matter intact.
- **SC-002**: All 358 docs, 280 app catalog entries and 280 app playbook scenarios use new names and anchors, with only reviewed historical and compatibility exceptions.
- **SC-003**: `scripts/check_licenses.sh` reports `missing=0` and `notices=complete`, all licences and attribution text remain verbatim, and Vercel and Phosphor notices are retained.
- **SC-004**: `app/maintenance/identity-compatibility.tsv` has 33 complete rows with file, value, reason and test, and old reads stay confined to it and decoders.
- **SC-005**: Active checks are ported, 119 checker tests and ported AI Elements tests pass in gate, and the final static sweep, `check_set.py`, build and both gates pass.
- **SC-006**: Acceptance records the four scope notes and process evidence, and `land-116` conditions hold at the final head.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Rewriting historical entries hides evidence or changes facts | High | Add dated 2026-12-19 entries, keep old records, list allowed historical content in `scratch/content-exceptions.tsv` |
| Risk | Catalog anchors drift after renamed paths and symbols | High | Update paths and symbols in every entry before checking, keep violations at or below 40, run the checker and compare counts |
| Risk | A licence text or notice is altered while updating paths | High | Keep `LICENSE`, `app/LICENSE`, attribution and licence body bytes identical. Change only paths and ownership lists, verify with `cmp` and `git diff` |
| Risk | Stale active checks in specs still name removed files | Medium | Audit active 115 and 116 done-checks and port references without changing their assertions or historical receipts |
| Risk | JSON/HTML docs and links break after design-system folder rename | Medium | Update manifest, HTML, README index, component folders and symlinks together and run `DesignSystemCatalogTests` and link checks |
| Dependency | Children 001 to 007 land first | Green before this child | Build docs last over the final names and paths |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Catalog scopes

- Root `feature-catalog/feature-catalog.md` and `manual-testing-playbook/manual-testing-playbook.md` describe the agent skill (`sk-skilled-transcriber`), its operations, filing, notes and templates, safety and improvement workflows.
- App `app/feature-catalog/feature-catalog.md` and `app/manual-testing-playbook/manual-testing-playbook.md` describe native app features with source anchors and app scenarios.
- Each root file links to the other scope with the relative construction in R-001. The four links are checked by a resolver script and recorded in `scratch/catalog-links.md`.

### Verification sweep

`scratch/final-scan.md` holds NUL-safe path and symlink scan results, case-insensitive content scan rows with reviewed exceptions, compiled `Info.plist` and helper plist values, entitlement check showing LocalOnly and no cloud, and the collision and relocation parity evidence. `scratch/final-gate.md` holds the four checker outputs, `check_licenses.sh`, `check_set.py`, build, previews, two gate logs with `Suite "Identity migration" passed`, and the loop check evidence for `plan-116`, `build-116` and `land-116`. The four scope notes map one to one to acceptance rows with command output and exit status.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. The exact scope sentence for the app playbook is `This playbook covers the native app. See the [agent skill testing playbook](../../manual-testing-playbook/manual-testing-playbook.md).` and the root playbook counterpart uses the relative path in R-001. Any wording approved by the operator may replace it if all four links resolve and wording is scope specific.
2. New app changelog version is `v0.1.2.0` unless an earlier open entry is the agreed next version. Record the date 2026-12-19.
3. `LICENSE` and `app/LICENSE` stay byte-identical. Notice path lists change only where the tree moved.
4. The stale Lucide requirement is removed because no Lucide artwork exists at head. The Vercel AI Elements and Phosphor notices stay.
5. `check_readme_images.py` stale failure is resolved by aligning the index `Head:` commit to the render sweep head or the final head as the existing practice does, never by deleting the index check.
6. External recovery logs not present in the planning clone are recorded as missing, not claimed as pass.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
