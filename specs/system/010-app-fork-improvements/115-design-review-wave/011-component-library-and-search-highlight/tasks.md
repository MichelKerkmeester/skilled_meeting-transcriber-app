---
title: "Tasks: Phase 011: component library and search highlight"
description: "Task Format: T### Description (file path). Verify: <command> prints <expected output>. The ordered build plan for the component-library foundation, the shared search highlight, chart roles, DESIGN.md, the four approved boards, the 67 audit findings, doc updates, renders, gates, done-check and the three Mistral reviews."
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

- [ ] T001 Read the four approved boards in `builds/audit-components/project/`, `AUDIT.md` and `DESIGN-NOTES.md`, read `bklit-chart-research.md`, the parent call-site ledger and the design-system manifest, and record the build head baseline in `PKT/scratch/baseline.md` (component count, component gallery count, screen render count, gate test count). Verify: `test -s PKT/scratch/baseline.md` exits 0 and `git status --short` prints nothing before the first code edit.
- [ ] T002 Replace `searchMatchOpacity` and `searchMatch` with the one `searchHighlight` role in `A/sources/muesli-native-app/design-system/tokens/muesli-theme.swift`, repoint every compile-time reference to the removed names across `A/sources` and `T` so the tree builds, update the role expectations in `T/muesli-token-tier-tests.swift` and `T/design-token-export-tests.swift`, and regenerate `DS/tokens/tokens.json` with the command the export test prints. Verify: `rg -n 'searchMatchOpacity|static var searchMatch' A` prints no lines and `rg -n '"searchHighlight"' DS/tokens/tokens.json` prints a match.
- [ ] T003 Create the shared search highlight component and logic `MuesliSearchHighlight` in `A/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` with `terms(in:)`, `ranges(in:terms:)`, `attributed(_:terms:)` and `highlighted(_:terms:)`, 2 or more letters or digits, lowercased deduped longest-first terms, whole joined tokens and parts, case-insensitive and diacritic-insensitive matching, merged ranges across one joining mark, `textPrimary` medium weight and `MuesliTheme.searchHighlight` background. Verify: `rg -n 'struct MuesliSearchHighlight|enum MuesliSearchHighlightLogic' A/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` prints both lines.
- [ ] T004 Point `MuesliListRow` title, subtitle and excerpt slots at `MuesliSearchHighlight` (`A/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift`), turn `MuesliMatchCount` into the documented one count style in `A/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift`, and keep the `restingText` hooks in `A/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift` and `A/sources/muesli-native-app/muesli-inline-table.swift` documented for shared highlight use. Verify: `rg -n 'MuesliSearchHighlight' A/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` prints a match and `rg -n 'SearchExcerptHighlight' A/sources/muesli-native-app/design-system` prints no lines.
- [ ] T005 Add the chart roles `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and `chartSequential1` to `chartSequential5`, the warning notice roles `warningTintRest` and `warningBorder`, and the shared focus ring width and gap metrics to `A/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` and `A/sources/muesli-native-app/muesli-control-styles.swift`, and export the theme roles and lengths to `DS/tokens/tokens.json`. Verify: `rg -n 'chartGrid|chartAxisLabel|chartCrosshair|chartSeries|chartSequential1|warningTintRest|warningBorder' A/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` prints each role and the same names appear in `DS/tokens/tokens.json`.
- [ ] T006 Add the new highlight test suite `MuesliSearchHighlightTests` in `T/muesli-search-highlight-tests.swift` pinning foreground colour, medium weight, background role, case-insensitive and diacritic-insensitive matching, joined words, merged ranges and the "1 match" and "N matches" wording, delete `T/search-excerpt-highlight-tests.swift`, update `T/muesli-search-bar-tests.swift`, and register the suite in `scripts/fork.sh` `TEST_FILTERS`. Verify: `rg -n 'MuesliSearchHighlightTests' scripts/fork.sh` prints a line and `test ! -e T/search-excerpt-highlight-tests.swift` exits 0.
- [ ] T007 Create `DS/DESIGN.md` as the app style reference covering token tiers, type scale, spacing scale, radii, motion including the exact bklit chart motion values and reduced motion mapping, component tiers, the search highlight and the dark theme rules. Verify: `test -s DS/DESIGN.md` exits 0 and `rg -n '1100 ms|450 ms|900 ms|1\\.4 s|stiffness 300|damping 20|120 ms|500 ms|accessibilityReduceMotion' DS/DESIGN.md` prints a line for each value.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Approved boards and audit findings

- [ ] T010 Recording alerts board (`REQ-B01`, `REQ-H01`, `REQ-H02`, `REQ-M01`, and the recording and today-card findings): update `A/sources/muesli-native-app/meeting-discard.swift`, `muesli-recording-confirmation.swift`, `today-card-action.swift`, `meetings-today-overview.swift`, `recording-pause-button.swift` and `design-system/atoms/muesli-button-style.swift` for the four board states, processing named explicitly, a separate Discard step, destructive tint contrast, the visible off-default checkbox with both outcome messages, the processing spinner cue, focus return on cancel, the card duration and reason, recording controls and today card hover, pressed and compressed rules. Verify: `rg -n 'Stop and process instead|Keep my written notes as a note-only meeting|Opens a separate confirmation' A/sources/muesli-native-app` prints a line for each string and `MeetingDiscardTests` passes.
- [ ] T011 Capture mode board (`REQ-B02`, `REQ-H03`, `REQ-M03`, `REQ-L04`): update `A/sources/muesli-native-app/meeting-capture-mode-control.swift`, `floating-meeting-transcript-panel.swift`, `design-system/molecules/muesli-notice.swift` and `transcript-bubble.swift` for the pending, refused and retry states, the actual mode, failed request and Retry text, single announcement without moving focus, warning tint and border roles, capture selector at actual size rows and speaker trigger clarity. Verify: `rg -n 'Couldn.t switch to Live meeting|Call audio is off|Waiting for call audio' A/sources/muesli-native-app` prints a line for each string and `MeetingCaptureModeControlTests` passes.
- [ ] T012 Button states board (`REQ-B03`, `REQ-H04`, `REQ-M04`, `REQ-M05`, `REQ-M06`, `REQ-M07`, `REQ-M18`, `REQ-M19`, `REQ-L05`, `REQ-L14`, `REQ-L15`, `REQ-L16`, `REQ-L17`): update `A/sources/muesli-native-app/muesli-control-styles.swift` and the button, icon button, floating glass, text button, switch, chip, scope chip, segmented control, underline tabs and toolbar tabs files for the 2 pt ring with 2 pt gap on every variant and selected control, intrinsic title sizing, one `textTertiary` disabled foreground, toggle glyph for selection, accessible names, muted disabled selection, keyed caps and tab focus specimens. Verify: `rg -n 'focusRingGap|focusRingWidth' A/sources/muesli-native-app/muesli-control-styles.swift A/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift` prints matches and `DesignSystemAtomTests` passes.
- [ ] T013 Fields and editors board (`REQ-B04`, `REQ-H05`, `REQ-H06`, `REQ-H07`, `REQ-M08`, `REQ-M13`, `REQ-L13`): update `A/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift`, `muesli-form-parts.swift`, `design-system/molecules/muesli-search-bar.swift`, `muesli-inline-table.swift` and the Templates output layout host for persistent labels, linked correction messages, simultaneous focus and invalid rings, trailing numeric alignment, the preserved 8 pt multiline well, the unknown tag message with valid replacement, the app and model chip groups, the Keep instructions only alternative, editing cell error hold and search field focus context. Verify: `rg -n 'Enter a number without the x|Write at least one line before saving|Unknown tag' A/sources/muesli-native-app` prints a line for each string and `DesignSystemAtomTests` passes.
- [ ] T014 Menus, navigation and actions findings (`REQ-M14` to `REQ-M21`, `REQ-M27`, `REQ-M28`, `REQ-L07`, `REQ-L11`, `REQ-L13`, `REQ-L30`): update `design-system/organisms/muesli-action-panel.swift`, `muesli-action-bar.swift`, `design-system/molecules/muesli-menu-label.swift`, `muesli-setting-control.swift`, `muesli-setting-row.swift`, `muesli-empty-state.swift`, `muesli-pane-header.swift`, `muesli-scope-chip.swift`, `muesli-item-context-menu.swift`, `muesli-menu-panel.swift`, `sidebar-view.swift`, `dashboard-sidebar-overlay.swift`, `meeting-preparation-banner.swift` and the switch and key cap atoms for readable unavailable commands with blockers, stacked action bars and states, menu label chevron rule, pop-up states, chip selection, disabled segmented selection, real sidebar sizes and overlay entries, notice Retry, empty state action, switch ring separation and preparation banner. Verify: `rg -n 'Retry' A/sources/muesli-native-app/design-system/molecules/muesli-notice.swift` prints a match and `DesignSystemMoleculeTests` and `DesignSystemOrganismTests` pass.
- [ ] T015 Lists, cards, identity, headers and playback findings (`REQ-M02`, `REQ-M09` to `REQ-M12`, `REQ-M22` to `REQ-M29`, `REQ-L01`, `REQ-L02`, `REQ-L03`, `REQ-L06`, `REQ-L08` to `REQ-L10`, `REQ-L12`, `REQ-L18` to `REQ-L29`, `REQ-L31`): update `muesli-date-field.swift`, `muesli-stepped-slider.swift`, `muesli-tile-grid.swift`, `meetings-folder-browser.swift`, `muesli-person-card.swift`, `muesli-avatar.swift`, `muesli-badge.swift`, `muesli-divider.swift`, `muesli-icon.swift`, `muesli-key-cap.swift`, `muesli-form-parts.swift`, `design-system/organisms/muesli-card.swift`, `muesli-player-controls.swift`, `muesli-list-row.swift`, `muesli-list-screen` host, `meeting-recording-player-view.swift`, `activity-list-components.swift`, `muesli-page-layout.swift`, `muesli-section-header.swift` and the dictionary parts and settings rows hosts for calendar sample and Escape, slider marks, tile specimens, folder tile focus, person card overflow, avatar initials, badge variants, divider, icon warning, key caps, hint geometry, date field correction, list screen fixture, meeting, dictation and section rows, card nesting, folder browser parts, page and pane headers, stats line, player controls and player. Verify: `rg -n 'Add tag|3 matches' A/sources/muesli-native-app` prints matches and `DesignSystemMoleculeTests` and `DesignSystemOrganismTests` pass.
- [ ] T016 Write `PKT/scratch/findings-coverage.md` mapping all 4 boards, 7 High, 29 Medium and 31 Low requirements to the file and test or gallery specimen that proves each one. Verify: the file holds 4 board rows, 7 High rows, 29 Medium rows and 31 Low rows and `rg -c '^- ' PKT/scratch/findings-coverage.md` prints 71.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Design-system and product docs

- [ ] T020 Update `DS/components.json` with a `Search highlight` entry for `MuesliSearchHighlight` and the changed axes, slots and models for every new or changed component, keeping parity and the unlisted view check enforced. Verify: `rg -n '"name": "Search highlight"' DS/components.json` prints a line and `DesignSystemManifestTests` passes with zero findings.
- [ ] T021 Write or update the component page under `DS/components/` for every new or changed component with the five headings, the five-heading `DS/README.md` entries with linked open-source references (Untitled UI first), and the `DS/muesli-design-system.html` anchors and specimens, including `#### Search highlight` and `id="search-highlight"`. Verify: `rg -n '^#### Search highlight$' DS/README.md` prints a line and `rg -n 'id="search-highlight"' DS/muesli-design-system.html` prints a line and `DesignSystemCatalogTests` passes.
- [ ] T022 Update `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md` and `A/sources/muesli-native-app/README.md` for the shared highlight, the match count style, chart roles, new tokens, `DESIGN.md` and the component changes, and re-point moved feature catalog anchors. Verify: `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py` print their baselines (catalog violations=1, playbook violations=0, convention violations=0, README images PASS).
- [ ] T023 Update the token tests and mapping docs for the new roles and metrics and confirm the golden export stays in sync (`T/design-token-export-tests.swift`, `T/muesli-token-tier-tests.swift`, `T/muesli-mode-style-tests.swift`, `DS/styles/mapping.md`). Verify: `DesignTokenExportTests`, `MuesliTokenTierTests` and `MuesliModeStyleTests` pass in `scratch/gate1.log`.
- [ ] T024 Confirm no private tint helper is duplicated in the design system and document the consumer map for children 001 to 010 in `PKT/scratch/handoff-011.md`. Verify: `rg -n 'SearchExcerptHighlight|MeetingChatView\\.highlighted|highlightTerms|snippetText' A/sources/muesli-native-app/design-system` prints no lines and `test -s PKT/scratch/handoff-011.md` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Renders, verification, packet and Mistral review

- [ ] T030 Re-render the changed component galleries and affected screens under `app/assets/screenshots/components/dark/` and `app/assets/screenshots/screens/dark/`, update both `index.md` and `contact-sheet.html`, run `check_set.py` with plain python3, and save the render log to `PKT/scratch/render.log` with `head=<sha>`, `SCREENSHOT-RENDER wrote <n> pictures`, `render exit=0` and no `recorded an issue`. Verify: `check_set.py` prints `RESULT: PASS` and the Recording, Capture, Buttons and Validation surface galleries are present and indexed.
- [ ] T031 Record the side-by-side check of each of the four approved boards against the re-rendered component galleries in `PKT/scratch/side-by-side.md`, with one row per board naming the board path, the render paths, the surface differences checked and the result. Verify: `rg -c 'Recording|Capture|Buttons|Validation' PKT/scratch/side-by-side.md` prints at least 4 and each row reads Pass.
- [ ] T032 Build with `scripts/fork.sh build` and save `PKT/scratch/build.log` with `head=<sha>`, the fork `ok` line and `build exit=0`. Verify: `tail -n 1 PKT/scratch/build.log` prints `build exit=0` and `rg -n '^ok ' PKT/scratch/build.log` prints one line.
- [ ] T033 Run the gate twice from the final tree with `gate.sh`, saving `PKT/scratch/gate1.log` and `PKT/scratch/gate2.log`, each with `head=<sha>` and `gate exit=0`, zero failures, equal counts at or above 3182 tests, and the manifest parity and unlisted findings at zero. Verify: both logs show `Test run with [0-9]+ tests in [0-9]+ suites passed` with equal counts and the new and design-system suites passed.
- [ ] T034 Run `scripts/done-check.sh` and save `PKT/scratch/done-check.log`. Verify: every automated leg reads OK and only the Manual and VoiceOver rows read FAIL.
- [ ] T035 Run `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive`. Verify: it prints exactly one `RESULT: PASSED`.
- [ ] T036 Write `PKT/implementation-summary.md`, tick the checklist rows with evidence and mark each acceptance criterion `Met` or `Deferred to the operator` with its evidence, then re-run the strict validator. Verify: `rg -n 'RESULT: PASSED' PKT/scratch/validate.log` prints a line and every `[x]` line in `PKT/tasks.md` and `PKT/checklist.md` names its evidence.
- [O] T037 Operator manual and VoiceOver checks in the installed app (`PKT/scratch/manual.md`): record Tab focus on primary and raised buttons, the recording and discard sheets, the capture refusal and Retry, field error and editor VoiceOver associations, search highlight and match count reading, and the changed component keyboard paths. This row is the operator's.
- [ ] T038 Mistral review of the component architecture: tiers, atom, molecule and organism placement, one shared component per pattern, no page-local copies, manifest parity, the `MuesliSearchHighlight` contract, token tiers and DESIGN.md alignment (`PKT/scratch/mistral-architecture-review.md`). Verify: the review file exists and every finding is fixed or cited in `PKT/scratch/findings-coverage.md`.
- [ ] T039 Mistral review of code style following `sk-code`: module headers, MARK sections, naming, dead code, state handling, accessibility idioms, design-system token use and ratchet at baseline (`PKT/scratch/mistral-style-review.md`). Verify: the review file exists and every finding is fixed or cited.
- [ ] T040 Mistral review of code comments: comments explain the durable why, remain accurate, and name no packet, task, requirement or acceptance id (`PKT/scratch/mistral-comments-review.md`). Verify: the review file exists, its findings are closed and `rg -n 'packet|T0[0-9]{2}|REQ-|AC-|CHK-|specs/system'` over added comments in the packet diff prints no id leaks.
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
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks pass before closure. The only open items allowed are the operator's Manual and VoiceOver rows in `scratch/manual.md`.
- The three Mistral reviews T038, T039 and T040 each close with a recorded row in `checklist.md`.
<!-- /ANCHOR:summary -->
