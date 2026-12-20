---
title: "Feature Specification: Phase 115/005: sheets and global search"
description: "Sheets and global search from audit-sheets: the six approved boards for Granola import, global search actions and results, speaker assignment, older meeting review and meeting templates, the shared search highlight and match count style in global search and legacy results, and all 22 audit findings across cleanup presets, new contact, device pairing and global search states."
trigger_phrases:
  - "sheets and global search"
  - "global search panel results"
  - "granola import steps"
  - "speaker assignment namesakes"
  - "meeting templates empty state"
  - "shared search highlight"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 115/005: sheets and global search

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all 60 design review boards to build on 2026-12-19, child 5 of 11 of the design review wave |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design-005` planning clone from `bb70798c`, build lane starts from the planning commit on the design lane |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/115-design-review-wave` |
| **Phase** | 5 of 11, builds in parallel from the 011 foundation commit |
| **Predecessor** | `../004-library-pages/spec.md` |
| **Successor** | `../006-floating-surfaces/spec.md` |
| **Design** | Six approved boards, `DESIGN-NOTES.md` and `AUDIT.md` from `/Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/`, approved by the operator picks of 2026-12-19 |
| **Handoff Criteria** | 011 is landed and consumed by name, every approved board matches its re-rendered screen, the shared search highlight replaces all private tinting in this child, every High, Medium and Low finding is a met requirement, common actions stay always visible and clickable with Command-K as the power path, the six board rows and 22 finding rows are written to `../board-ledger.json` and set equal to the approved source set, two full gates pass at or above the recorded baseline with equal counts, `validate.sh --strict --no-recursive` prints `RESULT: PASSED`, and `scripts/done-check.sh` has no automated FAIL |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **child 005** of the phase parent `115-design-review-wave`, the fifth of eleven Level 2 children. It builds the sheets and global search surfaces from the operator-approved audit at `/Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/`.

**Scope Boundary**: the six approved boards, all 22 audit findings in `audit-sheets/AUDIT.md`, the global search panel and its core match-text pipeline, the legacy `SearchResultsView` snippet, the shared search highlight and match count adoption in those surfaces, the design-system entries and docs this child touches, the re-rendered screens and the packet records. It does not build the other ten children of 115, does not define the shared search highlight or theme token (011 owns that), and does not retire the legacy search results route (008 owns the route decision and cites this packet).

**Dependencies**:

- `specs/system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight`: the shared search highlight component, its theme token and test, the `MuesliMatchCount` style and the design-system `DESIGN.md` this child consumes and updates.
- `specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages`: its shared highlight adoption lands before this child in build order. This child shares no source file with 004 beyond the 011 design-system contracts.
- `/Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/`: `AUDIT.md`, `DESIGN-NOTES.md`, `png/` and `project/` for the six approved boards.
- `app/design-system/`: `components.json`, `README.md`, `muesli-design-system.html`, `components/` and `tokens/tokens.json`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The audit of 14 Dark captures at their indexed point sizes recorded 22 findings across the sheets and global search, 3 High, 12 Medium and 7 Low. Granola import hides the export path in a miniature bitmap composite whose third frame shows a second Generate CSV button with no explanation. Global search can clip the action panel in its 283 point state, tints title matches differently from excerpts with a private `SearchExcerptHighlight` enum, lets excerpt windows drift off the hit, hides sort behind a chip that reads only All kinds, and shows misleading before-typing and no-match copy. Speaker assignment can commit the first highlighted namesake from Return without an explicit choice, truncates names to one line and hides the Add name path behind the placeholder Search people. Meeting templates shows a disabled-looking empty pill with four equal-emphasis actions and offers Export when no custom template exists. Cleanup presets repeat the Active state on a dim Use control, new contact and device pairing copy leave Save enablement, the camera and the copied link unclear, and older meeting review copy is vague and does not name the recording before processing.

### Purpose

Build the six approved boards and every High, Medium and Low finding, adopt the one shared design-system search highlight and `MuesliMatchCount` style in all global search results and the legacy search results snippet, and close on re-rendered screens checked side by side against each board, two green gate runs and a passing done-check.

### Current Renders

The 14 indexed Dark captures that the audit reviewed live in `app/assets/screenshots/screens/dark/` and are listed in `app/assets/screenshots/screens/index.md`: `40-sheet-meeting-templates` 760 by 520, `41-sheet-cleanup-prompts` 1060 by 560, `42-sheet-new-contact` 430 by 276, `43-sheet-speaker-assignment` 300 by 300, `44-sheet-granola-import` 620 by 360, `45-sheet-iphone-pairing` 430 by 353, `46-panel-global-search` 620 by 229, `46b-panel-global-search-results` 620 by 256, `46c-panel-global-search-actions` 620 by 283, `46d-panel-global-search-counts` 620 by 409, `46e-panel-global-search-sort-matches` 620 by 409, `46f-panel-global-search-no-matches` 620 by 229, `46g-panel-global-search-overlay` 1225 by 800 and `47-sheet-speaker-backfill` 748 by 156.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the design-005 planning head bb70798c
$ python3 -c "import json; d=json.load(open('/Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/project/canvas.json')); print(len(d['boards']))"
6
$ grep -oE '\*\*(High|Medium|Low) · [A-Z][0-9]+\*\*' /Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/AUDIT.md | awk -F'[ *·]+' '{c[$2]++} END {print "High " c["High"] " Medium " c["Medium"] " Low " c["Low"]}'
High 3 Medium 12 Low 7
$ rg -n 'enum SearchExcerptHighlight|subtitleHighlights: terms|private func snippetText' app/muesli-native/sources
app/muesli-native/sources/muesli-native-app/global-search-panel.swift:14:enum SearchExcerptHighlight {
app/muesli-native/sources/muesli-native-app/global-search-panel.swift:710:            subtitleHighlights: terms,
app/muesli-native/sources/muesli-native-app/search-results-view.swift:295:private func snippetText(from text: String, highlighting query: String) -> Text {
$ rg -n 'No custom templates yet|kept recording|Scan once|placeholderString = "Search people"|Try another word or filter' app/muesli-native/sources/muesli-native-app
app/muesli-native/sources/muesli-native-app/iphone-bridge-card.swift:559:                    Text("Scan once. This window closes when your device connects.")
app/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift:204:            Text("No custom templates yet.")
app/muesli-native/sources/muesli-native-app/speaker-backfill-review-view.swift:419:            Text("Listens again to meetings with a kept recording and suggests names from stored voices. Nothing is named until you accept it.")
app/muesli-native/sources/muesli-native-app/global-search-panel.swift:542:                    ? "No matches. Try another word or filter." : "No verified matches in the available sources."))
app/muesli-native/sources/muesli-native-app/meeting-speaker-assignment-view.swift:685:        field.placeholderString = "Search people"
$ wc -l app/muesli-native/sources/muesli-native-app/global-search-panel.swift app/muesli-native/sources/muesli-native-app/global-search-layout.swift app/muesli-native/sources/muesli-native-app/search-results-view.swift | tail -1
    1841 total
```

The audit source counts, the six approved boards, the private global search highlight enum and legacy snippet helper, and the copy strings above are the baseline this packet changes.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- **Granola import (`Import.png`, 620 by 360)**: replace the miniature composite guide with a three-step numbered card in scalable text, the board header and subtitle, the 60 point footer with the local-storage assurance and the Cancel and Choose ZIP or CSV actions, Return and Escape behaviour, reuse of the existing file picker and preview. Requirements REQ-001, REQ-008 and REQ-017.
- **Global search actions (`Actions.png`, 620 by 283)**: keep the query, panel title and footer visible, bound the action panel between query and footer with a scrollable command list that keeps the highlighted action in view, group Search in, Date range and Filter by app under the Search filters child page, back out one level per Escape, recapture the 283 point state after layout settles. Requirements REQ-002 and REQ-009.
- **Speaker assignment (`Speaker.png`, 300 by 300)**: `Who is Speaker 3?` header, focused search field with the Search or add a name placeholder, person rows with initials avatar and meeting cue, an explicit checkmark selection, the Choose a person hint, the fixed Cancel and Assign footer, an explicit selection required before Return commits an ambiguous namesake, fuller context on focus and VoiceOver, preserved marked text. Requirements REQ-003, REQ-007 and REQ-016.
- **Global search results (`Results.png`, 620 by 409)**: query `beta`, clear control, scope trigger `All kinds · By date`, Meetings header, eight 36 point rows in chronological order, title and excerpt using the shared 011 highlight, count and date in fixed trailing columns, footer with `8 results` and the Open, Actions and Close hints. Requirements REQ-004, REQ-010, REQ-011 and REQ-012.
- **Global search states**: before typing reads `All history` until the first search completes and teaches that People can be browsed without typing, no matches suggests a shorter term and offers Clear filters when narrowed, definitive no-match copy only for a complete response while partial results keep the unavailable-source notice and Retry, the overlay keeps its look and proves foreground-only Command-K, arrow selection without stealing typing focus and restoration of the responder and meeting selection. Requirements REQ-033, REQ-034 and REQ-035.
- **Older meeting review (`Review.png`, 748 by 156)**: the approved header and copy, the eligible meeting identified by title, date and duration before processing, the idle footer with quiet Cancel and one primary Start review while the host removes its duplicate Done, with running cancellation kept distinct from dismissing a finished report. Requirements REQ-005, REQ-018 and REQ-019.
- **Meeting templates (`Templates.png`, 760 by 520)**: heading Meeting templates with Done separate in the header, the centered unbordered MuesliEmptyState with `Create your first template`, the instruction copy, Import as secondary and New template as primary, Export deferred until a custom template exists, Tab reaching creation first and Escape dismissing. Requirements REQ-006, REQ-014 and REQ-015.
- **Cleanup presets**: Active badge kept with Use shown only on inactive presets, Duplicate first enabled on the built-in row, prompt wrapping at the 720 point reading limit with the card growing below its actions, plain guidance in the empty custom section, sentence-case copy and New preset as the sole primary button. Requirements REQ-013, REQ-022, REQ-023 and REQ-030.
- **New contact**: `New contact` and `Save contact` copy, the `Enter a first or last name` explanation that either name enables Save, the email marked optional, and the existing aligned labels, focus ring, Contacts destination, Cancel, disabled Save and Tab order kept. Requirements REQ-020 and REQ-031.
- **Device pairing**: name the iPhone or iPad camera, explain where to open the copied setup link and show visible Copied feedback in the waiting area, use a timed waiting status with a retry when setup expires, keep the close button labelled for assistive technology and reachable by Escape, and keep the QR contrast, same-account prerequisite, text versus audio explanation and automatic close promise. Requirements REQ-021 and REQ-032.
- **Shared search highlight and counts**: adopt the 011 shared search highlight component, theme token and `MuesliMatchCount` style in global search and legacy search results, delete the private `SearchExcerptHighlight` enum in `global-search-panel.swift` and the private `snippetText` helper in `search-results-view.swift`, keep the FTS marker boundary and count plumbing in `global-search-match-text.swift`, `global-search-index.swift`, `global-search-service.swift` and `global-search-worker.swift` aligned with the shared term and count rules. Requirements REQ-022 and REQ-023.
- **Design system first**: update `components.json`, the component page, README entry, HTML catalogue and `app/design-system/DESIGN.md` sections for every component this child changes, add any new token through the token pipeline with `tokens.json` export, keep `DesignSystemManifestTests` enforced with zero findings and keep `DesignSystemConventionTests` and its ratchet at zero new violations. Requirement REQ-024.
- **Docs, renders and verification**: update the feature catalog, manual testing playbook, changelog, ARCHITECTURE and READMEs this change touches and keep the four checkers at baseline, re-render the changed screens at the approved sizes and record a side-by-side check against each approved board, pass the fork build, two full gate runs, strict validation and the done-check, and run a Mistral review of component architecture, code style and comments. Requirements REQ-025, REQ-026, REQ-027 and REQ-028.
- **Visible common actions**: common actions stay always visible and clickable in their footer or action bar, Command-K stays the power path, no common action is reachable only through a shortcut menu, and Return stays reserved for typing. Requirement REQ-043.
- **Board ledger**: write this child's six board rows for Import, Actions, Speaker, Results, Review and Templates and its 22 finding rows into `../board-ledger.json`, set equal to the approved source set in `builds/audit-sheets` and preserving the other children's rows. Requirement REQ-044.

### Out of Scope

- Defining the shared search highlight component, its theme token, its test or the `MuesliMatchCount` wording. Child 011 owns those and this child consumes them by name after 011 lands.
- Retiring the legacy `SearchResultsView` route in `dashboard-root-view.swift:689`. Child 008 owns the audit-browse F2 route decision and cites this packet. This child deletes the private `snippetText` helper and adopts the shared highlight so either outcome is safe.
- Any cloud, account, sharing or sync flow beyond the existing on-device iPhone or iPad pairing text. Everything stays on this Mac.
- Native dropdowns, menus, pop-up buttons or context menus outside `MuesliActionPanel`.
- Light mode or any appearance other than Dark.
- Editing another child packet, the parent map, the parent graph metadata or any earlier closed packet. Children cite earlier decisions and the parent owner updates the parent map after a child closes.
- Push to a remote, install, release or history rewrite.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/global-search-panel.swift` | Modify | Delete the private `SearchExcerptHighlight` enum and use the 011 shared highlight in titles and excerpts, the shared count style, the `All history` pre-search state, the sort trigger title, the no-match copy and Clear filters action, the bounded action panel and the foreground-only key and focus checks |
| `app/muesli-native/sources/muesli-native-app/global-search-layout.swift` | Modify | Sort trigger shows both current choices (`All kinds · By date` and `All kinds · By matches`), count line returns `All history` before the first completed search, row accessories keep the count and date fixed trailing columns, empty-state and action-logic tests |
| `app/muesli-native/sources/muesli-core/global-search-match-text.swift` | Modify | Keep the FTS marker boundary and count plumbing, centre the excerpt window on the first hit, trim the beginning first when a sentence must be cut, align the shared term and count wording |
| `app/muesli-native/sources/muesli-core/global-search-index.swift` | Modify | Keep the FTS5 `highlight` marker boundary, adopt the shared term matching rules and count wording in the summary call |
| `app/muesli-native/sources/muesli-core/global-search-service.swift` | Modify | Keep the count and excerpt plumbing, align screen history and summary application with the shared highlight terms, count wording and title match rule |
| `app/muesli-native/sources/muesli-native-app/global-search-worker.swift` | Modify | Keep the match summary boundary and adopt the shared count style where summaries cross the worker |
| `app/muesli-native/sources/muesli-native-app/search-results-view.swift` | Modify | Delete `snippetText` and its `Text` concatenation, adopt the 011 shared highlight component and `MuesliMatchCount` style in the dictation and meeting rows |
| `app/muesli-native/sources/muesli-native-app/granola-import-view.swift` | Modify | Replace the bitmap guide with the three-step numbered card, the approved header and subtitle, the footer with the local-storage assurance and Cancel and Choose ZIP or CSV actions, Return and Escape handling, and retire the bitmap guide test or replace it with copy and layout tests |
| `app/muesli-native/sources/muesli-native-app/transcript-cleanup-prompts-manager-view.swift` | Modify | Active badge with Use only on inactive presets, Duplicate first enabled on the built-in row, 720 point prompt wrap with a growing card, plain guidance for the custom empty section, sentence-case copy and New preset as the sole primary |
| `app/muesli-native/sources/muesli-native-app/new-meeting-contact-view.swift` | Modify | `New contact` and `Save contact` copy, the `Enter a first or last name` explanation, the optional email label, and the existing focus, alert, Cancel and disabled Save behaviour |
| `app/muesli-native/sources/muesli-native-app/meeting-speaker-assignment-view.swift` | Modify | Meeting cue per person, explicit selection independent from keyboard highlight, explicit selection required before Return commits an ambiguous namesake, fuller context on focus and VoiceOver, shared search field with `Search or add a name`, shared list row and selection plate, fixed Cancel and Assign footer, preserved marked text |
| `app/muesli-native/sources/muesli-native-app/speaker-backfill-review-view.swift` | Modify | Approved header and copy, eligible meeting identity by title, date and duration loaded before processing, idle footer with Cancel and Start review |
| `app/muesli-native/sources/muesli-native-app/people-view.swift` | Modify | Remove the duplicate host Done in the idle review state, keep running cancellation distinct from dismissing a finished report, update the review description copy |
| `app/muesli-native/sources/muesli-native-app/iphone-bridge-card.swift` | Modify | Camera name in the scan copy, explanation for where to open the copied setup link, visible Copied feedback in the waiting area, timed waiting status with retry when setup expires, close button labelled and reachable by Escape |
| `app/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift` | Modify | Meeting templates heading, Done separate in the header, centered unbordered MuesliEmptyState with `Create your first template` and the approved copy, Import secondary and New template primary, Export deferred until a custom template exists, Tab reaching creation first and Escape dismissing |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Modify | Bound the command list between query header and footer at a constrained height, scroll it and keep the highlighted action in view as arrow keys move |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` | Modify | Support the shared field's picker key handling so the speaker picker uses `MuesliSearchField` instead of a private field copy while keeping marked text safe |
| `app/muesli-native/tests/muesli-tests/global-search-layout-tests.swift`, `global-search-match-text-tests.swift`, `global-search-presentation-tests.swift`, `global-search-tests.swift`, `global-search-worker-tests.swift` | Modify | Cover the new trigger title, `All history` state, excerpt window, count columns, selection by record ID on reorder, no-match and partial copy, foreground-only keys and focus return |
| `app/muesli-native/tests/muesli-tests/search-excerpt-highlight-tests.swift`, `muesli-search-bar-tests.swift` | Modify | Move the shared highlight coverage to the 011 design-system tests and keep the count style coverage in the 011 test |
| `app/muesli-native/tests/muesli-tests/granola-import-tests.swift`, `granola-guide-zoom-tests.swift` | Modify | Cover the three numbered steps, copy, footer actions, Return and Escape, and retire the bitmap guide zoom test with the guide |
| `app/muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift` | Modify | Cover the empty template sheet copy, action order and Export availability with no custom template |
| `app/muesli-native/tests/muesli-tests/speaker-picker-keyboard-tests.swift`, `speaker-picker-add-person-tests.swift` | Modify | Cover the meeting cue, highlight versus explicit selection, ambiguous namesake Return rule, search field key handling and Add row |
| `app/muesli-native/tests/muesli-tests/speaker-backfill-review-start-tests.swift`, `speaker-backfill-review-busy-tests.swift`, `speaker-backfill-last-review-tests.swift` | Modify | Cover the idle meeting identity, copy, Cancel and Start review footer and the host Done rule |
| `app/muesli-native/tests/muesli-tests/meeting-contact-identity-tests.swift`, `muesli-bridge-device-identity-tests.swift`, `speaker-review-fix-view-tests.swift` | Modify | Cover the new contact copy and enablement hint, the pairing copy and timed status logic, and the cleanup preset row logic and copy rules |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Modify | Re-render the changed sheets, global search states and review sheet at the approved sizes and keep the render fixtures invented |
| `scripts/fork.sh` | Modify | Register any new suite in `TEST_FILTERS` and keep the named suites in the gate filter |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `components/`, `DESIGN.md`, `tokens/tokens.json` | Modify | Component entries, five-heading README entries, HTML specimens, component pages, DESIGN.md sections touched and the token export for any new role |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/`, `app/ARCHITECTURE.md` | Modify | Feature catalog pages, playbook scenarios, changelog entry and architecture notes for the surfaces this child changes |
| `app/assets/screenshots/` | Modify | Re-rendered screens, `index.md`, the component index and `contact-sheet.html` updated for the changed pictures |
| `app/muesli-native/tests/muesli-tests/design-system-baseline.tsv` | Modify | Update the convention ratchet counts only for values this change removes, never add a new raw value |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Add this child's six board rows Import, Actions, Speaker, Results, Review and Templates and its 22 finding rows set equal to the approved source set in `builds/audit-sheets`, preserving the other children's rows |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### Source-Backed Requirements

Every approved board and every High, Medium and Low finding in `audit-sheets/AUDIT.md` becomes one requirement below. The Source column names the board, finding or parent rule it comes from.

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| REQ-001 | The Granola import sheet matches `Import.png` at 620 by 360: the `Import from Granola` 20 point title, the subtitle `Already have an export? Choose your files below to preview the meetings.`, a bordered card with three numbered 62 point step rows in scalable Inter text, the 24 point numbered circles and separators, and the 60 point footer with the lock icon and `Imported meetings stay on this Mac` at the left and Cancel and the primary `Choose ZIP or CSV…` with folder icon at the right. It uses MuesliCard, MuesliDivider and MuesliButtonStyle and keeps the existing file picker and preview. | P0 | Mockup board 1 Import |
| REQ-002 | The global search actions state matches `Actions.png` at 620 by 283: the 48 point search line with query `review`, clear control and scope trigger, the selected meeting row with the shared title highlight and trailing count and date, the 27 point Meetings and Dictations section headers, the 36 point rows and the 38 point footer. The 330 point MuesliActionPanel anchored above the footer shows the `Search actions…` field, the selected meeting as its heading, Open with its Return key cap, Copy text, a divider and a Search filters row with a chevron that opens a child page holding Search in, Date range and Filter by app. The query, title and footer stay visible while the command list scrolls. | P0 | Mockup board 2 Actions |
| REQ-003 | The speaker assignment popover matches `Speaker.png` at 300 by 300: `Who is Speaker 3?` at 15 point semibold, the focused field with the `Search or add a name` placeholder and focus ring, 44 point person rows with a 22 point initials avatar, a 14 point name and an 11 point meeting cue, a checkmark on the explicitly chosen row, the `↑ ↓ Choose a person` hint and the 50 point footer with Cancel secondary and Assign primary with the Return cap. It uses MuesliSearchField, MuesliListRow, MuesliAvatar and MuesliSelectionPlate. | P0 | Mockup board 3 Speaker |
| REQ-004 | The global search results state matches `Results.png` at 620 by 409: query `beta`, clear control, the scope trigger `All kinds · By date` with chevron, the Meetings header, eight 36 point rows in chronological order with a 13 point semibold title, a one-line 13 point secondary excerpt whose matches use the shared 011 highlight, a fixed trailing count (`3 matches` or `1 match`) and a 31 point right-aligned date column, and the footer with `8 results` left and Open Return, Actions Command-K and Close esc at the right. It uses MuesliListRow, the 011 shared highlight and count style, MuesliMenuChipLabel and MuesliActionPanel. | P0 | Mockup board 4 Results |
| REQ-005 | The older meeting review sheet matches `Review.png` at 748 by 156: the `Review older meetings` 18 point medium title with `1 meeting to review` at the right, the description `Compare the recording with saved voices on this Mac. Names change only when you accept them.`, the row with the waveform icon and the recording title `Quillet design review` beside `8 Oct 2026 · 32 min`, and the 50 point footer with Cancel quiet and Start review primary. It uses MuesliPaneHeader, MuesliListRow and MuesliButtonStyle. | P0 | Mockup board 5 Review |
| REQ-006 | The meeting templates sheet matches `Templates.png` at 760 by 520: the 68 point header with the `Meeting templates` 20 point medium title and a separate Done button at the right, the centered unbordered MuesliEmptyState with the 32 point stacked-page icon, `Create your first template` at 18 point medium, the centered `Reuse instructions in Chat and meeting summaries, like “List decisions and next steps.”` copy, an Import… secondary button and a New template primary button. It uses MuesliPaneHeader, MuesliEmptyState and MuesliButtonStyle. | P0 | Mockup board 6 Templates |
| REQ-007 | Every person row in speaker assignment carries a meeting cue with the shared meeting title and date, and keyboard focus exposes fuller context through help and VoiceOver. Two people with the same display name are distinguishable by their meeting cue, keyboard highlight is distinct from confirmed selection, and an ambiguous display name requires an explicit selection before Return or Assign can commit it. A single unambiguous match may still be chosen by Return. | P0 | High S1 |
| REQ-008 | Granola import replaces the miniature bitmap composite and its unexplained second Generate CSV frame with three numbered steps in scalable text that name Granola, the workspace menu, Settings → Profile, Export historical data, Generate CSV, the workspaces and the confirming second Generate CSV click followed by waiting for the export. The source accessibility description stays accurate, sighted readers get the same path in text, and the existing file picker and preview stay. | P0 | High G1 |
| REQ-009 | The global search actions panel is recaptured at 620 by 283 after layout settles and proves the lower panel edge, its filter row and the search footer are visible, fixing the layout if the capture still clips. When height is constrained, the action list is bounded between the query header and the panel footer and scrolls, the highlighted action stays in view as the arrow keys move, and Escape backs out one level at a time: a filter child page, then the action menu, then the search. | P0 | High Q3 |
| REQ-010 | In global search, title matches and excerpt matches both use the shared 011 search highlight component and theme token with the same colour, weight, background, case and diacritic rules. A hit survives when a dictation excerpt is shortened, and the preview exposes the full text of the item. | P0 | Medium Q2 |
| REQ-011 | The global search excerpt window is centred on the first hit. When a sentence must be cut, words are removed from the beginning first so text after the match survives, while the match stays on screen. Row count and date stay in fixed trailing columns, one line and the 36 point row height are preserved, and singular and plural counts plus the distinct total for records remain. | P0 | Medium Q4 |
| REQ-012 | The global search scope trigger shows both current choices at 620 width: `All kinds · By date` before any sort change and `All kinds · By matches` after sorting by matches, with the kind and sort choices grouped in the existing MuesliActionPanel. Selection follows the record ID when results reorder, so a selected meeting stays selected after a sort change or a summary pass. | P0 | Medium Q5 |
| REQ-013 | In cleanup presets, the Active badge stays and Use is offered only on inactive presets, so the active row no longer shows a dim checked Use control. Duplicate is the first enabled action on the built-in row and stays near the built-in original while the actual prompt stays visible. | P0 | Medium P1 |
| REQ-014 | Meeting templates with no custom template uses the unbordered MuesliEmptyState in the body to explain what a template controls and where it applies, replacing the disabled-looking `No custom templates yet` pill and the blank area below it, and places creation there. | P0 | Medium T1 |
| REQ-015 | In the meeting templates sheet, New template leads as the primary action, Import sits beside it as the secondary action and Export is deferred until a custom template exists, with Done separate in the header. Tab reaches creation first and Escape dismisses the sheet, reusing the existing creation and import actions. | P0 | Medium T2 |
| REQ-016 | The speaker picker's focused field signals both operations with the `Search or add a name` placeholder and accessible label. Cancel and the current Return action, Assign, sit in a fixed footer at the foot of the popover with the list independently scrollable and no floating Cancel below the list. Marked text is preserved during input method composition. | P0 | Medium S2 |
| REQ-017 | Granola import groups the two real actions, Cancel secondary and Choose ZIP or CSV primary, in the footer beside the local-storage assurance and states that choosing files opens a preview. The guide illustration no longer presents apparent competing buttons. Return chooses files and Escape cancels the topmost dialog, including the sheet and any secondary guide. | P0 | Medium G2 |
| REQ-018 | Older meeting review replaces the `kept recording` wording with plain language about comparing the saved recording with saved voices on this Mac and changing names only after acceptance. It identifies the eligible meetings before processing with each recording's title, date and duration, and the idle model keeps those recording details instead of only a count. | P0 | Medium B1 |
| REQ-019 | The older meeting review idle state puts Cancel quiet beside one primary Start review in a single footer. The host's duplicate Done is removed from the idle state, running cancellation stays distinct from dismissing a finished report, and the host keeps a clear exit for the finished report. | P0 | Medium B2 |
| REQ-020 | The new contact sheet explains that either a first or last name enables Save with the `Enter a first or last name` message, labels email as optional, and keeps the aligned labels, initial focus ring, clear Apple Contacts destination, Cancel, disabled Save and top-to-bottom Tab order. | P0 | Medium C1 |
| REQ-021 | Device pairing names the iPhone or iPad camera in its scan copy and explains where to open a copied setup link. Copied feedback is visible in the waiting area as well as on the copying control. The strong QR contrast, same-account prerequisite, text versus audio explanation and automatic close promise stay. | P0 | Medium I1 |
| REQ-022 | Global search and legacy search results adopt the 011 shared design-system search highlight component and theme token for title, excerpt and snippet text with the same foreground and background treatment. The private `SearchExcerptHighlight` enum in `global-search-panel.swift` and the private `snippetText` helper in `search-results-view.swift` are deleted, and no private `highlighted`, `highlightTerms`, `snippetText` or `subtitleHighlights` implementation remains in this child's files. Selection plate, citation highlight and playback line tint remain separate states and never imitate a search match. | P0 | Parent CC-1, CC-2, CC-4 |
| REQ-023 | Global search match counts use the one `MuesliMatchCount` style from 011, distinguish occurrences from records and keep the count in its fixed trailing column. The FTS5 `highlight` marker boundary and count plumbing in `global-search-match-text.swift`, `global-search-index.swift`, `global-search-service.swift` and `global-search-worker.swift` stay intact, align with the shared term and count rules, and never count a title twice. | P0 | Parent CC-3 |
| REQ-024 | This child uses and updates the design system: it consumes the 011 search highlight, count style, tokens and `app/design-system/DESIGN.md` sections, updates `components.json`, a component page, README entry, HTML catalogue specimen and `DESIGN.md` section for every component it adds or changes (at minimum Action panel and Search field), adds any new theme or component role through the token pipeline with `tokens.json` export, keeps `DesignSystemManifestTests` enforced at zero findings and keeps `DesignSystemConventionTests` and its ratchet at zero new violations with no raw values. | P0 | Parent design-system rule, CC-6 |
| REQ-025 | The feature catalog pages, manual testing playbook scenarios, changelog entry, ARCHITECTURE notes and READMEs this change touches are updated and aligned, and the catalog anchor, playbook scenario, convention and README image checkers stay at their recorded baselines. | P0 | Parent CC-12 |
| REQ-026 | The changed sheets, global search states and review sheet are re-rendered at the approved sizes with invented fixtures. A side-by-side check against each of the six approved boards is recorded with the render paths and the result, the new renders are indexed with the contact sheet and `check_set.py` passes with plain `python3`. | P0 | Parent child acceptance |
| REQ-027 | The fork build prints its `ok` line and two full gate runs pass with zero failures and equal test counts at or above the latest recorded integration baseline of 3234 tests. `scripts/done-check.sh` passes every automated leg with only Manual and VoiceOver rows deferred to the operator, and `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. | P0 | Parent child acceptance |
| REQ-028 | The work follows sk-code style and ends with a Mistral review of the component architecture, the code style and the comments, recorded in the packet records with every P0 or P1 finding fixed or cited. | P0 | Parent child rule |
| REQ-029 | A long cleanup preset prompt wraps at the 720 point reading limit instead of running as an almost 800 point single helper-size line, and the card grows below its actions to hold the wrapped prompt. | P1 | Low P2 |
| REQ-030 | In cleanup presets, the empty custom section shows plain guidance to duplicate a preset or start blank instead of a disabled-looking outline, the heading and controls use sentence case matching the adjacent sheets, and New preset is the sole primary button. | P1 | Low P3 |
| REQ-031 | The new contact copy uses sentence case, `New contact` for the sheet title and `Save contact` for the action, matching adjacent sheets without changing the layout. | P1 | Low C2 |
| REQ-032 | Device pairing reserves the waiting line for a timed status and offers a retry when setup expires. The close button keeps a label for assistive technology and is reachable by Escape. The timeout state logic is unit tested because a still cannot establish live timeout behaviour. | P1 | Low I2 |
| REQ-033 | Before any query, the global search bar reads `All history` instead of `0 results` until the first search completes. The centered sentence teaches that People can be browsed without typing instead of repeating the placeholder, and the query field is focused when the panel opens. | P1 | Low Q1 |
| REQ-034 | The global search no-match state suggests a shorter term when no filters narrow the search and offers Clear filters when filters are active. Definitive no-match copy appears only for a complete response, while partial results keep the existing unavailable-source notice and Retry. | P1 | Low Q6 |
| REQ-035 | The global search overlay keeps its approved scrim, centered panel, dimmed context, corners and footer, and proves that only the foreground panel receives Command-K, arrow keys select without stealing typing focus, and dismissal restores the previous responder and the previous meeting selection. | P1 | Low Q7 |
| REQ-036 | Every dropdown, picker or menu goes through the app's `MuesliActionPanel`. No native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` is added where a panel belongs. | P1 | Parent CC-5 |
| REQ-037 | Design-system tokens only. No raw colour, radius, spacing, type or motion literal is added. `DesignSystemConventionTests` and its ratchet in `design-system-baseline.tsv` enforce it, and any new value is a theme role or component token with its manifest and `tokens.json` export. | P1 | Parent CC-6 |
| REQ-038 | Dark only, and everything stays on this Mac. No cloud, account, sharing or sync flow is added. | P1 | Parent CC-7 |
| REQ-039 | No real names, email addresses or private meeting content appear in tracked files. Fixtures are invented like the renders, and the packet carries no tracked image or email address. | P1 | Parent CC-8 |
| REQ-040 | No em dashes and no semicolons appear in prose, docs, notes or copy. | P1 | Parent CC-9 |
| REQ-041 | Code comments explain the durable why only and never name packet, task, requirement or acceptance ids. | P1 | Parent CC-10 |
| REQ-042 | Existing accessibility, keyboard, focus, input method, undo and Reduce Motion behaviour is preserved. Any motion or animation honours `accessibilityReduceMotion`. | P1 | Parent CC-11 |
| REQ-043 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. | P1 | Parent CC-14, operator amendment A7 |
| REQ-044 | Board ledger: this child's six board rows for `Import`, `Actions`, `Speaker`, `Results`, `Review` and `Templates` and its 22 audit finding rows are written into the machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the approved source set in `builds/audit-sheets` and preserving the other children's rows. Each board row records its unique source id and source hash, exact viewport, proposed region for comparisons, fixture and state, production route, owner, test, actual render and render hash, code SHA, side-by-side decision and fixes. Each finding row records its own finding id, severity, surface, requirement and test evidence, covering the 3 High, 12 Medium and 7 Low findings. | P0 | Parent CC-13, parent section 5.4 item 7 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:coverage -->
## 4.1 SOURCE COVERAGE

Every approved board and every High, Medium and Low finding in `audit-sheets/AUDIT.md` maps to at least one requirement. Counts match the parent section 5.5 row: 6 boards, 3 High, 12 Medium and 7 Low. The same 6 boards and 22 findings are the approved source set this child writes as its 6 board rows and 22 finding rows in `../board-ledger.json` under REQ-044.

### Approved boards

| Board | Size | File | Requirement |
|-------|------|------|-------------|
| 1. Granola import | 620 by 360 | `Import.png` | REQ-001, REQ-008, REQ-017 |
| 2. Global search actions | 620 by 283 | `Actions.png` | REQ-002, REQ-009 |
| 3. Speaker assignment | 300 by 300 | `Speaker.png` | REQ-003, REQ-007, REQ-016 |
| 4. Global search results | 620 by 409 | `Results.png` | REQ-004, REQ-010, REQ-011, REQ-012 |
| 5. Older meeting review | 748 by 156 | `Review.png` | REQ-005, REQ-018, REQ-019 |
| 6. Meeting templates | 760 by 520 | `Templates.png` | REQ-006, REQ-014, REQ-015 |

### High findings

| Finding | Surface | Requirement |
|---------|---------|-------------|
| High S1 | Assign speaker: namesakes need a meeting cue and explicit selection | REQ-007 |
| High G1 | Granola import: readable export steps and the second Generate CSV confirmation | REQ-008 |
| High Q3 | Global search actions: keep the short panel's lower edge, filter row and footer visible, bound the menu, scroll and back out on Escape | REQ-009 |

### Medium findings

| Finding | Surface | Requirement |
|---------|---------|-------------|
| Medium T1 | Meeting templates: replace the disabled-looking empty pill with the unbordered MuesliEmptyState | REQ-014 |
| Medium T2 | Meeting templates: New template leads, Import beside it, Export deferred and Done separate | REQ-015 |
| Medium P1 | Cleanup presets: keep Active, Use on inactive only, Duplicate first enabled on built-in | REQ-013 |
| Medium C1 | New contact: explain that either name enables Save and mark email optional | REQ-020 |
| Medium S2 | Assign speaker: signal both search and add, fixed Cancel and Assign footer, preserve marked text | REQ-016 |
| Medium G2 | Granola import: group the real actions in the footer, state the preview, Return and Escape | REQ-017 |
| Medium I1 | Device pairing: name the camera, explain the copied link and show waiting-area Copied feedback | REQ-021 |
| Medium Q2 | Global search: highlight titles with the shared searchMatch look, keep the hit when shortening and expose full text in preview | REQ-010 |
| Medium Q4 | Global search counts and excerpts: centre the excerpt on the hit, trim the beginning first, fixed trailing count and date columns, one line and 36 point rows | REQ-011 |
| Medium Q5 | Global search sort: show `All kinds · By date` before a sort change, group kind and sort in the action panel and preserve selection by record ID | REQ-012 |
| Medium B1 | Older meetings: plain language and identify the recording by title, date and duration before review | REQ-018 |
| Medium B2 | Older meetings: consolidate idle controls into Cancel and Start review and remove the host's duplicate Done | REQ-019 |

### Low findings

| Finding | Surface | Requirement |
|---------|---------|-------------|
| Low P2 | Cleanup presets: wrap long prompts at the 720 point reading limit and let the card grow | REQ-029 |
| Low P3 | Cleanup presets: plain guidance in the custom section, sentence-case copy and New preset as the sole primary | REQ-030 |
| Low C2 | New contact: `New contact` and `Save contact` sentence case | REQ-031 |
| Low I2 | Device pairing: timed waiting status with retry, labelled close reachable by Escape | REQ-032 |
| Low Q1 | Global search before typing: `All history` until the first search completes, teach People browsing, focus the query | REQ-033 |
| Low Q6 | Global search no matches: shorter-term suggestion, Clear filters when narrowed, partial notice and Retry preserved | REQ-034 |
| Low Q7 | Global search overlay: prove foreground-only Command-K, arrow selection without focus steal and responder and meeting selection restore | REQ-035 |

No Low finding is dropped or replaced. Every approved board and all 22 findings are requirements.
<!-- /ANCHOR:coverage -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All 6 approved boards match their re-rendered screens at the approved sizes in the side-by-side check recorded in `implementation-summary.md`.
- **SC-002**: All 3 High, 12 Medium and 7 Low findings have a met requirement and a named test, render or manual row.
- **SC-003**: The shared 011 highlight and `MuesliMatchCount` style replace every private tint and count implementation in this child, and no `SearchExcerptHighlight` or `snippetText` remains in `global-search-panel.swift` or `search-results-view.swift`.
- **SC-004**: The design-system manifest, token export and convention ratchet pass with zero new findings and the touched docs and checkers stay at baseline.
- **SC-005**: The build prints `ok`, two gate runs pass with zero failures and equal counts at or above 3234 tests, `validate.sh --strict --no-recursive` prints `RESULT: PASSED`, and `scripts/done-check.sh` has only Manual and VoiceOver FAILs.
- **SC-006**: Common actions stay always visible and clickable, Command-K remains the power path, no common action is reachable only through a shortcut menu, and Return stays reserved for typing.
- **SC-007**: This child's 6 board rows and 22 finding rows are complete in `../board-ledger.json` and set equal to the approved source set in `builds/audit-sheets`, with source and render hashes, viewports, code SHA and Pass side-by-side decisions.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 011 lands the shared search highlight, its theme token and test, and `MuesliMatchCount` wording before 005 starts | High | Build order puts 011 first. The build lane reads the landed 011 names and `DESIGN.md` before editing and fails early if the shared component or token is absent. If a needed role is missing, it is recorded for 011 instead of adding a private raw value |
| Risk | Changing `MuesliActionPanel` scrolling affects every action panel in the app | High | The bounded height is opt-in or defaults to the existing behaviour, and the action panel, folder browser and settings panel render tests stay green in both gates |
| Risk | Title highlight and excerpt rules cross from the app into `MuesliCore` match text | Medium | Keep the FTS marker boundary in the index and test `GlobalSearchMatchTextTests`, `GlobalSearchLayoutTests` and the service tests for counts, excerpts, cases and diacritics |
| Risk | The 283 point actions capture may still clip after layout changes | Medium | Recapture after layout settles and test the bounded menu and scrolling at the short height. The render is rechecked in the side-by-side pass |
| Risk | Re-rendered sheets include dynamic waiting or focus state | Low | Keep fixtures invented and deterministic, follow the existing render harness, and check `check_set.py` plus the screenshot index and contact sheet |
| Risk | Removing raw values in `search-results-view.swift` changes the convention ratchet baseline | Low | Lower only the counts this change removes, never add a raw value, and run `DesignSystemConventionTests` in both gates |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS AND DEFAULTS

Defaults taken in this non-interactive planning run, pending the operator:

1. The legacy `SearchResultsView` route stays routed from `dashboard-root-view.swift:689` in this child. Its private `snippetText` helper is deleted and the rows adopt the 011 shared highlight, while the route's retirement is left to child 008's audit-browse F2 with a citation to this packet. Default, pending the operator.
2. The build lane starts from the planning commit on the design lane and records its own starting test count. The acceptance floor is the latest recorded integration count of 3234 tests, and the final two gate counts must be equal and at or above the higher of the two. Default, pending the operator.
3. The 011 shared highlight component, theme token and count wording are consumed by their landed names. This child does not invent a parallel name or a fallback style. Default, pending the operator.
4. The build lane updates the design-system entries for the components it actually changes, at minimum Action panel and Search field. New component entries use the existing five-heading entry template and the HTML catalogue. Default, pending the operator.
5. Manual and VoiceOver checks in the installed app are deferred to the operator and stay the only allowed open items in the done-check. Default, pending the operator.
6. Local commits use no `--no-verify`, no attribution lines and no push. Default, pending the operator.

Open questions for the operator:

- None blocking. Each choice above has a recorded default that the build lane may amend when the operator answers.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent phase map**: `../spec.md`
- **Approved boards and audit**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/AUDIT.md`, `DESIGN-NOTES.md`, `png/` and `project/`
- **Operator picks**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/operator-picks.md`
- **Shared highlight owner**: `../011-component-library-and-search-highlight/spec.md`
- **Board ledger**: `../board-ledger.json` with this child's six board rows and 22 finding rows, populated before the child closes
- **Next phase**: `../006-floating-surfaces/spec.md`
- **Current renders**: `app/assets/screenshots/screens/index.md` and `app/assets/screenshots/screens/dark/`
- **Design system**: `app/design-system/README.md`, `components.json`, `tokens/tokens.json` and `components/`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `specs/system/010-app-fork-improvements/110-design-system-conformance/`
