---
title: "Checklist: component library and search highlight"
description: "The working checklist for phase 011: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "component library and search highlight checklist"
  - "shared search highlight checklist"
  - "chart roles checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: component library and search highlight

One line per thing that has to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and renders land locally on the build branch with the child Spec trailer, never pushed and never installed. Manual and VoiceOver checks in the running app are deferred to the operator.

## Approved boards and findings

- [ ] CHK-001 The Recording alerts board is built in MeetingDiscardSheet, the recording warning and the Today card controls: Stop and process named explicitly, Discard as a separate step, destructive tint readable at 4.5 to 1, off-default checkbox with visible box and checked outcome, processing spinner cue and focus return on cancel. Planned proof: `REQ-B01`, `REQ-H01`, `REQ-H02`, `REQ-M01`, Recording board side-by-side row and `MeetingDiscardTests`.
- [ ] CHK-002 The Capture mode board is built: pending, refused and retry succeeded states, actual mode, failed request and Retry text, warning tint and border, compact selector at actual size table, single announcement without moving focus and no misleading amber triangle. Planned proof: `REQ-B02`, `REQ-H03`, Capture board side-by-side row and `MeetingCaptureModeControlTests`.
- [ ] CHK-003 The Button states board is built: 2 pt `accentText` ring with 2 pt gap on every variant, size, selected control and surface, 6/11 percent fills, one `textTertiary` disabled foreground, selection only on toggles and fixed hit area. Planned proof: `REQ-B03`, `REQ-H04`, Buttons board side-by-side row and `DesignSystemAtomTests`.
- [ ] CHK-004 The Fields and editors board is built: persistent labels outside wells, simultaneous focus and invalid rings, coral correction messages linked to fields, trailing numeric alignment, corrected green checks, the unknown template tag message with valid replacement, both tag groups and Keep instructions only. Planned proof: `REQ-B04`, `REQ-H05`, `REQ-H06`, `REQ-H07`, Validation board side-by-side row and `DesignSystemAtomTests`.
- [ ] CHK-005 All 29 Medium findings are requirements and are satisfied or cited in `scratch/findings-coverage.md`. Planned proof: `REQ-M01` to `REQ-M29`, `scratch/findings-coverage.md` rows and the changed component tests.
- [ ] CHK-006 All 31 Low findings are requirements and are satisfied or cited in `scratch/findings-coverage.md`. Planned proof: `REQ-L01` to `REQ-L31`, `scratch/findings-coverage.md` rows and the changed gallery specimens.
- [ ] CHK-007 Source coverage matches 4 boards, 7 High, 29 Medium and 31 Low with no finding uncovered. Planned proof: `scratch/findings-coverage.md` holds 71 rows, one per source.

## Shared search highlight and tokens

- [ ] CHK-008 One `MuesliSearchHighlight` component and logic exists under the design system with term extraction, matching rules, joined words, merged ranges and `textPrimary` medium weight on the `searchHighlight` role. Planned proof: `design-system/molecules/muesli-search-highlight.swift`, `MuesliSearchHighlightTests` and `DesignSystemManifestTests`.
- [ ] CHK-009 `searchHighlight` replaces `searchMatchOpacity` and `searchMatch`, is exported to `tokens.json`, and no old name remains in app sources or tests. Planned proof: done-check leg and `DesignTokenExportTests`.
- [ ] CHK-010 `MuesliMatchCount` owns the one match count wording and total, `activity-list-layout.swift` uses the shared accessory, and children 004 and 008 adopt it. Planned proof: `MuesliSearchBarTests`, done-check leg and the consumer ledger in `spec.md` section 4.6.
- [ ] CHK-011 The 011-owned call sites use the shared highlight: `MuesliListRow` title, subtitle and excerpt slots, the field style `restingText` hook and the inline table `restingText` hook. Planned proof: `DesignSystemMoleculeTests`, `MuesliInlineTableTests` and done-check leg.
- [ ] CHK-012 Chart roles `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and `chartSequential1` to `chartSequential5` are in the theme and `tokens.json`. Planned proof: `MuesliTokenTierTests`, `DesignTokenExportTests` and done-check leg.
- [ ] CHK-013 Warning notice tint and border roles and shared focus ring width and gap metrics exist with no raw literal in a screen and the ratchet at baseline. Planned proof: `DesignSystemConventionTests` and done-check leg.
- [ ] CHK-014 `app/design-system/DESIGN.md` exists with token tiers, type scale, spacing, radii, motion including the exact bklit chart motion values, reduced motion, component tiers, the search highlight and the dark theme rules. Planned proof: done-check DESIGN.md leg.

## Design system, docs and checkers

- [ ] CHK-015 `components.json` lists the new `Search highlight` component and every changed component with valid axes, slots and models, with zero parity and unlisted findings. Planned proof: `DesignSystemManifestTests` and gate log lines.
- [ ] CHK-016 Each new or changed component has a component page with the five headings, a README five-heading entry with a linked reference and an HTML anchor or specimen. Planned proof: `DesignSystemCatalogTests` and `DesignSystemManifestTests`.
- [ ] CHK-017 `tokens.json` matches the theme golden export and the token tests pass. Planned proof: `DesignTokenExportTests` in both gate runs.
- [ ] CHK-018 Product docs, feature catalog, playbook, changelog, changelog index and architecture name the changes, and the four checkers keep their baselines. Planned proof: done-check docs leg and checker outputs in `scratch/`.
- [ ] CHK-019 No colleague name, real meeting title, email address or third-party image is tracked in the packet or fixtures. Planned proof: done-check privacy leg.
- [ ] CHK-020 `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. Planned proof: `scratch/validate.log`.

## Renders, build, gates and reviews

- [ ] CHK-021 The changed component galleries and affected screens are re-rendered, indexes and contact sheets updated, and `check_set.py` with plain python3 prints `RESULT: PASS`. Planned proof: `scratch/render.log`, `scratch/check-set.log` and done-check render leg.
- [ ] CHK-022 The side-by-side check of Recording, Capture, Buttons and Validation is recorded with board and render paths and a Pass result for each. Planned proof: `scratch/side-by-side.md` and done-check leg.
- [ ] CHK-023 Build prints its `ok` line and `build exit=0`, two gate runs pass with zero failures and equal counts at or above 3182 tests, and the new suites run. Planned proof: `scratch/build.log`, `scratch/gate1.log` and `scratch/gate2.log`.
- [ ] CHK-024 `scripts/done-check.sh` passes every automated leg, with only Manual and VoiceOver rows reading FAIL. Planned proof: `scratch/done-check.log`.
- [ ] CHK-025 Mistral review of component architecture is recorded and its findings are closed. Planned proof: `scratch/mistral-architecture-review.md` and T038.
- [ ] CHK-026 Mistral review of code style following `sk-code` is recorded and its findings are closed. Planned proof: `scratch/mistral-style-review.md` and T039.
- [ ] CHK-027 Mistral review of code comments is recorded and no added comment names a packet, task, requirement or acceptance id. Planned proof: `scratch/mistral-comments-review.md` and T040.
- [ ] CHK-028 Manual and VoiceOver rows in `scratch/manual.md`. Open: the operator's, after an install when nothing is recording.
- [ ] CHK-029 Every component has one folder `app/design-system/components/<name>/` with `README.md` moved from the flat page and its five headings preserved, and relative symlinks with Git mode 120000 to every implementing Swift file in `app/muesli-native/sources/muesli-native-app/design-system/<tier>/` and to its gallery PNG in `app/assets/screenshots/components/dark/`. Real Swift files stay in the SwiftPM target and links point from docs to code only. Planned proof: `REQ-F15`, done-check component folder leg, `DesignSystemCatalogTests`, T025.
- [ ] CHK-030 Each component README embeds its gallery by real relative path and links each Swift file by real relative path, and `components.json` keeps `file` target-relative, sets `page` to `components/<name>/README.md`, keeps `gallery` extensionless, lists related source paths where needed, and `components.json`, the README index, the HTML catalogue, render sheet, screenshot index, contact sheet and generators point at the folders. Planned proof: `REQ-F15`, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, T025.
- [ ] CHK-031 Every component has a clearly identified dedicated gallery render and PNG, shared sheets stay extras, the 3 pages absent from `components.json` are reconciled, and the render sheet, screenshot index and contact sheet list every picture. Planned proof: `REQ-F16`, done-check render leg, `check_set.py`, T026.
- [ ] CHK-032 `DesignSystemCatalogTests` classifies actual atom, molecule and organism folders without conflating the numeric tier, enforces exact manifest, folder, source and render sets, relative symlink target and Git mode 120000, real image decode and exact embedded gallery and source links, rejects escaped, swapped, dangling, orphan, duplicate-placeholder and missing entries with fixtures, and the clean checkout, staged rsync, Swift tests, Xcode release, docs links and incremental rebuild checks pass. Planned proof: `REQ-F17`, `DesignSystemCatalogTests`, T027.
- [ ] CHK-033 `app/DESIGN.md` is a discoverable relative pointer to `design-system/DESIGN.md`, `app/README.md` links it, and `app/design-system/DESIGN.md` records the expanded palette-to-theme-to-metrics path, atom-to-molecule-to-organism dependencies, one owner per pattern, slots and variants over copies, state and accessibility, motion, search, rendering and review guidance, sk-code conventions and short inline reasons, lane obligations, review checks and token export comparison without moving numbers into unscanned helpers. Planned proof: `REQ-F18`, done-check DESIGN.md leg, T007 and T008.
- [ ] CHK-034 `MuesliSearchHighlight` accepts plain queries, explicit match ranges and existing attributed content, preserves links, markdown, grapheme boundaries and selection, keeps core FTS marker parsing and counts free of UI dependencies, keeps one count formatter, and `MuesliSearchHighlightTests` covers folded accents and case, emoji, joined, multiple and overlapping terms, truncated FTS snippets, no match, clearing, focus, singular and plural counts and equivalent rendered runs per route. The 011 files hold no private tint helper and the rescan finds the competing helpers removed by their owning children. Planned proof: `REQ-F19`, `REQ-F20`, `MuesliSearchHighlightTests`, core match tests, T003, T009 and T028.
- [ ] CHK-035 The four approved boards have complete rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` for Recording, Capture, Buttons and Validation, set equal to the four approved `builds/audit-components` boards, each with source id and SHA-256 source hash, 1200 by 900 viewport, region, fixture and state, route, owner, test, render path and SHA-256 render hash, code SHA bound to the rendered code, Pass side-by-side decision and fixes mapping all 4 board requirements and all 67 findings. Planned proof: `REQ-F21`, parent CC-13, done-check ledger leg, T041.
- [ ] CHK-036 Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Planned proof: `REQ-F11`, parent CC-14, `DesignSystemOrganismTests`, T012 and T014.
