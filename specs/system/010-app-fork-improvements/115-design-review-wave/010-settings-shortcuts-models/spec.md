---
title: "Feature Specification: Phase 115/010: settings, shortcuts and models"
description: "The approved settings review boards and all 36 findings built: one shared settings search with real definitions and source counts, the meeting summary provider disclosure, progressive settings fixes, one shared shortcut enablement and conflict flow, shared model uses and guarded removal, the one-line sidebar Settings row with update badge, the About version block and notices sheet, and adoption of the shared design-system search highlight."
trigger_phrases:
  - "settings shortcuts models design review"
  - "settings search source counts"
  - "summary provider disclosure"
  - "shortcut conflict replacement"
  - "shared model uses"
  - "about updater version block"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 115/010: settings, shortcuts and models

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all 60 design review boards on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design-010` planning clone, the build lane cuts its branch from the landed 011 head |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements/115-design-review-wave |
| **Phase** | 115/010 of the design review wave |
| **Predecessor** | 009-chat-window by number, with 010 building in parallel from the 011 foundation commit |
| **Successor** | None |
| **Design** | `builds/audit-settings` at `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings`: `AUDIT.md`, six boards in `png/` and `project/`, and `DESIGN-NOTES.md` |
| **Handoff Criteria** | 011 lands the shared design-system search highlight, its theme token, the one match count style and the A1 component folder layout first. This packet consumes them, builds the six approved boards and all 36 findings, updates the design system and docs with A1 folder README pages, keeps common actions always visible and clickable with Command-K as the power path and Return reserved for typing, passes the build and two gates at or above 3179 tests, re-renders its screens with a recorded side-by-side check against each board, writes its six board rows Search, Meetings, Shortcuts, Models, Badge and About into `../board-ledger.json` set equal to the six approved boards, passes `scripts/done-check.sh` on every automated leg and prints `RESULT: PASSED` under `validate.sh --strict --no-recursive` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The settings review of 2026-12-19 read 38 dark renders and recorded 6 High, 23 Medium and 7 Low findings across Settings, Shortcuts, Models, About, notices and the sidebar. The six approved boards show settings search restoring a real definition and model destination, the Meetings summary provider disclosure above credentials, Shortcuts enablement and conflict repair in the affected rows, shared model uses separated from removal, the sidebar Settings row kept on one line, and About opening the updater from its version block. The app still wraps Settings beside Update, hides which features share a model download, leaves shortcut state and recovery at the end of 67 rows, keeps summary data transfer as small helper text under a provider control, and tints settings search matches through private helpers that differ from the rest of the app. Settings search also leaves the selected tab and a tiny total as its only context, and shortcut search does not carry parent group or On or Off state.

### Purpose

Build the approved settings, shortcuts, models, sidebar and About boards as one Level 2 child of the design review wave, turn every High, Medium and Low finding into a requirement, and adopt the one shared design-system search highlight and match count style from 011 in settings search and Shortcuts. Keep every rule a pure tested value where it can be, update the design system and docs the change touches, re-render the changed screens against the approved boards and close on two green gates, the done-check and a Mistral review of component architecture, code style and comments.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at the planning head `bb70798c3de00e3d59e82845189a2fadf3da975f` in the `design-010` clone:

```text
$ rg -n 'SearchExcerptHighlight|MuesliMatchCount' app/muesli-native/sources/muesli-native-app/settings-section-list.swift app/muesli-native/sources/muesli-native-app/settings-window.swift app/muesli-native/sources/muesli-native-app/shortcuts-table-layout.swift app/muesli-native/sources/muesli-native-app/shortcuts-view.swift
app/muesli-native/sources/muesli-native-app/settings-window.swift:458:                    Text(SearchExcerptHighlight.attributed(entry.title, terms: SearchExcerptHighlight.terms(in: query)))
app/muesli-native/sources/muesli-native-app/settings-section-list.swift:379:    private var terms: [String] { SearchExcerptHighlight.terms(in: query) }
app/muesli-native/sources/muesli-native-app/settings-section-list.swift:446:        SearchExcerptHighlight.attributed(text, terms: terms)

$ rg -o '^- \*\*(High|Medium|Low)' /Users/michelkerkmeester/muesli-recovery/builds/audit-settings/AUDIT.md | sort | uniq -c
   6 - **High
   7 - **Low
  23 - **Medium

$ python3 -I -c "import json; d=json.load(open('/Users/michelkerkmeester/muesli-recovery/builds/audit-settings/project/canvas.json')); print('boards', len(d['boards'])); [print(k, v['w'], v['h']) for k,v in d['boards'].items()]"
boards 6
Search.dc.html 940 640
Meetings.dc.html 940 640
Shortcuts.dc.html 940 640
Models.dc.html 940 640
Badge.dc.html 456 126
About.dc.html 940 640

$ git rev-parse HEAD
bb70798c3de00e3d59e82845189a2fadf3da975f

$ ls app/assets/screenshots/screens/dark/*.png | wc -l
     186
```

The parent ledger at base `929d6237` also names `settings-section-list.swift:417, 421, 445` and `shortcuts-table-layout.swift:176, 413`. This child owns those settings and Shortcuts call sites. The shared highlight helper currently lives in `global-search-panel.swift`, and 011 moves one shared component, theme token and match count style into the design system. The last full gate recorded in the repository passed 3179 tests in 290 suites at `2a15bfa9`. This planning packet changed no app source.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The six approved boards in `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings`, at their exact sizes and copy: Search 940x640, Meetings 940x640, Shortcuts 940x640, Models 940x640, Sidebar Badge 456x126 and About 940x640.
- All 36 findings in `AUDIT.md`: every High and Medium finding as a requirement, mocked or not, and every Low finding as a requirement.
- Settings search: adopt the 011 shared search highlight component, theme token, case and diacritic rules and match count style in `settings-section-list.swift` and `settings-window.swift`, delete the private `SearchExcerptHighlight` helper use in settings search, show a named header with query, total and source counts, group results by source with counts, render the top hit from the same setting definition as its tab with the actual missing grant and recovery action, show the readable model value and destination, and carry shortcut scope, state, key cap and parent group into shortcut results with a tested no-results message.
- Settings tabs: General permission and history fixes, Dictation locked value and provider menu and App formatting fixes, Meetings summary provider disclosure and jump menu and bleed threshold and Muted apps disclosure, Appearance wrapping icon grid and one availability rule and compact preview margins, Experimental Vidshot start grouping and backend readiness and Quill prerequisite and Cotypist gating check.
- Shortcuts: global row enablement and Review access recovery, binding edit separated from activation, amber conflict count jumping to and focusing the conflicted row, named competing fixed action and replacement from the selected row, Chat keeps Command-J, capture and search renders recaptured, Escape cancels capture before clearing search, quiet Fixed column, shared highlight and match count in shortcut search.
- Models: shared uses list for every feature sharing one download, per-category status kept, switching separated from removal, removal guarded and confirmed with shared file, affected features and disk space, downloads offered when no replacement is installed, single progress with transferred size and precision unlock reason, update notice names the installed build and activation effect, one field column and separate destructive group, action panel recapture and Escape back to Whisper, distinct chip targets with pane equivalents, language menu focus and scroll contract at both scroll limits, System Language row and full resolved language in the pane, Recommended badge in the row and count follows feature availability.
- About and sidebar: one-line sidebar Settings row beside the Update badge, badge as direct route to About with accessible name "View available update", About tab update dot, About pane header and single version block whose "Open updater" invokes the existing updater directly, compact support and license groups, full credits through a disclosure or sheet, notices sheet pinned Done with current section header and jump menu and distinct external links, corrected Apache 2.0 fixture and expanded license capture with focus return.
- Design system updates: theme roles and `app/design-system/tokens/tokens.json` export for any new role, new `Model uses` and `Update badge` components, changed `Notice`, `Setting control` and `Sidebar` entries, `components.json` with manifest `page` set to `components/<name>/README.md`, one A1 component folder `app/design-system/components/<name>/README.md` per new or changed component with relative symlinks with Git mode 120000 to its Swift files and dedicated gallery PNG, a dedicated gallery render for each new component, `app/design-system/README.md`, `app/design-system/muesli-design-system.html` and the sections of `app/design-system/DESIGN.md` this child touches.
- Common actions: common actions stay always visible and clickable on the six boards and every changed surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- Board ledger: the six approved board rows for Search, Meetings, Shortcuts, Models, Badge and About written into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved boards in `builds/audit-settings` and preserving the other children's rows.
- Tests: a new `SettingsReviewTests` suite in `app/muesli-native/tests/muesli-tests/settings-review-tests.swift`, updated existing settings, shortcuts, models and About suites, registration in `scripts/fork.sh` `TEST_FILTERS`, re-taken renders with a recorded side-by-side check against each of the six boards, build, two gate runs, `scripts/done-check.sh` and the Mistral review at the end of `tasks.md`.
- Docs the change touches: feature catalog, manual testing playbook, changelog `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, source READMEs and the design-system docs, with anchor and scenario checkers at baseline.

### Out of Scope

- Creating the 011 shared search highlight component, theme token, match count style, chart roles or other shared tokens. 011 owns those and lands first.
- Editing another child folder or the parent map. This lane writes only `010-settings-shortcuts-models`.
- The sidebar's other empty states, overlay and rail work owned by 007 beyond keeping its landed sidebar contract, and the meetings, chat, library, global search, floating and component library surfaces owned by 001 to 009 and 011.
- Native menus or dropdowns of any kind. Every picker, menu and jump list goes through `MuesliActionPanel`, `MuesliPopUpButton` or the existing shared panel presenter.
- Light mode or any appearance other than Dark, any cloud, account, sharing or sync behaviour, and any change to the iCloud feature itself. The sync row change is label copy only.
- Installing, pushing, tagging or releasing anything. Work stays local on the planning clone and the build branch.
- Real names, email addresses or private meeting content in tracked files. Fixtures stay invented.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/settings-section-list.swift` | Modify | Grouped settings search model, named header and source counts, top hit from the setting definition, delete private highlight helper, use 011 shared highlight and match count |
| `app/muesli-native/sources/muesli-native-app/settings-window.swift` | Modify | Search header and Return and Clear hints, shortcut result rows with scope, state, key cap and parent group, shared highlight and count style |
| `app/muesli-native/sources/muesli-native-app/settings-view.swift` | Modify | General, Dictation, Meetings, Appearance and Experimental settings fixes, provider disclosure, section jump, percent threshold, Muted apps, wrapping icon grid, locked value reasons, Add app placement |
| `app/muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift`, `muesli-settings-options.swift`, `settings-model-availability.swift` | Modify | One availability and unlock reason rule for form and search, recovery action metadata, shared definition rendering, model destination |
| `app/muesli-native/sources/muesli-native-app/shortcuts-table-layout.swift`, `shortcuts-view.swift`, `shortcut-feature-enablement-policy.swift` | Modify | Row enablement and access recovery, conflict jump and replacement, quiet Fixed column, search highlight and count, Escape order |
| `app/muesli-native/sources/muesli-native-app/models-view.swift`, `models-list-layout.swift` | Modify | Shared uses, guarded removal, progress and transferred size, precision unlock reason, update notice copy, field column and destructive group, chip targets, language menu focus and scroll, System Language row and pane, Recommended row badge, availability count |
| `app/muesli-native/sources/muesli-native-app/about-view.swift`, `about-acknowledgements.swift` | Modify | Pane header, single version block with Open updater, compact support and licenses, notices sheet pinned Done, section header and jump menu, external link distinction, Apache 2.0 fixture description |
| `app/muesli-native/sources/muesli-native-app/sidebar-view.swift` | Modify | One-line Settings row with compact Update badge, badge direct route to About and accessible name "View available update" |
| `app/muesli-native/sources/muesli-native-app/design-system/` | Modify/Create | New `muesli-model-use-list.swift` and `muesli-update-badge.swift`, changed `muesli-notice.swift`, `muesli-setting-control.swift` and sidebar entry, theme roles |
| `app/design-system/tokens/tokens.json`, `components.json`, `components/<name>/README.md`, `README.md`, `muesli-design-system.html`, `DESIGN.md`, `app/assets/screenshots/components/dark/`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html` | Modify/Create | Token export, manifest entries with `page` at `components/<name>/README.md` and extensionless `gallery`, five-heading README pages in A1 component folders with relative Swift and gallery symlinks, dedicated gallery renders for Model uses and Update badge, README and HTML entries, DESIGN.md sections for settings, shortcuts, models, About and the sidebar |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify/Create | Add this child's six board rows Search, Meetings, Shortcuts, Models, Badge and About, set equal to the six approved boards in `builds/audit-settings` and preserving the other children's rows |
| `app/muesli-native/tests/muesli-tests/settings-review-tests.swift` and existing settings, shortcuts, models and About test files | Create/Modify | New `SettingsReviewTests` suite and updated existing suites, including highlight, conflict, shared uses, notices and accessibility coverage |
| `scripts/fork.sh` | Modify | Register `SettingsReviewTests` in `TEST_FILTERS` |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, source READMEs | Modify | Aligned docs, scenarios, anchors and changelog |
| `app/assets/screenshots/screens/dark/`, `index.md`, `contact-sheet.html` | Modify/Create | Re-rendered screens and recaptured Shortcut, Models and notices states |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

The six approved boards each contribute one requirement. Every finding in `AUDIT.md` contributes exactly one requirement row, 6 High, 23 Medium and 7 Low at source. The parent cross-cutting rules this child must honour follow them.

### Approved board requirements (6 mockup)

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R1 | The Search board at 940x640 matches its approved design: the 170x28 search field in the toolbar with clear glyph and focus outline, the 56 point header row reading the result count for the query with "Open Rewrite selected text" plus return key cap and "Clear" plus esc key cap on the right, source group headings "Experimental / Quill · 4", "Models · 1" and "Shortcuts / Quill and Computer Use · 2", the top hit expanded as its real setting definition with its controls, and the 24 point page insets | Mockup board 1 Search | P0 |
| R2 | The Meetings board at 940x640 matches its approved design: "Meeting summaries" pane header with "Jump to section" button, 254 point Summary provider pop-up, amber shield notice card with title and detail, Meeting context row with switch and state, provider section label, masked API key field with green "Configured" state, 254 point Model pop-up, 232 point Custom model ID and Workspace ID fields with descriptions, Advanced disclosure, and "Default model for new chats" with value "Same as meeting summaries" | Mockup board 2 Meetings | P0 |
| R3 | The Shortcuts board at 940x640 matches its approved design: toolbar search pill, "Search shortcuts…" row with amber "1 conflict" jump button, 306/116/148/1fr grid columns, group headings Recording, Dictation and Quill and Computer Use, selected Record a Vidshot row with amber inset edge and conflict note, inline Review access and switches in the global rows, quiet Fixed availability, and the "67 shortcuts" footer with "Replace Vidshot shortcut" return key cap and "Actions ⌘K" | Mockup board 3 Shortcuts | P0 |
| R4 | The Models board at 940x640 matches its approved design: "Search models…" row with 136 point All categories pop-up, 578 point list column with 100 point status column and Cleanup and Quill headings, "27 models · 9 downloaded" footer with "Change Quill model" and "Actions ⌘K", and the right inspector with 36 point glyph tile, shared download line, uses card, full-width "Change Quill model" pop-up and guarded Remove from this Mac block | Mockup board 4 Models | P0 |
| R5 | The Sidebar Badge board at 456x126 implements the Proposed 196x54 footer: gear glyph, "Settings" on one line and the light "Update" capsule without a glyph, replacing the Current wrap | Mockup board 5 Sidebar Badge | P0 |
| R6 | The About board at 940x640 matches its approved design: "About Skilled Transcriber" pane header, one version card with download tile, "Version 9.9.9 is available", "Installed on this Mac · v0.2.0" and light "Open updater" button, compact Support card with Support development Coffee and Source code external buttons, Report a problem Open report and Automatic issue reporting prompts switch, and Local data and licenses card with App data Open data folder, App licenses "Apache 2.0 · Upstream Muesli MIT", Third-party notices "Libraries and fonts", Model terms and Acknowledgements | Mockup board 6 About | P0 |

### General settings findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R7 | At the 1175x800 zoom-capped window, keyboard scrolling reaches the restart action, the two point focus ring remains and arrow navigation wraps as today | Low G1 | P1 |
| R8 | The General permission list explains beside each action label which actions need microphone access, shows the missing grant among the green statuses and keeps Restart separate from the microphone prompt so a first-time user knows which to try first | Medium G2 | P1 |
| R9 | Each destructive history or storage clear names its scope and what survives the clear, its confirmation names the chosen history, and refresh stays beside the storage total. Exact surviving history and files are confirmed with the operator before destructive copy is final | Medium G3 | P1 |
| R10 | The sync row leads with the data type, reading "Sync text with iPhone or iPad", so the device and content scope stay on one scanning line | Low G4 | P1 |

### Settings search findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R11 | Settings search shows a named header with the query and total count, one source group heading with its tab path and count for every matching group, the Return target and the Clear hint, and leaves unused space quiet instead of showing an unrelated tab as the only context | Medium S1 | P1 |
| R12 | Settings search renders the first hit from the same setting definition as its tab, reports the actual missing grant beside its recovery control ("Allow microphone access to use Quill for voice edits." with one "Review access" action) and exposes the readable model value and destination ("Gemma 4 E2B" with "View local models") instead of a dim repository identifier or a three-permission trailing block | High S2 | P0 |
| R13 | Shortcut search results carry scope, On or Off availability, key cap and parent group, matching includes the parent group name so "Hold for a computer use command" is found by "quill", and the documented no-results state has a tested clear action | Medium S3 | P1 |

### Dictation settings findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R14 | Locked Dictation values stay legible and state their unlock reason in place: the model row shows where to change the model and the hands-free preview names the requirement that unlocks it. The exact model and permission checks are confirmed with the operator | Medium D1 | P1 |
| R15 | The Dictation provider menu keeps its MuesliActionPanel alignment and check mark, returns focus to Provider on Escape and announces the dependent model change when a provider is selected | Low D2 | P1 |
| R16 | App formatting puts Add app at the trailing edge with one explanation of punctuation and browser scope, Screen OCR stops repeating the App context prerequisite on the opposite edge, and an unavailable control carries one reason beside it | Medium D3 | P1 |

### Meetings settings findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R17 | Meeting summaries puts the summary provider, a data destination notice naming the provider and the data that may leave this Mac (transcripts, notes and participant names), and the Meeting context state together above provider credentials. The notice and context state update live when the provider or context changes, and Configured means only that a key is stored | High M1 | P0 |
| R18 | The Meetings settings page adds one Jump to section trigger that opens a MuesliActionPanel section list, accepts keyboard navigation, moves focus to the chosen heading, keeps scroll position and restores focus to the trigger on Escape | Medium M2 | P1 |
| R19 | The mic bleed threshold reads as a percent (0.6 as 60%) with one explanation that higher values require a closer match before dropping a line, nested under the filter it affects | Medium M3 | P1 |
| R20 | The negative app checklist becomes a Muted apps disclosure with its count and positive selection wording, and calendar selection below Fixture account is checked separately by the operator | Medium M4 | P1 |

### Appearance settings findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R21 | The Appearance icon strip becomes a wrapping grid whose options never cut through the next option at the right edge, with visible focus and accessible icon names | Medium A1 | P1 |
| R22 | Show keyboard shortcut on hover takes its availability from one shared rule and shows the same state and reason in the form and in settings search, with Keep visible off in both | Medium A2 | P1 |
| R23 | The Appearance preview illustrations stay, with empty vertical margins reduced so the menu bar choices sit higher on the page | Low A3 | P1 |

### Experimental settings findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R24 | In Experimental, Start Vidshot groups its control with its enablement state and discloses the modifier only after setup | Medium E1 | P1 |
| R25 | The Experimental planner separates current backend readiness from alternative setup and places the alternative setup under backend selection | Medium E2 | P1 |
| R26 | The Quill prerequisite reason moves into the label column instead of a squeezed trailing block below Review access, and Cotypist feature gating is verified before its Models navigation is added | Medium E3 | P1 |

### Shortcuts findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R27 | Shortcut enablement switches and the Review access recovery action sit in the corresponding global rows, availability reads in words (Mic access needed, Off, On, Fixed), editing a binding is distinct from activating it, and Return or Review access never offers recording while access blocks use. Review access opens the missing permission and returns focus to that row | High K1 | P0 |
| R28 | The conflict count is an amber warning action that jumps to and focuses the conflicted row. The selected row names the competing fixed action ("⌘J is fixed for “Ask about meetings” in Chat."), offers Replace shortcut from that row, keeps Chat's Command-J, and leaves Vidshot unavailable until the conflict clears | High K2 | P0 |
| R29 | The Shortcuts capture renders cover held Control and Option with cancel guidance and a "meeting" search with filtered count and focus, the two byte-identical renders are replaced, and Escape cancels capture before it clears search | Medium K3 | P1 |
| R30 | Fixed availability reads quietly and aligns in its own availability column, separate from variable-width key caps and no louder than group labels need | Low K4 | P1 |

### About, update and notices findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R31 | The sidebar Settings row stays on one line beside the Update badge, the badge drops its glyph first and is the direct route to About with the accessible name "View available update", the About tab dot stays, and the About version block shows installed and available versions together with an "Open updater" action that invokes the existing updater directly | High U1 | P0 |
| R32 | About uses a pane header, groups support compactly and keeps licenses and notices reachable near the top, with complete credits available through a disclosure or sheet | Medium U2 | P1 |
| R33 | The notices sheet pins Done with a comfortable target, names the current section in its header, adds a MuesliActionPanel jump menu and distinguishes external Open links from inline disclosures | Medium U3 | P1 |
| R34 | The notices fixture description is corrected so the first visible license reads Apache 2.0, the expanded license entry is captured, and expansion wrapping and focus return are verified | Medium U4 | P1 |

### Models findings

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R35 | Every model surfaces all features sharing one download (for Gemma 4 E2B: Quill Active, Dictation Downloaded, Cleanup Downloaded), keeps the per-category status column, separates switching an active use (Change Quill model) from removal, disables Delete download while an active use remains with its reason, and confirms the shared file, affected features and disk space before deletion. With no replacement installed the picker offers downloads | High P1 | P0 |
| R36 | A model download shows progress once in the list and once in the pane with transferred size, the disabled precision chip names when it unlocks, list percent and Pause on Return stay, and pause, resume and retry are tested with the same variant selected | Medium P2 | P1 |
| R37 | The model update notice names the installed build as the alternative ("Use Legacy for Cleanup") and says whether updating activates it, with Update kept on Return | Medium P3 | P1 |
| R38 | Model variant, language and precision fields share one field column and destructive actions sit in a separate group, and the Models action panel is recaptured with Command-K and Escape back to Whisper verified | Medium P4 | P1 |
| R39 | Each model chip chevron has its own distinct target instead of adjoining chevrons reading as one control, and the pane carries the equivalent controls | Low P5 | P1 |
| R40 | The language MuesliActionPanel opens focused on its checked value, fits whole rows, indicates scrolling and keeps focus inside the panel until selection or Escape, with keyboard and viewport tests at both scroll limits | Medium P6 | P1 |
| R41 | System Language shows "System" in the row and the full resolved language on a second pane line, keeping the built-in status and saved speech explanation | Medium P7 | P1 |
| R42 | The Recommended badge is repeated in the row when width permits, and the model count follows feature availability, reading 27 models in the Quill board and 30 with the three Cotypist entries | Low P8 | P1 |

### Board ledger requirement

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R43 | The six approved board rows for Search, Meetings, Shortcuts, Models, Badge and About are written into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved boards in `builds/audit-settings` and preserving the other children's rows. Each row records `child` as `010-settings-shortcuts-models`, board name, unique source id and source hash from `builds/audit-settings/project/<Name>.dc.html`, exact viewport (940x640 for Search, Meetings, Shortcuts, Models and About and 456x126 for Badge), proposed region, fixture, state, production route, owner, test, actual render path and render hash, code SHA, side-by-side decision and fixes. A collage, screenshot viewer, repeated render or deferred board cannot close this child | Parent CC-13, parent section 5.4 item 7 | P0 |

### Cross-cutting requirements copied from parent 115 section 5

| ID | Requirement |
|----|-------------|
| CC-1 | The one design-system search highlight exists from 011 as a shared component plus a theme token with one colour, weight and background treatment, explicit case and diacritic rules and one match count style, pinned by a test |
| CC-2 | This child uses the 011 component in settings search and Shortcuts and deletes its private tinting. No private `highlighted`, `highlightTerms`, `snippetText` or `subtitleHighlights` implementation remains in its files, and the `SearchExcerptHighlight` helper use at the listed settings call sites is gone |
| CC-3 | Match counts use the one MuesliMatchCount style from 011. Counts distinguish occurrences from records, keep a fixed trailing column where the board shows one, and count each visible item once |
| CC-4 | The shared highlight applies to title, subtitle, excerpt, note and answer text with the same foreground and background treatment. Selection plate, citation highlight and playback line tint stay separate states and never imitate a search match |
| CC-5 | Every dropdown, picker or menu goes through the app's MuesliActionPanel. Never a native NSMenu, NSPopUpButton, SwiftUI Menu, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` where a panel belongs |
| CC-6 | Design-system tokens only, no raw colour, radius, spacing, type or motion literal. `DesignSystemConventionTests` and its ratchet in `design-system-baseline.tsv` enforce it. A new value is a theme role or component token with its manifest and `tokens.json` export |
| CC-7 | Dark only. Everything stays on this Mac. No cloud, account, sharing or sync flow |
| CC-8 | No real names, email addresses or private meeting content in tracked files. Use invented fixtures like the renders |
| CC-9 | No em dashes and no semicolons in prose, docs, notes and copy |
| CC-10 | Code comments explain the durable why only and never name packet, task, requirement or acceptance ids |
| CC-11 | Keep the app's existing accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour. Any motion honours `accessibilityReduceMotion` |
| CC-12 | Update the design-system manifest and README entry, feature catalog, manual testing playbook, changelog and architecture docs the change touches, and keep the anchor and scenario checkers at baseline |
| CC-13 | Board ledger: the machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` pins the approved source set for the wave. Each of this child's six board rows for Search, Meetings, Shortcuts, Models, Badge and About records its unique source id and source hash, exact viewport, proposed region for comparisons, fixture and state, production route, owner, test, actual render and render hash, code SHA, side-by-side decision and fixes. The six rows are set equal to the six approved boards in `builds/audit-settings`, preserve the other children's rows and keep the 36 findings mapped to their requirements in the fixes list. The child closes only on two passing child gate runs, its automated done-checks and complete ledger rows. A collage, screenshot viewer, repeated render or deferred board cannot close it |
| CC-14 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing |
| CC-15 | Design system first: update tokens in `app/design-system/tokens`, `components.json`, one A1 component folder page `app/design-system/components/<name>/README.md` per new or changed component, the README and HTML catalogue `muesli-design-system.html`, and update the sections of `app/design-system/DESIGN.md` this child touches. Components follow atom, molecule and organism tiers with one shared component per pattern and no page-local copies. New shared components are Model uses and Update badge. Changed entries are Notice, Setting control and Sidebar. Tasks end with a Mistral review of component architecture, code style and comments, and the checklist has a row for each of the three |
| CC-16 | Acceptance includes re-rendering the changed screens with a recorded side-by-side check against each approved board, writing the six board rows into `../board-ledger.json`, two gate runs passing with equal counts at or above the baseline in this spec, the done-check passing every automated leg, strict validation printing `RESULT: PASSED` and source coverage of all six boards and all 36 findings |
| CC-17 | 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes). 011 lands the shared design-system search highlight, match count, chart roles, new tokens and the A1 component folder layout. This child builds in parallel from that commit and consumes the 011 names without duplicating them |

### Search highlight call sites owned by this child

The parent ledger at base `929d6237` lists these settings and Shortcuts call sites as owned by 010. They use the 011 shared component and delete the private implementation.

| Call site | Today | Required change |
|-----------|-------|-----------------|
| `app/muesli-native/sources/muesli-native-app/settings-section-list.swift:379, 417, 421, 445, 446` | `SettingsSearchResults` keeps a private `terms` value and `highlighted` helper over `SearchExcerptHighlight.terms` and `.attributed` for row title and detail | Delete the private helper and tinting and use the 011 shared highlight component, theme token and term rules for title and detail |
| `app/muesli-native/sources/muesli-native-app/settings-window.swift:458` | The shortcut result row calls `SearchExcerptHighlight.attributed` for its title | Use the 011 shared highlight component for the matching title and the shared match count style for group and result counts |
| `app/muesli-native/sources/muesli-native-app/shortcuts-table-layout.swift:176, 413` | Shortcuts search filters rows and counts without tinting matches | Apply the shared highlight to matching shortcut row text and use MuesliMatchCount for the filtered count and shortcut search results |

The test surfaces that move with 011 are `app/muesli-native/tests/muesli-tests/search-excerpt-highlight-tests.swift`, `app/muesli-native/tests/muesli-tests/muesli-search-bar-tests.swift` and the highlight assertions in `dictionary-list-layout-tests.swift`. This child does not edit them and adds its own adoption assertions in `SettingsReviewTests`.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- All six approved boards are built at their exact sizes and copy and pass a recorded side-by-side check against their source PNG, with re-rendered app screens at the approved sizes.
- All 43 requirement rows and CC-1 to CC-17 are satisfied, covering the 6 boards and all 36 findings by source: 6 mockup, 6 High, 23 Medium and 7 Low.
- Common actions stay always visible and clickable on all six boards and every changed surface, Command-K remains the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- This child's six board rows Search, Meetings, Shortcuts, Models, Badge and About are complete in `../board-ledger.json` and set equal to the six approved boards in `builds/audit-settings`, with source and render hashes, viewports, code SHA and Pass side-by-side decisions.
- Settings search and Shortcuts use the 011 shared search highlight component, theme token and match count style, and no private settings or shortcut tinting remains.
- The design system has the new and changed components registered with one A1 component folder page `components/<name>/README.md` each, relative Swift and gallery symlinks, dedicated gallery renders for Model uses and Update badge, README, HTML and updated DESIGN.md sections, and tokens are exported to `tokens.json` with no raw value added.
- `SettingsReviewTests` and the updated existing suites pass. The fork build prints its `ok` line, two gate runs pass with zero failures, equal counts and at least 3179 tests, the re-taken render set passes `check_set.py` with plain `python3`, the doc checkers stay at baseline, the packet validates under `--strict --no-recursive` with `RESULT: PASSED`, and `scripts/done-check.sh` passes every automated leg with only operator Manual and VoiceOver rows open.
- The Mistral reviews of component architecture, code style and comments close with no open finding.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| 011's shared search highlight component, theme token or match count API names are unknown until 011 lands | Read the landed 011 packet and design-system files first, record the exact names in `scratch/baseline.txt` and consume them. Record any missing shared token as a requirement for 011, never a private raw value |
| 007 also changes the sidebar Settings row under audit-experimental S1 | 007 builds in parallel from the foundation commit. Read its landed sidebar change through the integrator, keep its contract and complete the audit-settings U1 items on top: badge route to About, accessible name "View available update", About version block |
| The boards are static and cannot prove event handling, confirmation or persistence | The pure logic and view tests in `SettingsReviewTests` cover state changes, Escape order, focus, removal guards and counts. Manual and VoiceOver rows stay open for the operator in `scratch/manual.md` |
| Three findings have no mockup: G3 history copy, P6 language menu viewport states and D1 hands-free unlock checks | Default copy and behaviour follow the audit wording, are marked default pending operator in section 8, and the keyboard and viewport tests for P6 cover both scroll limits |
| Several settings pages are long and crosscut by other children's shared files | Keep edits inside the files named in section 3 and read the landed files before editing. Any shared-file change preserves its existing contract |
| A new raw value can raise the convention ratchet | Use theme roles or add a role with its manifest and token export. Rerun `DesignSystemConventionTests` and `DesignTokenExportTests` before the gates |
| Gate counts or doc checker counts can drift from this planning head | The build lane records the measured baseline in `scratch/baseline.txt` at its head and never lowers the 3179 test floor. The done-check asserts the recorded baseline values and the doc checkers are re-pointed in the same build |

**Dependencies**

- `011-component-library-and-search-highlight` lands first with the shared search highlight component, theme token, match count style and shared tokens.
- `007-sidebar-empty-and-experimental` lands earlier and touches the sidebar Settings row.
- Existing settings definitions and availability model in `muesli-settings-definitions.swift` and `settings-model-availability.swift`, the shortcut conflict and policy logic, the model library state and the existing updater path in the About and controller code.
- Sources at `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings` remain the approved visual truth.
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The six approved boards in `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings/png/` and their `project/*.dc.html` files are the visual source of truth, with `AUDIT.md` and `DESIGN-NOTES.md` guiding the findings each board shows. Board sizes are 940x640 for Search, Meetings, Shortcuts, Models and About, and 456x126 for the Sidebar Badge comparison. Copy, column widths, control widths, row heights, radii, tones and icon choices come from the boards and translate to existing MuesliTheme roles and `rem` steps. Board sources name these reusable parts: `MuesliToolbarTabs`, `MuesliSearchField`, `MuesliCard`, `MuesliSettingControl`, `MuesliKeyCap`, `MuesliPaneHeader`, `MuesliNotice`, `MuesliSwitchStyle`, `MuesliFieldStyle`, `MuesliActionPanel`, `MuesliEditableTable`, `MuesliListRow`, `MuesliActionBar`, `MuesliListScreen`, `MuesliSidePanel`, `MuesliBadge` and `MuesliPopUpButton`. New shared pieces are `Model uses` and `Update badge`. No native menus are used anywhere. The one shared search highlight and match count come from 011 and replace every private settings and Shortcuts tint.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken in this non-interactive planning run, pending the operator:

1. Status starts `Planned: child planned in the design wave on 2026-12-19, build not started`.
2. All 36 findings become requirements, including the three with no mockup (G3, P6, D1), because the audit wording is specific enough to plan a default and each carries its own verification.
3. G3 destructive copy default: name the chosen history in each clear action and its confirmation, keep refresh beside the storage total, and confirm the exact surviving files with the operator before the build locks the copy.
4. D1 default: show the locked value in primary text with the model change route and the permission or model requirement beside it, pending the operator's confirmation of the exact checks.
5. P6 default: focus starts on the checked language, whole rows fit, a scroll indicator appears, and focus remains inside `MuesliActionPanel` until selection or Escape. Tests cover the top and bottom scroll limits.
6. P8 default: model count is computed from feature availability so the Quill board reads 27 and the full list with three Cotypist entries reads 30.
7. The build baseline floor is 3179 tests in 290 suites from the last recorded full gate at `2a15bfa9`. The build lane records its own higher head count in `scratch/baseline.txt` and never lowers this floor.
8. The done-check base commit defaults to the planning head `bb70798c3de00e3d59e82845189a2fadf3da975f` and reads `scratch/base-sha` when the build lane records the real branch base.
9. Manual and VoiceOver checks that need the installed app are deferred to the operator and are the only allowed open items in the done-check.
10. Local planning commits use no `--no-verify`, no attribution lines and no push.

Open questions for the operator:

- G3: confirm exactly which history and files survive each clear before the destructive action copy is final.
- D1: confirm which model and permission checks unlock hands-free preview before directing people to change settings.
- P6: confirm the language menu placement and scrolling expectations at both scroll limits after the recapture.

Defaults stay recorded here until the operator answers, and none blocks the planned build from starting on the 011 foundation.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Operator picks**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/operator-picks.md`
- **Audit source**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings/AUDIT.md`
- **Board sources**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-settings/png/` and `project/` (`Search`, `Meetings`, `Shortcuts`, `Models`, `Badge`, `About`), plus `DESIGN-NOTES.md`
- **Current renders**: `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/screens/index.md`
- **Design system**: `app/design-system/README.md`, `tokens/tokens.json`, `components.json`, `components/<name>/README.md` folders with relative symlinks, `muesli-design-system.html` and `DESIGN.md` from 011
- **Board ledger**: `../board-ledger.json` with this child's six board rows Search, Meetings, Shortcuts, Models, Badge and About, populated before the child closes
- **Parent spec**: `../spec.md`
- **Shared search highlight owner**: `../011-component-library-and-search-highlight/spec.md`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `110-design-system-conformance/`
- **Graph Metadata**: See `graph-metadata.json` for `derived.last_active_child_id` pointer
