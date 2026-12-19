---
title: "Tasks: Phase 009: chat window"
description: "The ordered task list for the chat window redesign, one action per line with the file it changes and a Verify clause with its expected result."
trigger_phrases:
  - "chat window tasks"
  - "chat window redesign tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 009: chat window

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Open, to do in the build lane |
| `[x]` | Done, with the evidence named on the line |
| `[P]` | Can run beside another task that touches a different file |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and shared contract

- [ ] T001 Read the six approved boards in `builds/audit-chat/project/`, `builds/audit-chat/png/`, `builds/audit-chat/AUDIT.md` and `DESIGN-NOTES.md`, and write one row per board and finding into `scratch/source-map.md` (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/source-map.md`). Verify: `rg -o '(High|Medium|Low) [A-M][0-9]' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/source-map.md | sort -u | wc -l` prints 30.
- [ ] T002 Read the landed 011 shared highlight, token and match count types and record them in `scratch/011-names.txt` with line 1 the 40-character 011 commit sha, line 2 `highlight=<Swift type>`, line 3 `count=<Swift type>` and line 4 the theme token name (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/011-names.txt`). Verify: `grep -Eq '^[0-9a-f]{40}$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/011-names.txt && grep -Eq '^highlight=.+$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/011-names.txt && grep -Eq '^count=MuesliMatchCount$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/011-names.txt` exits 0.
- [ ] T003 Capture the lane start baseline from the build head into `scratch/baseline.txt` (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/baseline.txt`). Verify: `grep -Eq 'Test run with [0-9]+ tests in [0-9]+ suites passed' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/baseline.txt` exits 0 and the test count is at or above 3179.
- [ ] T004 Copy the six approved board files, `canvas.json` and `DESIGN-NOTES.md` into `mockups/` with invented fixture copy and no images (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/`). Verify: `ls specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/DESIGN-NOTES.md specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/project/Draft.dc.html specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/project/Docked.dc.html specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/project/Overlay.dc.html specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/project/Slash.dc.html specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/project/Manager.dc.html specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/project/Terminal.dc.html specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups/project/canvas.json | wc -l` prints 8 and `git ls-files specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/mockups | grep -Eiq '\.(png|jpe?g|gif|webp|avif)$'` exits 1.
- [ ] T005 Read the landed 011 and 008 changes to shared files and record the contracts in `scratch/shared-contract.md` (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/shared-contract.md`). Verify: `rg -q 'MuesliListRow' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/shared-contract.md && rg -q 'MuesliActionPanel' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/shared-contract.md && rg -q 'MuesliSidePanel' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/shared-contract.md` exits 0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### Chat window, history and settings

- [ ] T006 Make the fresh draft and saved conversation share one session identity: clear history selection on New chat, bind plate, title and messages to the same saved ID on resume, reconcile delete of the active chat, and keep keyboard traversal sound (`app/muesli-native/sources/muesli-native-app/chat-window-controller.swift`, `meeting-chat-view.swift`, `chat-popover-chrome.swift`, `app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatWindowControllerTests` prints `passed` and exits 0 and `rg -q 'draftClearsHistorySelection' app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift` exits 0.
- [ ] T007 Rebuild the history sidebar to the Draft board: drop the Recent heading, keep the search row, day headings once, two-line rows with message count and time below the title, fixed footer with count, Actions and the ⌘K key cap, empty library versus no match states, and the pane invitation with the @ and / hint (`app/muesli-native/sources/muesli-native-app/chat-popover-chrome.swift`, `chat-index-layout.swift`, `chat-popover-metrics.swift`, `design-system/molecules/muesli-list-row.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatPopoverLayoutTests` prints `passed` and exits 0 and `rg -q 'historyMetaSitsBelowTitle' app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift` exits 0.
- [ ] T008 Rebuild the docked settings inspector: This chat badge, Esc key cap, Meeting context picker then Search saved meetings switch and explanation, Model note, Provider default and Custom creativity with the slider only under Custom, Instructions and notice copy, Reset and Use for new chats footer, and the wider scope beside the full meeting chip in the composer (`app/muesli-native/sources/muesli-native-app/chat-settings-inspector.swift`, `chat-popover-metrics.swift`, `meeting-chat-view.swift`, `muesli-segmented-control.swift`, `muesli-stepped-slider.swift`, `app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatModelSettingsTests` prints `passed` and exits 0 and `rg -q 'settingsScopeSwitchSitsUnderMeeting' app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift` exits 0.
- [ ] T009 Add the settings overlay rule: dock only when the window has room for the 268 pt history, a 420 pt minimum conversation column and the 300 pt panel (the approved Docked board at 1040 pt is the reference), overlay below that width, hide history temporarily at the 720 pt default so the conversation gets 420 pt, draw the light scrim with outside-click and Escape dismissal, contain Tab in the overlay and restore sidebar state, scroll position and trigger focus (`app/muesli-native/sources/muesli-native-app/muesli-side-panel.swift`, `meeting-chat-view.swift`, `chat-window-controller.swift`, `chat-popover-metrics.swift`, `app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatModelSettingsTests` prints `passed` and exits 0 and `rg -q 'settingsOverlayHidesHistoryAt720' app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift` exits 0.

### Answers, models, markdown and search highlight

- [ ] T010 Make the streaming answer and Escape order honest: place the status beside the Stop square with a Stop label or Escape hint, close Find first then stop and keep partial text and return focus to the draft, keep waiting and first-token states readable outside the last-line fade and honor Reduce Motion, drop the empty-state glyph at 202 pt height before shrinking the 44 pt composer, unify the shortcut hint copy, and make the dimmed model, attachment removal and plus controls read as unavailable while an answer streams (pinned by `dimmedControlsReadUnavailable`) (`app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift`, `chat-popover-chrome.swift`, `chat-popover-metrics.swift`, `app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatPopoverLayoutTests` prints `passed` and exits 0 and `rg -q 'escapeClosesFindThenStopsAndKeepsPartial' app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift` exits 0 and `rg -q 'dimmedControlsReadUnavailable' app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift` exits 0.
- [ ] T011 Rebuild the model picker: open on the current model, pin its name above results, label the two Return actions with verbs, align capability badges to the trailing edge, keep the disclosure chevron on the focused row, carry keys in the footer, and handle a filtered list with no current model and Escape back to the trigger (`app/muesli-native/sources/muesli-native-app/chat-model-picker.swift`, `chat-model-catalog.swift`, `meeting-chat-view.swift`, `app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatModelPickerTests` prints `passed` and exits 0 and `rg -q 'pickerOpensOnCurrentModel' app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift` exits 0.
- [ ] T012 Fix the markdown answer: underline links with a keyboard focus treatment, add space before parent headings, wrap long commands and wide tables at 420 pt, expose read-only task checked state as text to VoiceOver and keep task glyphs out of the tab order, tighten the gaps before an answer and its first bullet, and expose Copy for selected answer text through Actions and the keyboard (pinned by `markdownSelectionExposesCopy` in `ChatAnswerMarkdownTests`) (`app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift`, new `app/muesli-native/tests/muesli-tests/chat-markdown-answer-tests.swift`, `scripts/fork.sh`). Verify: `rg -q 'ChatAnswerMarkdownTests' scripts/fork.sh` exits 0, `swift test --package-path app/muesli-native --filter ChatAnswerMarkdownTests` prints `passed` and exits 0 and `rg -q 'markdownSelectionExposesCopy' app/muesli-native/tests/muesli-tests/chat-markdown-answer-tests.swift` exits 0.
- [ ] T013 Adopt the 011 shared search highlight and match count style in the chat answer, Find in chat and slash search, and delete the private tinting: remove `MeetingChatView.highlighted` and the `MuesliTheme.searchMatch` write from `meeting-chat-response-view.swift`, remove the `SearchExcerptHighlight.terms` and `.attributed` calls from `meeting-chat-view.swift`, replace `findHighlightsAnswers` with `findUsesSharedHighlight`, and use the landed names from `scratch/011-names.txt` (`app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift`, `meeting-chat-view.swift`, `app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift`). Verify: `rg -n 'MeetingChatView\.highlighted|SearchExcerptHighlight|MuesliTheme\.searchMatch' app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift` prints nothing and `rg -q 'findUsesSharedHighlight' app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift` exits 0.

### Skills menu, slash list and Manage skills

- [ ] T014 Rebuild the header skills menu: shorten the tip to one compact sentence, reserve the preview footer for inputs such as a topic, stop truncating the selected description, keep Manage… in a fixed footer, show a selected plate on the open trigger distinct from the model glyph, name Skills and / in its tooltip, and keep keyboard focus in the search field after dismissing the tip (`app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift`, `meeting-chat-view.swift`, `chat-popover-chrome.swift`, `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatSkillsPanelTests` prints `passed` and exits 0 and `rg -q 'skillsTipKeepsFocusInSearch' app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift` exits 0.
- [ ] T015 Rebuild slash search: anchored panel above the composer in `MuesliActionPanel` with Insert skill, Keep /sum and Esc header, Insert ↵, Review before sending, New…, Import… and Manage… footer, prefix-first ranking, shared highlight matches, whole rows at rest and independent list scroll, Send suppressed while open, Return inserts for review and Escape keeps the literal draft (`app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift`, `meeting-chat-view.swift`, `design-system/organisms/muesli-action-panel.swift`, `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatSkillsSlashTests` prints `passed` and exits 0 and `rg -q 'slashRanksTitlePrefixesFirst' app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift` exits 0.
- [ ] T016 Rebuild Manage skills: label the checkbox column In menu, render the exact approved board hidden sentence "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills." so hidden skills remain searchable, remove the duplicate visibility toggle, move the editing rule beside Duplicate to edit…, make the instructions box taller with a visible scroll cue, give reorder, visibility and detail separate keyboard targets and restore focus after Done (`app/muesli-native/sources/muesli-native-app/chat-skills-manager-view.swift`, `chat-skills-menu.swift`, `muesli-list-components.swift` reorderable row, `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter ChatSkillsPanelTests` prints `passed` and exits 0 and `rg -q 'hiddenSkillStaysSearchable' app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift` exits 0 and `rg -q 'Hidden from the Skills menu' app/muesli-native/sources/muesli-native-app/chat-skills-manager-view.swift app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift` exits 0.

### Terminal and private mode

- [ ] T017 Rebuild the Terminal setup face: split the permanent notice into the provider lead and the permission and enforcement sentence without literal backticks, add the separate Link your entire meeting library row with its consequence and Prepare folder action, keep Start shell separate with the caption of what it launches, middle-truncate paths with full path on focus, hover and VoiceOver, give the two Change buttons distinct accessible names and handle preparation failure and already-prepared states (`app/muesli-native/sources/muesli-native-app/agent-terminal-screen.swift`, `agent-terminal-start-policy.swift`, `app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter AgentTerminalGuardrailTests` prints `passed` and exits 0 and `rg -q 'terminalNoticeNamesLibraryLink' app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift` exits 0.
- [ ] T018 Rebuild the private-mode Terminal face: lead with "Private mode is on" and a second line that names Terminal unavailable and where to review the setting without turning it off, announce the mode change, remove hidden Start and setup controls from keyboard navigation, and decide, test and state what happens to an existing shell (`app/muesli-native/sources/muesli-native-app/agent-terminal-screen.swift`, `agent-terminal-start-policy.swift`, `chat-window-controller.swift`, `app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter AgentTerminalGuardrailTests` prints `passed` and exits 0 and `rg -q 'privateModeLeadsAndAnnounces' app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift` exits 0.

### Design system, docs and renders

- [ ] T019 Add the chat window layout, history, overlay scrim and panel tokens to the theme and export them to `tokens.json`, and update the chat sections of `app/design-system/DESIGN.md` that 011 created (`app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift`, `app/design-system/tokens/tokens.json`, `app/design-system/DESIGN.md`). Verify: `swift test --package-path app/muesli-native --filter DesignTokenExportTests` prints `passed` and exits 0.
- [ ] T020 Update the shared component entries and pages for the changed chat components following 011's A1 component folder layout: `MuesliListRow` secondary meta line, `MuesliSidePanel` scrim, focus containment, badge and key cap, `MuesliActionPanel` header and footer slots, reorderable row checks and shared highlight, and the Provider default rule for `MuesliSegmentedControl` and `MuesliSteppedSlider`, with the manifest `page` of each changed entry set to its A1 component folder README page (`app/design-system/components.json`, `app/design-system/components/list-row/README.md`, `app/design-system/components/side-panel/README.md`, `app/design-system/components/action-panel/README.md`, `app/design-system/components/stepped-slider/README.md`, `app/design-system/components/segmented-control/README.md`, `app/design-system/README.md`, `app/design-system/muesli-design-system.html`, `app/design-system/DESIGN.md`). Verify: `swift test --package-path app/muesli-native --filter DesignSystemManifestTests` prints `passed` and exits 0, `swift test --package-path app/muesli-native --filter DesignSystemConventionTests` prints `passed` and exits 0, `ls app/design-system/components/{list-row,side-panel,action-panel,stepped-slider,segmented-control}/README.md | wc -l` prints 5 and `bash specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scripts/done-check.sh 2>&1 | grep -c '^OK design system'` prints 1.
- [ ] T021 Update the product docs: feature catalog chat and Terminal entries, manual testing playbook scenarios, changelog, changelog index and architecture notes (`app/feature-catalog/meeting-chat/`, `app/feature-catalog/app-shell/agent-terminal.md`, `app/manual-testing-playbook/meeting-chat/`, `app/manual-testing-playbook/app-shell/agent-terminal.md`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`). Verify: the four checkers print the lane baseline counts recorded in `scratch/baseline.txt`, with catalog `violations=1`, playbook `violations=0`, convention `violations=0` and image check `RESULT: PASS`.
- [ ] T022 Add or update the screenshot render states for the six boards and private mode, re-render the full set with `MUESLI_SCREENSHOT_RENDER=1`, rebuild `index.md` and `contact-sheet.html`, and record the side-by-side check against each approved board with render paths and result in `scratch/board-check.md` (`app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/`, `specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/board-check.md`). Verify: `python3 specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS` and `rg -c '^\| (Draft|Docked|Overlay|Slash|Manager|Terminal)' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/board-check.md` prints 6.

### Visible common actions

- [ ] T023 Keep common actions always visible and clickable in every surface this child changes per parent CC-14: the chat history footer keeps its visible Actions button and ⌘K key cap through `MuesliActionBar`, the settings footer keeps Reset and Use for new chats, the slash list keeps Insert, Review before sending, New…, Import… and Manage… in its fixed footer, the skills manager keeps Import SKILL.md…, New skill, Done, Duplicate to edit… and Open in Templates visible, the Terminal keeps Change…, Prepare folder and Start shell visible, no common action is reachable only through a shortcut menu, and Return stays reserved for typing with the slash list inserting for review instead of sending (`app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift`, `chat-popover-chrome.swift`, `chat-popover-metrics.swift`, `chat-settings-inspector.swift`, `chat-skills-menu.swift`, `chat-skills-manager-view.swift`, `agent-terminal-screen.swift`, `design-system/organisms/muesli-action-bar.swift`). Verify: `bash specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scripts/done-check.sh 2>&1 | grep -c '^OK common actions'` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T024 Run the fork build on the final app tree and record `scratch/build.log` with `head=<full sha>`, the `ok` line and `build exit=0` (`scripts/fork.sh`, `specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/build.log`). Verify: `grep -Eq '^ok[[:space:]]+[^:]+: signature, com\.muesli\.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/build.log` exits 0 and `grep -c '^build exit=0$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/build.log` prints 1.
- [ ] T025 Run the gate twice from the final tree and record `scratch/gate1.log` and `scratch/gate2.log`, each with `head=<full sha>` and `gate exit=0` (`scripts/fork.sh`, `specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/gate1.log`, `scratch/gate2.log`). Verify: both logs end with `gate exit=0 seconds=<number>`, both hold `Test run with <n> tests in <m> suites passed` with equal `<n>` at or above the baseline in `scratch/baseline.txt`, and neither holds a failed suite or test.
- [ ] T026 Validate the packet with the strict no-recursive validator and record its `RESULT: PASSED` line (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window --strict --no-recursive` prints exactly one `RESULT: PASSED`.
- [ ] T027 Run `scripts/done-check.sh` on the closed tree and make every automated leg pass (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scripts/done-check.sh`). Verify: `bash specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scripts/done-check.sh | grep '^FAIL' | grep -Ev '^FAIL (Manual|VoiceOver): '` prints nothing.
- [ ] T028 Mark the checklist rows with evidence and write `implementation-summary.md` when the work lands (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/checklist.md`, `implementation-summary.md`). Verify: `rg -n '^- \[ \] CHK-' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/checklist.md` lists only the operator Manual and VoiceOver row and `validate.sh` prints `RESULT: PASSED`.
- [ ] T029 Record the operator's manual and VoiceOver walkthrough as open rows in `scratch/manual.md`, after an install when nothing is recording (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/manual.md`). Verify: `rg -q '^- \[ \] (Manual|VoiceOver): ' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/manual.md` exits 0.
- [ ] T030 Write this child's six board rows for Draft, Docked, Overlay, Slash, Manager and Terminal into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` as entries in the top-level `boards` list with `child` set to `009-chat-window`, preserving the other children's rows. Each row records `board` as the board name, the unique `source_id` `builds/audit-chat/project/<Board>.dc.html` and its SHA-256 `source_hash`, exact `viewport` (`720x313` Draft, `1040x760` Docked, `720x760` Overlay, `720x620` Slash, `760x600` Manager, `720x760` Terminal), proposed `region` for comparisons, `fixture`, `state`, production `route`, `owner`, `test`, actual `render_path` under `app/assets/screenshots/screens/dark/` (`19c-chat-window-sidebar.png`, `19f-chat-settings-docked.png`, `19g-chat-settings-overlay.png`, `19j-chat-skills-slash.png`, `19k-chat-skills-manager.png`, `19l-chat-window-terminal.png`) and its SHA-256 `render_hash`, `code_sha` the 40 hex build commit whose tree was rendered, `side_by_side` `Pass` with any difference and its fix named in `fixes`, and `fixes` a list naming every requirement id the row covers so REQ-001 to REQ-036 map across the six rows (REQ-051, parent CC-13) (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0 and `bash specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger'` prints 1.
- [ ] T031 Mistral review of the component architecture through `cli-mistral-vibe`, after reading `.skilled/skills/system-cli-orchestration/cli-mistral-vibe/SKILL.md`, with every finding triaged in `scratch/review.md` under the heading `## Component architecture`, a `REVIEWED-HEAD` line at the final commit and each finding marked fixed, rejected with a reason or deferred with no open P0 or P1 (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md`). Verify: `rg -q '^## Component architecture$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md && grep -Eq '^REVIEWED-HEAD [0-9a-f]{40}$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md` exits 0 and no row in that section is an open P0 or P1.
- [ ] T032 Mistral review of the code style through `cli-mistral-vibe`, with every finding triaged in `scratch/review.md` under the heading `## Code style`, a `REVIEWED-HEAD` line at the final commit and each finding marked fixed, rejected with a reason or deferred with no open P0 or P1 (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md`). Verify: `rg -q '^## Code style$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md && grep -Eq '^REVIEWED-HEAD [0-9a-f]{40}$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md` exits 0 and no row in that section is an open P0 or P1.
- [ ] T033 Mistral review of the code comments through `cli-mistral-vibe`, with every finding triaged in `scratch/review.md` under the heading `## Comments`, a `REVIEWED-HEAD` line at the final commit and each finding marked fixed, rejected with a reason or deferred with no open P0 or P1 (`specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md`). Verify: `rg -q '^## Comments$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md && grep -Eq '^REVIEWED-HEAD [0-9a-f]{40}$' specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scratch/review.md` exits 0 and no row in that section is an open P0 or P1.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- The three Mistral review tasks T031 to T033 are the last tasks and each section in `scratch/review.md` has no open P0 or P1.
- T029 is the operator's after an install when nothing is recording.
- Every requirement in `spec.md` (REQ-001 to REQ-052) is met and cited in `acceptance-criteria.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
- **Parent spec**: `../spec.md`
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

- [ ] CHK-101 [P0] Requirements documented in `spec.md` for the six boards, 6 High, 15 Medium, 9 Low and 16 cross-cutting rules including CC-13 board ledger and CC-14 visible common actions
- [ ] CHK-102 [P0] Approach defined in `plan.md` and the approved boards copied into `mockups/`
- [ ] CHK-103 [P1] 011 names recorded in `scratch/011-names.txt` and the lane baseline captured in `scratch/baseline.txt`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] Convention checker reports 0 violations
- [ ] CHK-111 [P1] Theme roles and shared tokens only in new and changed code, no raw value
- [ ] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [ ] CHK-113 [P0] No new native dropdown, menu, picker or context menu is added
- [ ] CHK-114 [P1] Private chat search tinting is deleted and the 011 shared highlight and count style are adopted in answer, find and slash search
- [ ] CHK-115 [P0] Common actions stay always visible and clickable in every changed chat and Terminal surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] The named chat tests pass and any new suite is in `TEST_FILTERS`
- [ ] CHK-121 [P0] `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemConventionTests` and `DesignTokenExportTests` pass
- [ ] CHK-122 [P0] Two gate runs pass with zero failures and equal counts at or above the lane baseline
- [ ] CHK-123 [P1] `check_set.py` passes and the side-by-side board check is recorded in `scratch/board-check.md`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P1] No colleague name, private meeting title, email address or real fixture in a tracked file
- [ ] CHK-131 [P1] No third-party reference image is tracked under the packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Feature catalog, playbook, changelog, README and ARCHITECTURE aligned and the four checkers at baseline
- [ ] CHK-141 [P0] `components.json`, A1 component folder README pages, README, HTML catalogue and `DESIGN.md` aligned
- [ ] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
- [ ] CHK-143 [P1] Mistral review of the component architecture completed with findings triaged in `scratch/review.md`
- [ ] CHK-144 [P1] Mistral review of the code style completed with findings triaged in `scratch/review.md`
- [ ] CHK-145 [P1] Mistral review of the comments completed with findings triaged in `scratch/review.md`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Shared component changes live in their atom, molecule or organism file, with no page-local copies
- [ ] CHK-151 [P1] Packet docs, scripts, mockups and scratch logs live in the packet folder, and the build lane adds only 009's six rows to `../board-ledger.json` while preserving the other children's rows
- [ ] CHK-160 [O] Manual and VoiceOver rows in `scratch/manual.md`, the operator's after an install when nothing is recording
- [ ] CHK-161 [P0] The six board rows Draft, Docked, Overlay, Slash, Manager and Terminal are complete in `../board-ledger.json`, set equal to the six approved `builds/audit-chat` boards, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and all 30 findings mapped in `fixes`
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

Planned packet: all verification items are open until the build lane runs them. The acceptance verdict stays Unmet until the build closes with the evidence named in `acceptance-criteria.md`.
<!-- /ANCHOR:summary -->
