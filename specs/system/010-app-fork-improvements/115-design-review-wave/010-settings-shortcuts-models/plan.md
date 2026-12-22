---
title: "Implementation Plan: Phase 115/010: settings, shortcuts and models"
description: "How the settings, shortcuts and models design review child lands: consume the 011 shared search highlight and count style, update the design system first, fix the settings search and every settings tab, rebuild the Shortcuts enablement and conflict flow, separate shared model uses from removal, fix About, notices and the sidebar update row, then prove it with tests, recaptures, two gates, the done-check and the Mistral review."
trigger_phrases:
  - "settings shortcuts models plan"
  - "settings search plan"
  - "shortcut conflict plan"
  - "model uses plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 115/010: settings, shortcuts and models

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice, floor 3179 tests in 290 suites |
| **Clone** | `/Users/michelkerkmeester/transcriber-recovery/lanes/design-010/src`, branch `design-010` for planning. Build lane cuts its branch from the landed 011 head |
| **Sources** | `/Users/michelkerkmeester/transcriber-recovery/builds/audit-settings` (`AUDIT.md`, 6 boards in `png/` and `project/`, `DESIGN-NOTES.md`) |

### Overview

The packet builds the six approved settings review boards and all 36 findings on top of the 011 shared design-system search highlight and A1 component folder layout. Settings search gains source groups, counts, a named header and a top hit rendered from the real setting definition, deleting the private helper. Shortcuts moves enablement and recovery into the affected rows and makes the conflict count jump to and replace the conflicted binding. Models lists every feature sharing one download and separates switching from removal. The sidebar Settings row stays on one line and its badge routes to About, where one version block opens the updater and the notices sheet pins Done. Common actions stay always visible and clickable with Command-K as the power path and Return reserved for typing. Pure rules carry the search grouping, availability and unlock reasons, shortcut conflict states, model use and removal guards, notice focus and disclosure state, and the views render those values. The design system is updated before the views, the changed Swift follows sk-code conventions with inline comments that explain the durable why, the six board rows for Search, Meetings, Shortcuts, Models, Badge and About are written into `../board-ledger.json` and set equal to the approved boards, and the packet closes on tests, re-renders, two gates, the done-check and a Mistral review.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- The 011 shared search highlight component, its theme token, the one match count style and the shared design-system tokens have landed and their names are read from the landed tree.
- The six board source files, `AUDIT.md`, `DESIGN-NOTES.md` and the current renders have been read and the planning head `bb70798c3de00e3d59e82845189a2fadf3da975f` baseline is recorded in `scratch/baseline.txt`.
- The 007 sidebar change has landed and its contract for the sidebar Settings row is read before editing that file.

### Definition of Done

- All 43 requirement rows and CC-1 to CC-17 are met, including all 6 boards and all 36 findings by source.
- The design system updates land first: tokens and `tokens.json`, `components.json` with `page` at `components/<name>/README.md`, one A1 component folder `app/design-system/components/<name>/README.md` per new or changed component with relative Swift and gallery symlinks, dedicated gallery renders for `Model uses` and `Update badge`, the changed `Notice`, `Setting control` and `Sidebar` entries, the README, the HTML catalogue and the touched `DESIGN.md` sections.
- Common actions stay always visible and clickable on all six boards and every changed surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- This child's six board rows Search, Meetings, Shortcuts, Models, Badge and About are complete in `../board-ledger.json`, set equal to the six approved boards in `builds/audit-settings`, with source and render hashes, viewports, code SHA and Pass side-by-side decisions.
- `SettingsReviewTests` and the updated existing suites pass. The fork build prints its `ok` line. Two gate runs pass with zero failures, equal counts and at least 3179 tests.
- All changed screens are re-rendered and each of the six boards has a recorded side-by-side check. The recaptured Shortcuts recording and search states, Models action panel and notices expanded state replace their gap renders. `check_set.py` passes with plain `python3`.
- The doc checkers keep their baseline, `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`, `scripts/done-check.sh` passes every automated leg with only operator Manual and VoiceOver rows open, and the Mistral reviews of component architecture, code style and comments close with no open finding.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Settings search and definitions

- `SettingsSearchIndex` and `SettingsSearchResults` in `settings-section-list.swift` gain a grouping model that returns one `SettingsSearchGroup` per source tab with its tab path, count and matching rows, plus the total count, query and Return target. The view draws the named header, source group headings from `TranscriberListSectionHeader`, the 011 shared highlight for title and detail and the shared `TranscriberMatchCount` wording.
- The top hit renders the same `TranscriberSettingDefinition` and `TranscriberSettingControl` as its tab. Missing grants come from the setting's availability snapshot, so "Allow microphone access to use Quill for voice edits." pairs with one "Review access" action. The writing model row reads the model label and opens the model destination through the existing settings route.
- `settings-definitions.swift`, `settings-options.swift` and `settings-model-availability.swift` become the one source for availability state, unlock reason and recovery action in both the settings form and search. This covers the Appearance hover-shortcut rule, the Dictation locked values and the Experimental prerequisite reason.
- `settings-window.swift` uses the same shared highlight for shortcut result titles and the shared count style for its group and total counts.

### Settings pages

- `settings-view.swift` keeps the eight stable tabs and changes section contents: the General permission and history copy, Dictation locked values and provider menu focus and App formatting placement, Meetings provider block, section jump, bleed threshold and Muted apps disclosure, Appearance wrapping icon grid and preview margins, and Experimental Vidshot start grouping and backend readiness split.
- Meetings provider disclosure is computed from the selected summary backend and current context state (`MeetingSummaryBackendOption`, the summary context switch). The notice names the provider, transcripts, notes, participant names and whether screen context is on or off, updates on change and sits above the API key field. `Configured` reflects a stored key only.
- Jump to section uses one `TranscriberActionPanel` section list built from the Meetings page headings. Choosing a section scrolls to its heading, moves focus to it and keeps the scroll position. Escape restores focus to the trigger. The threshold reads `Int(round(value * 100))` percent with one explanation. The negative app checklist becomes a `Muted apps` disclosure with its count.

### Shortcuts

- `ShortcutConflictLogic`, `ShortcutFeatureEnablementPolicy` and `ShortcutsTableLogic` return a per-row `ShortcutRowState`: availability word, optional reason, recovery action, switch state, conflict note and replacement state. The view draws the row from that state. Global rows own their switch and Review access action, and binding edit is separate from activation.
- The conflict count is a warning action that selects and focuses the first conflicted row. The selected conflicted row names the fixed competing action, offers Replace shortcut and keeps the competing action fixed. Escape during capture cancels the capture before any search clear. `matches` includes the parent area name, so the parent group is part of shortcut search.
- The Shortcuts table search result row and settings shortcut result row both use the 011 shared highlight and `TranscriberMatchCount`. The quiet Fixed availability stays in its own column.

### Models

- `ModelsListLogic` and a small `ModelsUseLogic` derive every use of an installed model file from the model library and feature settings, so the inspector's Model uses list and the category status columns read one source. The new `TranscriberModelUseList` renders each feature with its glyph and state badge, such as Quill Active, Dictation Downloaded and Cleanup Downloaded.
- A removal policy computes whether removal is allowed (no active use), the disabled reason, and the confirmation content: shared file, affected features and disk space. Change Quill model stays a separate picker. When no replacement is installed, the picker offers downloads.
- Download state comes from one progress source. The list shows one whole percent and the pane shows transferred size and progress bar. The disabled precision chip shows its unlock reason. The update notice names the installed build as the alternative ("Use Legacy for Cleanup") and whether updating activates it. Pause stays on Return.
- The model inspector and variant, language and precision controls share one field column. Destructive actions sit in their own group. Each chip chevron has its own hit target. The language `TranscriberActionPanel` opens on the checked value, fits whole rows, shows a scroll indicator and traps focus. System Language reads `System` in the row and the full resolved language on a second pane line. The Recommended badge repeats in the row when width allows and model counting follows feature availability.

### About, notices and sidebar

- `SidebarView` keeps the Settings label on one line and uses the shared `TranscriberUpdateBadge` with accessible name "View available update". The badge routes directly to About. The About tab dot stays. This builds on the 007 sidebar change.
- `AboutView` uses `TranscriberPaneHeader`, one version card with installed and available versions and a light "Open updater" action that calls the existing updater path, a compact Support card and a Local data and licenses card. Full acknowledgements stay reachable through a disclosure or sheet.
- `AboutNoticesView` pins Done with a comfortable target, shows the current section in its header, adds a `TranscriberActionPanel` jump menu and separates external Open links from inline disclosures. The fixture description lists Apache 2.0 first. Expansion wrapping and focus return are tested.

### Design system and shared components

- One shared component per pattern, no page-local copies. New components: `Model uses` (`TranscriberModelUseList`, tier 1) in `design-system/molecules/model-use-list.swift` and `Update badge` (`TranscriberUpdateBadge`, tier 1) in `design-system/atoms/update-badge.swift`. Changed entries: `Notice` gains the `warning` style, `Setting control` carries the label-column reason and inline recovery action, and `Sidebar` documents the one-line Settings row and Update badge slot.
- Tokens come from `TranscriberTheme` roles. A role the boards need that does not exist is added to the theme, exported to `app/design-system/tokens/tokens.json` through the token export test, and mapped in `app/design-system/styles/mapping.md` where the style reference requires it. No raw colour, radius, spacing, type or motion value is introduced.
- `app/design-system/components.json`, one A1 component folder page `app/design-system/components/<name>/README.md` for each new or changed component with relative symlinks with Git mode 120000 to its Swift files and dedicated gallery PNG, a dedicated gallery render for each new component, `app/design-system/README.md`, `app/design-system/design-system.html` and the touched sections of `app/design-system/DESIGN.md` are updated with each component. The 011 shared search highlight and match count entries are consumed, not recreated.

### Board ledger

The build lane writes this child's six board rows for Search, Meetings, Shortcuts, Models, Badge and About into `../board-ledger.json` under the parent CC-13 ledger contract. Each row records `child` as `010-settings-shortcuts-models`, source id `builds/audit-settings/project/<Name>.dc.html` and its SHA-256 source hash, exact viewport (940x640 for Search, Meetings, Shortcuts, Models and About and 456x126 for Badge), comparison region, fixture, state, production route, owner, test, re-rendered PNG path under `app/assets/screenshots/screens/dark/` and its SHA-256 render hash, code SHA bound to the rendered code, Pass side-by-side decision and fixes. The six rows are set equal to the six approved boards, preserve the other children's rows, and are verified by done-check leg 9.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

- **Setup.** Read the landed 011 shared search highlight, token, match count and design-system contract, confirm the 007 sidebar contract, capture the base sha and baseline counts in `scratch/baseline.txt`, and read the six boards and `AUDIT.md`.
- **Implementation.** Run the ordered tasks in `tasks.md`: design-system tokens and components first, then settings search and pages, Shortcuts, Models, About and sidebar, tests, recaptures and docs.
- **Verification.** Run the focused suites, the build, two gate runs, the render set with `check_set.py`, the doc checkers, the recorded side-by-side board check, the six board rows in `../board-ledger.json`, the common actions check, the done-check, strict validation and the three Mistral reviews.

`tasks.md` owns the ordered task lines, their verify clauses and the verification checklist.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Layer | Scope | Evidence |
|-------|-------|----------|
| New pure rules | Search groups and counts, top hit definition, shortcut row state and conflict, shortcut search parent group and no-results, shared uses, removal guard and confirmation, progress state, field column, language menu focus limits, System Language, Recommended availability, sidebar badge route, About version state, notices focus and jump | `SettingsReviewTests` in `settings-review-tests.swift` |
| Updated existing suites | Settings section list, Settings window tabs and search, Shortcut table, Models list layout and chip suites, About acknowledgements and notices view, DesignSystemManifestTests, DesignTokenExportTests, DesignSystemConventionTests | Focused runs then the full gate |
| Common actions | Search, Meetings, Shortcuts, Models, Badge and About boards and changed views keep common actions visible and clickable, Command-K as the power path and Return reserved for typing | `SettingsReviewTests.commonActionsStayVisibleAndClickable` and done-check leg 10 |
| Renders | Changed settings screens and all six boards, plus recaptured Shortcuts recording and search states, Models action panel and notices expanded state | Full render log, `check_set.py` with plain `python3` and `scratch/board-check.md` |
| Board ledger | Six approved board rows for Search, Meetings, Shortcuts, Models, Badge and About with source and render hashes, viewports, render paths, code SHA, Pass decisions and fixes | `../board-ledger.json` and done-check leg 9 |
| Build and gates | `scripts/fork.sh build`, two gate runs at or above 3179 tests with zero failures and equal counts | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log` |
| Packet closure | `scripts/done-check.sh` every automated leg, `validate.sh --strict --no-recursive`, Mistral reviews | `scratch/done-check.log`, validator output and review notes |

No tests were run for this planning packet. The build lane records the measured baseline at its own head and keeps the 3179 floor.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Impact if Blocked |
|------------|------|-------------------|
| `011-component-library-and-search-highlight` | Internal, lands first | Shared search highlight component, theme token, match count style and shared tokens are missing. Settings search and Shortcuts cannot adopt them and the build waits |
| `007-sidebar-empty-and-experimental` | Internal, lands before 010 | Sidebar Settings row contract and any sidebar changes must be read first so the U1 work builds on it |
| Existing settings definitions and availability model | Internal | Search top hit and availability reasons reuse it, otherwise search and form can drift |
| Existing shortcut conflict and policy logic | Internal | Enablement and conflict rows build on it |
| Model library state and feature availability | Internal | Shared uses, removal guard and model count derive from it |
| Existing updater path and About acknowledgements | Internal | About version card and notices changes call them, not a new updater |
| Board sources in `/Users/michelkerkmeester/transcriber-recovery/builds/audit-settings` | External reference | Visual truth for the six boards and findings |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed, installed, released or migrated. The work lives on the local build branch cut from the landed 011 head. Dropping that branch undoes everything. A landed copy reverts with `git revert` of the packet commits. The changes are view, copy, pure-logic and design-system updates with no database, config migration or stored-preference change, so reverting leaves settings, shortcuts and model files intact. The only stored behaviour touched is the existing update, shortcut and model paths through their current controllers, which stay behind their existing tests plus the new `SettingsReviewTests`.
<!-- /ANCHOR:rollback -->
