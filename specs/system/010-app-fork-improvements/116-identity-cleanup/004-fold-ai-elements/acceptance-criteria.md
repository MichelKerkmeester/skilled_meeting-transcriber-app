---
title: "Acceptance Criteria: fold ai-elements-swift into the design system"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "fold ai-elements-swift into the design system acceptance criteria"
  - "fold ai-elements-swift acceptance"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: fold ai-elements-swift into the design system

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/004-fold-ai-elements` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `c3fe1b92`, build and both gates green |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all recorded in scratch/ at the closing head c3fe1b92 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Produce `scratch/ai-callsite-map.tsv` mapping all 22 importing files (16 sources, 6 tests) and all 44 declared types to one disposition: replaced by an existing or 115-planned design-system component, rebuilt as our design-system component, kept as compatibility or deleted. Every `AIElementsTheme` use at `meeting-chat-response-view.swift` moves to our theme tokens. Empty imports are removed. | The map has 44 type rows and 22 importer rows, and after the change `rg -l '^import AIElementsSwift' app --glob '*.swift'` returns 0 files | Met | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Rebuild the missing markdown renderer and response as design-system organisms on our tokens: all markdown types from `AIMarkdownBlock` through `AIMarkdownQuoteBars`, and `AIResponse`, preserving list, table, quote, code fence, task checkbox, inline emphasis and link behavior. No `AI` prefix remains in live type names. | `TranscriberTests` markdown and response suites pass, `rg 'import AIElementsSwift\ | Met | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Rebuild the icon set and shimmer as design-system atoms and the disclosure and activity row as molecules on our tokens. The icon generator moves with the checked-in Phosphor artwork and produces the same glyph geometry and badge layout. `AIActivityRow` and `AIActivityState` are kept as a design-system molecule per A4 despite 0 live call sites at head. Shimmer honors Reduce Motion. | Icon geometry tests (5), markdown (13), reasoning (4) pass in `TranscriberTests`. `DesignSystemManifestTests` and `DesignSystemCatalogTests` pass for each rebuilt component. `app/design-system/scripts/generate_icons.py` regenerates the i... | Met | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Delete the components and helpers with no remaining call site after replacement: model selector (`AIModelSelector`, `AIModelChoice`), prompt input (`AIPromptInput`) once `chat-popover-chrome.swift` moves to our component, thinking slider (`AIThinkingSlider`, `AIThinkingChoice`, `AIThinkingScale`, `AIThinkingDragState`), showcase (`AIElementsShowcase`), and every unused attachment, message, tool, execution indicator or helper symbol recorded in the map. Never delete a symbol with a live call site. | `rg 'AIModelSelector\ | Met | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Delete `app/ai-elements-swift` after all symbol moves and remove its `.package(path: "../ai-elements-swift")`, `AIElementsSwift` product lines and `AIElementsSwiftTests` target from `Package.swift`. Remove the separate `swift test --package-path .../ai-elements-swift` command from `scripts/app.sh`. Update `Package.resolved` for removed transitive pins such as `h` only after confirming no remaining dependency needs them. Remove `ai-elements-swift` from `scripts/checks/exclusions.txt`, `convention_check.py` app ro... | `test ! -d app/ai-elements-swift` exits 0, `rg 'AIElementsSwift\ | Met | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Retain and move licences: the Vercel AI Elements Apache-2.0 notice text and the Phosphor Icons MIT licence stay verbatim in `THIRD-PARTY-NOTICES` and `app/native/sources/native-app/resources/licenses/` (`AI-Elements-LICENSE`, `Phosphor-Icons-MIT.txt`). Update `app/NOTICE` and `about-acknowledgements.swift` so About shows the Phosphor and AI Elements rows with new paths. Update `scripts/check_licenses.sh` to the new licence paths, retain `grep Vercel THIRD-PARTY-NOTICES` and `grep -i phosphor THIRD-PARTY-NOTICES`... | `grep -q Vercel THIRD-PARTY-NOTICES && grep -qi phosphor THIRD-PARTY-NOTICES` exits 0, `bash scripts/check_licenses.sh` exits 0 with `missing=0` and `notices=complete`, and the licence text is byte-identical to the pre-116 copy | Met | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then Port the kept tests to `app/native/tests/transcriber-tests/`: markdown block tests (13), icon geometry tests (5) and reasoning duration tests (4) cover kept code, while the 4 thinking scale tests are deleted with the slider. Rename test files and suites to the new design-system names, register each suite in `scripts/gate-config.sh` `TEST_FILTERS`, and prove each renamed suite passes through the filtered gate, not only a standalone package run. | `rg -c 'func test'` over ported files totals 22 kept tests, the 4 slider tests are absent, both gate logs show the ported suite names and `Suite "..." passed` lines, and total test count is at or above baseline | Met | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then Design-system deliverables for every rebuilt component: one folder `app/design-system/components/<name>/` with `README.md` moved or created with five headings, relative symlinks with mode 120000 to its real Swift files under `app/native/sources/native-app/design-system/<tier>/` and its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, a dedicated gallery render, `components.json` entry with `page` at `components/<name>/README.md`, `README.md` index, `design-system.html` specimen, `DESIGN.md`... | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `check_set.py` components and screens pass and `find app/design-system -type l` shows each new symlink resolving | Met | - |
| AC-009 | R-008 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. Every row is Met. The build and both gates ran green at head c3fe1b92 with 3883 tests in 334 suites and equal counts, strict validation prints exactly one RESULT: PASSED, and done-check prints RESULT: PASS with all seven legs OK. Previews and the unfiltered full test run were not exercised, which the dispatched brief did not require, and the operator may run previews (manual row M3). Manual operator checks stay the operator to run after an install, listed unticked in `scratch/manual.md`.
<!-- /ANCHOR:closure -->
