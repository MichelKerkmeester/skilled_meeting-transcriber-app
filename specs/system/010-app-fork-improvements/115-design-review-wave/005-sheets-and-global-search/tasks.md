---
title: "Tasks: Phase 115/005: sheets and global search"
description: "The ordered task list for the sheets and global search child, one line per step, each with a file and a verify clause, ending in the three Mistral reviews of component architecture, code style and comments."
trigger_phrases:
  - "sheets and global search tasks"
  - "global search panel tasks"
  - "granola import steps tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 115/005: sheets and global search

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Open |
| `[x]` | Done, with the evidence named on the line |
| `[P]` | Parallelizable |
| `[B]` | Blocked |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`. A completed task records the evidence that its Verify clause ran and passed.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [ ] T001 Read the landed 011 shared search highlight component, theme token, `MuesliMatchCount` wording and `app/design-system/DESIGN.md`, and record the landed names in `scratch/011-names.md` (`app/design-system/DESIGN.md`). Verify: `test -s scratch/011-names.md` exits 0 and `rg -n 'MuesliMatchCount' app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` prints the count style line.
- [ ] T002 Read the six approved boards, `DESIGN-NOTES.md` and `AUDIT.md` at their approved sizes and copy, and confirm the board and finding ledger matches `spec.md` section 4.1 (`builds/audit-sheets/`). Verify: `python3 -c "import json; d=json.load(open('/Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/project/canvas.json')); print(len(d['boards']))"` prints 6 and `grep -oE '\\*\\*(High|Medium|Low) · [A-Z][0-9]+\\*\\*' /Users/michelkerkmeester/muesli-recovery/builds/audit-sheets/AUDIT.md | awk -F'[ *·]+' '{c[$2]++} END {print c["High"], c["Medium"], c["Low"]}'` prints `3 12 7`.
- [ ] T003 Record the build head gate baseline and the four verbatim checker summary lines in `scratch/baseline.log`, with the catalog line ending `entries=<n> anchors=<n> violations=<n>` and the playbook line ending `scenarios=<n> entries=<n> violations=<n>` so the done-check can compare against them (`scratch/baseline.log`). Verify: the log carries a `head=<40-character sha>` line and a `Test run with` line whose count is at least 3234, and the catalog, playbook, convention and README image checker lines are recorded.
- [ ] T004 Confirm which named suites are already in `TEST_FILTERS` and record the missing ones (`GlobalSearchPresentationTests`, `GranolaImportTests`, `MeetingContactIdentityTests`, `MuesliBridgeDeviceIdentityTests`) to add with their tests (`scripts/fork.sh`). Verify: a loop over those four suite names against `awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh` prints exactly those missing names and no others.
- [ ] T005 Confirm the 14 current captures exist and the render harness entries are the ones to re-take (`app/assets/screenshots/screens/index.md`). Verify: `rg -c '40-sheet-meeting-templates|41-sheet-cleanup-prompts|42-sheet-new-contact|43-sheet-speaker-assignment|44-sheet-granola-import|45-sheet-iphone-pairing|46-panel-global-search|46b-panel-global-search-results|46c-panel-global-search-actions|46d-panel-global-search-counts|46e-panel-global-search-sort-matches|46f-panel-global-search-no-matches|46g-panel-global-search-overlay|47-sheet-speaker-backfill' app/assets/screenshots/screens/index.md` prints 14.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### Shared search highlight and global search core

- [ ] T006 Adopt the 011 shared search highlight in `global-search-panel.swift`, delete the private `SearchExcerptHighlight` enum and the local term call, and pass shared terms into the title and excerpt slots of the shared list row (`app/muesli-native/sources/muesli-native-app/global-search-panel.swift`). Verify: `rg -n 'SearchExcerptHighlight|subtitleHighlights: terms' app/muesli-native/sources/muesli-native-app/global-search-panel.swift` prints nothing and a title match in render `46b-panel-global-search-results` draws the shared highlight.
- [ ] T007 Adopt the 011 shared search highlight and `MuesliMatchCount` style in `search-results-view.swift`, delete the private `snippetText` helper and its `Text` concatenation, and leave the legacy route decision to 008 (`app/muesli-native/sources/muesli-native-app/search-results-view.swift`). Verify: `rg -n 'snippetText|SearchExcerptHighlight' app/muesli-native/sources/muesli-native-app/search-results-view.swift` prints nothing and the dictation and meeting rows carry the shared count and highlight.
- [ ] T008 Centre the excerpt window on the first hit and trim from the beginning first when a sentence must be cut, keeping the hit visible and the list-line and attendee exclusions (`app/muesli-native/sources/muesli-core/global-search-match-text.swift`). Verify: `GlobalSearchMatchTextTests` passes with cases for a hit near the start, a hit near the end and a long preamble, and the excerpt keeps the words after the match.
- [ ] T009 Align the FTS5 marker boundary, shared term rules and count wording in the index, service and worker with the shared highlight and `GlobalSearchMatchText` (`app/muesli-native/sources/muesli-core/global-search-index.swift`, `global-search-service.swift`, `app/muesli-native/sources/muesli-native-app/global-search-worker.swift`). Verify: `GlobalSearchTests`, `GlobalSearchWorkerTests` and `GlobalSearchMatchTextTests` pass and the index tests assert the control-character marker boundary and title counting rule stay intact.
- [ ] T010 Update the global search row logic: trigger title shows `All kinds · By date` and `All kinds · By matches`, the count line returns `All history` before the first completed search, no-match and partial-result copy and Clear filters state are computed, row accessories keep count and date in fixed trailing columns, and selection is preserved by record ID on reorder (`app/muesli-native/sources/muesli-native-app/global-search-layout.swift`). Verify: `GlobalSearchScopeTests`, `GlobalSearchRowTests`, `GlobalSearchActionTests` and `GlobalSearchPresentationTests` pass and the trigger title and count-line tests print the exact board strings.
- [ ] T011 Update the global search panel states: pre-typing shows `All history` and teaches that People can be browsed without typing with the query focused on open, no matches suggests a shorter term or offers Clear filters when narrowed, partial results keep the unavailable-source notice and Retry, and the action sections group Search in, Date range and Filter by app under the Search filters child page (`app/muesli-native/sources/muesli-native-app/global-search-panel.swift`). Verify: `GlobalSearchActionTests` and `GlobalSearchPresentationTests` pass and `rg -n 'All history|Clear filters|Search filters' app/muesli-native/sources/muesli-native-app/global-search-panel.swift app/muesli-native/sources/muesli-native-app/global-search-layout.swift` prints the new copy lines.
- [ ] T012 Add the constrained action panel height calculation and the one-level Escape rule to the global search action logic and keys (`app/muesli-native/sources/muesli-native-app/global-search-layout.swift`, `global-search-panel.swift`). Verify: `GlobalSearchActionTests` passes with cases for a short 283 point panel, a filtered menu list and Escape backing out of a child page then the menu then the search.
- [ ] T013 Update the shared `MuesliActionPanel` so an optional bounded height keeps the query header and footer visible, scrolls its command list and keeps the highlighted action in view as arrow keys move, with existing callers unchanged (`app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift`). Verify: `GlobalSearchActionTests` and the action panel component tests pass and the folder browser and settings action panel renders keep their existing height and selection behaviour.
- [ ] T014 Add the overlay and key-routing tests for foreground-only Command-K, arrow selection without stealing typing focus, and dismissal restoring the previous responder and the previous meeting selection (`app/muesli-native/tests/muesli-tests/global-search-presentation-tests.swift`, `global-search-tests.swift`). Verify: `GlobalSearchPresentationTests` and `GlobalSearchTests` pass with named cases for the suspended background key monitor, arrow selection with the field still focused and the restored responder and meeting selection.

### Granola import and meeting templates

- [ ] T015 Replace the bitmap guide composite with the three numbered steps in scalable text in the Granola import sheet and retire the bitmap guide view and its zoom test (`app/muesli-native/sources/muesli-native-app/granola-import-view.swift`, `app/muesli-native/tests/muesli-tests/granola-guide-zoom-tests.swift`). Verify: `rg -n 'Open your workspace in Granola|Request an export|Select your workspaces|Choose Generate CSV again to confirm, then wait for the export.' app/muesli-native/sources/muesli-native-app/granola-import-view.swift` prints those four copy lines and `rg -n 'GranolaExportGuideImage' app/muesli-native/sources/muesli-native-app/granola-import-view.swift` prints nothing.
- [ ] T016 Update the Granola sheet header, subtitle and footer to the approved board: title and preview sentence, the lock assurance beside Cancel and the primary Choose ZIP or CSV action with folder icon, Return choosing files, Escape cancelling the topmost dialog and the existing file picker and preview kept (`app/muesli-native/sources/muesli-native-app/granola-import-view.swift`). Verify: `GranolaImportTests` passes and render `44-sheet-granola-import` matches `Import.png` at 620 by 360.
- [ ] T017 Update the meeting templates sheet: `Meeting templates` heading with Done separate in the header, centered unbordered `MuesliEmptyState` with `Create your first template` and the approved instruction copy, Import… secondary and New template primary, Export deferred until a custom template exists, Tab reaching creation first and Escape dismissing (`app/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift`). Verify: `MeetingTemplatesPageTests` passes with the empty-state copy, action order and Export-availability cases and render `40-sheet-meeting-templates` matches `Templates.png` at 760 by 520.

### Speaker assignment

- [ ] T018 Extend the speaker picker read and add pure picker logic for the meeting cue title and date per person, fuller context exposed on keyboard focus and VoiceOver, keyboard highlight kept separate from confirmed selection, and an ambiguous display name requiring an explicit selection before Return or Assign can commit (`app/muesli-native/sources/muesli-native-app/meeting-speaker-assignment-view.swift`, `app/muesli-native/sources/muesli-core/`). Verify: `SpeakerPickerKeyboardTests`, `SpeakerPickerAddPersonTests` and new named cases for two people with the same display name pass, with the ambiguous Return case returning no choice until selection is confirmed.
- [ ] T019 Build the approved speaker assignment popover: shared `MuesliSearchField` with the `Search or add a name` placeholder and focus ring, shared list row and avatar with the meeting cue, explicit checkmark selection, `↑ ↓ Choose a person` hint, fixed Cancel and Assign footer, independently scrollable list, preserved marked text and the Add row kept. Extend the shared field for picker keys and delete the private `SpeakerPickerSearchField` (`app/muesli-native/sources/muesli-native-app/meeting-speaker-assignment-view.swift`, `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift`). Verify: `SpeakerPickerKeyboardTests` passes with the field key and marked-text cases and render `43-sheet-speaker-assignment` matches `Speaker.png` at 300 by 300.

### Older meeting review

- [ ] T020 Load the eligible meetings' title, date and duration before processing into the older meeting review idle model and replace the `kept recording` wording with plain language (`app/muesli-native/sources/muesli-native-app/speaker-backfill-review-view.swift`). Verify: `SpeakerBackfillReviewStartTests` and `SpeakerBackfillReviewBusyTests` pass with cases for the idle identity row and the plain-language description, and `rg -n 'kept recording' app/muesli-native/sources/muesli-native-app/speaker-backfill-review-view.swift app/muesli-native/sources/muesli-native-app/people-view.swift` prints nothing.
- [ ] T021 Update the older meeting review view and host footer: approved header and copy, the identity row with title, date and duration, the idle footer with quiet Cancel and one primary Start review, and remove the host's duplicate Done in the idle state while keeping running cancellation distinct and the finished report dismissible (`app/muesli-native/sources/muesli-native-app/speaker-backfill-review-view.swift`, `people-view.swift`). Verify: `SpeakerBackfillReviewStartTests` and `SpeakerBackfillReviewBusyTests` pass with the idle footer and host Done rule cases and render `47-sheet-speaker-backfill` matches `Review.png` at 748 by 156.

### Cleanup presets, new contact and device pairing

- [ ] T022 Update cleanup presets row actions: keep the Active badge, offer Use only on inactive presets, let Duplicate be the first enabled action on the built-in row and keep the prompt visible, with a pure row-action rule and tests (`app/muesli-native/sources/muesli-native-app/transcript-cleanup-prompts-manager-view.swift`). Verify: the new cleanup preset row-action tests pass and render `41-sheet-cleanup-prompts` shows Active with no dim Use control and Duplicate first.
- [ ] T023 Update cleanup presets layout and copy: wrap long prompts at the 720 point reading limit with the card growing below its actions, replace the custom empty outline with plain guidance to duplicate or start blank, use sentence-case copy and make New preset the sole primary button (`app/muesli-native/sources/muesli-native-app/transcript-cleanup-prompts-manager-view.swift`). Verify: the cleanup preset tests pass with the 720 point wrap and sole-primary cases and render `41-sheet-cleanup-prompts` matches the copy and layout.
- [ ] T024 Update the new contact sheet copy and enablement message: `New contact` title, `Save contact` action, the `Enter a first or last name` explanation that either name enables Save, the optional email label, keeping aligned labels, initial focus ring, Apple Contacts alert, Cancel, disabled Save and top-to-bottom Tab order (`app/muesli-native/sources/muesli-native-app/new-meeting-contact-view.swift`). Verify: `MeetingContactIdentityTests` and the new copy tests pass and render `42-sheet-new-contact` shows the message, optional email and sentence-case buttons.
- [ ] T025 Update device pairing: name the iPhone or iPad camera in the scan copy, explain where to open the copied setup link, show visible Copied feedback in the waiting area, add a pure timed waiting status with retry when setup expires, keep the close button labelled for assistive technology and reachable by Escape, and keep the QR contrast, same-account prerequisite, text versus audio explanation and automatic close promise (`app/muesli-native/sources/muesli-native-app/iphone-bridge-card.swift`). Verify: `MuesliBridgeDeviceIdentityTests` and the new timed status tests pass and render `45-sheet-iphone-pairing` shows the camera copy, link explanation and waiting-area feedback.
- [ ] T026 Update the copy and logic tests for cleanup presets, new contact and device pairing, register `GlobalSearchPresentationTests`, `GranolaImportTests`, `MeetingContactIdentityTests` and `MuesliBridgeDeviceIdentityTests` plus any new suite in `TEST_FILTERS` (`app/muesli-native/tests/muesli-tests/`, `scripts/fork.sh`). Verify: `awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,"");print}' scripts/fork.sh | grep -Ex 'GlobalSearchPresentationTests|GranolaImportTests|MeetingContactIdentityTests|MuesliBridgeDeviceIdentityTests' | wc -l` prints 4 and the targeted suites pass in both gates later.

### Design system

- [ ] T027 Update the design-system entries for the components this child changes, at minimum the Action panel bounded list behaviour and the Search field picker keys: `components.json` axes and slots as needed, the component pages, the five-heading README entries with linked open-source references, the HTML catalogue specimens and the `app/design-system/DESIGN.md` sections touched (`app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `components/action-panel.md`, `components/search-field.md`, `DESIGN.md`). Verify: `DesignSystemManifestTests` reports zero parity and unlisted findings with its guard enforced and `rg -n '^#### Action panel|^#### Search field' app/design-system/README.md` prints both headings.
- [ ] T028 Add any new theme or component role through the theme, manifest and `tokens.json` export, or record that no token value changes and the shared search highlight token comes from 011 (`app/design-system/tokens/tokens.json`, `app/muesli-native/sources/muesli-native-app/design-system/tokens/`). Verify: `DesignTokenExportTests` passes without a hand-edited `tokens.json` and `rg -n 'search highlight|Search highlight' app/design-system/DESIGN.md` names the 011 shared highlight section.
- [ ] T029 Lower the convention ratchet only for raw values this change removes and keep `DesignSystemConventionTests` at zero violations (`app/muesli-native/tests/muesli-tests/design-system-baseline.tsv`, `design-system-convention-tests.swift`). Verify: `DesignSystemConventionTests` passes with `violations=0` and the baseline diff contains no increased count.

### Docs

- [ ] T030 Update the touched feature catalog pages (`app/feature-catalog/search-and-insights/global-search.md`, `search-results.md`, `export-and-hooks/granola-import.md`, `iphone-bridge.md`, `summaries-and-templates/templates-manager.md`, `transcript-cleanup/cleanup-prompts.md`, `meetings-library/name-a-speaker.md`, `older-meeting-speaker-review.md`, `meeting-contacts.md`) and the matching manual testing playbook scenarios (`app/manual-testing-playbook/`). Verify: the catalog anchor checker and playbook scenario checker keep their recorded baselines from `scratch/baseline.log`.
- [ ] T031 Update the changelog entry, changelog index, ARCHITECTURE notes and touched READMEs for the new sheets, global search states, shared highlight adoption and copy changes (`app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`, touched READMEs). Verify: `rg -n 'All history|Search filters|shared search highlight|Meeting templates' app/changelog/v0.1.1.0.md app/ARCHITECTURE.md` prints the new lines and the README image checker prints `RESULT: PASS`.

### Renders and side-by-side check

- [ ] T032 Re-render the 14 changed captures at the approved sizes with the screenshot harness under a synthetic home and invented fixtures, update `index.md`, `contact-sheet.html` and the component index for changed component pictures, and run `check_set.py` with plain `python3` (`app/assets/screenshots/`). Verify: the render log prints `SCREENSHOT-RENDER wrote <n> pictures` and `render exit=0`, and `python3 specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search/scripts/done-check.sh` render leg sees `check_set.py` print `RESULT: PASS`.
- [ ] T033 Record the side-by-side check against all six approved boards in `implementation-summary.md`, naming the render path and result for `Import.png`, `Actions.png`, `Speaker.png`, `Results.png`, `Review.png` and `Templates.png` (`implementation-summary.md`). Verify: `rg -c 'Import.png|Actions.png|Speaker.png|Results.png|Review.png|Templates.png' implementation-summary.md` prints a count of at least 6 and each board row names its render path and a match result.

### Visible common actions

- [ ] T044 Keep common actions always visible and clickable in every surface this child changes: the Granola import Cancel and Choose ZIP or CSV footer, the meeting templates Done, Import and New template actions, the speaker picker Cancel and Assign footer, the older meeting review Cancel and Start review footer, the new contact Cancel and Save contact actions, the cleanup preset Duplicate and New preset actions, the pairing Copy setup link and Close controls, the global search Open, Actions and Close action bar and its Clear filters action, and the host People action bar. Command-K stays the power path through `MeetingsBottomEdge.actionsShortcut` and `MuesliActionBar`, no common action is reachable only through a shortcut or context menu, native text fields keep their Return and input method behavior, and no changed surface adds a raw Return shortcut for a common action (`app/muesli-native/sources/muesli-native-app/global-search-panel.swift`, `global-search-layout.swift`, `granola-import-view.swift`, `meeting-templates-manager-view.swift`, `meeting-speaker-assignment-view.swift`, `speaker-backfill-review-view.swift`, `new-meeting-contact-view.swift`, `transcript-cleanup-prompts-manager-view.swift`, `iphone-bridge-card.swift`, `people-view.swift`, `design-system/organisms/muesli-action-bar.swift`). Verify: `bash specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search/scripts/done-check.sh 2>&1 | grep -c '^OK common actions'` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T034 Run the fork build at the final code tree and log its head, ok line and exit status to `scratch/build.log` (`scripts/fork.sh`). Verify: `scratch/build.log` carries `head=<40-character sha>`, the fork `ok` line with signature, LocalVQE, fork settings and fork markers, and `build exit=0`.
- [ ] T035 Run two full gate runs at the final code tree and log them to `scratch/gate1.log` and `scratch/gate2.log` (`scripts/fork.sh`). Verify: both logs carry a bound `head=<40-character sha>`, `gate exit=0`, a passing `Test run with <n> tests in <m> suites passed` line with zero failures and equal counts at or above 3234 tests.
- [ ] T036 Run `scripts/done-check.sh` at the close commit and record its output (`specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search/scripts/done-check.sh`). Verify: every automated leg reports OK and the only FAIL lines are unticked Manual or VoiceOver rows in `scratch/manual.md`.
- [ ] T037 Run strict partial validation on this packet (`specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search/`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search --strict --no-recursive` prints exactly one `RESULT: PASSED`.
- [ ] T038 Write `implementation-summary.md` and turn every acceptance row and checklist row to its evidence or its operator deferral (`implementation-summary.md`, `acceptance-criteria.md`, `checklist.md`). Verify: every row is `Met` or `Deferred to the operator` with the evidence cell naming its test, render, log or done-check leg, and the strict validator still prints `RESULT: PASSED`.
- [ ] T039 Tally the source coverage against `spec.md` section 4.1 and confirm all 6 boards, 3 High, 12 Medium and 7 Low findings are met requirements (`acceptance-criteria.md`). Verify: the coverage table in `implementation-summary.md` names one met requirement and one evidence row for every board and every finding.
- [O] T040 Manual and VoiceOver rows in `scratch/manual.md` after an install when nothing is recording (`scratch/manual.md`).
- [ ] T041 Run the Mistral review of the component architecture, fix or cite every P0 or P1 finding and record the review in `scratch/review-architecture.md` and the packet summary (`implementation-summary.md`). Verify: `scratch/review-architecture.md` names each finding and its outcome and `rg -n 'component architecture' implementation-summary.md` prints the recorded review line.
- [ ] T042 Run the Mistral review of the code style, fix or cite every P0 or P1 finding and record the review in `scratch/review-style.md` and the packet summary (`implementation-summary.md`). Verify: `scratch/review-style.md` names each finding and its outcome and `rg -n 'code style' implementation-summary.md` prints the recorded review line.
- [ ] T043 Run the Mistral review of the comments, fix or cite every P0 or P1 finding and record the review in `scratch/review-comments.md` and the packet summary (`implementation-summary.md`). Verify: `scratch/review-comments.md` names each finding and its outcome and `rg -n 'comments' implementation-summary.md` prints the recorded review line.
- [ ] T045 Write this child's six board rows and 22 finding rows into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the approved source set in `builds/audit-sheets` and preserving the other children's rows. The six board rows record `child` as `005-sheets-and-global-search`, `kind` as `board`, `board` as Import, Actions, Speaker, Results, Review or Templates, `sourceId` as `builds/audit-sheets/project/<Name>.dc.html`, `sourceHash` as the SHA-256 of that file, `viewport` as `620x360`, `620x283`, `300x300`, `620x409`, `748x156` or `760x520`, plus `proposedRegion`, `fixture`, `state`, `productionRoute`, `owner`, `test`, `render` as the path `app/assets/screenshots/screens/dark/<shot>.png` where Import is `44-sheet-granola-import`, Actions is `46c-panel-global-search-actions`, Speaker is `43-sheet-speaker-assignment`, Results is `46d-panel-global-search-counts`, Review is `47-sheet-speaker-backfill` and Templates is `40-sheet-meeting-templates`, `renderHash` as the SHA-256 of that PNG, `codeSha` as the 40 hex build head, `sideBySideDecision` as `Pass` with any difference and its fix named in `fixes` and `fixes` as a list. The 22 finding rows record `child` as `005-sheets-and-global-search`, `kind` as `finding`, `findingId` as High S1, High G1, High Q3, Medium T1, Medium T2, Medium P1, Medium C1, Medium S2, Medium G2, Medium I1, Medium Q2, Medium Q4, Medium Q5, Medium B1, Medium B2, Low P2, Low P3, Low C2, Low I2, Low Q1, Low Q6 or Low Q7, `severity` as High, Medium or Low, `surface`, `requirement` mapped in `spec.md` section 4.1, `test` evidence and `status` `Met` (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0 and `bash specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger'` prints 1.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T040 is the operator's.
- All 44 requirements are met or deferred to the operator, both gates pass at or above 3234 tests with equal counts, strict validation prints `RESULT: PASSED`, and `scripts/done-check.sh` has no automated FAIL.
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

- [ ] CHK-101 [P0] Requirements documented in `spec.md` with the source coverage table, all 6 boards, all 22 findings, CC-14 visible actions and the board ledger mapped, with 44 requirement ids
- [ ] CHK-102 [P0] Approach defined in `plan.md` and all six approved boards read at their sizes
- [ ] CHK-103 [P1] 011 landed names recorded in `scratch/011-names.md`, build head baseline and four checker baselines captured in `scratch/baseline.log`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] `DesignSystemConventionTests` reports `violations=0` and the ratchet baseline has no increased count
- [ ] CHK-111 [P1] New and changed code uses theme roles and component tokens only, with no raw colour, radius, spacing, type or motion literal
- [ ] CHK-112 [P1] Code comments explain the durable why and name no packet, task, requirement or acceptance id
- [ ] CHK-113 [P0] No new native dropdown, menu, picker or context menu is added and every menu goes through `MuesliActionPanel`
- [ ] CHK-114 [P0] Mistral review of the component architecture is recorded and every P0 or P1 finding is fixed or cited
- [ ] CHK-115 [P0] Mistral review of the code style is recorded and every P0 or P1 finding is fixed or cited
- [ ] CHK-116 [P0] Mistral review of the comments is recorded and every P0 or P1 finding is fixed or cited
- [ ] CHK-118 [P1] Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Global search layout, scope, row, action, match-text, presentation and worker suites pass with the new trigger title, `All history`, excerpt, count, no-match, partial, key-routing and selection cases
- [ ] CHK-121 [P0] Meeting templates, speaker picker, speaker backfill, Granola import, meeting contact, bridge and cleanup preset suites pass with the new copy and logic cases
- [ ] CHK-122 [P0] `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignTokenExportTests` and `DesignSystemConventionTests` pass in both gates
- [ ] CHK-123 [P0] Two gate runs pass with zero failures and equal counts at or above 3234 tests
- [ ] CHK-124 [P1] `check_set.py` passes with plain `python3` on the re-taken screenshot set and the side-by-side check against all six approved boards is recorded
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P1] No colleague name, private meeting title or email address appears in a tracked file, and the fixtures are invented like the renders
- [ ] CHK-131 [P1] No third-party reference image or bitmap guide is tracked under the packet
- [ ] CHK-132 [P1] Dark only and everything stays on this Mac with no cloud, account, sharing or sync flow added
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Feature catalog, manual testing playbook, changelog, READMEs and ARCHITECTURE are aligned and the four checkers keep their baselines
- [ ] CHK-141 [P0] Design-system manifest, README, HTML catalogue, component pages and `DESIGN.md` sections are aligned with the changed components
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL
- [ ] CHK-143 [P1] No em dash and no semicolon appears in prose, docs, notes or copy
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Shared component changes live in `app/muesli-native/sources/muesli-native-app/design-system/` and no page-local copy of a shared component remains
- [ ] CHK-151 [P1] Packet docs, scripts and scratch logs live in the packet folder, and the build lane never edits another child folder or the parent map
- [ ] CHK-152 [P0] The six board rows Import, Actions, Speaker, Results, Review and Templates and the 22 finding rows are complete in `../board-ledger.json`, set equal to the approved source set, with source and render hashes, viewports, code SHA and side-by-side decisions
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 15 | 0/15 |
| P1 Items | 11 | 0/11 |
| P2 Items | 0 | 0/0 |

**Verification Date**: Pending the build lane.
<!-- /ANCHOR:summary -->
