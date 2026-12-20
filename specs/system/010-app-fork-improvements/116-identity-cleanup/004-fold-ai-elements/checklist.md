---
title: "Checklist: fold ai-elements-swift into the design system"
description: "The working checklist for packet 116 child 004: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "fold ai-elements-swift into the design system checklist"
  - "fold ai-elements-swift checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: fold ai-elements-swift into the design system

One line per thing that must be true before packet 004 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Produce `scratch/ai-callsite-map.tsv` mapping all 22 importing files (16 sources, 6 tests) and all 44 declared types to one disposition: replaced by an existing or 115-planned design-system component, rebuilt as our design-system component, kept as compatibility or deleted. Every `AIElementsTheme` use at `meeting-chat-response-view.swift` moves to our the... Met when built: The map has 44 type rows and 22 importer rows, and after the change `rg -l '^import AIElementsSwift' app --glob '*.swift'` returns 0 files.
- [ ] CHK-002 R-002: Rebuild the missing markdown renderer and response as design-system organisms on our tokens: all markdown types from `AIMarkdownBlock` through `AIMarkdownQuoteBars`, and `AIResponse`, preserving list, table, quote, code fence, task checkbox, inline emphasis and link behavior. No `AI` prefix remains in live type names. Met when built: `TranscriberTests` markdown and response suites pass, `rg 'import AIElementsSwift\.
- [ ] CHK-003 R-003: Rebuild the icon set and shimmer as design-system atoms and the disclosure and activity row as molecules on our tokens. The icon generator moves with the checked-in Phosphor artwork and produces the same glyph geometry and badge layout. `AIActivityRow` and `AIActivityState` are kept as a design-system molecule per A4 despite 0 live call sites at head. Shi... Met when built: Icon geometry tests (5), markdown (13), reasoning (4) pass in `TranscriberTests`. `DesignSystemManifestTests` and `DesignSystemCatalogTests` pass for each rebuilt component. `app/design-system/scri....
- [ ] CHK-004 R-004: Delete the components and helpers with no remaining call site after replacement: model selector (`AIModelSelector`, `AIModelChoice`), prompt input (`AIPromptInput`) once `chat-popover-chrome.swift` moves to our component, thinking slider (`AIThinkingSlider`, `AIThinkingChoice`, `AIThinkingScale`, `AIThinkingDragState`), showcase (`AIElementsShowcase`), an... Met when built: `rg 'AIModelSelector\.
- [ ] CHK-005 R-005: Delete `app/ai-elements-swift` after all symbol moves and remove its `.package(path: "../ai-elements-swift")`, `AIElementsSwift` product lines and `AIElementsSwiftTests` target from `Package.swift`. Remove the separate `swift test --package-path .../ai-elements-swift` command from `scripts/app.sh`. Update `Package.resolved` for removed transitive pins suc... Met when built: `test ! -d app/ai-elements-swift` exits 0, `rg 'AIElementsSwift\.
- [ ] CHK-006 R-006: Retain and move licences: the Vercel AI Elements Apache-2.0 notice text and the Phosphor Icons MIT licence stay verbatim in `THIRD-PARTY-NOTICES` and `app/native/sources/native-app/resources/licenses/` (`AI-Elements-LICENSE`, `Phosphor-Icons-MIT.txt`). Update `app/NOTICE` and `about-acknowledgements.swift` so About shows the Phosphor and AI Elements rows... Met when built: `grep -q Vercel THIRD-PARTY-NOTICES && grep -qi phosphor THIRD-PARTY-NOTICES` exits 0, `bash scripts/check_licenses.sh` exits 0 with `missing=0` and `notices=complete`, and the licence text is byte....
- [ ] CHK-007 R-007: Port the kept tests to `app/native/tests/transcriber-tests/`: markdown block tests (13), icon geometry tests (5) and reasoning duration tests (4) cover kept code, while the 4 thinking scale tests are deleted with the slider. Rename test files and suites to the new design-system names, register each suite in `scripts/gate-config.sh` `TEST_FILTERS`, and pro... Met when built: `rg -c 'func test'` over ported files totals 22 kept tests, the 4 slider tests are absent, both gate logs show the ported suite names and `Suite "..." passed` lines, and total test count is at or a....
- [ ] CHK-008 R-008: Design-system deliverables for every rebuilt component: one folder `app/design-system/components/<name>/` with `README.md` moved or created with five headings, relative symlinks with mode 120000 to its real Swift files under `app/native/sources/native-app/design-system/<tier>/` and its dedicated gallery PNG under `app/assets/screenshots/components/dark/`,... Met when built: `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `check_set.py` components and screens pass and `find app/design-system -type l` shows each new symlink resolving.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with the stage bundle identity before child 007, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual and installed-app checks stay unticked for the operator. Met when built: `scratch/manual.md`.
