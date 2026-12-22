---
title: "Implementation Plan: Phase 115/005: sheets and global search"
description: "How the sheets and global search child lands: consume the 011 shared search highlight and count style, build the six approved boards and all 22 audit findings, update the shared action panel and search field, align docs and checkers, re-render against the boards, pass two gates and close with the done-check."
trigger_phrases:
  - "sheets and global search plan"
  - "global search panel plan"
  - "granola import steps plan"
  - "speaker assignment namesakes plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 115/005: sheets and global search

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6, SwiftUI and AppKit on macOS, Swift Testing, JSON, Markdown and HTML |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Design system** | `app/design-system`, `components.json`, `tokens/tokens.json`, `README.md`, `design-system.html`, `components/` and `DESIGN.md` |
| **Storage** | Global search index and match text in `transcriber-core`, no new persisted schema and no token value change unless a new component role is required |
| **Testing** | `GlobalSearchTests`, `GlobalSearchWorkerTests`, `GlobalSearchScopeTests`, `GlobalSearchRowTests`, `GlobalSearchActionTests`, `GlobalSearchMatchTextTests`, `GlobalSearchPresentationTests`, `MeetingTemplatesPageTests`, `SpeakerPickerKeyboardTests`, `SpeakerPickerAddPersonTests`, the speaker backfill suites, `GranolaImportTests`, `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests` and the screenshot render suite under `scripts/fork.sh` `TEST_FILTERS` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by the gate script, plus `specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search/scripts/done-check.sh` |

### Overview

This child builds the sheets and global search surface approved in `builds/audit-sheets`. It consumes the 011 shared design-system search highlight component, theme token and `TranscriberMatchCount` wording first, then deletes the private tinting in `global-search-panel.swift` and `search-results-view.swift` and aligns the global search match-text pipeline. It implements the six approved boards, the 22 High, Medium and Low findings, and the design-system, docs, render and verification steps those changes require. It keeps common actions always visible and clickable with Command-K as the power path, with no common action reachable only through a shortcut menu and Return reserved for typing. The work closes on a side-by-side check against each board, the six board rows and 22 finding rows written into `../board-ledger.json` and set equal to the approved source set, two green gate runs at or above 3234 tests, strict validation and the done-check.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] Child 011 has landed its shared search highlight component, theme token, test, `TranscriberMatchCount` wording and `app/design-system/DESIGN.md`, and the build lane has read their landed names and contracts.
- [ ] The six approved boards in `builds/audit-sheets/png/`, their `project/*.dc.html` files and `DESIGN-NOTES.md` are read at their approved sizes and copy.
- [ ] `audit-sheets/AUDIT.md` is checked against the 3 High, 12 Medium and 7 Low finding ledger and the 6 board coverage table in `spec.md`.
- [ ] The build lane records its starting gate count and the four checker baselines at its build head, with the acceptance floor at 3234 tests and checkers at their recorded baseline.
- [ ] The named suites and their `scripts/fork.sh` `TEST_FILTERS` entries are confirmed before the first edit.

### Definition of Done

- [ ] All 44 requirements are met or deferred to the operator, with evidence rows in `acceptance-criteria.md` and the verification checklist.
- [ ] Every approved board matches its re-rendered screen and the side-by-side result is recorded with render paths and match result.
- [ ] Common actions are always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu, and Return stays reserved for typing.
- [ ] This child's 6 board rows for Import, Actions, Speaker, Results, Review and Templates and its 22 finding rows are complete in `../board-ledger.json`, set equal to the approved source set in `builds/audit-sheets`, with source and render hashes, viewports, code SHA and side-by-side decisions.
- [ ] No private search highlight, term or snippet tint remains in this child's files, and the shared 011 highlight and count style are used in titles, excerpts and legacy result rows.
- [ ] The design-system manifest, token export and convention ratchet pass with zero new findings and the touched docs and checkers keep their baselines.
- [ ] The build prints `ok`, two gate runs pass with zero failures and equal counts at or above 3234 tests, `validate.sh --strict --no-recursive` prints `RESULT: PASSED`, and `scripts/done-check.sh` has only Manual and VoiceOver FAILs.
- [ ] The Mistral review of component architecture, code style and comments is recorded and its P0 or P1 findings are fixed or cited.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Shared design-system primitive plus pure layout and copy logic. Views render pure computed state from layout, match-text and picker logic types, and the shared components own the drawn chrome.

### Key Components

- **Shared search highlight and count style (011)**: the one design-system component and theme token for matches, plus `TranscriberMatchCount` and its wording. This child imports them through the existing design-system surface, passes shared terms into the shared list row slots and deletes the local `SearchExcerptHighlight` enum and `snippetText` helper. If a needed highlight API is missing, it is requested from 011 rather than re-created locally.
- **Global search layout and copy**: `global-search-layout.swift` owns the trigger title (`All kinds · By date` and `All kinds · By matches`), the count line including the `All history` pre-search state, the no-match and partial-result copy, Clear filters action state, the row accessories with fixed trailing count and date columns and the sort grouping. Pure functions make each rule testable without views.
- **Global search match text**: `global-search-match-text.swift` keeps the FTS5 marker boundary (`open` and `close` control characters), reads the count, keeps the attendee and list-line exclusions and centres the excerpt window on the first hit. `shortened` trims words from the beginning before the match first, and the returned plain sentence keeps the hit visible. `global-search-index.swift`, `global-search-service.swift` and `global-search-worker.swift` keep their summary plumbing and use the shared term and count rules.
- **Global search panel and actions**: `global-search-panel.swift` consumes the shared highlight in title and excerpt, shows the new trigger title, the `All history` bar before the first response, the no-match copy and Clear filters action, and passes the constrained available height to the shared `TranscriberActionPanel`. The panel keeps the command list between its query header and footer, scrolls it and keeps the highlighted action in view. Escape backs out a filter page, then the action menu, then clears or closes the search. The overlay keeps the existing scrim and fade and relies on the existing key monitor suspension and focus-return helper, with tests for foreground-only Command-K, arrow selection without typing focus loss and restored responder and meeting selection.
- **Granola import**: `granola-import-view.swift` replaces the bitmap guide with a three-step `TranscriberCard` numbered list in scalable text, the approved header and subtitle, and the footer with the local-storage assurance and Cancel and Choose ZIP or CSV actions. Return chooses files, Escape cancels the topmost dialog and the existing file picker and preview stay. The bitmap guide view, its zoom test and its resource reference are retired with it.
- **Meeting templates sheet**: `meeting-templates-manager-view.swift` moves the header to `Meeting templates` with Done separate, replaces the empty pill with the centered unbordered `TranscriberEmptyState` carrying the approved title, copy and Import and New template actions, defers Export until a custom template exists, makes Tab reach creation first and lets Escape dismiss.
- **Speaker assignment**: the picker's store read returns each person's meeting cue (title and date) and enough context for help and VoiceOver. Pure picker logic separates keyboard highlight from confirmed selection, requires an explicit selection before Return or Assign commits an ambiguous display name, exposes the Add name row, and keeps marked text safe through input method composition. The view uses the shared `TranscriberSearchField`, `TranscriberListRow`, `TranscriberAvatar` and `TranscriberSelectionPlate`, with Cancel and Assign in a fixed footer under a scrollable list.
- **Older meeting review**: `SpeakerBackfillReviewModel` loads the eligible meetings' title, date and duration before processing and exposes the idle identity row. `speaker-backfill-review-view.swift` draws the approved header, copy and identity row and the idle footer with Cancel quiet and Start review primary. `people-view.swift` removes the duplicate Done from the idle state while keeping running cancellation distinct and keeping the finished report dismissible.
- **Cleanup presets, new contact and device pairing**: `transcript-cleanup-prompts-manager-view.swift` adds a pure row-action rule for Active and Use and Duplicate order, wraps the prompt at the 720 point reading limit with the card growing, and uses plain guidance in the custom empty section with sentence-case copy and New preset as the sole primary. `new-meeting-contact-view.swift` adds the enablement message, optional email label and sentence-case copy while keeping the existing focus, alert, Cancel and disabled Save path. `iphone-bridge-card.swift` names the camera, explains the copied link, shows Copied feedback in the waiting area, adds a pure timed waiting and retry status rule and makes the close control labelled and reachable by Escape.

### Data Flow

The search query flows through `GlobalSearchRequest` into the index and service. The index marks matches with its control characters and `GlobalSearchMatchText.summary` reads them into counts and sentences. `GlobalSearchPresentation` groups results, fills summaries for the displayed page without reordering rows under the pointer and preserves `selection` by record ID when sort or summaries reorder results. `GlobalSearchRowLogic` turns each result into a row with trailing accessories. `GlobalSearchPanel` passes the 011 shared terms and row values into `TranscriberListRow`, which draws the shared highlight in the title and excerpt slots. `GlobalSearchPanelLayout` computes the fitted and constrained heights, and the shared `TranscriberActionPanel` scrolls its bounded list keeping the selected action visible.

The speaker picker reads people and their meeting cues from the store on a debounced query. Highlighted and explicitly selected person IDs stay separate in the view state. Return resolves only through the pure picker rule, and an ambiguous display name without an explicit selection resolves to nothing. Older meeting review reads candidate recording details on appear and holds them in the idle model until the run starts.

### Shared Component Boundaries

This child changes at most two shared components: the organism `TranscriberActionPanel` for bounded list scrolling with the highlighted row kept in view, and the molecule `TranscriberSearchField` for the picker key handling that lets the speaker picker delete its private field copy. It consumes `TranscriberListRow` title, excerpt and accessory slots from 011 without changing their contract. It adds no third shared component unless a genuinely new repeated pattern emerges, in which case the new component gets its atom, molecule or organism tier entry, its five-heading README entry, its HTML anchor and its component page.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. **Setup**: read 011's landed shared highlight, count style and `DESIGN.md`, read the six approved boards and 22 findings, record the build head baseline gate count and checker baselines, confirm the named suites in `TEST_FILTERS` and confirm the current 14 captures.
2. **Implementation**: adopt the shared highlight and count style in global search and legacy results, delete private tinting, align match text, build the global search layout, panel, actions, pre-search and no-match states and overlay checks, build the six boards and sheet findings, update the shared Action panel and Search field and their design-system entries, then update the docs, catalog, playbook, changelog and architecture records.
3. **Verification**: re-render the changed screens at the approved sizes and record the side-by-side check against all six boards, write the six board rows and 22 finding rows into `../board-ledger.json`, run the fork build, two full gates at or above 3234 tests with equal counts, the four checkers, strict partial validation and the done-check, then run the Mistral review of component architecture, code style and comments and close the packet records.

The ordered task checkboxes live in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Search trigger titles, `All history` count line, no-match and partial copy, Clear filters state, excerpt window centring and leading trim, title and excerpt highlight terms, count and date accessories, selection preserved by record ID, action panel bounded height and kept-in-view row, speaker picker cue, ambiguous Return rule and Add row, meeting template action order and Export availability, cleanup preset row actions, pairing timed status, contact enablement copy | Swift Testing suites in `TEST_FILTERS` |
| Integration | `GlobalSearchTests`, `GlobalSearchWorkerTests` and `GlobalSearchService` summary application keep FTS marker boundaries, counts and excerpts aligned. `GranolaImportTests` cover the step copy and footer flow. `SpeakerBackfillReviewStartTests` and `SpeakerBackfillReviewBusyTests` cover the idle identity and Cancel and Done states. `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests` and `TranscriberSearchBarTests` cover the shared contracts | Swift Testing and the fork gate |
| Render | Re-render the 14 changed sheet, global search and review captures at the approved sizes with invented fixtures. Run `check_set.py` with plain `python3` and record the side-by-side check against each approved board | `ScreenshotReferenceRenderTests`, `check_set.py` |
| Manual | Sheet keyboard paths, focus restoration, copy clarity, VoiceOver labels for titles, cues, buttons and the action panel, and the timed pairing retry in the installed app | Operator rows in `scratch/manual.md` |

The test suites are named in `tasks.md` and the expected observable checks are in `acceptance-criteria.md`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 011 shared search highlight, theme token, `TranscriberMatchCount` and `DESIGN.md` | Internal, this wave | Required before build | The child cannot define a private replacement. Stop the build lane and record the missing 011 contract instead of adding a raw value |
| `GlobalSearchTests`, `GlobalSearchWorkerTests`, layout, match-text and presentation suites, and the render suite | Internal, existing gate | Green at the build head | The baseline gate and tests are recorded before the first edit |
| `TranscriberActionPanel` and `TranscriberSearchField` callers across Meetings, Search, Settings and chat skills | Internal, shared | Green at the build head | The shared changes stay backward compatible and all callers stay covered by both gates |
| SwiftPM package, `scripts/fork.sh` `TEST_FILTERS`, screenshot harness and `check_set.py` | Internal, tooling | Available on this Mac | Build and gates run locally, no network, no install and no push |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the operator rejects a board interpretation, a shared component change regresses another surface, or a gate or render check cannot be made green within the fix budget.
- **Procedure**: revert the packet's local commits with `git revert` in reverse order. The build lane commits code, docs and re-renders with the packet `Spec:` trailer and nothing is pushed or installed, so reverting the packet commits restores the previous UI, design-system entries, token export and screenshot references. No database migration or stored user data changes in this child, so app state is unaffected.
<!-- /ANCHOR:rollback -->
