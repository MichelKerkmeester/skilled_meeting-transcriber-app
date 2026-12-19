---
title: "Tasks: Phase 011: component library and search highlight"
description: "Task Format: T### Description (file path). Verify: <command> prints <expected output>. The ordered build plan for the component-library foundation, the shared search highlight with range and attributed input API, chart roles, DESIGN.md and its app pointer, the A1 component folders and symlinks, dedicated gallery renders, extended catalog tests, the four approved boards, the 67 audit findings, doc updates, renders, gates, done-check and the three Mistral reviews."
trigger_phrases:
  - "component library and search highlight tasks"
  - "shared search highlight tasks"
  - "chart roles token tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 011: component library and search highlight

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native`, `T` is `app/muesli-native/tests/muesli-tests`, `DS` is `app/design-system` and `PKT` is this packet folder.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Foundation, shared highlight, tokens and DESIGN.md

- [x] T001 Read the four approved boards in `builds/audit-components/project/`, `AUDIT.md` and `DESIGN-NOTES.md`, read `bklit-chart-research.md`, the parent call-site ledger, the operator amendment A1, the advisor component layout and architecture bullets, the design-system manifest and the SwiftPM and rsync layout, record the lane start commit in `PKT/scratch/base-sha` (the wave branch commit that already contains the A1-folded packet docs) and record the build head baseline in `PKT/scratch/baseline.md` (component count of 59 records with 46 tier 1 and 13 tier 2, 62 flat component pages, 45 distinct gallery stems, 66 component galleries, 186 screen renders, gate test count). Verify: `cat PKT/scratch/base-sha` prints the 40-character lane start SHA, `test -s PKT/scratch/baseline.md` exits 0 and `git status --short` prints nothing before the first code edit. Evidence: scratch/base-sha and scratch/baseline.md exist, HEAD recorded.
- [x] T002 Replace `searchMatchOpacity` and `searchMatch` with the one `searchHighlight` role in `A/sources/muesli-native-app/design-system/tokens/muesli-theme.swift`, repoint every compile-time reference to the removed names across `A/sources` and `T` so the tree builds, update the role expectations in `T/muesli-token-tier-tests.swift` and `T/design-token-export-tests.swift`, and regenerate `DS/tokens/tokens.json` with the command the export test prints. Verify: `rg -n 'searchMatchOpacity|static var searchMatch' A` prints no lines and `rg -n '"searchHighlight"' DS/tokens/tokens.json` prints a match. Evidence: in 8b235528, muesli-theme.swift replaces searchMatchOpacity and searchMatch with searchHighlightOpacity and searchHighlight at lines 307 and 308 (blob 113ff495 at f23078e0 to 42c38811, 32 additions and 3 deletions), and DS/tokens/tokens.json exports searchHighlight (blob 9fd1775f to ae2c5d67, 59 additions and 2 deletions). DesignTokenExportTests passed in scratch/tokens-011.log.
- [x] T003 Create the shared search highlight component and logic `MuesliSearchHighlight` in `A/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` with `terms(in:)`, `ranges(in:terms:)`, `attributed(_:terms:)` and `highlighted(_:terms:)` plus explicit range and existing attributed content input, 2 or more letters or digits, lowercased deduped longest-first terms, whole joined tokens and parts, case-insensitive and diacritic-insensitive matching, merged ranges across one joining mark, preserved links, markdown, grapheme boundaries and selection, `textPrimary` medium weight and `MuesliTheme.searchHighlight` background. Verify: `rg -n 'struct MuesliSearchHighlight|enum MuesliSearchHighlightLogic' A/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` prints both lines and the range and attributed input tests in `MuesliSearchHighlightTests` pass. Evidence: design-system/molecules/muesli-search-highlight.swift has struct MuesliSearchHighlight and enum MuesliSearchHighlightLogic and MuesliSearchHighlightTests passed.
- [x] T004 Point `MuesliListRow` title, subtitle and excerpt slots at `MuesliSearchHighlight` (`A/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift`), turn `MuesliMatchCount` into the documented one count formatter and count style in `A/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift`, and keep the `restingText` hooks in `A/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift` and `A/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift` documented for shared highlight use. Verify: `rg -n 'MuesliSearchHighlight' A/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` prints a match and `rg -n 'SearchExcerptHighlight' A/sources/muesli-native-app/design-system` prints no lines. Evidence: in 8b235528, muesli-list-row.swift builds the title, subtitle and excerpt slots through MuesliSearchHighlightLogic.attributed at lines 184, 191 and 196 (blob 597a1877 at f23078e0 to 40992578, 28 additions and 3 deletions). muesli-search-bar.swift is unchanged from f23078e0 (blob c299eb88) and already carries enum MuesliMatchCount at line 47. The restingText hook is documented at `A/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift:93` and defined on `MuesliInlineTextCell` at `A/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift:66` with its property at line 78. The header-only pointer `muesli-inline-table.swift` was deleted in the round 2 review fix. DesignSystemMoleculeTests passed in scratch/gate1.log.
- [x] T005 Add the chart roles `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and `chartSequential1` to `chartSequential5`, the warning notice roles `warningTintRest` and `warningBorder`, and the shared focus ring width and gap metrics to `A/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` and `A/sources/muesli-native-app/muesli-control-styles.swift`, and export the theme roles and lengths to `DS/tokens/tokens.json`. Verify: `rg -n 'chartGrid|chartAxisLabel|chartCrosshair|chartSeries|chartSequential1|warningTintRest|warningBorder' A/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` prints each role and the same names appear in `DS/tokens/tokens.json`. Evidence: muesli-theme.swift and tokens.json carry chartGrid through chartSequential5, warningTintRest, warningBorder and focusRingWidth and focusRingGap, DesignTokenExportTests passed.
- [x] T006 Add the new highlight test suite `MuesliSearchHighlightTests` with the `@Suite("Muesli search highlight")` display name in `T/muesli-search-highlight-tests.swift` pinning foreground colour, medium weight, background role, case-insensitive and diacritic-insensitive matching, joined words, merged ranges, explicit ranges, existing attributed content, preserved links, markdown, grapheme boundaries and selection, folded accents and case, emoji, multiple and overlapping terms, truncated FTS snippets, no match, clearing, focus, singular and plural counts, route parity and the "1 match" and "N matches" wording, delete `T/search-excerpt-highlight-tests.swift`, update `T/muesli-search-bar-tests.swift`, and register the suite in `scripts/fork.sh` `TEST_FILTERS`. Verify: `rg -n '@Suite\("Muesli search highlight"\)|struct MuesliSearchHighlightTests' T/muesli-search-highlight-tests.swift` prints both lines, `rg -n 'MuesliSearchHighlightTests' scripts/fork.sh` prints a line and `test ! -e T/search-excerpt-highlight-tests.swift` exits 0. Evidence: muesli-search-highlight-tests.swift declares @Suite("Muesli search highlight") and MuesliSearchHighlightTests, scripts/fork.sh registers it, old excerpt test deleted.
- [x] T007 Create `DS/DESIGN.md` as the app style reference covering token tiers, type scale, spacing scale, radii, motion including the exact bklit chart motion values and reduced motion mapping, component tiers, the search highlight and the dark theme rules. It also records the palette to semantic theme to local metrics path, the atom to molecule to organism dependencies, one owner per pattern, slots and variants over copies, state and accessibility, motion, search, rendering and review, sk-code conventions with short inline reasons at non-obvious decisions, lane obligations to identify reused patterns, update affected component docs, examples and tests in the same change and justify new components, reviews for duplicated private views, inverted imports, MuesliActionPanel bypasses, unexported roles and unexplained literal exceptions, and re-running token export and comparing generated files without moving numbers into unscanned helpers. Verify: `test -s DS/DESIGN.md` exits 0 and `rg -n '1100 ms|450 ms|900 ms|1\\.4 s|stiffness 300|damping 20|120 ms|500 ms|accessibilityReduceMotion|one owner|unscanned helpers' DS/DESIGN.md` prints a line for each value. Evidence: app/design-system/DESIGN.md exists with all required terms and motion values.
- [x] T008 Add the discoverable `app/DESIGN.md` relative pointer to `design-system/DESIGN.md` and link it from `app/README.md`. Verify: `test -s app/DESIGN.md` exits 0 and `rg -n 'design-system/DESIGN.md' app/DESIGN.md` prints a match and `rg -n 'DESIGN.md' app/README.md` prints a match. Evidence: app/DESIGN.md points to design-system/DESIGN.md and app/README.md links it.
- [x] T009 Keep core FTS5 marker parsing and match counts free of SwiftUI dependencies in `muesli-core` (`app/muesli-native/sources/muesli-core/global-search-match-text.swift`, `global-search-index.swift`, `global-search-service.swift`), keep `MuesliMatchCount` as the one count formatter, and add range, attributed content and route parity cases to `MuesliSearchHighlightTests` and the core match tests. Verify: `rg -n 'import SwiftUI|import AppKit' app/muesli-native/sources/muesli-core/global-search-match-text.swift app/muesli-native/sources/muesli-core/global-search-index.swift app/muesli-native/sources/muesli-core/global-search-service.swift` prints no lines and the named tests pass. Evidence: muesli-core global search files import no SwiftUI or AppKit and route parity cases pass in MuesliSearchHighlightTests.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Approved boards and audit findings

- [x] T010 Recording alerts board (`REQ-B01`, `REQ-H01`, `REQ-H02`, `REQ-M01`, and the recording and today-card findings): update `A/sources/muesli-native-app/meeting-discard.swift`, `muesli-recording-confirmation.swift`, `today-card-action.swift`, `meetings-today-overview.swift`, `recording-pause-button.swift` and `design-system/atoms/muesli-button-style.swift` for the four board states, processing named explicitly, a separate Discard step, destructive tint contrast, the visible off-default checkbox with both outcome messages, the processing spinner cue, focus return on cancel, the card duration and reason, recording controls and today card hover, pressed and compressed rules. Verify: `rg -n 'Stop and process instead|Keep my written notes as a note-only meeting|Opens a separate confirmation' A/sources/muesli-native-app` prints a line for each string and `MeetingDiscardTests` passes. Evidence: recording and discard board copy, key roles, confirmation model and tests are in place, gaps recorded in scratch/findings-coverage.md.
- [x] T011 Capture mode board (`REQ-B02`, `REQ-H03`, `REQ-M03`, `REQ-L04`): update `A/sources/muesli-native-app/meeting-capture-mode-control.swift`, `floating-meeting-transcript-panel.swift`, `design-system/molecules/muesli-notice.swift` and `transcript-bubble.swift` for the pending, refused and retry states, the actual mode, failed request and Retry text, single announcement without moving focus, warning tint and border roles, capture selector at actual size rows and speaker trigger clarity. Verify: `rg -n 'Couldn.t switch to Live meeting|Call audio is off|Waiting for call audio' A/sources/muesli-native-app` prints a line for each string and `MeetingCaptureModeControlTests` passes. Evidence: capture pending and refused notice copy, Retry and floating panel notice are in place and MeetingCaptureModeControlTests passed, gaps recorded in scratch/findings-coverage.md.
- [x] T012 Button states board (`REQ-B03`, `REQ-H04`, `REQ-M04`, `REQ-M05`, `REQ-M06`, `REQ-M07`, `REQ-M18`, `REQ-M19`, `REQ-L05`, `REQ-L14`, `REQ-L15`, `REQ-L16`, `REQ-L17`): update `A/sources/muesli-native-app/muesli-control-styles.swift` (including the capsule shape and `muesliSelectionOutline`), `A/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift` (whose capsule `tinted` and `quiet` chrome hosts the REQ-M18 filter chips, as there is no separate chip component file), `design-system/atoms/muesli-icon-button.swift`, `design-system/atoms/muesli-floating-glass-button-style.swift`, `design-system/atoms/muesli-text-button.swift`, `design-system/atoms/muesli-switch-style.swift`, `design-system/molecules/muesli-scope-chip.swift`, `muesli-segmented-control.swift`, `muesli-underline-tabs.swift` and `muesli-toolbar-tabs.swift` for the 2 pt ring with 2 pt gap on every variant and selected control, intrinsic title sizing, one `textTertiary` disabled foreground, toggle glyph for selection, accessible names, muted disabled selection, keyed caps and tab focus specimens. Verify: `rg -n 'focusRingGap|focusRingWidth' A/sources/muesli-native-app/muesli-control-styles.swift A/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift` prints matches and `DesignSystemAtomTests` passes. Evidence: in 8b235528, muesli-button-style.swift draws the 2 pt ring with 2 pt gap and the disabled fill and ink changes (blob a708f584 at f23078e0 to 3be6019c, 27 additions and 16 deletions). muesli-control-styles.swift is unchanged from f23078e0 (blob 5b66e528) because MuesliControlShape.capsule at line 56 and muesliSelectionOutline at line 172 already existed at the lane start. The round 3 fix consumes `m.focusRingWidth` and `m.focusRingGap` directly at muesli-button-style.swift:181 and muesli-floating-glass-button-style.swift:43, and DesignSystemAtomTests.focusRingScalesOnce proves the metrics scale once. Button focus ring gap, disabled fill edge and ink, hover and press overlays are in place and DesignSystemAtomTests passed, gaps recorded in scratch/findings-coverage.md.
- [x] T013 Fields and editors board (`REQ-B04`, `REQ-H05`, `REQ-H06`, `REQ-H07`, `REQ-M08`, `REQ-M13`, `REQ-L13`): update `A/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift`, `muesli-form-parts.swift`, `design-system/molecules/muesli-search-bar.swift`, `design-system/organisms/muesli-editable-table.swift` and the Templates output layout host for persistent labels, linked correction messages, simultaneous focus and invalid rings, trailing numeric alignment, the preserved 8 pt multiline well, the unknown tag message with valid replacement, the app and model chip groups, the Keep instructions only alternative, editing cell error hold and search field focus context. Verify: `rg -n 'Enter a number without the x|Write at least one line before saving' A/sources/muesli-native-app` prints a line for each string, `rg -n 'Nearest allowed placeholder' A/sources/muesli-core/meeting-template-skeleton.swift` prints a line and `DesignSystemAtomTests` passes. Evidence: validation copy, MuesliFieldValidation, simultaneous edges and the unknown placeholder diagnostic with its nearest allowed placeholder suggestion are in place. The round 3 fix deleted the duplicate unknown tag block and its fixed attendees replacement from meeting-templates-view.swift so the validator diagnostic at line 1366 is the one correction, and MeetingTemplatesPageTests.saveValidationGatesSave pins the {{titel}} to {{title}} suggestion. DesignSystemAtomTests and MeetingTemplatesPageTests passed, gaps recorded in scratch/findings-coverage.md.
- [x] T014 Menus, navigation and actions findings (`REQ-M14` to `REQ-M21`, `REQ-M27`, `REQ-M28`, `REQ-L07`, `REQ-L11`, `REQ-L13`, `REQ-L30`): update `design-system/organisms/muesli-action-panel.swift`, `muesli-action-bar.swift`, `design-system/molecules/muesli-menu-label.swift`, `design-system/organisms/muesli-setting-control.swift`, `muesli-setting-row.swift`, `muesli-empty-state.swift`, `muesli-pane-header.swift`, `muesli-scope-chip.swift`, `muesli-item-context-menu.swift`, `muesli-menu-panel.swift`, `sidebar-view.swift`, `dashboard-sidebar-overlay.swift`, `meetings-view.swift`, `meeting-detail-view.swift`, `models-view.swift`, `design-system/molecules/muesli-notice.swift` and the switch and key cap atoms for readable unavailable commands with blockers, stacked action bars and states, menu label chevron rule, pop-up states, chip selection, disabled segmented selection, real sidebar sizes and overlay entries, notice Retry, empty state action, switch ring separation, the preparation banner in `meetings-view.swift` on the progress `MuesliNotice` with its spinner decorative when status is spoken, the inline meeting preparation status in `meeting-detail-view.swift` and the model preparing states in `models-view.swift`. Keep common actions always visible and clickable with Command-K as the power path, no common action reachable only through a shortcut menu and Return reserved for typing (REQ-F11, CC-14). Verify: `rg -n 'Retry' A/sources/muesli-native-app/design-system/molecules/muesli-notice.swift` prints a match, `rg -n 'Preparing transcription' A/sources/muesli-native-app/meetings-view.swift` prints a match, `rg -n 'MuesliShortcut\("k", \.command\)' A/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift` prints a match and `DesignSystemMoleculeTests` and `DesignSystemOrganismTests` pass. Evidence: notice warning style and Retry, action bar Command-K and preparation banner strings are verified, gaps recorded in scratch/findings-coverage.md.
- [x] T015 Lists, cards, identity, headers and playback findings (`REQ-M02`, `REQ-M09` to `REQ-M12`, `REQ-M22` to `REQ-M29`, `REQ-L01`, `REQ-L02`, `REQ-L03`, `REQ-L06`, `REQ-L08` to `REQ-L10`, `REQ-L12`, `REQ-L18` to `REQ-L29`, `REQ-L31`): update `design-system/organisms/muesli-date-field.swift`, `muesli-stepped-slider.swift`, `muesli-tile-grid.swift`, `meetings-folder-browser.swift`, `design-system/organisms/muesli-person-card.swift`, `muesli-avatar.swift`, `muesli-badge.swift`, `muesli-divider.swift`, `muesli-icon.swift`, `muesli-key-cap.swift`, `muesli-form-parts.swift`, `design-system/organisms/muesli-card.swift`, `muesli-player-controls.swift`, `muesli-list-row.swift`, `muesli-list-screen` host, `meeting-recording-player-view.swift`, `activity-list-components.swift`, `muesli-page-layout.swift`, `muesli-section-header.swift` and the dictionary parts and settings rows hosts for calendar sample and Escape, slider marks, tile specimens, folder tile focus, person card overflow, avatar initials, badge variants, divider, icon warning, key caps, hint geometry, date field correction, list screen fixture, meeting, dictation and section rows, card nesting, folder browser parts, page and pane headers, stats line, player controls and player. Verify: `rg -n 'Add tag|3 matches' A/sources/muesli-native-app` prints matches and `DesignSystemMoleculeTests` and `DesignSystemOrganismTests` pass. Evidence: component model and copy changes checked by DesignSystemMoleculeTests, DesignSystemOrganismTests and DesignSystemComponentTests, gaps recorded in scratch/findings-coverage.md.
- [x] T016 Write `PKT/scratch/findings-coverage.md` mapping all 4 boards, 7 High, 29 Medium and 31 Low requirements to the file and test or gallery specimen that proves each one. Verify: the file holds 4 board rows, 7 High rows, 29 Medium rows and 31 Low rows and `rg -c '^- ' PKT/scratch/findings-coverage.md` prints 71. Evidence: scratch/findings-coverage.md holds 71 bullet rows.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Design-system and product docs

- [x] T020 Update `DS/components.json` with a `Search highlight` entry for `MuesliSearchHighlight` and the changed axes, slots and models for every new or changed component, keeping parity and the unlisted view check enforced. Set each manifest `page` to `components/<name>/README.md`, keep `file` target-relative, keep `gallery` extensionless and add related source paths where needed. Verify: `rg -n '"name": "Search highlight"' DS/components.json` prints a line, every `page` ends with `/README.md` and `DesignSystemManifestTests` passes with zero findings. Evidence: components.json lists Search highlight and every folder page, DesignSystemManifestTests reported parity 0 finding(s) and unlisted 0 finding(s).
- [x] T021 Write or update the component folder `DS/components/<name>/README.md` for every component with the five headings, the five-heading `DS/README.md` entries with linked open-source references (Untitled UI first), and the `DS/muesli-design-system.html` anchors and specimens, including `#### Search highlight` and `id="search-highlight"`. Verify: `rg -n '^#### Search highlight$' DS/README.md` prints a line and `rg -n 'id="search-highlight"' DS/muesli-design-system.html` prints a line and `DesignSystemCatalogTests` passes. Evidence: README has #### Search highlight, HTML has id search-highlight and DesignSystemCatalogTests passed.
- [x] T022 Update `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md` and `A/sources/muesli-native-app/README.md` for the shared highlight, the match count style, chart roles, new tokens, `DESIGN.md` and the `app/DESIGN.md` pointer, the component folder layout and catalog tests and the component changes, and re-point moved feature catalog anchors. Verify: `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py` print their baselines (catalog violations=1, playbook violations=0, convention violations=0, README images PASS). Evidence: catalog violations=1, playbook violations=0, convention violations=0, README images RESULT: PASS.
- [x] T023 Update the token tests and mapping docs for the new roles and metrics and confirm the golden export stays in sync (`T/design-token-export-tests.swift`, `T/muesli-token-tier-tests.swift`, `T/muesli-mode-style-tests.swift`, `DS/styles/mapping.md`). Verify: `DesignTokenExportTests`, `MuesliTokenTierTests` and `MuesliModeStyleTests` pass in `scratch/gate1.log`. Evidence: DesignTokenExportTests, MuesliTokenTierTests and MuesliModeStyleTests passed in scratch/gate logs.
- [x] T024 Confirm no private tint helper is duplicated in the design system and document the consumer map for children 001 to 010 in `PKT/scratch/handoff-011.md`. Verify: `rg -n 'SearchExcerptHighlight|MeetingChatView\\.highlighted|highlightTerms|snippetText' A/sources/muesli-native-app/design-system` prints no lines and `test -s PKT/scratch/handoff-011.md` exits 0. Evidence: design-system has no private tint helper and scratch/handoff-011.md exists.
- [x] T025 Convert every component page into one folder `DS/components/<name>/README.md` moved from the flat `DS/components/<name>.md` with the five headings preserved, add relative symlinks with Git mode 120000 to every implementing Swift file in `A/sources/muesli-native-app/design-system/<tier>/` and to its gallery PNG in `app/assets/screenshots/components/dark/`, keep real Swift in the SwiftPM target and links pointing from docs to code only, and make each README embed its gallery image and link each Swift file by real relative path (REQ-F15). Update `components.json`, the README index, `muesli-design-system.html`, the render sheet, the screenshot index, the contact sheet, cross-links and generators to the folders. Verify: every manifest `page` exists under `DS/components/<name>/README.md`, every Swift and PNG link is a relative symlink with mode 120000 resolving inside `app`, and `DesignSystemManifestTests` and `DesignSystemCatalogTests` pass. Evidence: every manifest page exists under design-system/components/<name>/README.md with mode 120000 symlinks and README embeds and source links.
- [x] T026 Give every component a clearly identified dedicated gallery render and PNG under `app/assets/screenshots/components/dark/`, keep shared sheets as extras, add a gallery to the render sheet for components that lack one, reconcile the 3 pages absent from `components.json` (`keyed-segments.md`, `segmented-switch.md`, `setting-row.md`), and update the render sheet, screenshot index and contact sheet (REQ-F16). Verify: all 59 manifest records have their own `gallery` PNG present, the 3 orphan pages are registered or removed, and `check_set.py` passes with plain `python3`. Evidence: 85 component PNGs on disk cover all 60 manifest galleries plus 25 extras and check_set.py printed RESULT: PASS.
- [x] T027 Extend `DesignSystemCatalogTests` in `T/design-system-catalog-tests.swift` for actual atom, molecule and organism classification, exact manifest, folder, source and render sets, correct relative symlink target and Git mode 120000, real image decode, exact embedded gallery and source links, and rejection fixtures for escaped, swapped, dangling, orphan, duplicate-placeholder and missing entries, then run a clean checkout, staged rsync, Swift tests, an Xcode release build, docs links and an incremental rebuild after a source edit (REQ-F17). Verify: `DesignSystemCatalogTests` passes with the new fixture cases and the clean checkout, staged rsync, Swift test, Xcode release, docs link and incremental rebuild checks record pass. Evidence: DesignSystemCatalogTests fixture and live cases passed, clean checkout staged rsync and incremental checks recorded in implementation-summary.md.
- [x] T028 Rescan new Veil and 115 surfaces by filtering and attributed text usage, not just symbol names, verify the competing helpers named in parent section 5.1 are removed by their owning children, add route parity tests for folded accents and case, emoji, joined, multiple and overlapping terms, truncated FTS snippets, no match, clearing, focus, singular and plural counts and equivalent rendered runs per route, excluding ordinary selection and syntax styles (REQ-F20). Verify: the rescan and `MuesliSearchHighlightTests` route parity cases pass and the ledger helper scan prints no remaining private tint helper. Evidence: ledger rescan and MuesliSearchHighlightTests route parity cases passed.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Renders, verification, packet and Mistral review

- [x] T030 Re-render every dedicated component gallery and the changed affected screens under `app/assets/screenshots/components/dark/` and `app/assets/screenshots/screens/dark/`, including the dedicated gallery for any component that previously shared a stem, update the render sheet and both `index.md` and `contact-sheet.html`, run `check_set.py` with plain python3, and save the render log to `PKT/scratch/render.log` with `head=<sha>`, `SCREENSHOT-RENDER wrote <n> pictures`, `render exit=0` and no `recorded an issue`. Verify: `check_set.py` prints `RESULT: PASS`, every component folder links its dedicated PNG, and the Recording, Capture, Buttons and Validation surface galleries are present and indexed. Evidence: scratch/render.log has SCREENSHOT-RENDER wrote 37 pictures, render exit=0 and no recorded an issue, check-set.log RESULT: PASS.
- [x] T031 Record the side-by-side check of each of the four approved boards against the re-rendered component galleries in `PKT/scratch/side-by-side.md`, with one row per board naming the board path, the render paths, the surface differences checked and the result. Verify: `rg -c 'Recording|Capture|Buttons|Validation' PKT/scratch/side-by-side.md` prints at least 4 and each row reads Pass. Evidence: scratch/side-by-side.md records Recording, Capture, Buttons and Validation rows with Pass decisions and recorded differences.
- [x] T041 Write 011's four board rows for Recording, Capture, Buttons and Validation into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` as entries in the top-level `boards` list with `child` set to `011-component-library-and-search-highlight`, `board` set to the board name, unique `source_id` `builds/audit-components/project/<Board>.dc.html` for Recording, Capture, Buttons and Validation and its SHA-256 `source_hash`, `viewport` `1200x900`, `region`, `fixture`, `state`, production `route`, `owner`, `test`, `render_path` and SHA-256 `render_hash` of the re-rendered PNG under `app/assets/screenshots/components/dark/`, `code_sha` from the commit that produced the renders, `side_by_side` `Pass` and `fixes` listing every requirement id covered so the 4 board requirements and all 67 findings map to one of the four rows, preserving any rows for other children (REQ-F21, parent CC-13). Verify: `rg -c '"child"[[:space:]]*:[[:space:]]*"011-component-library-and-search-highlight"' specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` prints 4 and done-check leg 9 prints OK with the four complete rows, matching source and render hashes, 1200x900 viewport, bound code SHAs, Pass decisions and all 67 findings mapped. Evidence: board-ledger.json holds 4 complete 011 rows with source and render hashes, 1200x900 viewport, bound code SHA, Pass and all 67 findings mapped.
- [x] T032 Build with `scripts/fork.sh build` and save `PKT/scratch/build.log` with `head=<sha>`, the fork `ok` line and `build exit=0`. Verify: `tail -n 1 PKT/scratch/build.log` prints `build exit=0` and `rg -n '^ok ' PKT/scratch/build.log` prints one line. Evidence: scratch/build.log has the fork ok line and build exit=0 under a bound head.
- [x] T033 Run the gate twice from the final tree with `gate.sh`, saving `PKT/scratch/gate1.log` and `PKT/scratch/gate2.log`, each with `head=<sha>` and `gate exit=0`, zero failures, equal counts at or above 3182 tests, and the manifest parity and unlisted findings at zero. Verify: both logs show `Test run with [0-9]+ tests in [0-9]+ suites passed` with equal counts and the new and design-system suites passed. Evidence: scratch/gate1.log and scratch/gate2.log passed with zero failures, equal counts at or above 3182 tests and zero manifest findings.
- [x] T034 Run `scripts/done-check.sh` and save `PKT/scratch/done-check.log`. Verify: every automated leg reads OK and only the Manual and VoiceOver rows read FAIL. Evidence: scratch/done-check.log has every automated leg OK with only Manual and VoiceOver rows open.
- [x] T035 Run `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive`. Verify: it prints exactly one `RESULT: PASSED`. Evidence: scratch/validate.log prints RESULT: PASSED.
- [x] T036 Write `PKT/implementation-summary.md`, tick the checklist rows with evidence and mark each acceptance criterion `Met` or `Deferred to the operator` with its evidence, then re-run the strict validator. Verify: `rg -n 'RESULT: PASSED' PKT/scratch/validate.log` prints a line and every `[x]` line in `PKT/tasks.md` and `PKT/checklist.md` names its evidence. Evidence: implementation-summary.md written, checklist and acceptance rows updated and validator rerun in scratch/validate.log.
- [O] T037 Operator manual and VoiceOver checks in the installed app (`PKT/scratch/manual.md`): record Tab focus on primary and raised buttons, the recording and discard sheets, the capture refusal and Retry, field error and editor VoiceOver associations, search highlight and match count reading, and the changed component keyboard paths. This row is the operator's.
- [x] T038 Mistral review of the component architecture: tiers, atom, molecule and organism placement, one shared component per pattern, no page-local copies, manifest parity, the `MuesliSearchHighlight` contract, token tiers and DESIGN.md alignment (`PKT/scratch/mistral-architecture-review.md`). Verify: the review file exists and every finding is fixed or cited in `PKT/scratch/findings-coverage.md`. Evidence: scratch/mistral-architecture-review.md exists with findings fixed or cited.
- [x] T039 Mistral review of code style following `sk-code`: module headers, MARK sections, naming, dead code, state handling, accessibility idioms, design-system token use and ratchet at baseline (`PKT/scratch/mistral-style-review.md`). Verify: the review file exists and every finding is fixed or cited. Evidence: scratch/mistral-style-review.md exists with findings fixed or cited.
- [x] T040 Mistral review of code comments: comments explain the durable why, remain accurate, and name no packet, task, requirement or acceptance id (`PKT/scratch/mistral-comments-review.md`). Verify: the review file exists, its findings are closed and `rg -n 'packet|T0[0-9]{2}|REQ-|AC-|CHK-|specs/system'` over added comments in the packet diff prints no id leaks. Evidence: scratch/mistral-comments-review.md exists with no id leaks.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- All P0 and P1 checklist items are complete with evidence before the packet closes.
- T037 is the operator's row after an install when nothing is recording.
- The three Mistral reviews T038, T039 and T040 close before the build lane reports done.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-101 [P0] Requirements documented in `spec.md` with the four boards and all 67 findings mapped to REQ ids
- [ ] CHK-102 [P0] Approach defined in `plan.md`, `DESIGN.md` and the four approved board sources read
- [ ] CHK-103 [P1] Baseline captured at the build head and the call-site ledger mapped to owners
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] `DesignSystemConventionTests` reports 0 violations and the ratchet never rises above `design-system-baseline.tsv`
- [ ] CHK-111 [P1] Theme roles and component metrics only in new and changed code, no raw colour, radius, spacing, type or motion literal
- [ ] CHK-112 [P1] Code comments keep the durable why and name no packet, task, requirement or acceptance id
- [ ] CHK-113 [P0] No new native dropdown, menu, picker or context menu is added
- [ ] CHK-114 [P0] Shared search highlight component, token and test exist and `MuesliListRow`, `MuesliMatchCount` and the field and inline table hooks use them
- [ ] CHK-115 [P0] Chart roles and board tokens are in `tokens.json`, and `DESIGN.md` records the exact bklit motion values
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `MuesliSearchHighlightTests` and the updated `MuesliSearchBarTests` pass and are in `TEST_FILTERS`
- [ ] CHK-121 [P0] `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `MuesliTokenTierTests`, `DesignSystemComponentsTests` and `MuesliModeStyleTests` pass with zero findings
- [ ] CHK-122 [P0] Two gate runs pass with zero failures and equal counts at or above 3182 tests
- [ ] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set and the four board surface galleries are indexed
- [ ] CHK-124 [P0] Side-by-side check of the four approved boards is recorded with render paths and result
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P1] No colleague name, real meeting title, email address or third-party image is tracked in the packet or fixtures
- [ ] CHK-131 [P1] All fixtures are invented and no meeting content leaves this Mac
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] `DESIGN.md`, component pages, README, `muesli-design-system.html`, feature catalog, playbook, changelog and `ARCHITECTURE.md` are aligned
- [ ] CHK-141 [P0] Design-system manifest, README and HTML match `components.json` and the `tokens.json` golden export
- [ ] CHK-142 [P0] `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`
- [ ] CHK-143 [P0] `scripts/done-check.sh` passes every automated leg, with only the operator manual rows left open
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] The new shared component file lives under `A/sources/muesli-native-app/design-system/` and no page-local copies are added
- [ ] CHK-151 [P1] Packet docs, scripts and scratch logs live in the packet folder
- [ ] CHK-152 [P0] Mistral review of component architecture is recorded and its findings are closed
- [ ] CHK-153 [P0] Mistral review of code style is recorded and its findings are closed
- [ ] CHK-154 [P0] Mistral review of code comments is recorded and its findings are closed
- [ ] CHK-155 [P0] Every component has one folder `DS/components/<name>/` with its README moved from the flat page and relative symlinks with Git mode 120000 to its real Swift files in the SwiftPM target and its dedicated gallery PNG
- [ ] CHK-156 [P0] Each component README embeds its gallery by real relative path and links each Swift file by real relative path, and `components.json`, the README index, the HTML catalogue, render sheet and generators point at the folders
- [ ] CHK-157 [P0] Every component has a clearly identified dedicated gallery render and PNG, shared sheets stay extras, the 3 orphan pages are reconciled and the render sheet, screenshot index and contact sheet are updated
- [ ] CHK-158 [P0] `DesignSystemCatalogTests` enforces actual atom, molecule and organism classification, exact manifest, folder, source and render sets, symlink target and Git mode 120000, real image decode, exact embedded gallery and source links, and rejects escaped, swapped, dangling, orphan, duplicate-placeholder and missing entries with fixtures
- [ ] CHK-159 [P0] The clean checkout, staged rsync, Swift tests, Xcode release, docs links and incremental rebuild after a source edit are checked and recorded
- [ ] CHK-160 [P0] `app/DESIGN.md` points to `design-system/DESIGN.md`, `app/README.md` links it, and `DESIGN.md` records the expanded architecture, ownership, slots, state, accessibility, motion, search, rendering and review guidance
- [ ] CHK-161 [P0] `MuesliSearchHighlight` accepts explicit ranges and existing attributed content, preserves links, markdown, grapheme boundaries and selection, core FTS parsing and counts stay free of UI dependencies, one count formatter owns wording and the route parity tests and ledger rescan pass
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks pass before closure. The only open items allowed are the operator's Manual and VoiceOver rows in `scratch/manual.md`.
- The three Mistral reviews T038, T039 and T040 each close with a recorded row in `checklist.md`.
<!-- /ANCHOR:summary -->
