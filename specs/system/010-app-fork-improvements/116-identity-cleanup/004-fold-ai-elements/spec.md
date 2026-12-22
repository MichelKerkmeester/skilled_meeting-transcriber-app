---
title: "Feature Specification: Phase 004: fold ai-elements-swift into the design system"
description: "Replace every ai-elements-swift call site with our own design-system components and tokens, rebuild only the markdown renderer, icon set, shimmer, disclosure, activity row and response as design-system atoms, molecules and organisms with component folders, gallery renders and manifest entries, delete unused components and the package, port the kept tests and keep the Vercel Apache-2.0 and Phosphor MIT notices."
trigger_phrases:
  - "fold ai-elements-swift"
  - "design system icons markdown shimmer"
  - "remove ai elements package"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 004: fold ai-elements-swift into the design system

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A4 "get rid of app/ai-elements-swift if possible" and "as we have our own design system" |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `c3fe1b92`, build and both gates green, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `identity-004` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 004 of 008, builds after 003-rename-code-identifiers |
| **Predecessor** | 003-rename-code-identifiers |
| **Successor** | 005-move-input-method |
| **Handoff Criteria** | `app/ai-elements-swift` is gone, no app Swift file or `Package.swift` references `AIElementsSwift` or `ai-elements-swift`, the markdown renderer, icon set, shimmer, disclosure, activity row and response live as design-system components with folders, symlinks, gallery renders and manifest entries, the unused components and separate test target are removed, kept tests pass in `TranscriberTests`, Vercel and Phosphor notices remain in `THIRD-PARTY-NOTICES` and the licence folder, and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

`app/ai-elements-swift/` is a live local SwiftPM package of 24 Swift files and 23570 lines with 19 component files, 44 declared types and Phosphor icon artwork. 22 Swift files import it, 16 app source files and 6 test files. It duplicates our design-system components and theme with `AIElementsTheme`, while our system lacks a markdown renderer, a Phosphor icon set and a shimmer. Its separate test target only runs through its own package command, outside the filtered gate, and its licence notices live in a folder that must disappear.

### Purpose

Fold it into our own design system. Replace call sites with our existing or 115-planned components and tokens. Rebuild only what our system lacks as atoms, molecules and organisms on our tokens, with component folders, gallery renders and manifest entries. Delete unused components, the package, its dependency and its test target, port kept tests into `TranscriberTests`, move the icon generator with the artwork and keep the Vercel Apache-2.0 and Phosphor MIT notices.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ find app/ai-elements-swift/sources -name '*.swift' | wc -l
19
$ find app/ai-elements-swift -name '*.swift' | wc -l
24
$ wc -l $(find app/ai-elements-swift -name '*.swift') | tail -1
23570 total
$ rg -l '^import AIElementsSwift' app --glob '*.swift' -g '!ai-elements-swift/**' | wc -l
22
$ rg -l '^import AIElementsSwift' app/oldname-native/sources --glob '*.swift' | wc -l
16
$ rg -l '^import AIElementsSwift' app/oldname-native/tests --glob '*.swift' | wc -l
6
$ rg -n '^(public |internal )?(struct|enum|class|protocol|actor|typealias) ' app/ai-elements-swift/sources --glob '*.swift' | wc -l
44
$ rg -n 'ai-elements-swift' app/oldname-native/Package.swift
24:        .package(path: "../ai-elements-swift"),
73:                .product(name: "AIElementsSwift", package: "ai-elements-swift"),
173:            dependencies: ["GemmaAudioEvaluation", .product(name: "MLXNN", package: "mlx-swift"), .product(name: "AIElementsSwift", package: "ai-elements-swift"), ...
```

Deviations from the plan, all recorded at close: the live tree at the child start head 4c5ab0d3 holds 33 Swift importers (25 sources, 8 tests) and 47 declared types, against the 22 importers (16 sources, 6 tests) and 44 types measured at planning head fb963158, because work landed between planning and the lane. The map in scratch/ai-callsite-map.tsv records 47 type rows (37 rebuilt, 4 kept, 6 deleted), 33 importer rows and the deleted showcase file row, and its importer rows match the live tree exactly. The convention gate failed twelve issues in six tests after the fold (raw layout literals in the folded files, an SF Symbols checkmark, two .secondary inks and one .red ink), and the fix went into the code in ad90355a instead of raising the baseline, because the 2026-12-20 baseline header records the merged design wave bringing font, radius, padding, spacing and color raw literals to zero and the packet requires the rebuilt components on our tokens. The composer field insets moved into ChatPopoverMetrics as unscaled properties, deliberately preserving the exact rendering aa698627 documented, following the file's own unscaled line fragment padding precedent. The baseline header totals were recomputed from the rows, which corrected two stale numbers (the old header said shorthandColor 17 and plain 67 while the rows summed 15 and 66). Four chromeless hit areas joined the plain allowlist with durable reasons and baseline rows. Eighteen renders were re-taken in c3fe1b92 after the convention fix changed captured pixels, and eleven of the fifteen screens also refreshed old app and CLI names (Paste into Orca, oldname-cli) that the rename children had left in the rendered fixture text, because the operator rule holds that a render showing an old name is a defect to fix. The re-take set was chosen with a profile-aware pixel comparison, because each PNG embeds its display's ICC profile and raw pixel values differ between render sessions on different displays even when the code is unchanged.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Inventory the 22 importing files, 16 app source files and 6 test files, and every one of the 44 declared types, in `scratch/ai-callsite-map.tsv` with disposition replace, rebuild, keep as compatibility or delete.
- Replace call sites with our own design-system components where one exists or is planned in 115: buttons, badges, notices, empty states, disclosure rows, the shared search highlight, theme tokens and action panel controls. Drop `AIElementsTheme` for our theme tokens. Replace `AIPromptInput` at `chat-popover-chrome.swift` with the design-system composer or action panel surface planned by 115. Remove empty imports from `activity-feed-view.swift`, `meeting-chat-draft-view.swift`, `meeting-chat-scope-picker.swift` and `screenshot-reference-render-tests.swift` if no symbol remains.
- Rebuild our missing pieces:
  - Atoms: the Phosphor icon set (`AIIconName`, `AIIconWeight`, `AIIconBadge`, `AIIcon`, `AIIconShape`, `AIIconBadgedShape`, `AIIconBadgeLayout`, `AIIconImage`) and shimmer (`AIShimmer`) as design-system atoms on our tokens.
  - Molecules: disclosure (`AIDisclosure`) and activity row (`AIActivityRow`, `AIActivityState`), plus the reasoning and source passage presentation used by chat (`AIReasoning`, `AIReasoningState`, `AISourcePassage`) if not replaced by a 115 component.
  - Organisms: the markdown renderer (`AIMarkdownBlock`, `AIMarkdownListItem`, `AIMarkdownTable`, `AIMarkdownLocatedBlock`, `AIMarkdownLayout`, `AIMarkdownListLayout`, `AIMarkdownTableLayout`, `AIMarkdownNumberMark`, `AIMarkdownNumberIndent`, `AIMarkdownBulletMark`, `AIMarkdownBox`, `AIMarkdownQuoteBars`) and response (`AIResponse`, `AIMessage` if kept).
- Delete unused components after replacement: model selector (`AIModelSelector`, `AIModelChoice`), thinking slider (`AIThinkingSlider`, `AIThinkingChoice`, `AIThinkingScale`, `AIThinkingDragState`), showcase (`AIElementsShowcase`), unused execution indicator and any attachment, message, tool or helper type with no retained call site. Record each deletion with its zero-call-site evidence.
- Delete `app/ai-elements-swift` after checking no caller remains and move the needed icon generator `generate_icons.py` and the checked-in Phosphor artwork (`upstream/phosphor/{bold,fill,regular}` and `manifest.json`) into `app/design-system/` beside the design-system icon sources and scripts.
- Remove `.package(path: "../ai-elements-swift")` and the `AIElementsSwift` product from `Package.swift` dependencies and test dependencies, delete the `AIElementsSwiftTests` target and remove the separate `swift test --package-path .../ai-elements-swift` command from `scripts/app.sh` after child 001 lands the renamed wrapper.
- Port the kept tests from `app/ai-elements-swift/tests/ai-elements-swift-tests/` to `app/native/tests/transcriber-tests/`: markdown block (13 tests), icon geometry (5 tests), reasoning duration (4 tests) for kept code, and skip the 4 thinking slider tests that cover deleted code. Register the ported suites in `scripts/gate-config.sh`.
- Move and retain licence notices: the Vercel AI Elements Apache-2.0 notice (`AI-Elements-LICENSE`, `NOTICE`, `Apache-2.0.txt`) and Phosphor MIT (`Phosphor-Icons-MIT.txt`) into `THIRD-PARTY-NOTICES` and the renamed licence folder `app/native/sources/native-app/resources/licenses/`. Update `app/NOTICE`, `scripts/check_licenses.sh` and `about-acknowledgements.swift`. Add component folders, relative Swift and gallery symlinks, dedicated gallery renders, `components.json` entries, README index and HTML catalogue entries and DESIGN.md sections for every rebuilt component following the 115 A1 layout.

**Ordering:** This child builds before child 006. At this child's head the agent skill still lives at the repository root (`SKILL.md`, `ROUTER.md`, `references/`, `feature-catalog/`, `manual-testing-playbook/`) and the code skill at `local-skills/local-skilled-transcriber/`. The root skill paths in this child name those pre-006 locations. Child 006 moves the agent skill to `sk-cli--skilled-transcriber/` and the code skill to `sk-code--skilled-transcriber/` at the repository root and carries these references to the new paths.

### Out of Scope

- Changing chat behavior or visual design beyond replacing the package components with equivalent or 115-planned design-system components.
- Deleting the shared search highlight or match count work planned by 115 child 011. This child consumes the landed names after 115.
- Removing the `h` Swift package attribution or other Apache/MIT texts if the source remains. Keep notices for every retained code fragment.
- Touching `app/cotypist-input-method` or local skill folders.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/Package.swift` | Modify | Remove `ai-elements-swift` dependency, `AIElementsSwift` product and its test target |
| `app/ai-elements-swift/**` | Delete | Package, sources, tests, scripts and duplicated notices after moves |
| `app/native/sources/native-app/` 16 importing sources | Modify | Replace or rebuild call sites and remove imports |
| `app/native/sources/native-app/design-system/atoms/` | Create | Icon atoms and shimmer on our tokens |
| `app/native/sources/native-app/design-system/molecules/` | Create | Disclosure and activity row molecules |
| `app/native/sources/native-app/design-system/organisms/` | Create | Markdown renderer and response organisms |
| `app/native/tests/transcriber-tests/` | Create/Modify | Ported markdown, icon geometry and reasoning tests |
| `app/design-system/components/<name>/README.md`, symlinks, components.json, README, HTML, DESIGN.md, assets/screenshots/components/dark/*` | Create/Modify | A1 component folders, gallery renders, manifest and docs for every rebuilt component |
| `app/design-system/scripts/generate_icons.py`, `app/design-system/assets/icons/phosphor/**` | Move | Icon generator and pinned Phosphor artwork move with the icons |
| `THIRD-PARTY-NOTICES`, `app/NOTICE`, `app/native/sources/native-app/resources/licenses/*`, `scripts/check_licenses.sh`, `about-acknowledgements.swift` | Modify | Retain AI Elements and Phosphor notices and update paths |
| `app/feature-catalog/**/*.md`, `app/manual-testing-playbook/**/*.md`, `app/ARCHITECTURE.md`, `app/README.md`, `references/**/*.md` | Modify | Remove package references and document design-system ownership |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Produce `scratch/ai-callsite-map.tsv` mapping all 22 importing files (16 sources, 6 tests) and all 44 declared types to one disposition: replaced by an existing or 115-planned design-system component, rebuilt as our design-system component, kept as compatibility or deleted. Every `AIElementsTheme` use at `meeting-chat-response-view.swift` moves to our theme tokens. Empty imports are removed. | The map has 44 type rows and 22 importer rows, and after the change `rg -l '^import AIElementsSwift' app --glob '*.swift'` returns 0 files | P0 |
| R-002 | Rebuild the missing markdown renderer and response as design-system organisms on our tokens: all markdown types from `AIMarkdownBlock` through `AIMarkdownQuoteBars`, and `AIResponse`, preserving list, table, quote, code fence, task checkbox, inline emphasis and link behavior. No `AI` prefix remains in live type names. | `TranscriberTests` markdown and response suites pass, `rg 'import AIElementsSwift\|struct AI\|enum AI' app/native` returns 0 live types, and the markdown organism has a component folder, manifest entry and gallery render | P0 |
| R-003 | Rebuild the icon set and shimmer as design-system atoms and the disclosure and activity row as molecules on our tokens. The icon generator moves with the checked-in Phosphor artwork and produces the same glyph geometry and badge layout. `AIActivityRow` and `AIActivityState` are kept as a design-system molecule per A4 despite 0 live call sites at head. Shimmer honors Reduce Motion. | Icon geometry tests (5), markdown (13), reasoning (4) pass in `TranscriberTests`. `DesignSystemManifestTests` and `DesignSystemCatalogTests` pass for each rebuilt component. `app/design-system/scripts/generate_icons.py` regenerates the icon source byte-identically | P0 |
| R-004 | Delete the components and helpers with no remaining call site after replacement: model selector (`AIModelSelector`, `AIModelChoice`), prompt input (`AIPromptInput`) once `chat-popover-chrome.swift` moves to our component, thinking slider (`AIThinkingSlider`, `AIThinkingChoice`, `AIThinkingScale`, `AIThinkingDragState`), showcase (`AIElementsShowcase`), and every unused attachment, message, tool, execution indicator or helper symbol recorded in the map. Never delete a symbol with a live call site. | `rg 'AIModelSelector\|AIThinkingSlider\|AIElementsShowcase\|AIPromptInput\|AIElementsDisclosureStyle\|AIExecutionIndicator' app --glob '*.swift'` returns 0, each deleted type has a zero-call-site row, and no kept test covers a deleted type | P0 |
| R-005 | Delete `app/ai-elements-swift` after all symbol moves and remove its `.package(path: "../ai-elements-swift")`, `AIElementsSwift` product lines and `AIElementsSwiftTests` target from `Package.swift`. Remove the separate `swift test --package-path .../ai-elements-swift` command from `scripts/app.sh`. Update `Package.resolved` for removed transitive pins such as `h` only after confirming no remaining dependency needs them. Remove `ai-elements-swift` from `scripts/checks/exclusions.txt`, `convention_check.py` app roots and its `expected_spdx_identifiers` handling as appropriate for the moved generated icon source. | `test ! -d app/ai-elements-swift` exits 0, `rg 'AIElementsSwift\|ai-elements-swift' app/native/Package.swift app/native/sources app/native/tests scripts/app.sh` returns only reviewed compatibility text, and `swift package resolve` succeeds | P0 |
| R-006 | Retain and move licences: the Vercel AI Elements Apache-2.0 notice text and the Phosphor Icons MIT licence stay verbatim in `THIRD-PARTY-NOTICES` and `app/native/sources/native-app/resources/licenses/` (`AI-Elements-LICENSE`, `Phosphor-Icons-MIT.txt`). Update `app/NOTICE` and `about-acknowledgements.swift` so About shows the Phosphor and AI Elements rows with new paths. Update `scripts/check_licenses.sh` to the new licence paths, retain `grep Vercel THIRD-PARTY-NOTICES` and `grep -i phosphor THIRD-PARTY-NOTICES`, and remove the stale `Lucide-LICENSE` path and `Lucide` credit that no longer exists at head. | `grep -q Vercel THIRD-PARTY-NOTICES && grep -qi phosphor THIRD-PARTY-NOTICES` exits 0, `bash scripts/check_licenses.sh` exits 0 with `missing=0` and `notices=complete`, and the licence text is byte-identical to the pre-116 copy | P0 |
| R-007 | Port the kept tests to `app/native/tests/transcriber-tests/`: markdown block tests (13), icon geometry tests (5) and reasoning duration tests (4) cover kept code, while the 4 thinking scale tests are deleted with the slider. Rename test files and suites to the new design-system names, register each suite in `scripts/gate-config.sh` `TEST_FILTERS`, and prove each renamed suite passes through the filtered gate, not only a standalone package run. | `rg -c 'func test'` over ported files totals 22 kept tests, the 4 slider tests are absent, both gate logs show the ported suite names and `Suite "..." passed` lines, and total test count is at or above baseline | P0 |
| R-008 | Design-system deliverables for every rebuilt component: one folder `app/design-system/components/<name>/` with `README.md` moved or created with five headings, relative symlinks with mode 120000 to its real Swift files under `app/native/sources/native-app/design-system/<tier>/` and its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, a dedicated gallery render, `components.json` entry with `page` at `components/<name>/README.md`, `README.md` index, `design-system.html` specimen, `DESIGN.md` section, tokens export and role map where a token changes. Run `check_set.py` components and screens and the catalog tests. | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `check_set.py` components and screens pass and `find app/design-system -type l` shows each new symlink resolving | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All 22 importers are handled and all 44 AI Elements types have a reviewed disposition.
- **SC-002**: The markdown renderer, icons, shimmer, disclosure, activity row and response live in our design system as atoms, molecules and organisms on our tokens with folders, renders, manifest entries and docs.
- **SC-003**: Unused model selector, prompt input, thinking slider, showcase and other zero-call helpers are deleted and `app/ai-elements-swift` and its package dependency and test target are gone.
- **SC-004**: 22 kept tests pass inside `TranscriberTests` and both gates, and the 4 thinking slider tests are removed with their code.
- **SC-005**: Vercel AI Elements and Phosphor notices remain byte-identical in `THIRD-PARTY-NOTICES` and the licence folder, and `check_licenses.sh` reports `missing=0` and `notices=complete`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 115 design-system components, `DESIGN.md` and 011 component layout land first | High | Consume landed components for buttons, badges, notices, empty states, disclosure rows, search highlight and tokens. Record any missing component against 115 instead of creating a private copy |
| Risk | Markdown behavior regresses when moved from the package | High | Port all 13 markdown tests and compare parsing results over stored fixtures before deleting the old file |
| Risk | Icon artwork or generated geometry drifts | Medium | Move the generator and pinned `manifest.json` with the artwork, regenerate, compare byte for byte and port the 5 geometry tests |
| Risk | A notice is dropped with the package folder | High | Move notice files and update `THIRD-PARTY-NOTICES`, `app/NOTICE` and `check_licenses.sh` in the same change and verify verbatim bytes |
| Risk | Removing the package breaks a preview or test target | Medium | Remove the dependency in one change, resolve the package, build previews and run the full filtered and unfiltered test suites |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Ownership after the fold

| Need | Owner |
|------|-------|
| Markdown block parsing, tables, lists, quotes and code blocks | Design-system organism rebuilt from `AIMarkdownBlock` and related types on our tokens |
| Response surface, citations and source passages | Design-system organism and molecule rebuilt from `AIResponse` and `AISourcePassage` on our tokens |
| Glyphs and badge weights | Design-system atoms rebuilt from `AIIconName`, `AIIconWeight`, `AIIconBadge`, `AIIcon`, `AIIconImage` and related shapes |
| Loading shimmer | Design-system atom rebuilt from `AIShimmer` honoring Reduce Motion |
| Disclosure rows | Design-system molecule rebuilt from `AIDisclosure` or 115 disclosure component |
| Activity row | Design-system molecule rebuilt from `AIActivityRow` and `AIActivityState` |
| Buttons, badges, notices, empty states, composer, search highlight and theme tokens | Existing or 115-planned design-system components and our theme tokens |

The generator script and Phosphor artwork belong to the design system and stay tracked so the icon atom can be regenerated. The package folder, its `Package.swift`, its separate `AIElementsSwiftTests` target and its dead components are removed.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Use the design-system component names and token names landed by 115. If a name differs at build time, read the landed names and update this child's references instead of keeping an `AI` prefix.
2. Keep `AIActivityRow` and `AIActivityState` as a molecule per amendment A4 even though no live call site exists at head, and render it in the component gallery.
3. Delete `AIModelSelector`, `AIModelChoice`, `AIPromptInput` after the composer replacement, `AIThinkingSlider`, `AIThinkingChoice`, `AIThinkingScale`, `AIThinkingDragState`, `AIElementsShowcase` and every other symbol with zero remaining call site.
4. Port 22 tests covering kept code and delete 4 thinking slider tests with the deleted slider. If a kept test name changes, keep the assertion content.
5. Move `generate_icons.py` and `upstream/phosphor/` to `app/design-system/scripts/` and `app/design-system/assets/icons/phosphor/`, and licence texts to `app/native/sources/native-app/resources/licenses/` plus `THIRD-PARTY-NOTICES`.
6. Remove the stale `Lucide-LICENSE` requirement and `Lucide` acknowledgement in `scripts/check_licenses.sh` and `about-acknowledgements.swift` because no Lucide artwork exists at head. Record the exact missing output at planning head as evidence.
7. If `Package.resolved` drops the `h` pin after removing the package, update `THIRD-PARTY-NOTICES` pin count and keep a trace of `h` if any retained code derives from it.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
