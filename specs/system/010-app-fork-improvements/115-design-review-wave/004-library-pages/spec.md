---
title: "Feature Specification: Phase 004: library pages"
description: "Build the approved library page designs for People, Dictations, Dictionary and Templates from the audit-library findings: unnamed voices keep their meeting context, dictation search shows every match with a stable count, dictionary tags and zoom states stay readable, and templates name, mark and repair an invalid placeholder and preview notes in reading type. Every search surface adopts the shared design-system highlight from 011 and deletes its private tinting."
trigger_phrases:
  - "library pages design review"
  - "people voices design"
  - "dictation search matches"
  - "dictionary tags and zoom"
  - "templates repair and preview"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 004: library pages

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all 60 design review boards to build on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the design lane at head 2ccf1b3b33c2791e57cdc434873b7642ca30c10f after the review round 1 fixes, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `bd-004`, built in the design lane |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/115-design-review-wave` |
| **Phase** | 004 of 11, builds in parallel from the 011 foundation commit |
| **Predecessor** | `../003-onboarding/spec.md` |
| **Successor** | `../005-sheets-and-global-search/spec.md` |
| **Design** | `builds/audit-library/` with `AUDIT.md`, `DESIGN-NOTES.md`, `png/` and `project/` (5 approved boards) and `app/design-system/` |
| **Source counts** | 5 mockup boards, 4 High, 14 Medium and 9 Low findings, with 2 Low findings cited to a later packet |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator approved all 60 design review boards to build on 2026-12-19 and added one requirement that day, quoted: "Build all but make sure to check artifact notes and make sure search highlight styling is consistent across ap[p]".

### Problem Statement

The library pages carry a cluster of blocking and friction findings from the library audit. People loses the source meeting of an unnamed voice at 200% zoom and at the 520 pt minimum width, labels the meeting title under Email, reports library totals while a name is being edited and offers no route to Meetings from its empty state. Dictations search returns matches that look identical to the unfiltered list, lets the changing count width shift the app chips, leaves the date filter as an unlabelled glyph at the far end of an undated strip, and opens an action panel whose last row is clipped and whose paste command names no destination. Dictionary shows clipped tag chips at 200% zoom, loses the selected rail item above Chat, lets bulk selection shift the first columns, competes with two tag entry points and aligns the create row percentage away from the existing rows. Templates hides its validation error below the fold while the footer still offers Save, buries Preview below a long editor, stacks badges that squeeze the template title and leaves the narrow layout with a Back row and a mid-layout action bar. Search matches are tinted by private helpers in `dictionary-list-layout.swift`, `dictionary-view.swift`, `people-table-layout.swift`, `people-table.swift` and `people-view.swift`, and Dictations draws no match tint at all.

### Purpose

Build the five approved library boards and every audit finding in phase 004 as a Level 2 child of phase parent 115, adopting the one shared design-system search highlight, component set and tokens landed by 011, updating the design system and docs, re-rendering the screens, checking them side by side against the five boards, passing the build and both gate runs, and closing on the packet done-check.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at the planning head `bb70798c3de00e3d59e82845189a2fadf3da975f` on 2026-12-19. The audit counts and the private tint call sites the requirements rest on:

```text
$ awk -F'|' '/^\| [A-Z][0-9]+ \| (High|Medium|Low) \|/{print $3}' builds/audit-library/AUDIT.md | sort | uniq -c
   4  High
   9  Low
  14  Medium

$ rg -n 'highlightTerms|SearchExcerptHighlight|searchMatchCounts|MuesliMatchCount' \
  app/muesli-native/sources/muesli-native-app/dictionary-list-layout.swift \
  app/muesli-native/sources/muesli-native-app/dictionary-view.swift \
  app/muesli-native/sources/muesli-native-app/people-table-layout.swift \
  app/muesli-native/sources/muesli-native-app/people-table.swift \
  app/muesli-native/sources/muesli-native-app/people-view.swift \
  app/muesli-native/sources/muesli-native-app/dictations-view.swift \
  app/muesli-native/sources/muesli-native-app/activity-list-layout.swift
dictionary-list-layout.swift:91:    static func highlightTerms(_ search: String) -> [String] {
dictionary-view.swift:396:            highlight: DictionaryListLogic.highlightTerms(browser.query.search),
dictionary-view.swift:1313:                restingText: SearchExcerptHighlight.attributed(word.word, terms: highlight),
dictionary-view.swift:1368:        var attributed = SearchExcerptHighlight.attributed(word.replacement ?? "", terms: highlight)
people-table-layout.swift:242:    static func highlightTerms(_ search: String) -> [String] {
people-table-layout.swift:243:        DictionaryListLogic.highlightTerms(search)
people-table.swift:112:                        restingText: SearchExcerptHighlight.attributed(person.displayName, terms: highlight),
people-table.swift:149:                Text(SearchExcerptHighlight.attributed(person.displayName, terms: highlight))
people-view.swift:380:                    highlight: PeopleTable.highlightTerms(search),
dictations-view.swift:27:    @State private var searchMatchCounts: [String: Int] = [:]
dictations-view.swift:192:                        count: MuesliMatchCount.total(visibleMatchCounts.values),
activity-list-layout.swift:99:        let count = MuesliMatchCount.accessory(matchCount)

$ rg -n 'searchMatch' app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift
302:    static let searchMatchOpacity = accentTintHover
303:    static var searchMatch: Color { accent.opacity(searchMatchOpacity) }
```

The five approved boards sit in `builds/audit-library/project/` and `builds/audit-library/png/`: Voices at 740 x 900, Matches at 1440 x 900, Tags at 1440 x 900 drawn from a 720 x 450 layout at 200% zoom, Repair at 1440 x 900 and Preview at 1440 x 900. The current render set holds 186 dark pictures, with 26 library pictures in `app/assets/screenshots/screens/dark/`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Build the approved Voices board: People unnamed voices as two-line rows with a Meeting label, compact named rows, the compact rail at 740 pt and the footer counts and key hints.
- Build the approved Matches board: Dictations search with occurrence highlights, `15 matches in 13 dictations`, adjacent app and period filters, a period-led stats strip, a fixed trailing match count column, the search action panel with a time and source header, named paste destination and nested Setup page.
- Build the approved Tags board: Dictionary at 200% zoom with the complete selected rail item, compact sort chip, count-based tags with a keyboard-accessible panel of full tag names and Add tag.
- Build the approved Repair and Preview boards: Templates list metadata below the name, validation notice naming the unknown placeholder with its repair action, line-numbered error editor, Go to error footer, header Edit and Preview switch and a reading-type sample notes preview with the exact model input behind a disclosure.
- Resolve every High, Medium and Low finding in `builds/audit-library/AUDIT.md`: 4 High, 14 Medium and 9 Low, with D5 and W9 cited to the later packet `../007-sidebar-empty-and-experimental` whose empty Dictations and Dictionary suggestions scope replaces those areas.
- Adopt the one shared design-system search highlight, theme token and match count style from 011 in People, Dictionary and Dictations, and delete the private tinting helpers in the 004 call sites listed in parent 115 section 5.1.
- Update the design system: manifest entries, one A1 component folder `app/design-system/components/<name>/` per new or changed component holding its moved `README.md` with the five headings, relative symlinks with Git mode 120000 to its Swift files and dedicated gallery PNG, a dedicated gallery render, README entries, HTML catalogue, DESIGN.md sections touched, token export if a theme role changes, and tests including the extended `DesignSystemCatalogTests`.
- Keep common actions always visible and clickable on the People, Dictations, Dictionary and Templates action bars with Command-K as the power path and Return reserved for typing (CC-14).
- Update the feature catalog, manual testing playbook, changelog, README and architecture docs the change touches, re-render the 26 library pictures and add five board-matched renders, record a side-by-side check for each board, write the five 004 board rows into `../board-ledger.json`, pass the build, two gate runs and the packet done-check, and close with the Mistral review of component architecture, code style and comments.

### Out of Scope

- Any surface owned by another child of 115: the meeting page (001), Insights charts (002), onboarding (003), sheets and global search (005), floating surfaces (006), the sidebar compact rail at the 600 pt breakpoint, sidebar update badge and the empty Meetings, People, Dictations and Dictionary suggestions redesigns from audit-experimental (007), the Meetings area (008), the chat window (009), settings, shortcuts and models (010) and the component library audit fixes (011). Child 007 builds later on the same empty People screen and on the rail, so 004 lands the audit-library behavior first and keeps its changes narrow.
- Any change to the 011 shared search highlight definition, match count wording or theme values, or the A1 component folder layout. 004 consumes them and does not duplicate or fork them.
- Any new cloud, account, sharing or sync flow. Everything stays on this Mac.
- Native dropdowns, menus, pop-up buttons or context menus. Every menu goes through `MuesliActionPanel`.
- Light mode or any appearance other than Dark.
- Installing, releasing, pushing to a remote or editing another packet. Writing the five 004 rows into the shared `../board-ledger.json` is the one parent file this child updates.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/people-table-layout.swift` | Modify | Unnamed voice model label, compact count, action copy helpers, remove `highlightTerms` |
| `app/muesli-native/sources/muesli-native-app/people-table.swift` | Modify | Two-line unnamed row, shared highlight in name cells, date alignment, remove private highlight parameter |
| `app/muesli-native/sources/muesli-native-app/people-view.swift` | Modify | Unnamed group layout, editing context bar with Esc, empty state route, compact count, shared highlight call |
| `app/muesli-native/sources/muesli-native-app/people-list-layout.swift` | Modify | Primary verb, compact count wording, empty state content |
| `app/muesli-native/sources/muesli-native-app/people-view-model.swift` | Modify | Empty state and rename context support where needed |
| `app/muesli-native/sources/muesli-native-app/dictations-view.swift` | Modify | Period filter beside apps, period-led stats, highlight terms and counts, action panel header, tip dismissal |
| `app/muesli-native/sources/muesli-native-app/activity-list-layout.swift` | Modify | Dictation match rows, panel header and destination wording, Setup hierarchy, notice dismissal |
| `app/muesli-native/sources/muesli-native-app/activity-list-components.swift` | Modify | Row title highlight, fixed match count column, panel rows |
| `app/muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Modify | Remove `highlightTerms`, check gutter, Match wording, tag count and compact sort helpers |
| `app/muesli-native/sources/muesli-native-app/dictionary-view.swift` | Modify | Create row alignment, single Tags submenu, bulk gutter and action counts, tag panel, shared highlight, editing bar, reveal saved entry, narrow bar |
| `app/muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Modify | Tag picker panel, row helpers, previews |
| `app/muesli-native/sources/muesli-native-app/sidebar-view.swift` | Modify | Compact rail grouped scroll to the complete selected target at zoom |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Modify | Rail scroll wiring and Settings reachability if needed |
| `app/muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | Modify | List metadata, instructions sizing, validation notice, line editor, header switch, preview card, narrow header and focus, heading decision, starter reading text |
| `app/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift` | Modify | Template list rows that share the metadata rule |
| `app/muesli-native/sources/muesli-core/meeting-template-skeleton.swift` | Modify | Diagnostic line lookup helper if the view does not own it |
| `app/muesli-native/sources/muesli-native-app/design-system/...`, new shared component files | Create or Modify | Line-numbered editor and sample notes preview components, updated List row, Tag group, Editable table, Action bar and Notice entries |
| `app/muesli-native/tests/muesli-tests/people-table-tests.swift`, `people-list-layout-tests.swift`, `activity-list-layout-tests.swift`, `dictionary-table-tests.swift`, `dictionary-browser-tests.swift`, `dictionary-list-layout-tests.swift`, `meeting-templates-page-tests.swift`, `meeting-templates-guided-stack-tests.swift`, `design-system-manifest-tests.swift`, `design-system-components-tests.swift`, `sidebar-*tests.swift`, `screenshot-reference-render-tests.swift` | Modify | 004 behavior, search highlight adoption and render states |
| `scripts/fork.sh` | Modify | Register any new test suite in `TEST_FILTERS` |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `DESIGN.md`, `components/<name>/README.md`, relative Swift and gallery symlinks, `tokens/tokens.json`, `styles/mapping.md`, `app/assets/screenshots/components/` | Modify | Manifest entries with `page` at `components/<name>/README.md` and extensionless `gallery`, one A1 component folder per new or changed component with five-heading README and relative symlinks to Swift files and dedicated gallery PNG, dedicated gallery renders, catalogue, style reference and token export |
| `app/feature-catalog/...`, `app/manual-testing-playbook/...`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/README.md`, `README.md` | Modify | Product docs, playbook scenarios, changelog and architecture alignment |
| `app/assets/screenshots/screens/dark/`, `index.md`, `contact-sheet.html`, `app/assets/screenshots/components/dark/`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html` | Modify | 26 re-taken library renders, five board-matched renders and dedicated component gallery renders with their indexes |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Five 004 board rows for Voices, Matches, Tags, Repair and Preview with board name, source id and hash, viewport, render path and hash, code SHA and side-by-side decision |
| `specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/` | Modify | Packet records, scratch evidence, `scripts/done-check.sh` and `scripts/check_set.py` |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

Requirement IDs run in one sequence across the P0 and P1 tables. Every requirement is required to land. P1 marks the three documentation and record requirements rather than optional work. Acceptance criteria live in `acceptance-criteria.md`.

### 4.1 P0 - Blockers (MUST complete)

| ID | Source | Requirement |
|----|--------|-------------|
| REQ-001 | High P1 | Unnamed voice rows keep the source meeting with the speaker. Each unnamed row in the Needs a name group shows the speaker label on its first line and, on its own labelled second line, a calendar icon and the meeting title, not the title under Email. The title stays visible whenever columns collapse at 200% zoom and at 520 pt, and the VoiceOver label that names the meeting is kept. Verify: `PeopleTableTests` asserts the Meeting title line and that the title remains at 200% and 520 pt. |
| REQ-002 | High P4 | At 200% zoom and the 520 pt minimum width the unnamed voice rows never lose the source meeting while keeping the sample count or decorative audio bars. The meeting title moves to a second line beneath the speaker label, decorative sample bars give way before the title does, and the Play control stays next to the name with its Space hint. Verify: 200% and 520 pt renders plus `PeopleTableTests`. |
| REQ-003 | Medium P2 | The People action panel for a named person explains in a subtitle which name can change, uses one verb for renaming across the action bar, action panel and context menu, and states why Merge is disabled when no merge candidate exists. Deleting a sample stays separate from Forget voice and never shares its destructive group or label. Verify: `PeopleListLayoutTests` asserts the verb, subtitle and merge-disabled reason and `rg -n '"Edit name"' app/muesli-native/sources/muesli-native-app/people-*.swift` prints 0. |
| REQ-004 | Medium P3 | While a People name is being edited the action bar shows the editing context and an Esc cancel hint beside Save instead of library totals. An expanded person's meeting date aligns with the Last met column rather than sitting under Voice at the far edge. After Save or Cancel the keyboard focus stays on the same person. Verify: `PeopleListLayoutTests` and `PeopleTableTests` cover the bar text, alignment and focus and render `12c-people-editing` is refreshed. |
| REQ-005 | Medium P6 | The People empty state links to Meetings as a route to start or open a meeting, explains how to begin naming voices when no meetings exist, and moves the agent guidance (`muesli-cli speakers assign`) out of the body into help. Verify: `PeopleListLayoutTests` asserts the Meetings route and that the CLI command is not in the body copy and render `13-people-empty` is refreshed. |
| REQ-006 | Low P5 | The compact People action bar count keeps the unnamed split (for example `12 people · 2 unnamed` or `2 people · 1 unnamed`) instead of collapsing to a bare voice total, and the 520 pt minimum-width render and the screenshot index description agree on whether the Meetings column is visible. Verify: `PeopleListLayoutTests` asserts the compact count and refreshed `12e-people-min` matches `app/assets/screenshots/screens/index.md`. |
| REQ-007 | Medium D1 | The Dictations date filter sits beside the All apps filter as a labelled chip and the figures strip starts with the period the figures describe, so the strip is never undated. Time, text, app destination and the trailing match count keep their column alignment. Verify: `ActivityHeaderTests` asserts the period line and refreshed `15-dictations` shows the aligned filter and strip. |
| REQ-008 | Medium D2 | The Dictations action panel identifies the selected dictation by time and source in its header, names the paste destination when known (`Paste into Mail` when the front app is Mail and the generic front-app wording otherwise), groups setup commands one level down under Setup, and scrolls whole rows into view so the last row is fully visible. Verify: `ActivityActionTests` asserts the header, destination naming, Setup page and whole-row scroll and refreshed `15b-dictations-action-panel` shows the last row whole. |
| REQ-009 | Medium D4 | While searching Dictations every occurrence in each row's text is highlighted with the 011 shared search highlight, the match count sits in one fixed trailing column so the app chips do not shift when the count width changes, the search bar reads occurrences apart from dictations (for example `15 matches in 13 dictations`) and the action bar reads the record count (`13 of 32 dictations`). One `MuesliMatchCount` style is used. Verify: `ActivityRowTests` asserts highlights on every occurrence and fixed count alignment and renders `15d-dictations-search-counts` and `15e-dictations-matches` are refreshed. |
| REQ-010 | Low D3 | Dismissing one Dictations setup tip is respected for the session so no second setup tip takes the same slot, the outlined `Set up` button keeps its outlined style, and setup commands stay reachable in the Actions panel. Verify: `ActivityHeaderTests` asserts one dismissal suppresses the slot for the session and Actions still lists setup. |
| REQ-011 | High W6 | At 200% zoom the compact rail scrolls the Library and Capture groups so the complete current target is visible, including the full selected Dictionary plate and glyph above the app controls, and the Settings row stays reachable at the foot. Verify: `ResponsiveSidebarTests` asserts the rail scroll follows the selected target at zoom and renders `17f-dictionary-200` and `17h-dictionary-tags` show the complete selected item and Settings. |
| REQ-012 | Medium W1 | In the Dictionary create row the Match percentage aligns with the percentages of existing rows, and Match is explained with one term across the column header, create row, help and Actions as the closeness needed before the heard word is replaced by Write as. Verify: `DictionaryTableTests` asserts the aligned percent labels and `DictionaryBrowserTests` asserts the Match wording in Actions and help and refreshed `17-dictionary` shows the aligned create row. |
| REQ-013 | Medium W3 | The Dictionary action panel offers tags through one submenu (a single Tags entry with checkable existing tags, New tag and the tag editor) instead of competing Edit tags and Add tag entries, and keyboard movement keeps the selected panel row scrolled whole into view with no command left as a sliver. Verify: `DictionaryBrowserTests` asserts the single Tags submenu and whole-row scroll and `17c-dictionary-action-panel` is refreshed. |
| REQ-014 | Medium W4 | Entering bulk selection in Dictionary reserves the check gutter so the first two columns never shift, focused and checked rows read as distinct states with one action scope, and bulk threshold and tag actions name the affected count the way Delete does (for example `Set match for 3 words`, `Add tag to 3 words`). Verify: `DictionaryTableTests` and `DictionaryBrowserTests` assert the stable gutter, action labels with count and distinct states and `17d-dictionary-bulk` is refreshed. |
| REQ-015 | Medium W7 | At 200% zoom the Dictionary sort chip shortens before the Tags column clips, three or more tags collapse to a count button (for example `3 tags`) instead of truncated chips, and that button opens a keyboard-accessible tags panel exposing every full tag name with checkmarks and Add tag. The same tags panel stays reachable from Actions when the Tags column gives way. Verify: `DictionaryTableTests` and `DictionaryBrowserTests` assert the compact sort label, the count button, the full-name keyboard panel and the Actions fallback and renders `17f-dictionary-200` and `17h-dictionary-tags` are refreshed. |
| REQ-016 | Low W2 | The Dictionary replacement cell reserves an arrow gutter so the arrow never touches the focused Write as field outline. While editing a cell the action bar keeps the specific editing context and shows an Esc cancel hint beside Save. Verify: `DictionaryBrowserTests` asserts the editing bar text and hint and `17b-dictionary-editing` shows the gutter and bar. |
| REQ-017 | Low W5 | After adding a new Dictionary word the saved entry is revealed (selected and scrolled into view) and when a filter hides it the view explains the active filter with the way to clear it, instead of leaving blank creation fields ahead of results with no feedback. Verify: `DictionaryBrowserTests` asserts the reveal and filter explanation and `17e-dictionary-search` is refreshed. |
| REQ-018 | Low W8 | At the 520 pt minimum width the Dictionary action bar drops the Add word hint first so the remaining hints keep a reserve for longer edit labels and translated copy, and long names do not clip the available actions. Verify: a narrow-width action bar test covers a long and a translated label and `17g-dictionary-min` is refreshed. |
| REQ-019 | High T2 | In Templates an invalid Output layout names the unknown placeholder above the field in an error notice (for example `Unknown placeholder {{owner}}`) with its repair action `Remove line`, marks the exact offending line and token in a line-numbered editor, keeps Save disabled in the header and action bar while the error remains, and while Save is disabled the footer primary command becomes `Go to error` with Return jumping to the error and the action bar reads `1 layout error`. `Remove line` clears only the standalone offending line, preserves the rest of the draft and never loses the draft. Verify: `MeetingTemplatesPageTests` asserts the line mapping, notice copy, Go to error command and draft preservation and renders `57b-templates-validation-error` and `57h-templates-repair` show the marked line and notice. |
| REQ-020 | Medium T1 | In the Templates list secondary metadata such as `Default for new meetings` sits on a second line below the template name in a subtitle slot instead of badges that squeeze the title. Short Instructions take less height sized to content and the layout rule is stated once instead of repeated in subtitle, helper and example. Verify: `MeetingTemplatesPageTests` asserts the metadata line and content-sized height and renders `57-templates-structured`, `57b-templates-validation-error` and `57d-templates-empty` are refreshed. |
| REQ-021 | Medium T3 | Templates opens Preview from a segmented Edit and Preview control in the detail header without saving, and the header keeps `Unsaved changes`, `Cancel` and `Save`. Preview renders the sample notes as a reading-type card (title, date, avatar stack and attendee names, Summary, numbered Decisions, Action items with checkboxes, owners and dates), keeps sample switching (`Planning session`, `Customer call`) and the no-model notice, and keeps the exact model input behind `What is sent to the model`. The draft and editor position survive switching modes. Verify: `MeetingTemplatesPageTests` asserts the header switch, reading render and preserved draft and renders `57c-templates-preview` and `57i-templates-preview` are refreshed. |
| REQ-022 | Medium T5 | At the narrow single-column width Templates uses a compact header that keeps Back and the persistent Edit and Preview switch on one row, the default explanation no longer wraps to three lines, the action bar stays pinned at the foot instead of arriving mid-layout, Back returns focus to the selected list item, and leaving with unsaved changes is guarded. Verify: `MeetingTemplatesPageTests` asserts the narrow header, pinned bar, restored focus and unsaved guard and `57e-templates-narrow` is refreshed. |
| REQ-023 | Medium T7 | For an instruction-only template the decision to create a layout from headings is surfaced next to Instructions, names how many detected headings can be filled by a model placeholder (Summary, Decisions, Action items) before conversion, and keeps `Keep instructions only` as an explicit option. Verify: `MeetingTemplatesPageTests` asserts the heading decision copy and controls and `57g-templates-instructions-only` is refreshed. |
| REQ-024 | Low T4 | The Auto starter explains its fallback role once near Auto instead of stacking duplicate badges and notices, and starters keep one read-only cue with `Duplicate to edit` as the primary action. `New template` and `Import` keep their current priority. Verify: `MeetingTemplatesPageTests` asserts the single fallback explanation and cue and `57d-templates-empty` is refreshed. |
| REQ-025 | Low T6 | A starter's Instructions read as reading text rather than an editable field well, the monospaced code well is reserved for the literal Output layout, `Duplicate to edit` stays primary and `Set as default` stays secondary. Verify: `MeetingTemplatesPageTests` asserts the starter reading text and button order and `57f-templates-starter` is refreshed. |
| REQ-026 | Mockup Voices | The People page matches the approved Voices board (`builds/audit-library/png/Voices.png` and `project/Voices.dc.html`, 740 x 900, compact 68 pt rail): the Needs a name group with its amber count and `Play a sample to identify the speaker` hint, two-line unnamed rows with question avatar, speaker label, calendar icon and meeting title, day, play button, waveform and sample count, compact named rows with initials, lock for Contacts-owned names, Name, Meetings, Last met and Voice columns, and the footer `12 people · 2 unnamed` with Play Space, Name voice Return, Ask Command-J and Actions Command-K. Verify: side-by-side record in `scratch/side-by-side.md` and new render `12f-people-voices` plus refreshed People renders. |
| REQ-027 | Mockup Matches | Dictations matches the approved Matches board (`builds/audit-library/png/Matches.png` and `project/Matches.dc.html`, 1440 x 900): expanded sidebar with Dictations selected, search bar with query, clear, `15 matches in 13 dictations` and adjacent `All apps` and `Last 7 days` filters, period-led stats strip with `Open insights`, day groups with time, highlighted occurrences, app badge and fixed trailing match count (`2 matches`, `1 match`), selection plate, the `Search actions…` panel with `Today at 16:42 · Notes`, Copy, Paste into Mail, Show details, Delete dictation and the Dictations group (Ask about dictations, Date range, Open insights, Setup), and the footer `13 of 32 dictations` with Paste into Mail, Copy, Ask and Actions. Verify: side-by-side record and new render `15e-dictations-matches` plus refreshed Dictations renders. |
| REQ-028 | Mockup Tags | Dictionary matches the approved Tags board (`builds/audit-library/png/Tags.png` and `project/Tags.dc.html`, 1440 x 900 drawn from a 720 x 450 layout at 200% zoom): compact rail with the complete selected Dictionary item visible, search `en` with clear, `All words` and compact sort chip, `Dictionary suggestions` switch, Heard as to Write as, Match and Tags columns, create row, shared-highlighted word and replacement cells, the `3 tags` button opening the keyboard-accessible panel (`Tags for <word>` with Clients, Product, Team checkmarks and `Add tag…`), and the footer `2 of 6 words` with Add word Command-N, Edit word Return and Actions Command-K. Verify: side-by-side record, refreshed `17f-dictionary-200` and new render `17h-dictionary-tags`. |
| REQ-029 | Mockup Repair | Templates matches the approved Repair board (`builds/audit-library/png/Repair.png` and `project/Repair.dc.html`, 1440 x 900): list column with Custom and Starters, the selected template carrying its `Default for new meetings` second line, the `Duplicate a starter to edit it.` cue, detail header with Edit and Preview switch, `Unsaved changes`, `Cancel` and `Save`, name field, `Use for new meetings` switch card, Instructions, Output layout placeholder chips (`Filled by the app`, `Written by the model`) with `Choose a placeholder to insert at the cursor.`, the error notice naming the unknown placeholder with its repair message and `Remove line` action, the line-numbered layout editor with the error line highlighted, and the footer `1 layout error` with `Cancel esc`, `Go to error Return` and `Actions Command-K`. Verify: side-by-side record, refreshed `57b-templates-validation-error` and new render `57h-templates-repair`. |
| REQ-030 | Mockup Preview | Templates Preview matches the approved Preview board (`builds/audit-library/png/Preview.png` and `project/Preview.dc.html`, 1440 x 900): Preview active in the header switch, `Default` badge by the title, `Sample meeting` segmented control (`Planning session`, `Customer call`), the notice `This preview uses a sample on this Mac. It runs without a model.`, a reading-type sample notes card with title, date, avatar stack and names, Summary, numbered Decisions, Action items with checkboxes, owner names and dates, the collapsed `What is sent to the model` disclosure, and the footer `Preview · Planning session` with `Cancel esc`, `Save Command-S` and `Actions Command-K`. Verify: side-by-side record, refreshed `57c-templates-preview` and new render `57i-templates-preview`. |
| REQ-031 | Cross-cutting CC-1 to CC-4 | 004 adopts the shared design-system search highlight, theme token and match count style defined by 011 in every place it shows search results: People names, Dictionary word and replacement cells, and Dictations row text all call the one shared component with the same colour, weight, background, case and diacritic matching and count wording. Private tinting in the 004 call sites is deleted: `DictionaryListLogic.highlightTerms` at `dictionary-list-layout.swift:91`, `PeopleTable.highlightTerms` at `people-table-layout.swift:242`, the `highlight` parameter and `SearchExcerptHighlight.attributed` calls in `dictionary-view.swift` at lines 396, 1236, 1237, 1313, 1366 and 1368 and `people-table.swift` at lines 61, 112 and 149 with `people-view.swift:380`, and the Dictations count adopts the one `MuesliMatchCount` style while showing occurrences apart from records in a fixed trailing column. Selection plate, citation highlight and playback line tint stay separate states and never imitate a search match. Tests that pin the old private helpers move or change with the shared component. Verify: no private search tint remains in the 004 files, the shared component is called in all three surfaces and both gates pass. |
| REQ-032 | Cross-cutting design system first | Every new or changed component used by 004 gets the A1 folder treatment from 011: it is registered in `app/design-system/components.json` with its tier, swiftType, target-relative `file`, axes, slots and model where tier 2, `page` pointing at `components/<name>/README.md` and extensionless `gallery`, and it has one component folder `app/design-system/components/<name>/` holding `README.md` with the five headings, relative symlinks with Git mode 120000 to every implementing Swift file under `app/muesli-native/sources/muesli-native-app/design-system/<tier>/` and to its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, and its own dedicated gallery render indexed in `app/assets/screenshots/components/index.md` and `contact-sheet.html`. `app/design-system/README.md`, `muesli-design-system.html` anchors and specimens and the extended `DesignSystemCatalogTests` enforce the folders, symlinks, gallery decodes, embedded links and manifest parity. `app/design-system/DESIGN.md` created by 011 is updated in the sections 004 touches: component tiers, list, table, tag, editor and preview patterns, shared search highlight usage on library pages, dark theme and token rules. Tokens stay in `app/design-system/tokens/tokens.json` with no raw literal and the token export golden passes. Components follow the atom, molecule and organism tiers with one shared component per pattern and no page-local copies. Expected new or changed entries: List row for two-line metadata and subtitle content, Tag group for the count trigger and tags panel, Editable table for the reserved check gutter and compact tag count, Action bar for editing context with Esc and Go to error, Notice for the error notice with repair action, plus new Line-numbered editor and Sample notes preview components. Verify: `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests`, `DesignSystemComponentsTests` and `DesignSystemCatalogTests` pass, manifest parity and unlisted checks print 0 findings, and done-check leg 6 asserts the A1 folder, relative symlinks, dedicated gallery PNG and folder README page for each new and changed component. |
| REQ-033 | Cross-cutting CC-5 to CC-11 and CC-14 | Operator rules apply to all 004 work: every dropdown, picker or menu goes through the app's `MuesliActionPanel` and never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` where a panel belongs, design-system tokens only with no raw colour, radius, spacing, type or motion literal, Dark only, everything stays on this Mac with no cloud, account, sharing or sync flow, no real names, email addresses or private meeting content in tracked files, no em dashes and no semicolons in prose, code comments explain the durable why and never name packet, task, requirement or acceptance ids, and existing accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour is kept. Common actions stay always visible and clickable on the People, Dictations, Dictionary and Templates action bars, Command-K remains the power path with its hint shown on each bar, no common action is reachable only through a shortcut menu, and Return stays reserved for typing. Verify: done-check legs for the native menu boundary, comment hygiene, packet privacy and the four action bar checks pass, the bar tests pass and both gates pass. |
| REQ-034 | Cross-cutting child acceptance | 004 closes only when its affected screens are re-rendered, a side-by-side check against each of its five approved boards is recorded in `scratch/side-by-side.md` with render paths and result, the fork build prints its `ok` line, two full gate runs pass with zero failures and equal counts at or above the baseline captured at the build head and never below 3125 tests, `scripts/done-check.sh` passes every automated leg with only Manual and VoiceOver rows left for the operator, and `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. Verify: `scratch/side-by-side.md`, `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, the done-check output and the validator output. |
| REQ-035 | Cross-cutting Mistral review | The build ends with a Mistral review through `cli-mistral-vibe` of 004's component architecture, code style and comments, recorded in `scratch/mistral-review.md`. Every P0 and P1 finding it raises is fixed before close and its remaining findings are recorded in the implementation summary. Verify: `scratch/mistral-review.md` records all three reviews with no open P0 or P1. |

### 4.2 P1 - Required (complete OR user-approved deferral)

| ID | Source | Requirement |
|----|--------|-------------|
| REQ-036 | Cross-cutting CC-12 | The feature catalog entries, manual testing playbook scenarios, changelog, architecture and README docs and design-system docs touched by 004 are updated and aligned, including a changelog entry for the library page changes and a playbook scenario for each changed keyboard path, and the catalog anchor, playbook scenario, convention and README image checkers keep their build-head baselines. Verify: the four checker outputs in the done-check docs leg match `scratch/baseline.md`. |
| REQ-037 | Cross-cutting records | `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh` stay consistent, `implementation-summary.md` is written when the build lands, and Manual and VoiceOver rows in `scratch/manual.md` are the only open items, never ticked by the worker. Verify: packet docs exist and validate, done-check reports only Manual and VoiceOver FAILs. |
| REQ-038 | Cross-cutting CC-13 board ledger | 004's five rows for the approved Voices, Matches, Tags, Repair and Preview boards are written into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` in the `boards` list with `child` set to `004-library-pages`, set equal to the five approved source boards from `builds/audit-library` and keeping the other children's rows intact. Each row records its unique `board` name and `source_id` and `source_hash` from `builds/audit-library/project/<Board>.dc.html`, exact `viewport` (740x900 for Voices, 1440x900 for Matches, Tags, Repair and Preview), proposed `region` for comparisons, `fixture`, `state`, `route`, `owner`, `test`, actual `render_path` and `render_hash` under `app/assets/screenshots/screens/dark/`, `code_sha` bound to the rendered code, a Pass `side_by_side` decision and `fixes` naming every requirement the row covers. The five rows map all 25 findings and 5 board requirements plus the cross-cutting rules REQ-031 to REQ-037. The child closes only with two passing child gate runs, the automated done-check and the complete ledger rows. A collage, screenshot viewer, repeated render or deferred board cannot close the child. Verify: done-check leg 9 reports OK and `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0. |

### 4.3 Source coverage

Every approved board and every audit finding is listed here with the requirement that owns it. Findings D5 and W9 are Low findings whose areas are replaced by the later packet `../007-sidebar-empty-and-experimental`, which owns empty Dictations and Dictionary suggestions per parent 115's phase map and audit-experimental, so they are cited rather than duplicated.

| Source | ID | Severity or size | Requirement | Status |
|--------|----|------------------|-------------|--------|
| Mockup | Voices | Board 740 x 900 | REQ-026 | Required |
| Mockup | Matches | Board 1440 x 900 | REQ-027 | Required |
| Mockup | Tags | Board 1440 x 900 at 200% zoom | REQ-028 | Required |
| Mockup | Repair | Board 1440 x 900 | REQ-029 | Required |
| Mockup | Preview | Board 1440 x 900 | REQ-030 | Required |
| Finding | P1 | High | REQ-001 | Required |
| Finding | P2 | Medium | REQ-003 | Required |
| Finding | P3 | Medium | REQ-004 | Required |
| Finding | P4 | High | REQ-002 | Required |
| Finding | P5 | Low | REQ-006 | Required |
| Finding | P6 | Medium | REQ-005 | Required |
| Finding | D1 | Medium | REQ-007 | Required |
| Finding | D2 | Medium | REQ-008 | Required |
| Finding | D3 | Low | REQ-010 | Required |
| Finding | D4 | Medium | REQ-009 | Required |
| Finding | D5 | Low | `../007-sidebar-empty-and-experimental` empty Dictations | Cited, replaced by later packet |
| Finding | W1 | Medium | REQ-012 | Required |
| Finding | W2 | Low | REQ-016 | Required |
| Finding | W3 | Medium | REQ-013 | Required |
| Finding | W4 | Medium | REQ-014 | Required |
| Finding | W5 | Low | REQ-017 | Required |
| Finding | W6 | High | REQ-011 | Required |
| Finding | W7 | Medium | REQ-015 | Required |
| Finding | W8 | Low | REQ-018 | Required |
| Finding | W9 | Low | `../007-sidebar-empty-and-experimental` Dictionary suggestions | Cited, replaced by later packet |
| Finding | T1 | Medium | REQ-020 | Required |
| Finding | T2 | High | REQ-019 | Required |
| Finding | T3 | Medium | REQ-021 | Required |
| Finding | T4 | Low | REQ-024 | Required |
| Finding | T5 | Medium | REQ-022 | Required |
| Finding | T6 | Low | REQ-025 | Required |
| Finding | T7 | Medium | REQ-023 | Required |

Coverage totals: 5 mockup boards, 4 High findings, 14 Medium findings and 9 Low findings. Requirements cover all 5 boards and 25 of the 27 findings directly. The 2 remaining Low findings, D5 and W9, are cited to `../007-sidebar-empty-and-experimental`. Source requirements total 30, made of 5 mockup, 4 High, 14 Medium and 7 Low requirements. Cross-cutting requirements REQ-031 to REQ-038 add 8, for 38 requirements in all.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The five approved boards are built: Voices, Matches, Tags, Repair and Preview each have a recorded side-by-side check with its render path and result.
- **SC-002**: All 27 audit-library findings are resolved by the 25 requirement rows that own them, or cited to `../007-sidebar-empty-and-experimental` for D5 and W9.
- **SC-003**: The one shared 011 search highlight is used in People, Dictionary and Dictations and no private search tint remains in the 004 files.
- **SC-004**: The design-system manifest, A1 component folders with five-heading README pages and relative symlinks to Swift files and dedicated gallery PNGs, dedicated gallery renders, component pages, README, HTML catalogue and DESIGN.md align and their tests including `DesignSystemCatalogTests` pass.
- **SC-005**: The build prints its `ok` line, two full gate runs pass with zero failures and equal counts at or above the build-head baseline and at least 3125 tests, the render set passes `check_set.py`, the packet done-check reports no automated FAIL, the strict validator prints `RESULT: PASSED` and the Mistral review records component architecture, code style and comments with no open P0 or P1.
- **SC-006**: The five 004 rows in `../board-ledger.json` are complete and set equal to the five approved boards Voices, Matches, Tags, Repair and Preview, with source id and hash, viewport, render path and hash, code SHA and Pass side-by-side decision.
- **SC-007**: Common actions stay always visible and clickable on the People, Dictations, Dictionary and Templates action bars with their Command-K hints and Return stays reserved for typing.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 011 shared search highlight, theme token, match count style, A1 component folders and new tokens | High | Build order puts 011 first. T001 records the 011 foundation SHA and the landed names, files and call forms in `scratch/011-contract.md` before any 004 edit and the build consumes them without duplicating them. |
| Dependency | 010 design-system conformance content-aware layout and tag group work | Medium | Read the landed `MuesliInlineTableLayout`, `MuesliTagGroup` and table measurement code first. W4 and W7 extend the existing layout and tag primitives instead of adding page-local copies. |
| Risk | Overlap with later child 007 on empty People and rail behavior | Medium | 004 owns the audit-library P6 and W6 changes and lands them first. 007 reads the landed 004 change and extends the same screens without reverting them. |
| Risk | D5 and W9 duplicated in two children | Low | They are cited to `../007-sidebar-empty-and-experimental` in section 4.3 and are not built again here. If 007's plan drops either area, the operator can promote the citation back to a requirement in 004. |
| Risk | Moving labels and counts changes many existing test assertions | Medium | Update assertions in the same commit as each surface change, name the new tests in the tasks and keep the two gate runs equal. |
| Risk | A re-render reveals drift from a board | Medium | The side-by-side check records each mismatch and the build repairs it before closing, as a default pending the operator. |
| Risk | Mistral review raises a P0 or P1 late | Medium | The review tasks run before the done-check, every P0 or P1 is fixed test first and both gates rerun after the fix. |
| Risk | The five board ledger rows are incomplete, disagree with the approved boards or omit a hash or code SHA | Medium | T040 writes the five rows into `../board-ledger.json` with source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and requirement ids, and done-check leg 9 asserts set equality with Voices, Matches, Tags, Repair and Preview. |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The five boards in `builds/audit-library/` are the approved visual source of truth for their surfaces, with `AUDIT.md` findings and `DESIGN-NOTES.md` as the written intent. Board sizes and key copy: Voices 740 x 900 with the compact 68 pt rail, Matches 1440 x 900, Tags 1440 x 900 drawn from a 720 x 450 layout at 200% zoom, Repair 1440 x 900 and Preview 1440 x 900. Components named in `DESIGN-NOTES.md`: `MuesliTableGroupHeader`, `MuesliListRow`, `MuesliAvatar`, `MuesliActionBar`, `MuesliKeyCap`, `MuesliSearchBar`, `MuesliBadge`, `MuesliActionPanel`, `MuesliSelectionPlate`, `MuesliEditableTable`, `MuesliTableSortChip`, `MuesliInsertTag`, `MuesliNotice`, `MuesliTextAreaChrome`, `MuesliPaneHeader`, `MuesliSegmentedControl`, `MuesliCard` and `MuesliAvatarStack`. Every new or changed shared component follows the A1 layout landed by 011: one folder `app/design-system/components/<name>/` holding its `README.md` and relative symlinks with Git mode 120000 to its real Swift files and dedicated gallery PNG, a dedicated gallery render, and a manifest entry in `app/design-system/components.json` whose `page` points at `components/<name>/README.md`, with the reference links in the design-system README. The five board rows in `../board-ledger.json` pin the approved source ids and hashes, viewports, render paths and hashes, code SHA and Pass side-by-side decisions.

The shared search highlight design is owned by 011: one component, one theme token, one colour, weight and background treatment, one case and diacritic matching rule and one match count style with a test. This child adopts it on People names, Dictionary word and replacement cells and Dictations row text, and it never defines a second tint. Selection plate, citation highlight and playback line tint remain separate states.

The four library action bars keep common actions always visible and clickable per CC-14. People, Dictations, Dictionary and Templates show their primary and secondary actions beside `Actions` with its Command-K hint, offer the full command list through the shared `MuesliActionPanel`, reach no common action only through a shortcut menu and keep Return for typing.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. People verb: one verb, `Rename`, across the action bar, action panel and context menu for named people, with `Name voice` kept for unnamed voices as the board shows. The editing bar reads the editing context and shows an Esc cancel hint beside Save.
2. People compact count keeps the unnamed split, for example `12 people · 2 unnamed`, and the 520 pt render and index description are reconciled on the Meetings column.
3. People empty state adds a Meetings route, keeps a short explanation of how to start and moves the `muesli-cli speakers assign` guidance into help.
4. Dictations filter chip always names its period beside `All apps`, the stats strip leads with the same period, the search bar reads `N matches in M dictations` and the action bar reads `M of T dictations`. Paste commands name the known destination, for example `Paste into Mail`, and fall back to the generic front-app wording when unknown. Setup commands move under a `Setup` page. One dismissed setup tip suppresses the slot for the session.
5. Dictionary uses `Match` as the one term for the threshold across column, create row, help and Actions. Bulk selection keeps a permanent reserved check gutter, and threshold and tag actions name the count as Delete does. At narrow widths tags collapse to a count button that opens the same keyboard-accessible panel used when the Tags column is visible, and the panel is reachable from Actions when that column gives way. The 520 pt footer drops `Add word` first.
6. Templates list rows carry secondary metadata in a subtitle line below the name, with the default and layout badges no longer squeezing the title. The layout editor is a new shared `Line-numbered editor` component with a gutter, line numbers and error line marking. The sample notes card is a new shared `Sample notes preview` component. Preview is a view mode of the unsaved draft. `Remove line` removes only the standalone offending line. `Go to error` moves the caret to the first invalid line.
7. Design-system component names to finalize in the build using the 011 naming conventions: `Line-numbered editor` and `Sample notes preview` are the proposed new entries, while List row, Tag group, Editable table, Action bar and Notice are updated entries.
8. Render set: re-take the 26 library pictures in `app/assets/screenshots/screens/dark/` and add five board-matched renders named `12f-people-voices`, `15e-dictations-matches`, `17h-dictionary-tags`, `57h-templates-repair` and `57i-templates-preview`.
9. Gate baseline: capture the exact build-head count in `scratch/baseline.md` and require equal counts at or above it, never below 3125 tests.
10. D5 and W9 are cited to `../007-sidebar-empty-and-experimental`. If that packet's plan drops empty Dictations or Dictionary suggestions, the operator can promote either citation back into 004.
11. Mistral review is dispatched through `cli-mistral-vibe` after the two gate runs, with component architecture, code style and comments each recorded in `scratch/mistral-review.md`.
12. The five 004 rows of `../board-ledger.json` use `child` `004-library-pages`, one row each for Voices, Matches, Tags, Repair and Preview, snake_case `source_id`, `source_hash`, `viewport`, `region`, `fixture`, `state`, `route`, `owner`, `test`, `render_path`, `render_hash`, `code_sha`, `side_by_side` and `fixes`, with `code_sha` the build commit whose tree was rendered.

Open questions for the operator:

- None blocking. The defaults above are recorded for the operator to amend before or during the build.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent phase parent**: `../spec.md`
- **Source audit**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-library/AUDIT.md`, `DESIGN-NOTES.md`, `png/` and `project/`
- **Operator picks**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/operator-picks.md`
- **Design system**: `app/design-system/README.md`, `components.json`, `tokens/tokens.json` and `DESIGN.md`
- **Current renders**: `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/screens/index.md`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `110-design-system-conformance/`
- **Replaced area packet**: `../007-sidebar-empty-and-experimental/spec.md`
- **Graph Metadata**: See `graph-metadata.json` for derived child pointers and key files
