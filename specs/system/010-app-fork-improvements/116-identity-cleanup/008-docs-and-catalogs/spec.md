---
title: "Feature Specification: Phase 008: docs and catalogs"
description: "Add the four root and app catalog cross-links, update 358 docs, 280 app catalog entries, 280 playbook scenarios, root references, architecture, changelog and the active notice paths for children 001 to 007, fix the stale Lucide notice, retire the old published compatibility map, port stale active checks and run an intermediate path, content, compiled plist and process verification sweep before handing to child 009. The final whole-tree scrub of specs, changelogs, notices and tests belongs to child 010."
trigger_phrases:
  - "identity docs and catalogs"
  - "catalog cross links"
  - "identity cleanup intermediate verification sweep"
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
| **Priority** | P1, operator amendments A2 to A6 and A9 with the advisor docs and verification rules |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280`. The checks in the running app stay with the operator. |
| **Created** | 2026-12-19 |
| **Branch** | `identity-008` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 008 of 011, builds after 007-identity-migration and before 009-own-download-mirror |
| **Predecessor** | 007-identity-migration |
| **Successor** | 009-own-download-mirror |
| **Handoff Criteria** | All four catalog cross-links resolve, all 358 docs, 280 app catalog entries and 280 playbook scenarios use the new names and anchors from children 001 to 007, root docs, references, architecture, changelog and active notice paths and `check_licenses.sh` pass, the stale Lucide issue is fixed, the old published compatibility map is retired rather than published, active stale checks are ported without touching historical receipts, the intermediate path, content, compiled plist, migration and rollback sweep passes, all four checkers and `check_set.py` pass, `Suite "Identity migration" passed` is in both gate logs, and strict validation prints `RESULT: PASSED`. The remaining upstream download hosts and every inherited name in specs, changelogs, notices, licence credit and tests are handed to 009 and 010 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

After children 001 to 007 the code, on-disk identity and legacy value migration use new names but thousands of documents still describe the old tree. At head `fb963158`, 358 Markdown files name old paths such as `app/oldname-native`, `app/fork`, `scripts/fork.sh`, `local-skilled-transcriber`, `ai-elements-swift` and `cotypist-input-method`. 280 app feature catalog entries and 280 app playbook scenarios carry those paths and renamed symbols. The root catalogs `sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md` and `sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md` overlap the app catalogs without a scope note or reciprocal link. `scripts/check_licenses.sh` currently reports `missing app/ai-elements-swift/licenses/Lucide-LICENSE`, `about acknowledgements missing Lucide` and `notices=missing1`, and `sk-cli--skilled-transcriber/references/history-and-open-items.md`, `README.md`, `sk-cli--skilled-transcriber/ROUTER.md`, `AGENTS.md`, `app/AGENTS.md` and `app/CONTRIBUTING.md` still point at old names. The old 116 plan had 008 publish a 33-row compatibility map of kept old values and run the final sweep. Amendment A9 retires every keep row, sends every download to child 009, moves the whole-tree scrub of specs, changelogs, notices, licence credit and tests to child 010 and moves the history rewrite plan to child 011.

### Purpose

Finish the active docs, catalogs, notice paths for children 001 to 007 and checks, retire the old compatibility map, port active stale checks, run the four checkers and the intermediate verification sweep, and hand the remaining download hosts and the whole-tree zero-hit scrub to 009 and 010.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ rg -l --hidden -g '!.git' -g '!specs/**' -g '*.md' 'oldname-native|oldname-xcode|app/fork|scripts/fork\.sh|local-skilled-transcriber|ai-elements-swift|cotypist-input-method|oldname\.icns|oldname-design-system|oldname_spm_cache|OldnameLocalOnly|Oldname\.entitlements|OldnameCotypist' . | wc -l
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
# At amended head d0eb685a on 2026-12-20
$ git grep -il oldname | wc -l
2911
$ git ls-files | grep -ic oldname
1130
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Root catalog scope sentences:
  - In `sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md` after front matter and title add exactly: `This catalog covers the agent skill. See the [native app catalog](../../app/feature-catalog/feature-catalog.md).`
  - In `app/feature-catalog/feature-catalog.md` after front matter and title add exactly: `This catalog covers the native app. See the [agent skill catalog](../../sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md).`
  - In `sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md` after front matter and title add: `This playbook covers the agent skill. See the [native app testing playbook](../../app/manual-testing-playbook/manual-testing-playbook.md).`
  - In `app/manual-testing-playbook/manual-testing-playbook.md` after front matter and title add: `This playbook covers the native app. See the [agent skill testing playbook](../../sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md).`
  Keep front matter titles and front matter fields intact. Verify all four links resolve and anchor and scenario counts stay correct.
- Update all 358 docs that name old paths and symbols from children 001 to 007: `README.md`, `sk-cli--skilled-transcriber/ROUTER.md`, `sk-cli--skilled-transcriber/SKILL.md`, `AGENTS.md`, `sk-cli--skilled-transcriber/references/system-map.md`, `sk-cli--skilled-transcriber/references/code-conventions.md`, `sk-cli--skilled-transcriber/references/history-and-open-items.md`, `sk-cli--skilled-transcriber/references/user-guide.md`, `sk-cli--skilled-transcriber/references/data-model.md`, `sk-cli--skilled-transcriber/references/cli-capabilities.md`, `sk-cli--skilled-transcriber/references/templates-and-vocabulary.md`, `sk-cli--skilled-transcriber/references/improving-meetings.md`, `sk-cli--skilled-transcriber/references/upstream-ideas.md`, `sk-cli--skilled-transcriber/references/app/*.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/database-schema.md`, `app/CHANGELOG` and `app/changelog/*.md` new entry only, `app/docs/*.md`, `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, `app/sk-cli--skilled-transcriber/scripts/README.md`, `sk-cli--skilled-transcriber/scripts/README.md`, `scripts/checks/README.md`, `app/maintenance/README.md`, `sk-code--skilled-transcriber/**`, root catalogs and playbooks.
- Update all 280 app feature catalog entries and 280 app playbook scenario files for renamed paths, symbols, commands (`transcriber-cli`), support folder `Skilled Transcriber`, database `transcriber.db`, `scripts/app.sh`, `scripts/checks`, `app/maintenance/features.tsv`, design-system component renames and module names. Keep the catalog and playbook separate from root skill catalogs.
- Update `app/changelog/v0.1.2.0.md` (or the next open app changelog entry) with the identity cleanup, and update `sk-cli--skilled-transcriber/references/history-and-open-items.md` timeline with dated 2026-12-19 entries for each child outcome and settled open items. Add dated 2026-12-20 entries recording the A9 widening, the legacy value migration, the originator finding and the cloud drop. Do not rewrite old history facts beyond the names changed in this child.
- Rewrite `app/maintenance/markers.json` so its 5 old-name marker strings (`dictionary-threshold-and-import-diagnostics`, `cli-dictionary`, `mlx-speech-models`, `cli-ui-inspection`, `item-context-menu`) use the new names, and change the five matching source literals at `app/native/sources/transcriber-core/custom-word-dictionary.swift:49`, `app/native/sources/transcriber-cli/dictionary-command.swift:562`, `app/native/sources/native-app/mlx-speech-backend.swift:62`, `app/native/sources/transcriber-core/ui-inspection.swift:15` and `app/native/sources/native-app/menu-panel.swift:773` in lockstep so `verify_markers` in `scripts/app.sh` stays green. This child owns the `app/maintenance/markers.json` string scrub; earlier children leave those five marker-checked literals unchanged.
- Update licence paths, notices and acknowledgements for children 001 to 007 while keeping every third-party notice: rewrite `THIRD-PARTY-NOTICES` paths to the renamed tree, keep every Vercel AI Elements, Phosphor, FluidAudio, SwiftTerm, package pin and model notice, update pin count and credit every `Package.resolved` pin, update `app/NOTICE` source paths, keep `LICENSE` and `app/LICENSE` unchanged in this child, update `scripts/check_licenses.sh` expected paths and remove the stale `Lucide-LICENSE` and `Lucide` credit, and update `about-acknowledgements.swift` paths. The reduction of the inherited attribution to the MIT copyright line plus permission text and the full whole-tree mention scrub belong to child 010.
- Retire the old compatibility map: do not publish `app/maintenance/identity-compatibility.tsv` and confirm no old-value compatibility map ships in `app/`. The legacy rename map stays in the planning folder for 007 and 009 and never ships.
- Port active stale checks and done-checks in `specs/system/010-app-fork-improvements/115-*` and in active 116 children that name renamed paths or suites, preserving historical gate receipts and intent. Never edit `113-loop-finish-all-open-and/scripts/verify.sh` contract. Ensure active checks use new paths, new suite names, new licence allowlist and new data paths. Exercise `scripts/checks` unit tests and ported AI Elements tests explicitly (the external gate only runs filtered native tests).
- Run the intermediate verification sweep for children 001 to 007: NUL-safe tracked path and symlink scan for active non-spec paths, case-insensitive content scan over active non-spec code and docs with the remaining 009 upstream hosts and 010 scrub items noted in `scratch/remaining-old-name.md`, compiled Info.plist and resource checks, the 119 checker tests, all four checkers, `check_licenses.sh`, `check_set.py`, build, previews, two full gates and the signed migration and rollback evidence.

### Out of Scope

- Redirecting upstream download hosts, mirror release files, manifests, release artifact names and the licence audit. Child 009 owns those.
- Renaming spec folders or spec files whose paths carry the old name, rewriting every mention in `specs/`, `changelogs`, notices, licence credit text and tests, reducing `NOTICE`, `THIRD-PARTY-NOTICES` and `app/LICENSE` to the MIT copyright line plus permission text, and scrubbing local working folder names. Child 010 owns all of that and closes on the two whole-tree zero-hit commands.
- Executing the public history rewrite. Child 011 plans it.
- Changing app behavior or redesigning any UI beyond the component folding from child 004 and the migration from child 007.
- Renaming remote contracts or compatibility values back into a keep map. Every former compatibility value is renamed per `../compatibility-map.tsv`.
- Editing the 113 loop verify contract or the external recovery root beyond the runner updates in child 001.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md`, `app/feature-catalog/feature-catalog.md`, `sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md`, `app/manual-testing-playbook/manual-testing-playbook.md` | Modify | Four scope sentences and reciprocal relative links |
| `app/feature-catalog/**/*.md` (280 entries), `app/manual-testing-playbook/**/*.md` (280 scenarios) | Modify | New paths, symbols, commands and anchors from 001 to 007 |
| `README.md`, `sk-cli--skilled-transcriber/ROUTER.md`, `sk-cli--skilled-transcriber/SKILL.md`, `AGENTS.md`, `sk-cli--skilled-transcriber/references/**/*.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/database-schema.md`, `app/docs/**/*.md` | Modify | New names, commands, paths and architecture for 001 to 007 |
| `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, `components/**/README.md` | Modify | New design-system component names, folders and links |
| `app/changelog/v0.1.2.0.md`, `sk-cli--skilled-transcriber/references/history-and-open-items.md` | Create/Modify | Identity cleanup changelog and dated timeline entries |
| `THIRD-PARTY-NOTICES`, `NOTICE`, `app/NOTICE`, `scripts/check_licenses.sh`, `about-acknowledgements.swift` | Modify | Notice paths for 001 to 007, Lucide fix and pin count |
| `app/maintenance/markers.json` and the five matching source sites in `custom-word-dictionary.swift:49`, `dictionary-command.swift:562`, `mlx-speech-backend.swift:62`, `ui-inspection.swift:15` and `menu-panel.swift:773` | Modify | Rewrite the five old-name marker values and their matching source literals in lockstep so build marker verification stays green |
| `specs/system/010-app-fork-improvements/115-*/scripts/done-check.sh`, active 116 done-checks | Modify | Port stale paths and suite names without changing intent |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Add the four catalog scope sentences after front matter and title, keeping front matter and titles intact. Root skill `sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md`: `This catalog covers the agent skill. See the [native app catalog](../../app/feature-catalog/feature-catalog.md).` App `app/feature-catalog/feature-catalog.md`: `This catalog covers the native app. See the [agent skill catalog](../../sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md).` Root skill `sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md`: `This playbook covers the agent skill. See the [native app testing playbook](../../app/manual-testing-playbook/manual-testing-playbook.md).` App `app/manual-testing-playbook/manual-testing-playbook.md`: `This playbook covers the native app. See the [agent skill testing playbook](../../sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md).` Verify every relative link resolves and both front matter titles stay. | A link resolver script checks all four targets exist, `rg` finds each sentence exactly once, and both catalogs' entry anchors and scenario counts match before and after | P0 |
| R-002 | Update all 280 app feature catalog entry files and all 280 app playbook scenario files to new paths, symbols, commands and anchors from children 001 to 007: `app/native/`, `transcriber-cli`, `transcriber.db`, `Skilled Transcriber` support folder, `scripts/app.sh`, `scripts/checks/`, `app/maintenance/features.tsv`, `Transcriber*` type names, design-system component folder names and `app/design-system/design-system.html`. Preserve every feature row, origin line and scenario id. Do not change the separation between app catalogs and root skill catalogs. | `check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv` reports `entries=280 anchors=` equal or higher and `violations` at or below 40, `check_playbook_scenarios.py` reports `scenarios=280 entries=280 violations=0`, and file counts stay 281 including the root file each | P0 |
| R-003 | Update all remaining active docs and references among the 358 files: `README.md`, `sk-cli--skilled-transcriber/ROUTER.md`, `sk-cli--skilled-transcriber/SKILL.md`, `AGENTS.md`, `sk-cli--skilled-transcriber/references/system-map.md`, `sk-cli--skilled-transcriber/references/code-conventions.md`, `sk-cli--skilled-transcriber/references/history-and-open-items.md`, `sk-cli--skilled-transcriber/references/user-guide.md`, `sk-cli--skilled-transcriber/references/data-model.md`, `sk-cli--skilled-transcriber/references/cli-capabilities.md`, `sk-cli--skilled-transcriber/references/templates-and-vocabulary.md`, `sk-cli--skilled-transcriber/references/improving-meetings.md`, `sk-cli--skilled-transcriber/references/upstream-ideas.md`, `sk-cli--skilled-transcriber/references/app/*.md`, `app/README.md`, `app/ARCHITECTURE.md` (one Swift package, design system owns markdown icons shimmer disclosure activity row response, input method under native sources, no ai-elements package, new build commands and ADR updates), `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/database-schema.md`, `app/docs/*.md`, `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, `app/sk-cli--skilled-transcriber/scripts/README.md`, `sk-cli--skilled-transcriber/scripts/README.md`, `scripts/checks/README.md`, `app/maintenance/README.md` and local skill docs. Add dated 2026-12-19 and 2026-12-20 entries for the cleanup outcome, A9 widening, legacy value migration, originator finding and cloud drop. The old compatibility map is retired and no keep row survives. The final whole-tree scrub across specs, changelogs, notices and tests belongs to child 010. | `rg -l` old active path and symbol pattern over active non-spec docs returns only the remaining 009 upstream host rows and 010 scrub rows listed in `scratch/remaining-old-name.md`, and every relative Markdown link in changed docs resolves | P0 |
| R-004 | Update design-system docs and manifest: `app/design-system/README.md`, `DESIGN.md`, `design-system.html`, `components.json`, `styles/mapping.md`, component folders and symlinks, screenshot index and contact sheet text use the renamed design-system components from child 004 and the 115 component folders. Ensure every rebuilt component has a folder, five-heading README, relative Swift and gallery symlinks and gallery render. | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests` and `check_set.py` components and screens pass | P0 |
| R-005 | Update licence paths, notices and acknowledgements for children 001 to 007 without reducing or dropping any notice: rewrite `THIRD-PARTY-NOTICES` paths to the renamed tree, keep every Vercel AI Elements, Phosphor, FluidAudio, SwiftTerm, package pin and model notice intact, update pin count after `Package.resolved` changes and credit every pin, update `app/NOTICE` source paths, keep `LICENSE` and `app/LICENSE` unchanged in this child, update `scripts/check_licenses.sh` expected paths and remove the stale `Lucide-LICENSE` and `Lucide` credit, and update `about-acknowledgements.swift` paths. The inherited attribution reduction in `NOTICE`, `THIRD-PARTY-NOTICES` and `app/LICENSE` to the MIT copyright line plus permission text and the removal of every old-name mention belong to child 010. | `bash scripts/check_licenses.sh` exits 0 and prints `missing=0` and `notices=complete`, `grep -q Vercel THIRD-PARTY-NOTICES && grep -qi phosphor THIRD-PARTY-NOTICES` exits 0, `cmp` proves `LICENSE` and `app/LICENSE` unchanged since child 007, and no tracked active licence path carries `oldname` or `fork` | P0 |
| R-006 | Retire the old published compatibility map instead of publishing it. Do not create `app/maintenance/identity-compatibility.tsv`. Confirm no old-value compatibility map or keep map ships in `app/`. The legacy rename map `../compatibility-map.tsv` stays a planning input for 007 and 009, with old value, new value, where stored, migration step and test, and every row is consumed by 007 or 009. Point the app reference at the mirror and migration sections instead of an old-value map. | `test ! -e app/maintenance/identity-compatibility.tsv`, `rg -n 'identity-compatibility' app sk-cli--skilled-transcriber/references README.md sk-cli--skilled-transcriber/ROUTER.md` returns only historical planning references, and every `../compatibility-map.tsv` row maps to a named test in 007 or 009 | P0 |
| R-007 | Port active stale checks and done-checks that name removed paths or suites, including `specs/system/010-app-fork-improvements/115-*/scripts/done-check.sh` and any active checkers in the repo, to new paths, suites and licence allowlists without changing intent. Keep historical gate receipts untouched. Exercise the 119 tests under `scripts/checks/` and the ported AI Elements suites explicitly in the build or done-check, because the external gate only runs filtered native tests. | Every active done-check references only existing new paths and suites, `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes 119 tests, ported suites are in both gate logs, and no historical receipt file changed | P0 |
| R-008 | Run the intermediate static sweep for children 001 to 007: NUL-safe tracked path scan case-insensitive for `oldname` or `fork` outside `specs/` prints 0, NUL-safe symlink scan proves every symlink resolves and points inside the repo or approved path, case-insensitive content scan over active non-spec code and docs reports only rows in `scratch/remaining-old-name.md` (the upstream hosts that child 009 redirects and the specs, changelog and notice scrubs child 010 owns), compiled Info.plist and resource checks on the staged app prove new bundle ID, executable, support key, icons, helper ID and no cloud entitlement in local packaging, and a source scan proves no active old Swift identifier, `OLDNAME_*` name or dropped cloud identifier remains. | All scan commands exit 0 with recorded counts in `scratch/intermediate-scan.md`, `plutil -p` and `codesign -d --entitlements` outputs show new values and LocalOnly, the tracked path expression `git ls-files \| grep -v '^specs/' \| grep -i -E 'oldname\|fork' \| wc -l` prints 0, and `scratch/remaining-old-name.md` hands the rest to 009 and 010 | P0 |
| R-009 | Run the full checkers, renders and gates for children 001 to 007: `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py`, `check_readme_images.py` (with index Head aligned to the final head or the render sweep as existing practice), `check_licenses.sh`, `check_set.py` screens and components with plain `python3`, build, previews, filtered and full tests, two full gate runs with zero failures and equal counts at or above baseline, and `IdentityMigrationTests` with `Suite "Identity migration" passed` in both gate logs. Record all outputs in `scratch/intermediate-gate.md`. | Every command exits 0 and expected line is present, both gates print `gate exit=0 seconds=<n>`, `Suite "Identity migration" passed` is in both logs, and `check_set.py` prints `RESULT: PASS` for screens and components | P0 |
| R-011 | Rewrite the 5 old-name strings in `app/maintenance/markers.json` and the five matching source literals in `app/native/sources/` in lockstep so every marker still matches the built binary and `verify_markers` stays green. Earlier children leave those five marker-checked literals unchanged and child 010 verifies `app/maintenance` in its remaining-mention scan. | `git grep -i oldname -- app/maintenance/markers.json` returns no line, the five matching source literals use the new names, `scripts/app.sh build` prints its `ok` line with `verify_markers` passing, and the rewritten marker values are recorded in `scratch/markers-rewrite.md` | P0 |
| R-012 | Verify `app/maintenance` in the final handoff rows so child 010 includes it in the R-003 remaining-mention scan and no old-name marker string survives there. | `PKT/scratch/remaining-old-name.md` names `app/maintenance/markers.json` as scrubbed and `git grep -i oldname -- app/maintenance` returns no line | P1 |
| R-010 | Record the intermediate scope notes and process evidence in `acceptance-criteria.md` for children 001 to 007: (1) active path scope with no old tracked path outside specs at the 008 head and the whole-tree zero-hit closing check handed to child 010, (2) downloads handed to child 009 with no upstream host declared kept, (3) non-destructive user data migration and legacy value migration with original tree, defaults and vault intact and rollback, (4) verification process evidence with commands, exit status, logs, individual test IDs and the loop checks `plan-116` and `build-116`, with `land-116` final proof handed to child 010. Record any external log missing rather than claiming it passed. | Acceptance criteria hold one Met row per scope note with evidence commands and outputs after build, and every process evidence path exists and is readable | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All four catalog and playbook cross-links are present, resolve and keep titles and front matter intact.
- **SC-002**: All 358 docs, 280 app catalog entries and 280 app playbook scenarios use new names and anchors for children 001 to 007, with the remaining 009 upstream hosts and 010 scrub rows listed in `scratch/remaining-old-name.md`.
- **SC-003**: `scripts/check_licenses.sh` reports `missing=0` and `notices=complete`, the stale Lucide issue is fixed, every third-party notice and licence text is intact, and Vercel and Phosphor notices are retained. The inherited attribution reduction is handed to 010.
- **SC-004**: The old published compatibility map is retired and absent from `app/`, and every row of the legacy rename map maps to a named test in 007 or 009.
- **SC-005**: Active checks are ported, 119 checker tests and ported AI Elements tests pass in gate, and the intermediate static sweep, `check_set.py`, build and both gates pass with `Suite "Identity migration" passed`.
- **SC-006**: Acceptance records the intermediate scope notes and process evidence, `land-116` conditions hold outside specs at the 008 head, and the handoff names the remaining upstream hosts for 009 and the whole-tree scrub for 010.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Rewriting historical entries hides evidence or changes facts | High | Add dated 2026-12-19 and 2026-12-20 entries, keep old records as they are in this child, list the remaining 010 scrub rows in `scratch/remaining-old-name.md` |
| Risk | Catalog anchors drift after renamed paths and symbols | High | Update paths and symbols in every entry before checking, keep violations at or below 40, run the checker and compare counts |
| Risk | A licence text or notice is altered while updating paths | High | Change only paths and the Lucide fix in this child, keep notice bodies intact, verify with `cmp` and `git diff`, leave the attribution reduction and name scrub to 010 |
| Risk | Stale active checks in specs still name removed files | Medium | Audit active 115 and 116 done-checks and port references without changing their assertions or historical receipts |
| Risk | JSON or HTML docs and links break after design-system folder rename | Medium | Update manifest, HTML, README index, component folders and symlinks together and run `DesignSystemCatalogTests` and link checks |
| Risk | Work drifts into child 009 or 010 scope | Medium | Keep download hosts and the inherited name in untouched specs, changelogs, notices and tests listed as handoff rows in `scratch/remaining-old-name.md` |
| Dependency | Children 001 to 007 land first | Green before this child | Build docs for the new names and hand off to 009 |
| Dependency | Children 009, 010 and 011 | Later in order | 009 redirects the remaining upstream hosts, 010 proves both whole-tree zero-hit commands and scrubs notices, specs and tests, 011 plans the history rewrite |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Catalog scopes

- Root skill `sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md` and `sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md` describe the agent skill (`sk-cli-skilled-transcriber`), its operations, filing, notes and templates, safety and improvement workflows.
- App `app/feature-catalog/feature-catalog.md` and `app/manual-testing-playbook/manual-testing-playbook.md` describe native app features with source anchors and app scenarios.
- Each root file links to the other scope with the relative construction in R-001. The four links are checked by a resolver script and recorded in `scratch/catalog-links.md`.

### Intermediate sweep and handoff

`scratch/intermediate-scan.md` holds the intermediate path, symlink, content and compiled plist results for children 001 to 007. `scratch/intermediate-gate.md` holds the four checker outputs, `check_licenses.sh`, `check_set.py`, build, previews and two gate logs with `Suite "Identity migration" passed`. `scratch/remaining-old-name.md` lists the upstream host rows handed to child 009 and the specs, changelogs, notices, licence credit and test rows handed to child 010. The whole-tree zero-hit closing proof and the four final scope notes live in child 010 acceptance, while 008 acceptance records the intermediate scope notes mapped to command output.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. The exact scope sentence for the app playbook is `This playbook covers the native app. See the [agent skill testing playbook](../../sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md).` and the root skill playbook counterpart uses the relative path in R-001. Any wording approved by the operator may replace it if all four links resolve and wording is scope specific.
2. New app changelog version is `v0.1.2.0` unless an earlier open entry is the agreed next version. Record the dates 2026-12-19 and 2026-12-20.
3. `LICENSE` and `app/LICENSE` stay unchanged in this child. Notice path lists change only where the tree moved and the stale Lucide credit is removed. Child 010 later reduces the inherited attribution to the MIT copyright line plus permission text with no project name or `Oldname-HQ` link.
4. The stale Lucide requirement is removed because no Lucide artwork exists at head. The Vercel AI Elements and Phosphor notices stay.
5. `check_readme_images.py` stale failure is resolved by aligning the index `Head:` commit to the render sweep head or the final head as the existing practice does, never by deleting the index check.
6. External recovery logs not present in the planning clone are recorded as missing, not claimed as pass.
7. No old-value compatibility map ships in `app/`. The legacy rename map stays in the planning folder for 007 and 009 only.
8. The final whole-tree zero-hit proof belongs to child 010 and the force-push and history rewrite plan to child 011.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
