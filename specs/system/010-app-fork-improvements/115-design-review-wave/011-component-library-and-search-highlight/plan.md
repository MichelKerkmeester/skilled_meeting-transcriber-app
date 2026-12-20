---
title: "Implementation Plan: Phase 011: component library and search highlight"
description: "How the component-library foundation lands: the shared search highlight component with explicit range and attributed input API, theme role and match count style, chart roles and board tokens, component folders with relative Swift source and gallery symlinks, a dedicated gallery render per component, extended catalog tests, DESIGN.md and its app/DESIGN.md pointer, the four approved boards and 67 findings in shared components, the design-system manifest and docs, renders, gates, done-check and Mistral review."
trigger_phrases:
  - "component library and search highlight plan"
  - "shared search highlight plan"
  - "chart roles token plan"
  - "design system DESIGN.md plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 011: component library and search highlight

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing, JSON, Markdown and HTML |
| **Package** | `app/muesli-native`, targets `MuesliCore` and `MuesliNativeApp` |
| **Design system** | `app/design-system/` manifest, tokens, component folders `components/<name>/README.md` with relative symlinks, README index, HTML catalogue and render sheet |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice with `gate.sh` |
| **Base head** | `bb70798c` for planning, build lane starts from the wave branch commit recorded in `scratch/base-sha` (which already contains the packet docs) and lands 011 as a tested foundation commit before 001 to 010 build in parallel |
| **Tests** | `MuesliSearchHighlightTests`, `MuesliSearchBarTests`, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, `MuesliTokenTierTests`, `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignSystemComponentsTests` and the existing component suites |

### Overview

The work is one ordered pass over the shared design system and the components that audit-components reviewed. First land the shared foundation: the `searchHighlight` theme role replacing the old `searchMatchOpacity` and `searchMatch` pair, the `MuesliSearchHighlight` component and matching logic with explicit range and attributed content input, the one `MuesliMatchCount` style, the chart roles and the board tokens, the new highlight tests, `app/design-system/DESIGN.md` with its expanded architecture and review guidance and the `app/DESIGN.md` pointer. Then build the four approved boards and apply the remaining High, Medium and Low component findings in shared components and the component hosts they name. Then convert the flat component pages into one folder per component with relative symlinks to the real Swift files and gallery PNG, give every component a dedicated gallery render, extend `DesignSystemCatalogTests` and update the manifest, README index, HTML catalogue, render sheet, generators, tokens export, feature catalog, playbook, changelog and architecture. Finally re-render the changed component galleries and affected screens, record the side-by-side check against each approved board in the board ledger, rescan new Veil and 115 search surfaces and run the route parity and rejection fixture tests, build, run two gates, run the done-check, validate and finish with the three Mistral reviews.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- The four approved boards, `AUDIT.md`, `DESIGN-NOTES.md`, `bklit-chart-research.md`, the call-site ledger and the design-system baseline are read at the build head.
- The build head baseline is recorded in `scratch/baseline.md`: component count, component gallery count, screen render count and gate test count, with 3182 tests in 291 suites as the planning floor. The lane start commit that already contains the packet docs is recorded in `scratch/base-sha` so the done-check counts only lane commits.
- The 67 findings map to `REQ-H01` to `REQ-H07`, `REQ-M01` to `REQ-M29` and `REQ-L01` to `REQ-L31`, and the four boards map to `REQ-B01` to `REQ-B04`.

### Definition of Done

- [ ] The shared search highlight exists once with one theme role, one foreground weight, one background, explicit case, diacritic and joiner rules, explicit range and attributed content input, preserved links, markdown, grapheme boundaries and selection, one count formatter, one match count style and its test in `TEST_FILTERS`. Core FTS marker parsing and counts stay free of UI dependencies.
- [ ] Chart roles and board tokens exist in the theme and in `tokens.json`, and `DESIGN.md` records the exact bklit motion values and reduced motion.
- [ ] `app/design-system/DESIGN.md` records the expanded architecture, ownership, slots, state, accessibility, motion, search, rendering and review guidance, and `app/DESIGN.md` points to it with the link from `app/README.md`.
- [ ] Every component has one folder under `app/design-system/components/<name>/` with its README moved from the flat page, relative symlinks with Git mode 120000 to its real Swift files in the SwiftPM target and its dedicated gallery PNG, and README embeds and source links by real relative path. `components.json`, the README index, the HTML catalogue, render sheet, screenshot index, contact sheet and generators point at the folders.
- [ ] Every component has a clearly identified dedicated gallery render and PNG, shared sheets stay extras, the three orphan pages are reconciled, and the extended `DesignSystemCatalogTests` rejects escaped, swapped, dangling, orphan, duplicate-placeholder and missing entries with fixtures and passes the clean checkout, staged rsync, Swift tests, Xcode release, docs links and incremental rebuild checks.
- [ ] The four board requirements and all 67 findings are met or cited with evidence in `scratch/findings-coverage.md`.
- [ ] Every new or changed component is in `components.json` with a component folder README, a README five-heading entry, a linked reference and an HTML anchor or specimen.
- [ ] Renders are re-taken, `check_set.py` prints `RESULT: PASS`, the board ledger at `../board-ledger.json` holds 011's four complete rows for Recording, Capture, Buttons and Validation with source id and hash, 1200 by 900 viewport, render path and hash, code SHA, Pass side-by-side decision and all 4 board requirements and 67 findings mapped, the route parity tests and ledger rescan pass, and the four product checkers keep their baselines.
- [ ] The build prints its `ok` line, two gate runs pass with zero failures and equal counts at or above 3182 tests, and the done-check passes every automated leg with only operator manual rows open.
- [ ] Common actions are always visible and clickable, Command-K stays as the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- [ ] `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`, and the three Mistral reviews are recorded with findings closed.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

The design system has three token tiers: `MuesliPalette` holds raw values, `MuesliTheme` names semantic roles, and a component's own `Tokens` or `Metrics` enum holds local sizes. Screens read semantic roles only. The manifest `components.json` lists every shared component with tier, Swift type, axes, slots, models, docs anchors and gallery. Tier 1 components are single configurable components whose enums are variants. Tier 2 components are a tested behaviour model plus a data-driven Root with named slots. Parity, catalogue and convention tests enforce the contract.

### Key Components

- **Search highlight logic and component.** `MuesliSearchHighlight` in `design-system/molecules/muesli-search-highlight.swift` owns `terms(in:)`, `ranges(in:terms:)`, `attributed(_:terms:)` and `highlighted(_:terms:)` and accepts explicit match ranges and existing attributed content as well as plain queries. Term extraction keeps words of 2 or more letters or digits, lowercases, deduplicates, sorts longest first and adds whole joined tokens with hyphens or apostrophes. Matching uses case-insensitive and diacritic-insensitive comparison, and ranges that overlap, touch or sit across one joiner merge. Explicit range input and attributed content preserve links, markdown, grapheme boundaries and selection. `attributed` and `highlighted` set `foregroundColor` to `textPrimary` and `fontWeight` to medium on `backgroundColor` `MuesliTheme.searchHighlight`. Core FTS5 marker parsing and counts in `muesli-core` stay free of SwiftUI dependencies, and `MuesliMatchCount` is the one count formatter. The component is listed in the manifest as `Search highlight` and has a component folder page, README entry and HTML anchor.
- **Theme role change.** `muesli-theme.swift` replaces `searchMatchOpacity` and `searchMatch` with one role `searchHighlight` derived from Mist at the hover tint over the palette. `DesignTokenExportTests` regenerates `tokens.json` from the theme, and `MuesliTokenTierTests` reads the new role name.
- **Match count style.** `MuesliMatchCount` in `muesli-search-bar.swift` keeps `label`, `total` and `accessory` as the single wording contract ("1 match", "N matches") and the one count formatter. `activity-list-layout.swift` uses the shared accessory. Children 004 and 008 adopt the same style for their rows and totals.
- **List row and field hooks.** `MuesliListRow` takes highlight terms for title, subtitle and excerpt slots and builds them with `MuesliSearchHighlight`. `muesliField` and `MuesliInlineTextCell` keep their `restingText` hooks, which now receive attributed text built by `MuesliSearchHighlight`.
- **Chart roles and board tokens.** `MuesliTheme` adds `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries`, `chartSequential1` to `chartSequential5`, `warningTintRest`, `warningBorder`, and shared focus ring width and gap metrics. `tokens.json` publishes them in the Roles and Metrics collections. Chart motion values live in `DESIGN.md` for child 002 to implement, not in a view here.
- **Component folder layout (A1).** Real Swift files stay ordinary tracked compiler inputs under `app/muesli-native/sources/muesli-native-app/design-system/<tier>/` because `scripts/fork.sh:74` rsyncs the app tree and `Package.swift` declares `sources/muesli-native-app`. Each manifest component gets `app/design-system/components/<name>/README.md` moved from the flat `components/<name>.md` page with its five headings preserved. The folder holds relative symlinks with Git mode 120000 to every implementing Swift file using the actual atoms, molecules or organisms folder and one relative symlink to its gallery PNG in `app/assets/screenshots/components/dark/`. Links point from docs to code only, never the reverse. Each README embeds the real relative gallery path, such as `![Button variants](../../../assets/screenshots/components/dark/buttons.png)`, and links each real relative Swift path, such as `[Swift source](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift)`. `components.json` keeps `file` target-relative, sets `page` to `components/<name>/README.md`, keeps `gallery` extensionless and adds related source paths where needed. The manifest, README index, HTML catalogue, render sheet, screenshot index, contact sheet and generators follow the folders. Packet 116 regenerates link text after its moves because Git moves do not rewrite link text.
- **Dedicated component galleries.** Every component gets a clearly identified dedicated specimen and PNG under `app/assets/screenshots/components/dark/`, retaining shared sheets as extras. The current 59 records (46 tier 1, 13 tier 2) reference 45 distinct stems, so the render sheet adds a gallery for every component that lacks one and the index and contact sheet cover every picture.
- **Extended catalog tests.** `DesignSystemCatalogTests` classifies components by actual atom, molecule or organism folder and dependencies without conflating the numeric tier with the folder. It enforces exact manifest, folder, source and render sets, correct relative symlink target and Git mode 120000, real image decode, exact embedded gallery and source links, and rejects escaped, swapped, dangling, orphan, duplicate-placeholder and missing entries with fixtures. The build also verifies a clean checkout, staged rsync, Swift tests, an Xcode release, docs links and an incremental rebuild after a source edit. This is a static layout assessment, not an observed reverse-link compiler test.
- **Recording alerts and capture mode.** `meeting-discard.swift`, `muesli-recording-confirmation.swift`, `today-card-action.swift` and `meetings-today-overview.swift` adopt the Recording board copy, state order, contrast and keyboard contract. `meeting-capture-mode-control.swift`, `muesli-notice.swift` and the live transcript host adopt the Capture board pending, refused and retry states with the refusal notice using `warningTintRest` and `warningBorder`.
- **Button, field and editor states.** `muesli-button-style.swift`, `muesli-floating-glass-button-style.swift`, `muesli-text-button.swift`, `muesli-icon-button.swift`, `muesli-switch-style.swift`, `muesli-control-styles.swift`, `muesli-field-style.swift`, `muesli-form-parts.swift` and `muesli-inline-table.swift` carry the focus ring gap, single disabled foreground, toggle glyph, persistent label, linked correction message, simultaneous focus and invalid ring, unknown template tag message and chip groups. The capsule `tinted` and `quiet` chrome in `design-system/atoms/muesli-button-style.swift` with `muesliSelectionOutline` in `muesli-control-styles.swift` hosts the REQ-M18 filter chips, and no separate chip component file exists.
- **Remaining component findings.** Each Medium and Low finding lands in the shared component it names, with a test or gallery specimen proving the changed state, copy or accessible name. The screen hosts that own a component fix stay in this packet where the finding names the component gallery, and screen redesigns stay in children 001 to 010. The preparation banner is the progress `MuesliNotice` in `meetings-view.swift`, with the inline meeting preparation status in `meeting-detail-view.swift` and the model preparing state in `models-view.swift`.
- **Design-system docs.** `app/design-system/DESIGN.md` becomes the app style reference with the expanded guidance for token tiers, atom to molecule to organism dependencies, one owner per pattern, slots and variants over copies, state and accessibility, motion, search, rendering and review, sk-code conventions with short inline reasons, lane obligations to update component docs, examples and tests and justify new components, review checks for duplicated private views, inverted imports, MuesliActionPanel bypasses, unexported roles and unexplained literal exceptions, re-running token export and comparing generated files, and no zero ratchet by moving numbers into unscanned helpers. `app/DESIGN.md` is a discoverable relative pointer to `design-system/DESIGN.md` and `app/README.md` links it. `components.json`, `components/<name>/README.md`, `README.md`, `muesli-design-system.html` and `tokens/tokens.json` move in the same commit as the code.
- **Board ledger rows.** 011 writes its four rows for Recording, Capture, Buttons and Validation into `../board-ledger.json` in the `boards` list with `child` set to `011-component-library-and-search-highlight`. Each row records its board name, source id and SHA-256 hash from `builds/audit-components/project/`, 1200 by 900 viewport, comparison region, fixture, state, production route, owner, test, re-rendered PNG path and SHA-256 hash under `app/assets/screenshots/components/dark/`, code SHA bound to the rendered code, Pass side-by-side decision and fixes naming every board requirement and finding the row covers. The four rows are set equal to the four approved boards and map all 4 board requirements and 67 findings, and the done-check ledger leg verifies them.
- **Visible actions and Command-K.** Common actions stay always visible and clickable in the shared action bar, menus and controls. Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.

### Data Flow

A query goes through `MuesliSearchHighlight.terms(in:)` to produce terms. Each surface passes its text and terms, explicit ranges or existing attributed content to the shared highlight, which returns merged ranges in `attributed` or `highlighted`, drawn with `textPrimary` medium on the `searchHighlight` background while preserving links, markdown, grapheme boundaries and selection. `MuesliMatchCount` turns index match counts into the one wording for row accessories and bar totals. Core FTS5 marker parsing and counts stay in `muesli-core` free of SwiftUI dependencies. Theme roles flow to `tokens.json` through the golden export and to `DESIGN.md` as the written contract. Chart roles flow to child 002.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Foundation: the `searchHighlight` role, `MuesliSearchHighlight` with explicit range and attributed input API, core FTS parsing and counts free of UI dependencies, the match count style, chart roles, board tokens, highlight route parity tests, `DESIGN.md` and the `app/DESIGN.md` pointer.
2. Component fixes: the four approved boards and the remaining High, Medium and Low findings in the shared components and their hosts.
3. Component folders and catalog: one folder per component with its moved README, relative symlinks to real Swift files and gallery PNG, a dedicated gallery render per component, extended `DesignSystemCatalogTests` with rejection fixtures, then manifest, README index, HTML catalogue, render sheet, generators, tokens export, feature catalog, playbook, changelog and architecture with checkers at baseline.
4. Verification: re-renders, the four board rows in `../board-ledger.json`, clean checkout, staged rsync, Swift tests, Xcode release, docs links and incremental rebuild, rescan of new Veil and 115 search surfaces, build, two gates, done-check, validator, packet records and the three Mistral reviews.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`MuesliSearchHighlightTests` declared with `@Suite("Muesli search highlight")` pins the foreground colour, medium weight, background role, case-insensitive and diacritic-insensitive matching, joined word handling, merged ranges, explicit range input, existing attributed content input, preserved links, markdown, grapheme boundaries and selection, folded accents and case, emoji, multiple and overlapping terms, truncated FTS snippets, no match, clearing, focus, singular and plural counts, route parity and the "1 match" and "N matches" wording. `MuesliSearchBarTests` keeps the count wording and total assertions. `DesignTokenExportTests` pins the golden `tokens.json`, `MuesliTokenTierTests` reads the new roles and `MuesliModeStyleTests` holds the role map. `DesignSystemManifestTests`, `DesignSystemCatalogTests` and `DesignSystemConventionTests` hold the manifest, component folder READMEs and headings, exact manifest/folder/source/render sets, atom/molecule/organism classification, symlink targets and Git mode 120000, image decode, exact embedded gallery and source links, rejection fixtures for escaped, swapped, dangling, orphan, duplicate-placeholder and missing entries, gallery membership and the ratchet. `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignSystemComponentsTests`, `MeetingDiscardTests` and `MeetingCaptureModeControlTests` cover the changed component states, copy, contrast and keyboard contracts. New suites are registered in `scripts/fork.sh` `TEST_FILTERS`. Renders cover the dedicated component galleries and affected screens, with `check_set.py` validating the screenshot set, `scratch/side-by-side.md` recording the four board comparisons and the done-check ledger leg verifying the four `../board-ledger.json` rows with source and render hashes, 1200 by 900 viewport, bound code SHA, Pass decision and all 67 findings mapped. Build verification also covers a clean checkout, staged rsync, Swift tests, an Xcode release build, docs links and an incremental rebuild after a source edit.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The parent spec call-site ledger, build order, CC-13 board ledger rule and CC-14 visible actions rule.
- The four approved boards and `AUDIT.md` in `builds/audit-components/`.
- `bklit-chart-research.md` for the chart roles and the exact motion values in `DESIGN.md`.
- The existing design-system manifest, token export tests, catalogue tests and convention ratchet.
- The existing component suites and screenshot render harness.
- The operator amendment A1 component folder layout and the advisor component layout and architecture bullets in `builds/astra-planner/answer-1.md`.
- `scripts/fork.sh:74` rsync staging, `app/muesli-native/Package.swift`, `app/muesli-xcode/project.yml` and the app README for the layout checks.
- Children 001 to 010, which build in parallel from the 011 tested foundation commit, consume the names this packet lands and delete their own private tinting through the integrator for shared files.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed, installed or released. Dropping the build branch undoes the work. A landed packet reverts with `git revert` of its commits. The removed `searchMatchOpacity` and `searchMatch` names are replaced by `searchHighlight` in the same commit, so a revert restores the old theme pair and the old test files together. Component folders, their README pages, their relative symlinks and the dedicated gallery PNG move and revert together with the manifest, README index, HTML catalogue, render sheet and index files. A revert restores the flat component pages because no real Swift source moves. No database or user data changes.
<!-- /ANCHOR:rollback -->
