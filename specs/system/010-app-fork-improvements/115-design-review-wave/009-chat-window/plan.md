---
title: "Implementation Plan: Phase 009: chat window"
description: "How the chat window redesign lands: the shared 011 search highlight and count style, fresh draft and history identity, the docked and overlay settings inspector, the slash list and Manage skills sheet, the Terminal and private-mode faces, the design system and docs updates, re-rendered boards, two gates and the done-check."
trigger_phrases:
  - "chat window redesign plan"
  - "chat settings overlay plan"
  - "chat slash search plan"
  - "agent terminal plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 009: chat window

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by `~/transcriber-recovery/q061-work/bin/gate.sh` |
| **Clone** | Planning on branch `design-009` from `bb70798c`. The build lane branches after 011 to 008 land and records its start head in `scratch/baseline.txt` |
| **Design source** | `builds/audit-chat` six approved boards, `AUDIT.md` and `DESIGN-NOTES.md` |
| **Shared foundation** | 011 shared search highlight, match count style, shared components, DESIGN.md and tokens |

### Overview

The chat window is built from `MeetingChatView` and the shared chrome in `chat-popover-chrome.swift`, with pure rules in `chat-popover-metrics.swift` and `chat-index-layout.swift`, settings in `chat-settings-inspector.swift`, the model picker in `chat-model-picker.swift`, the skills model and sheet in `chat-skills-menu.swift` and `chat-skills-manager-view.swift`, and the Terminal face in `agent-terminal-screen.swift` and `agent-terminal-start-policy.swift`. The plan makes the session identity rules honest, rebuilds the history, settings, slash, manager, markdown and Terminal states to the six approved boards, adopts the 011 shared highlight and count style and deletes the private tinting, keeps common actions always visible and clickable per CC-14, updates the shared components and design-system docs it changes in the A1 component folders 011 lands, then re-renders the screens, checks them side by side against the boards, writes 009's six board rows into `../board-ledger.json`, runs the build, two gates and the done-check.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- The six approved boards in `builds/audit-chat` and all 30 findings are read and mapped to the requirements in `spec.md`.
- 011 has landed and the shared highlight type, token and count style names are recorded in `scratch/011-names.txt`.
- The diffs and landed contracts from 011 and 008 for shared files (`TranscriberListRow`, `TranscriberActionPanel`, `TranscriberSidePanel`, `meeting-chat-view.swift`) are read.
- The lane baseline is captured in `scratch/baseline.txt` and the board files are copied into `mockups/` with invented fixture copy and no real names.

### Definition of Done

- The fork build prints its `ok` line with build exit 0 under a head bound to the changed code.
- Two full gate runs pass with zero failures, equal test counts and at or above the captured baseline (the planning floor is 3179 tests).
- The chat screens are re-rendered at the approved sizes and `scratch/board-check.md` records a side-by-side check for each approved board with render paths and result.
- `scripts/check_set.py` passes with plain `python3` and the four doc checkers keep their baselines.
- `scripts/done-check.sh` shows no automated FAIL. Only Manual and VoiceOver rows tied to the installed app remain open for the operator.
- `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`.
- The checklist has its rows for the Mistral reviews of component architecture, code style and comments and `scratch/review.md` has no open P0 or P1 finding.
- Common actions stay always visible and clickable in every changed chat and Terminal surface, Command-K remains the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- 009's six board rows for Draft, Docked, Overlay, Slash, Manager and Terminal are complete in `../board-ledger.json`, set equal to the six approved `builds/audit-chat` boards with source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and all 30 findings mapped in `fixes`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- **Session identity and fresh draft.** One selection source: a fresh draft has no saved session ID and no selected row. History row, header title and messages all bind to the same saved ID. `ChatWindowModel` and `MeetingChatView` clear the selection on New chat, reconcile it on delete and on resume, and keep keyboard traversal on the same list order.
- **History sidebar.** `ChatHistorySidebar` keeps the 268 pt width, drops the "Recent" heading to match Draft, leads with the 42 pt search row, draws day headings through `TranscriberListSectionHeader` and rows through `TranscriberListRow` with a secondary metadata line below the title. `ChatIndexLogic` splits the section title (once per day) from the row meta (message count and time), keeps the fixed 36 pt action footer, and distinguishes an empty library from a search with no matches. The empty pane shows the chat glyph, "What would you like to know?" and "Use @ to add a meeting or / to choose a skill.".
- **Settings inspector and layout.** `ChatSettingsInspector` uses `TranscriberSidePanel` with a header badge ("This chat") and a key cap, places the Search saved meetings switch directly under the Meeting context picker with its explanation, renames the save action to "Use for new chats", and shows Provider default as a distinct creativity state with the slider only under Custom. The composer row reflects the wider scope with the search glyph and "Can search all meetings" beside the full meeting chip. `ChatPopoverMetrics` and `ChatWindowModel` dock the panel when the window has room for the 268 pt history, at least a 420 pt conversation column and the 300 pt panel (the approved Docked board at 1040 pt is the reference). Below that width the panel overlays. At the 720 pt default with the overlay open, history hides temporarily, the conversation reflows to 420 pt, a light scrim dims the reading area and Tab stays inside the overlay. Dismissal restores sidebar state, scroll position and focus on the Settings trigger.
- **Shared search highlight and counts.** 011 owns the one search highlight component, theme token and `TranscriberMatchCount` style. `meeting-chat-response-view.swift` uses the shared component for answer runs and deletes `MeetingChatView.highlighted` and the `TranscriberTheme.searchMatch` write. `meeting-chat-view.swift` deletes the `SearchExcerptHighlight.terms` and `.attributed` calls and uses the shared highlight for Find in chat questions and answers and for slash search matches. `chat-popover-layout-tests.swift` replaces `findHighlightsAnswers` with a shared-highlight assertion. The selection plate, citation highlight and playback tint stay separate states.
- **Find, Escape and streaming.** Escape order stays one shared sequence: close Find first, then close the inspector or dismiss a menu, then stop an answer, then close the panel or window. Stopping keeps the partial text and returns focus to the draft. While an answer streams, the status sits beside the Stop square with a visible Stop label or Escape hint, the dimmed model, attachment removal and plus controls read as unavailable (pinned by `dimmedControlsReadUnavailable`), and the waiting copy and first-token fade honor Reduce Motion. The composer hint and tooltip use one shortcut description, and at 202 pt height the empty-state glyph drops before the 44 pt composer shrinks.
- **Model picker.** `ChatModelPickerSections` opens with the current model in view, pins the current model name above the results, and labels the two Return actions with verbs (choose for this chat and make the default for new chats). Capability badges align to the trailing edge independent of name length, the settings disclosure chevron stays on the focused row, the footer carries the key legend, and a filtered empty result and Escape back to the trigger are handled.
- **Skills menus.** `ChatSkillsMenu` ranks title word prefixes first, then description matches and embedded-letter matches, and exposes the shared highlight terms for rows and descriptions. The skills menu shortens the tip, reserves the preview for inputs such as a topic, and keeps Manage… in a fixed footer. The slash list renders in `TranscriberActionPanel` with header "Insert skill", "Keep /sum" and Esc, footer "Insert ↵", "Review before sending", "New…", "Import…" and "Manage…", whole rows at rest and its own scroll. Send is suppressed while the list is open, Return inserts for review and Escape keeps the literal draft.
- **Manage skills.** `ChatSkillsManagerView` labels the checkbox column "In menu", states in the detail sentence exactly "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills." so hidden skills stay searchable, removes the duplicate visibility toggle, moves the editing rule beside Duplicate to edit…, makes the read-only instructions box taller with a visible scroll cue, and gives reorder, visibility and detail separate keyboard targets. Focus returns to the opener after Done. A hidden skill such as Hiring still appears in slash search and Skills search with the Hidden badge.
- **Markdown answers.** `MeetingChatAnswerView` underlines links and gives them a keyboard focus treatment, adds space before parent headings instead of shrinking another heading, wraps long commands and wide tables at 420 pt, marks read-only task glyphs in the accessibility layer out of the tab order, tightens the gaps before the answer and its first bullet, and exposes Copy for selected answer text through Actions and the keyboard (pinned by `markdownSelectionExposesCopy` in `ChatAnswerMarkdownTests`).
- **Terminal and private mode.** `AgentTerminalContentNotice` and `AgentTerminalSetupView` split the notice into the provider lead and the permission and enforcement sentence, add the separate "Link your entire meeting library" row with its consequence and Prepare folder action, keep Start shell separate with the caption of what it launches, middle-truncate paths with the full path available to focus, hover and VoiceOver, give both Change buttons distinct accessible names, and handle preparation failure and already-prepared states. `AgentTerminalDisabledView` leads with "Private mode is on" and a second line naming Terminal unavailable and where to review the setting. A mode change announces the disabled state, removes hidden setup and Start controls from keyboard navigation, and records and tests what happens to an existing shell.
- **Design system and tokens.** 009 adds or updates the chat layout, history row, overlay scrim and scrim metrics as named token roles and exports them to `tokens.json`. `TranscriberListRow`, `TranscriberSidePanel`, `TranscriberActionPanel` (including its reorderable row part), `TranscriberSteppedSlider` and `TranscriberSegmentedControl` receive their entries, their A1 component folder README pages `app/design-system/components/<name>/README.md` (list-row, side-panel, action-panel, stepped-slider and segmented-control), README sections and HTML specimens. The sections 011 creates in `app/design-system/DESIGN.md` that this packet touches (type scale, spacing, radii, component tiers, search highlight, dark theme rules, chat window layout) are updated in the same change.
- **Visible common actions.** Per parent CC-14, common actions stay always visible and clickable in each changed surface's footer or action bar: the chat history footer draws Actions through `TranscriberActionBar` with its Command-K key cap, the settings footer keeps Reset and Use for new chats, the slash list keeps Insert, Review before sending, New…, Import… and Manage… in its fixed footer, the skills manager keeps Import SKILL.md…, New skill, Done, Duplicate to edit… and Open in Templates visible, and the Terminal keeps Change…, Prepare folder and Start shell visible. No common action is reachable only through a shortcut menu, and Return stays reserved for typing with the slash list inserting for review instead of sending.
- **Board ledger.** 009 writes its six board rows for Draft, Docked, Overlay, Slash, Manager and Terminal into `../board-ledger.json` in the `boards` list with `child` `009-chat-window`, source id and SHA-256 hash from `builds/audit-chat/project/`, exact viewport, region, fixture, state, production route, owner, test, render path under `app/assets/screenshots/screens/dark/` and SHA-256 render hash, bound code SHA, Pass side-by-side decision and `fixes` naming every requirement id the row covers so REQ-001 to REQ-036 map across the six rows. The build lane preserves the other children's rows and the done-check ledger leg verifies them.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

- **Chat window and chrome:** `meeting-chat-view.swift`, `meeting-chat-response-view.swift`, `chat-popover-chrome.swift`, `chat-popover-metrics.swift`, `chat-index-layout.swift`, `chat-window-controller.swift`, `meeting-chat-draft-view.swift`.
- **Chat settings and model selection:** `chat-settings-inspector.swift`, `chat-model-picker.swift`, `chat-model-catalog.swift`, `side-panel.swift`.
- **Chat skills:** `chat-skills-menu.swift`, `chat-skills-manager-view.swift`, `action-panel.swift`, `list-row.swift`, `stepped-slider.swift`, `segmented-control.swift`.
- **Terminal:** `agent-terminal-screen.swift`, `agent-terminal-start-policy.swift`, `agent-terminal-view.swift` only if the shell view needs the path or focus rule.
- **Design system:** `design-system/tokens/theme.swift`, `palette.swift` only if a named role needs a new primitive, `app/design-system/tokens/tokens.json`, `app/design-system/components.json`, the A1 component folder README pages `app/design-system/components/<name>/README.md` for list-row, side-panel, action-panel, stepped-slider and segmented-control, `app/design-system/README.md`, `app/design-system/design-system.html`, `app/design-system/DESIGN.md`.
- **Board ledger:** `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` for 009's six rows Draft, Docked, Overlay, Slash, Manager and Terminal, preserving the other children's rows.
- **Tests:** `chat-popover-layout-tests.swift`, `chat-settings-and-model-selector-tests.swift`, `chat-skills-menu-tests.swift`, `agent-terminal-guardrail-tests.swift`, new `chat-markdown-answer-tests.swift`, `design-system-manifest-tests.swift`, `design-system-components-tests.swift`, `design-system-convention-tests.swift`, `design-system-atom-tests.swift`, `design-system-molecule-tests.swift`, `design-system-organism-tests.swift`.
- **Docs and screenshots:** `app/feature-catalog/meeting-chat/*`, `app/feature-catalog/app-shell/agent-terminal.md`, `app/manual-testing-playbook/meeting-chat/*`, `app/manual-testing-playbook/app-shell/agent-terminal.md`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`, `app/assets/screenshots/screens/*`.
- **Gate:** `scripts/fork.sh` `TEST_FILTERS` when a new suite type is added, plus `scripts/fork.sh` docs and markers only if the convention requires it.
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup reads the six approved boards, the 30 findings and the landed 011 and 008 contracts, records the 011 names and the lane test baseline in `scratch/`, and copies the approved board files into `mockups/`. Implementation builds the chat window states, adopts the 011 shared search highlight and match count style, deletes the private chat tinting, keeps common actions always visible and clickable per CC-14, updates the shared components, tokens, A1 component folder README pages, README, HTML catalogue, DESIGN.md and product docs, and adds the named tests. Verification re-renders the chat screens, records the side-by-side board check, writes 009's six board rows into `../board-ledger.json`, runs the build, two gates, `check_set.py`, the done-check and `validate.sh`, and ends with the three Mistral reviews of component architecture, code style and comments. Ordered work lives in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit and source checks | Session identity, history row meta, empty and no-match states, Escape order, composer height, settings scope and overlay rules, picker labels and alignment, skills ranking, hidden skill search, manager keys, Terminal copy and private-mode policy, markdown answer rules | Swift Testing in the chat suites named below |
| Shared highlight | Chat answer, Find in chat and slash search use the 011 component and count style and contain none of the private helpers | `ChatPopoverLayoutTests`, `ChatSkillsSlashTests`, `SearchExcerptHighlightTests` or its 011 successor |
| Design system | Manifest, component pages, HTML anchors, convention ratchet and token export | `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemConventionTests`, `DesignSystemTokenExportTests` |
| Renders | Six approved boards, private-mode Terminal, streaming, model picker and skills menu, plus the side-by-side board check | `ScreenshotReferenceRenderTests`, `python3 scripts/check_set.py app/assets/screenshots` |
| Visible actions | Common actions visible and clickable, Command-K the power path, no shortcut-only common action and Return reserved for typing | done-check visible-actions leg, `TranscriberActionBar` wiring, `slashSuppressesSendAndKeepsDraftOnEscape`, changed renders |
| Board ledger | 009's six rows complete and set equal to the six approved `builds/audit-chat` boards with source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and all 30 findings mapped | done-check ledger leg, `scratch/board-check.md`, `../board-ledger.json` |
| Gates | The full `TEST_FILTERS` list twice with zero failures, equal counts and at or above the lane baseline | `~/transcriber-recovery/q061-work/bin/gate.sh` |

Named tests the build adds or moves:

- `chat-popover-layout-tests.swift`: `draftClearsHistorySelection`, `historyMetaSitsBelowTitle`, `historyEmptyLibraryDiffersFromNoMatch`, `escapeClosesFindThenStopsAndKeepsPartial`, `dimmedControlsReadUnavailable`, `composerDropsGlyphAtMinimumHeight`, `findUsesSharedHighlight` replacing `findHighlightsAnswers`.
- `chat-settings-and-model-selector-tests.swift`: `settingsScopeSwitchSitsUnderMeeting`, `settingsOverlayHidesHistoryAt720`, `settingsActionNamesNewChats`, `creativityDefaultHasDistinctState`, `pickerOpensOnCurrentModel`, `pickerCapabilitiesAlignTrailing`.
- `chat-skills-menu-tests.swift`: `slashRanksTitlePrefixesFirst`, `slashSuppressesSendAndKeepsDraftOnEscape`, `slashMarksMatchesWithSharedHighlight`, `hiddenSkillStaysSearchable`, `skillsTipKeepsFocusInSearch`, `managerKeepsDistinctKeyboardTargets`.
- `agent-terminal-guardrail-tests.swift`: `terminalNoticeNamesLibraryLink`, `terminalStartCopySeparatesShell`, `terminalPathsTruncateWithAccessibleNames`, `privateModeLeadsAndAnnounces`.
- `chat-markdown-answer-tests.swift` with suite `ChatAnswerMarkdownTests`: `markdownLinkFocusAndTaskListAccessibility`, `markdownHeadingSpacing`, `markdownWrapsAt420`, `markdownSelectionExposesCopy`.
- `scripts/fork.sh`: add `ChatAnswerMarkdownTests` to `TEST_FILTERS` and keep all existing chat suites registered.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `../011-component-library-and-search-highlight`: the shared search highlight component, theme token and test, the `TranscriberMatchCount` style, the chart and shared tokens, and the shared component fixes in `TranscriberListRow`, `TranscriberActionPanel`, `TranscriberSidePanel` and `app/design-system/DESIGN.md`.
- `../005-sheets-and-global-search`: deletes the local `SearchExcerptHighlight` enum from `global-search-panel.swift`. 009 must remove every chat reference to that type.
- `../008-meetings-area`: owns the floating Ask panel shell. 009 owns the shared chat answer view it draws and reads 008's landed diff first.
- `../010-settings-shortcuts-models`: owns the settings window, settings search and shortcuts. 009 uses the existing settings route for the private-mode review pointer and adds no settings window change.
- Existing design-system tests and checkers: `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemConventionTests`, `DesignSystemTokenExportTests`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed or installed. Reverting the packet commits on the build branch restores the previous chat window code, tests, design-system entries, tokens and docs in one step and removes 009's six rows from `../board-ledger.json` while leaving the other children's rows intact. A theme role addition reverts together with its regenerated `tokens.json` export so `DesignTokenExportTests` stays green. No database migration, stored preference change or live library data is touched, so rollback needs no data repair.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

- 011 lands first and is the hard dependency for the shared search highlight, match count style and shared component contracts.
- 008 precedes 009 in build order. 009 reads 008's floating Ask panel shell changes and keeps them intact.
- 005 precedes 009 and removes the legacy `SearchExcerptHighlight` type from the app.
- 010 follows 009 in build order and consumes the docs and test state 009 leaves.
- The operator picks all 60 boards Build, and the parent spec records the same build order and source counts.
- The wave board ledger is shared across children: 009 adds only its six rows for Draft, Docked, Overlay, Slash, Manager and Terminal and preserves the other children's rows.
<!-- /ANCHOR:phase-deps -->
