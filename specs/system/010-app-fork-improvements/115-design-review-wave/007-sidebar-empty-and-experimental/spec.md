---
title: "Feature Specification: Phase 007: sidebar, empty states and experimental surfaces"
description: "The approved audit-experimental boards for Time Turner setup, Vidshots blocked recording, empty Meetings and the sidebar update row, empty People and Dictations, Dictionary suggestions and the compact Meetings rail and overlay: every High, Medium and Low finding as a requirement, shared design-system components and tokens, re-rendered screens and the 011 search highlight boundary."
trigger_phrases:
  - "sidebar empty states experimental"
  - "time turner setup card"
  - "vidshots blocked reason"
  - "empty meetings single pane"
  - "compact meetings rail"
  - "sidebar update row"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 007: sidebar, empty states and experimental surfaces

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, all six audit-experimental boards approved to build on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the design lane after three review fix rounds, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design-007` from the recorded 011 foundation commit |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements/115-design-review-wave |
| **Phase** | 7 of 11, builds in parallel from the 011 foundation commit |
| **Predecessor** | `../006-floating-surfaces/` |
| **Successor** | `../008-meetings-area/` |
| **Handoff Criteria** | The child lands the shared design-system components, the sidebar update row, the Time Turner setup and populated states, the Vidshots blockers, the four empty states, the compact Meetings rail and overlay contract, its docs, tests, re-rendered screens, side-by-side board check, the six board ledger rows in `../board-ledger.json` set equal to the six approved boards, two passing gate runs and `scripts/done-check.sh` green except operator manual and VoiceOver rows |
| **Design** | `/Users/michelkerkmeester/muesli-recovery/builds/audit-experimental/` boards `History.dc.html`, `Vidshots.dc.html`, `Library.dc.html`, `People.dc.html`, `Dictation.dc.html` and `Rail.dc.html`, with `AUDIT.md`, `DESIGN-NOTES.md` and `operator-picks.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement

Eight surfaces in the audit-experimental group leave the operator without a clear next step or hide identifying content. Time Turner tells the user to choose another day when no day was ever captured and offers no explanation of focused-window capture, local storage or exclusions before setup. Vidshots shows a dim corner Start button with the reason hidden in hover help. An empty Meetings library squeezes its message between dividers while a separate pane says "Nothing selected" and four zero counts repeat the same fact. Empty People sends the user to name speakers without a meeting or a route, and it gives a CLI command the same weight as the task. Empty Dictations names a key in prose without an insertion target or a release gesture. The Dictionary suggestions switch sits at the far end of a full-width row with no visible explanation. The sidebar Settings row lets its Update capsule wrap or push the label, and the compact Meetings window keeps two browser columns beside the rail so meeting titles disappear while chips survive. The Time Turner and Vidshots pages also lack the bottom action bar that Ask and Actions own, and a compact overlay's dismiss and focus contract is unverified by tests.

The 60 board review added one cross-cutting rule that touches search across the app: search match styling is consistent through one shared design-system highlight. This child owns no search highlight call site in the parent ledger, and it must not add a private tint while it edits shared files that other children own for search.

### Purpose

Turn the six approved audit-experimental boards and all 23 findings into one Level 2 child packet that builds after 011. The child adds or extends the shared design-system components the boards need, reworks the sidebar update row and counts, gives Time Turner a clear setup state and a populated header, gives Vidshots a visible blocker and central start, gives the empty Meetings, People, Dictations and Dictionary surfaces a useful next step, makes the compact Meetings browser show one readable list beside the preview, verifies the compact overlay contract, aligns docs, tests and renders, and proves the result against each approved board.

> **Phase child note:** This packet is one of eleven planned children under `../spec.md`. Build order is 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes). This child consumes the shared names 011 lands and records any new shared token or component it needs in its own design-system entries.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at the planning head `bb70798c` on 2026-12-19:

```text
$ rg -n 'private func updateBadge|The badge keeps its whole word' app/muesli-native/sources/muesli-native-app/sidebar-view.swift
525:    private func updateBadge(_ updateCTA: UpdateCTA) -> some View {
537:        // The badge keeps its whole word, so the row's label gives way first.

$ rg -n 'Choose another day|No captures on this day' app/muesli-native/sources/muesli-native-app/time-turner-view.swift
484:                TimeTurnerEmptyState(title: "No captures on this day", symbol: "calendar",
485:                                     detail: "Choose another day to browse your screen history.")

$ rg -n 'No Vidshots yet|Record a window or screen region' app/muesli-native/sources/muesli-native-app/activity-feed-view.swift
472:                            title: "No Vidshots yet",
473:                            detail: "Record a window or screen region to create a Vidshot."

$ rg -n 'No voices yet|muesli-cli speakers assign' app/muesli-native/sources/muesli-native-app/people-view.swift
915:                Text(appState.config.speakerVoiceMemoryEnabled ? "No voices yet" : "Voice memory is off")
925:                    Text("An agent can name speakers too, with muesli-cli speakers assign.")

$ rg -n 'Dictionary suggestions' app/muesli-native/sources/muesli-native-app/dictionary-view.swift
476:            Text("Dictionary suggestions")
483:                "Dictionary suggestions",

$ rg -n 'Nothing selected|No meetings yet' app/muesli-native/sources/muesli-native-app/meetings-view.swift
1213:            return appState.selectedFolderID == nil ? "No meetings yet" : "No meetings in this folder"
1620:            Text("Nothing selected")

$ rg -n 'collapsedSidebarWidth|sidebarOverlayBreakpoint' app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift
23:    static let collapsedSidebarWidth: CGFloat = 68
26:    static let sidebarOverlayBreakpoint: CGFloat = 760
```

The doc checkers at the planning head read: catalog anchors `entries=280 anchors=1114 violations=40` with the 40 on pre-existing unrelated entries, playbook `scenarios=280 entries=280 violations=0`, convention `violations=0`, README images `stale=1` because the screenshot index head is older than the newest UI commit.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- All six approved audit-experimental boards and their exact sizes, copy and structure: History 1440 by 900, Vidshots 1440 by 900, Library 1440 by 900, People 1440 by 900, Dictation 740 by 900 and Rail 740 by 900.
- Time Turner setup, populated header and action bar: T1, T2 and T3, the 564 point setup card, three explanation rows, the "Set up Time Turner" primary action, the status chip, the action bar with Ask and Actions, and the focus and permission return contract.
- Vidshots blocker and ready state: V1, V2 and V3, the 472 point blocker card, central Start Vidshot when enabled, distinct permission and audio-busy recovery messages, the action panel command and picker Escape.
- Empty Meetings and the sidebar update row: M1, M2, M3 and S1, one merged pane for a pristine library, primary New meeting with its Command-N key cap, secondary Import audio, Clear filters on a filtered miss, hidden unavailable tools, one total, and the one-line Settings row.
- Sidebar counts and discovery tags: S2, stable count column on hover and keyboard focus, the same shortcut hint on both, retirement of the New tags after visiting their destination.
- Empty People and Dictations: P1, P2, P3, D1, D2 and D3, shared borderless empty states, creation routes to an unnamed meeting, task-weight copy, the hold-and-release gesture with the real binding, the Change shortcut route and the missing shortcut or permission states.
- Dictionary suggestions and empty Dictionary: W1 and W2, the short description near the label, the combined VoiceOver label and switch value, centered empty state below suggestions, visible Import focus ring and the Command-N and Shift-Command-I shortcuts.
- Compact Meetings rail and overlay: R1, R2, R3 and O1, one list level beside the 243 point preview at 740 points, title-first rows, whole path scope, footer with Open meeting, Ask and Actions, the rail tooltip and focus ring contract, and the 26 point overlay toggle with its focus and restore tests.
- Shared design-system work: a new `MuesliUpdateBadge` atom, a prompt size on `MuesliKeyCap`, a blocker presentation on `MuesliNotice`, reuse of `MuesliEmptyState`, `MuesliCard`, `MuesliListRow`, `MuesliActionBar` and `MuesliActionPanel`, their manifest entries, component folder READMEs at `app/design-system/components/<name>/README.md`, README index and HTML entries, DESIGN.md sections, tokens and component renders.
- The search highlight boundary: no private search tint is introduced, and the call sites in shared files stay owned by 004, 008, 009, 010 and 011.
- Common actions stay always visible and clickable with Command-K as the power path and no common action reachable only through a shortcut menu (CC-9).
- Board ledger: this child's six board rows for History, Vidshots, Library, People, Dictation and Rail and the mapping of all 23 findings and REQ-001 to REQ-029 in `../board-ledger.json`, set equal to the approved source set in `builds/audit-experimental` and preserving the other children's rows. Requirement REQ-030.

### Out of Scope

- Defining the shared search highlight component, token or test. Child 011 owns that definition and this child consumes or leaves it untouched.
- Search result surfaces owned by other children: 001 transcript find, 004 Dictations and Dictionary match tint, 005 global search, 008 meetings search and activity counts, 009 chat find and answers, 010 settings and Shortcuts search.
- Other audit-browse Meetings area findings owned by 008. This child lands the compact rail and pristine empty library contract, and 008 reads those landed names first.
- Any child folder other than `007-sidebar-empty-and-experimental`, the parent phase map statuses, or any earlier closed packet. Writing the six 007 rows into the shared `../board-ledger.json` is the one parent file this child updates.
- Light mode, any appearance other than Dark, any cloud, account, sharing or sync flow, any new native dropdown, menu, pop-up button or context menu, any transcript, meeting, recording or dictionary content, and any persistent user-data migration.
- Installing or pushing anything. Manual and VoiceOver rows that need the installed app stay deferred to the operator.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-update-badge.swift` | Create | New `MuesliUpdateBadge` atom with label and indicator sizes |
| `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift` | Modify | Add the prompt size variant beside the inline default |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift` | Modify | Add the blocker presentation for blocked recording reasons |
| `app/muesli-native/sources/muesli-native-app/sidebar-view.swift` | Modify | Settings update row, update badge use, stable count column and focus hint |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Modify | Pass meetings chrome to Time Turner and Vidshots and draw their action bar |
| `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Modify | Bottom edge eligibility, compact rail layout logic and action bar content helpers |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | Modify | Pristine empty Meetings pane, compact single list level, footer and hidden tools |
| `app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | Modify | Compact path keeping the scope and list row presentation |
| `app/muesli-native/sources/muesli-native-app/time-turner-page.swift` | Modify | Pristine setup state, chip header, populated header row and action bar wiring |
| `app/muesli-native/sources/muesli-native-app/time-turner-view.swift` | Modify | Setup sheet focus return, permission recheck, search and expand omission |
| `app/muesli-native/sources/muesli-native-app/time-turner-setup-card.swift` | Create | The 564 point setup card built from shared card, row and button components |
| `app/muesli-native/sources/muesli-native-app/activity-feed-view.swift` | Modify | Vidshots blocker, central Start, recovery states, action bar content and picker Escape |
| `app/muesli-native/sources/muesli-native-app/people-view.swift` | Modify | Borderless empty People state, unnamed meeting route, hidden controls |
| `app/muesli-native/sources/muesli-native-app/dictations-view.swift` | Modify | Empty Dictations gesture row, real binding, Change shortcut and missing states |
| `app/muesli-native/sources/muesli-native-app/dictionary-view.swift` | Modify | Suggestions description and VoiceOver pairing, centered empty state, focus ring |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Modify | Any shared role the new components need, exported through tokens.json |
| `app/muesli-native/tests/muesli-tests/design-review-experimental-tests.swift` | Create | New suite covering every requirement and finding |
| `app/muesli-native/tests/muesli-tests/responsive-sidebar-tests.swift`, `sidebar-layout-tests.swift`, `screenshot-reference-render-tests.swift` | Modify | Overlay, count, New tag, compact rail and render coverage |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `DESIGN.md`, `components/update-badge/README.md`, `components/key-cap/README.md`, `components/notice/README.md`, `components/empty-state/README.md`, `components/sidebar/README.md`, `tokens/tokens.json` | Modify/Create | Manifest, five-heading component folder READMEs, HTML catalogue, style reference and token export |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` | Modify | Catalog and playbook entries for touched surfaces, changelog and architecture |
| `app/assets/screenshots/screens/`, `app/assets/screenshots/components/` | Modify | Re-rendered screens and updated component gallery shots, indexes and contact sheets |
| `scripts/fork.sh` | Modify | Register `DesignReviewExperimentalTests` in `TEST_FILTERS` |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Add this child's six board rows History, Vidshots, Library, People, Dictation and Rail with source id and hash, viewport, render path and hash, code SHA and side-by-side decision, preserving the other children's rows |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### 4.1 Board and finding requirements

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| REQ-001 | Time Turner with capture off and no history shows the 564 point setup card centered in the page: title "Find something you saw earlier", detail "Search your screen history by the words you remember.", three hairline-separated rows "Focused window only" / "Time Turner takes regular screenshots and makes the text searchable.", "Storage on this Mac" / "Choose how often to capture and how long to keep your history." and "Pause or exclude apps" / "Pause at any time or leave specific apps out of your history.", footer "Capture starts only when you confirm." and primary "Set up Time Turner". The 55 point page header reads "Time Turner" with a quiet "Screen history off" status chip. The bottom action bar keeps "Screen history stays on this Mac", Ask Command-J and Actions Command-K. No date controls, tabs, search or expand control show in this pristine state. | Mockup History | P0 |
| REQ-002 | Vidshots with recording disabled shows the centered title "Record a Vidshot" with detail "Narrate a window or a selected screen region." above a 472 point blocker card titled "Vidshot is off" with detail "Turn it on in Settings under Experimental." and primary "Open settings". No dim Start button sits in the page corner. The bottom action bar keeps "Recordings and transcripts stay on this Mac", Ask Command-J and Actions Command-K. | Mockup Vidshots | P0 |
| REQ-003 | An empty Meetings library uses one merged content pane: a 252 point folder column with All meetings selected, Unfiled and the Folders header with its add action, and one centered empty pane reading "No meetings yet" / "Record a meeting or use an audio file." with primary "New meeting" carrying the Command-N key cap and secondary "Import audio". The footer reads "0 meetings" once with Ask Command-J and Actions Command-K, with no "Nothing selected" third pane. The 196 point sidebar shows quiet counts and the Settings row on one line with the icon, the whole "Settings" label and a compact Update capsule with arrow and label in primary ink on Mist. | Mockup Library | P0 |
| REQ-004 | An empty People page shows the shared borderless MuesliEmptyState at the page center: 32 point glyph, "No people yet", "Name speakers in a meeting to add them here.", primary "New meeting" with Command-N key cap and secondary "Import audio". The action bar footer reads "Voice samples stay on this Mac" with Ask Command-J and Actions Command-K. No outlined icon tile, sorting chip, scope chip or command line appears in the empty body. | Mockup People | P0 |
| REQ-005 | At the 740 by 900 compact width with the 68 point rail and Dictations selected, the Dictations empty state shows "Dictate into any text field" and "Place your cursor where you want the text." above the gesture row "Hold [key cap] and speak. Release to insert." where the prompt-size key cap shows the configured binding, with a secondary "Change shortcut" button. The footer reads "No dictations yet" with Ask Command-J and Actions Command-K. No counts, filters or formatting tip appear before the first dictation. | Mockup Dictation | P0 |
| REQ-006 | At 740 by 900 the compact Meetings browser beside the 68 point rail shows the path header "Meetings" then "All meetings", a view switch for Icons, List and Columns, a 50 point search row with placeholder "Search meetings and folders…", sort chip "Last meeting" and scope chip "All meetings", one single list level with meeting titles on the first line and status, folder and duration below, and a 243 point preview showing the selected meeting's title, status chip, Date, People, Folder and Agenda. The footer shows "9 meetings · 4h 40m", "Open meeting" with Return, Ask Command-J and Actions Command-K and repeats no scope context. | Mockup Rail | P0 |
| REQ-007 | With capture off, an empty Time Turner store replaces the date controls and the "Choose another day" instruction with the setup card that explains focused-window screenshots, local retention and app exclusions before confirmation and places setup beside that explanation. Whenever any saved history exists, the page keeps saved days browsable instead of showing setup only. | High T1 | P0 |
| REQ-008 | Vidshots names the reason recording is unavailable beside the remedy, opens Settings on the Experimental pane at the Vidshot setting and rechecks availability on return. When enabled with no recording yet, Start Vidshot occupies the same central position the blocker card held. | High V1 | P0 |
| REQ-009 | Empty People explains that naming speakers adds people and offers New meeting and Import audio so either route can produce a transcript. When meetings with transcripts exist, it offers a route to a meeting with unnamed speakers instead of only the creation prompt. | High P1 | P0 |
| REQ-010 | Empty Dictations explains placing the cursor in a text field, holding the configured key while speaking and releasing to insert. It offers a shortcut settings action within reach that opens the dictation shortcut setting. | High D1 | P0 |
| REQ-011 | The 196 point sidebar reserves the Settings row for the icon and whole label first, allows the Update capsule to shrink to an accessible indicator before the label could truncate and announces update availability on the same row through its accessibility label or value and tooltip while keeping the row click destination. | High S1 | P0 |
| REQ-012 | At compact width the Meetings browser shows one list level beside the rail and keeps the selected preview, gives titles the first line and moves status, folder and duration below so active recordings remain identifiable. Optional chips leave the row before a name is lost. When the preview cannot fit without squeezing titles it hides first and List stays the chosen view. An explicit Columns choice remains available with horizontal navigation. | High R1 | P0 |
| REQ-013 | In a populated Time Turner page the title, date and capture controls align on one line in a wide window and the date stacks only when the window needs it. Search and expand controls are omitted when there is nothing to inspect. The four-level stack above the setup card is gone. | Medium T2 | P1 |
| REQ-014 | Time Turner keeps the action bar with Ask and Actions reachable, makes setup the first content action, returns focus to Set up Time Turner when setup is cancelled and rechecks permissions on return without automatically enabling capture. | Medium T3 | P1 |
| REQ-015 | The Vidshots empty copy states "Record a Vidshot" once, explains microphone narration and the window or region choice before selection, keeps the group centered and gives missing permissions and another activity using audio distinct recovery messages and actions. | Medium V2 | P1 |
| REQ-016 | Vidshots keeps Ask and Actions in the bottom bar, exposes the currently valid setup or capture command in the action panel and returns from the picker to Start on Escape. | Medium V3 | P1 |
| REQ-017 | A pristine Meetings library merges results and preview into one pane, keeps folder creation and All meetings as the initial scope, shows one useful total, restores the selected layout or saved view preference after creation and avoids drawing a separate "Nothing selected" pane. | Medium M1 | P1 |
| REQ-018 | Empty Meetings emphasizes primary New meeting with its Command-N key cap and secondary Import audio, keeps Command-N working outside a text field and offers Clear filters when active filters cause a filtered miss. | Medium M2 | P1 |
| REQ-019 | Empty People uses the shared borderless empty state at task weight, keeps command syntax in help rather than the body, explains local voice samples where a speaker is named and keeps any suggestion prompt control clearly quoted. | Medium P2 | P1 |
| REQ-020 | Empty Dictations defers counts, filtering and formatting tips until a dictation exists and gives a missing dictation shortcut or missing microphone permission its own actionable state. | Medium D2 | P1 |
| REQ-021 | The Dictionary suggestions row explains near its label what turning suggestions on does, and VoiceOver reads the label and the switch value together with its hint. | Medium W1 | P1 |
| REQ-022 | The compact Meetings footer drops duplicate scope context first, keeps the current scope whole in the path without a leading ellipsis and keeps the primary Open meeting command with Return, Ask Command-J and Actions Command-K. | Medium R2 | P1 |
| REQ-023 | The pristine Meetings library hides unavailable back, forward, sort and scope tools and keeps the saved view preference intact. | Low M3 | P2 |
| REQ-024 | The empty People collection hides Everyone and alphabetical sorting, keeps a reset for any active filter on a populated list, verifies keyboard activation and returns focus from a speaker route. | Low P3 | P2 |
| REQ-025 | The Dictation gesture key cap reads the current binding from settings and announces the actual key with its hold or press and release behaviour together, with the cap matching the footer key-cap language. | Low D3 | P2 |
| REQ-026 | The Dictionary empty state centers below the suggestions row, gives Import a visible focus ring as a button, lets Command-N and Shift-Command-I invoke the same actions as the controls and returns focus after cancellation. | Low W2 | P2 |
| REQ-027 | The New tags on Time Turner, Vidshots and Chat retire after their destination is visited, the count column keeps its width when hover reveals a shortcut and the same shortcut hint appears on keyboard focus. | Low S2 | P2 |
| REQ-028 | Rail symbols keep named tooltips on hover and focus, a 2 point focus ring and the Show sidebar Control-Command-S hint without adding permanent labels. | Low R3 | P2 |
| REQ-029 | The compact overlay keeps the raised 196 point surface, shadow, scrim and unchanged detail geometry, keeps the collapse toggle at a 26 point target, reveals Hide sidebar with Control-Command-S on focus, dismisses on Escape and outside click without activating the dimmed meeting, keeps Tab inside, returns focus to the rail toggle and restores the remembered wide preference at 760 points. | Low O1 | P2 |
| REQ-030 | Board ledger (parent CC-13): this child's six board rows for History, Vidshots, Library, People, Dictation and Rail and its mapping of all 23 findings are written into the machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the approved source set in `builds/audit-experimental` and preserving the other children's rows. Each board row records its unique source id and SHA-256 source hash, exact viewport, proposed region for comparisons, fixture and state, production route, owner, test, actual render and render hash, code SHA, side-by-side decision and fixes. The six rows cover every requirement REQ-001 to REQ-029 so each of the 23 findings and six board requirements maps to a row. | Parent CC-13, parent section 5.4 item 7 | P0 |

### 4.2 Cross-cutting requirements

| ID | Requirement | Priority |
|----|-------------|----------|
| CC-1 | Search highlight consistency: this child owns zero call sites in the parent ledger. The call sites in files it touches stay owned by 004 for People, Dictations and Dictionary, by 008 for Meetings and activity rows and by 011 for the list row, search bar, field hook and theme. 007 adds no private highlight, searchMatch tint, snippet helper or match count copy and consumes the 011 shared component and token if any new surface it builds shows search results. | P0 |
| CC-2 | Every dropdown, picker or menu goes through the app's `MuesliActionPanel`. No native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or new `.popover` is added. | P0 |
| CC-3 | Design-system first: all new or changed components live in the atom, molecule and organism tiers under `app/design-system` with one shared component per pattern and no page-local copies. Tokens stay in `app/design-system/tokens` and export through `tokens.json`, manifest entries live in `components.json`, every new or changed component gets its five-heading page at `app/design-system/components/<name>/README.md` per 011's A1 component folder layout, its README entry and its HTML catalogue anchor, and this child updates the sections it touches in `app/design-system/DESIGN.md` that 011 creates. | P0 |
| CC-4 | Build order: 011 lands first. This child reads the landed shared highlight, chart roles, other new tokens and DESIGN.md before its first write and consumes those names without duplicating them. | P0 |
| CC-5 | Dark only, local only, no cloud, account, sharing or sync flow. No real names, email addresses or private meeting content appear in tracked files. No em dashes and no semicolons appear in prose, docs, notes or copy. | P0 |
| CC-6 | Code follows sk-code style with inline comments that explain the durable why and never name packet, task, requirement or acceptance ids. | P0 |
| CC-7 | Accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour is preserved. Any motion or transition honours `accessibilityReduceMotion`. | P1 |
| CC-8 | Docs alignment and verification: feature catalog, manual testing playbook, changelog, ARCHITECTURE, DESIGN.md and screenshot set stay aligned with anchor, scenario, convention and README image checks at baseline. Acceptance includes re-rendering the screens with a side-by-side check against each approved board, the fork build ok line, two gate runs at zero failures with equal counts at or above 3234 tests, every automated done-check leg green and `validate.sh --strict --no-recursive` printing `RESULT: PASSED`. | P0 |
| CC-9 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. Parent CC-14, operator amendment A7. | P1 |

### 4.3 Source coverage

| Source | Kind | Requirement |
|--------|------|-------------|
| History.dc.html | Mockup board | REQ-001 |
| Vidshots.dc.html | Mockup board | REQ-002 |
| Library.dc.html | Mockup board | REQ-003 |
| People.dc.html | Mockup board | REQ-004 |
| Dictation.dc.html | Mockup board | REQ-005 |
| Rail.dc.html | Mockup board | REQ-006 |
| T1 | High | REQ-007 |
| V1 | High | REQ-008 |
| P1 | High | REQ-009 |
| D1 | High | REQ-010 |
| S1 | High | REQ-011 |
| R1 | High | REQ-012 |
| T2 | Medium | REQ-013 |
| T3 | Medium | REQ-014 |
| V2 | Medium | REQ-015 |
| V3 | Medium | REQ-016 |
| M1 | Medium | REQ-017 |
| M2 | Medium | REQ-018 |
| P2 | Medium | REQ-019 |
| D2 | Medium | REQ-020 |
| W1 | Medium | REQ-021 |
| R2 | Medium | REQ-022 |
| M3 | Low | REQ-023 |
| P3 | Low | REQ-024 |
| D3 | Low | REQ-025 |
| W2 | Low | REQ-026 |
| S2 | Low | REQ-027 |
| R3 | Low | REQ-028 |
| O1 | Low | REQ-029 |

Counts by source: 6 mockup boards, 6 High, 10 Medium and 7 Low findings, a total of 29 source requirements, the board ledger requirement REQ-030 and 9 cross-cutting requirements. Every one of the 23 findings in `AUDIT.md` is a requirement. The six approved boards and 23 findings are the approved source set this child writes as its six board rows in `../board-ledger.json`, with every requirement REQ-001 to REQ-029 mapped across the rows. No Low finding is waived or superseded because no later packet replaces these surfaces.

### 4.4 Search highlight call-site boundary

The parent ledger at `../spec.md` section 5.1 lists every call site from `rg -n -i 'highlight|searchMatch|tint' app/muesli-native/sources`. This child owns none of them. It edits `people-view.swift`, `dictations-view.swift`, `dictionary-view.swift`, `meetings-view.swift`, `activity-feed-view.swift` and `sidebar-view.swift` for other reasons, and it leaves every existing search highlight call site in those files for its owning child: 004 owns People, Dictations and Dictionary match tint, 008 owns Meetings search and activity rows, 009 owns chat find and answers, 010 owns settings and Shortcuts search, and 011 owns the shared component, token and test. The child adds no `highlighted`, `highlightTerms`, `snippetText`, `subtitleHighlights`, `searchMatch` or `MuesliMatchCount` use of its own.

### 4.5 Board notes

The approved boards live at `/Users/michelkerkmeester/muesli-recovery/builds/audit-experimental/project/` with their renders under `png/` and the findings in `AUDIT.md`. The child uses the board copy and layout as the visual source of truth: Time Turner 1440 by 900 with the 564 point card, Vidshots 1440 by 900 with the 472 point blocker card, Library 1440 by 900 with the 252 point folder column and 196 point sidebar, People 1440 by 900 with the centered borderless state, Dictation 740 by 900 with the 68 point rail and prompt key cap, Rail 740 by 900 with the 68 point rail, 672 point content, one list level and 243 point preview. The two unmocked areas are Dictionary suggestions W1 and W2, which use the existing Dictionary layout and the shared components, and the compact overlay O1, which keeps the landed 109 overlay and adds the required focus and tooltip checks. Where the board and a finding both speak, the finding names the behavior the still board cannot show, such as focus return, permission recheck, hover and keyboard hints, and the alternative recovery states for Vidshots and Dictations.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- Every requirement REQ-001 to REQ-030 and CC-1 to CC-9 is met and traced to an acceptance row, a task and a named test or render.
- The six approved boards are re-rendered at their sizes and a side-by-side check records the render path and result for each board.
- The six 007 rows in `../board-ledger.json` are complete and set equal to the six approved boards History, Vidshots, Library, People, Dictation and Rail, with source and render hashes, exact viewports, bound code SHA and Pass side-by-side decisions covering REQ-001 to REQ-029.
- Common actions stay always visible and clickable with Command-K as the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- `scripts/fork.sh build` prints its ok line and two full gate runs pass with zero failures, equal counts and at or above 3234 tests.
- The new `DesignReviewExperimentalTests` suite passes in both gates, and the design-system manifest, catalog, token export and convention suites pass.
- Every automated leg of `scripts/done-check.sh` passes. Only Manual and VoiceOver rows tied to the installed app remain open for the operator.
- `validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental --strict --no-recursive` prints exactly one `RESULT: PASSED`.
- No private search tint is added, no non-MuesliActionPanel menu appears, no raw design value is added to a counted file and all prose is free of em dashes and semicolons.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Impact | Mitigation |
|------|--------|------------|
| 011 has not landed the shared highlight, tokens or DESIGN.md when this child starts | The child could duplicate or miss shared names | Read 011's landed files before the first write and record any missing name as a requirement for 011, never as a private raw value or copy |
| 008 owns adjacent Meetings findings from audit-browse | Conflicting compact rail and empty library contracts | This child lands the approved audit-experimental Rail and Library contract first, and 008 reads it before changing the same files |
| The shared files carry search call sites owned by 004 and 008 | A broad edit could accidentally change match tint or counts | Keep the search boundary explicit in every task, verify no added highlight or tint use in the diff |
| A new component changes the manifest, README, HTML and gallery in four places | Design-system catalog or manifest tests fail | Register `MuesliUpdateBadge`, `MuesliKeyCap` prompt size and `MuesliNotice` blocker together with their component pages and gallery shots in one task |
| The design-system ratchet counts raw literals in touched main-window files | New page code raises a baseline row and fails `DesignSystemConventionTests` | Use theme roles and existing component slots, keep component-local metrics in the design-system files and refresh the baseline only downward |
| The audit-experimental workspace is outside the repository | The build lane could miss the approved boards | Read the six `.dc.html` boards, `AUDIT.md` and `DESIGN-NOTES.md` from `/Users/michelkerkmeester/muesli-recovery/builds/audit-experimental/` in Setup and record the board hashes in `scratch/` |
| Manual checks need the installed app | The done-check cannot close those rows automatically | Keep manual and VoiceOver rows in `scratch/manual.md` as the only allowed FAILs and name them in acceptance criteria |
| The six board ledger rows are incomplete, disagree with the approved boards or omit a hash or code SHA | The child cannot close under parent CC-13 | The ledger task writes the six rows into `../board-ledger.json` with source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and requirement ids, and done-check leg 9 asserts set equality with History, Vidshots, Library, People, Dictation and Rail |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The six boards in `/Users/michelkerkmeester/muesli-recovery/builds/audit-experimental/project/` are the visual source of truth, with `AUDIT.md` and `DESIGN-NOTES.md` naming the behavior the still boards cannot show. The child reuses `MuesliEmptyState`, `MuesliCard`, `MuesliListRow`, `MuesliActionBar`, `MuesliActionPanel`, `MuesliPaneHeader`, `MuesliKeyCap`, `MuesliNotice`, `MuesliBadge` and the sidebar components. The only new shared component is `MuesliUpdateBadge`, and the only changed shared components are the prompt size on `MuesliKeyCap` and the blocker presentation on `MuesliNotice`. All styling uses `MuesliTheme` roles, `rem` steps and the shared component metrics. The shared search highlight stays 011's single definition and this child adds no search match style. The six 007 board rows in `../board-ledger.json` pin the approved source ids and hashes, viewports, render paths and hashes, code SHA and Pass side-by-side decisions, and map every requirement REQ-001 to REQ-029. Common actions stay always visible and clickable with Command-K as the power path and no common action reachable only through a shortcut menu.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken in this non-interactive planning run, pending the operator:

1. Child number 007 is phase 7 of 11, builds after 006 and before 008, and keeps the parent map row text "Planned: child planned in the design wave on 2026-12-19, build not started".
2. A full Level 2 packet includes `acceptance-criteria.md` in addition to the files listed in the dispatch brief, because the parent spec requires it and the closure gate reads it.
3. The component plan is `MuesliUpdateBadge` as a new atom, the prompt size on `MuesliKeyCap`, the blocker presentation on `MuesliNotice` and reuse of `MuesliEmptyState`. If 011 lands an overlapping shared component first, this child consumes 011's name and records the mapping in its implementation summary.
4. No new exported global token is required at planning: the boards use existing colour, type, spacing and radius roles. Any shared role the build finds necessary is added to `app/design-system/tokens/muesli-theme.swift` and exported to `tokens.json`, while component-local metrics stay in design-system component files.
5. The new suite is `DesignReviewExperimentalTests` in `design-review-experimental-tests.swift`, registered in `scripts/fork.sh` `TEST_FILTERS`.
6. The test floor is 3234 tests from the last recorded full gate on the integration line, pending the two build gates.
7. At 740 points the Rail board keeps the 243 point preview beside one list level. Below that, when the preview would squeeze titles, the preview hides first and List remains selected. This covers the 600 point audit render and hands the compact rail contract to 008.
8. The catalog anchor checker reports 40 pre-existing violations on unrelated entries at `bb70798c`. This child refreshes the anchors its own edits shift and does not raise that baseline.
9. Manual and VoiceOver checks that need the installed app remain deferred to the operator and are the only allowed open items in the child done-check.
10. Local planning commits use no `--no-verify`, no attribution lines and no push.
11. The six 007 rows of `../board-ledger.json` use `child` `007-sidebar-empty-and-experimental` with snake_case `source_id`, `source_hash`, `viewport`, `region`, `fixture`, `state`, `route`, `owner`, `test`, `render_path`, `render_hash`, `code_sha`, `side_by_side` and `fixes`, with `code_sha` the build commit whose tree was rendered and `fixes` listing every requirement id the row covers.
12. The build forks from the 011 foundation commit recorded in `scratch/011-contract.md` as `foundation=<40 hex commit>`, and done-check reads that SHA as its base and recaptures the native menu boundary counts from it.

Open questions for the operator: none blocking. The manual and VoiceOver rows are recorded in the checklist and named at build time in `scratch/manual.md`.
<!-- /ANCHOR:questions -->
