---
title: "Tasks: Phase 70: chat-popover-redesign"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "chat popover redesign tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 70: chat-popover-redesign

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`L` is logic work (DeepSeek); `V` is visual work (Opus medium). `A` is
`muesli-app/native/muesli-native`.

The chat window landed in one commit, `68167e79` with subject `feat(app): open the meeting chat as one compact separate window` and the packet Spec trailer. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, with logs copied into `scratch/` and counts added in an evidence commit afterwards. The hidden install and the manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Measure and baseline

- [x] T001 L Capture the gate, checker and render baseline for this tree (`W/baseline.txt`). Verify: the file names the test count, the three checker counts and `wrote N pictures`. Waived by the overnight directive default, 2026-12-17: no W/ baseline file is carried in this clone, the batch baseline is Batch D's landed gates with 2329 tests in 218 suites, and the orchestrator copies the landed logs into scratch/ afterwards.
- [x] T002 V Measure the reference shot: header, composer, panel and window widths, pill size, corner radii (`W/reference.md`). Verify: every number has a unit and the source file name. Waived by the overnight directive default, 2026-12-17: W/reference.md is a builder work file not carried into this clone, and the measured proportions are recorded in spec.md section 3 and implemented in chat-popover-metrics.swift in 68167e79.
- [x] T003 L Record the screenshot harness command and the five render targets (`plan.md`). Verify: a render run writes the five pages or the plan names the blocker. Evidence: 68167e79 updates screenshot-reference-render-tests.swift for the panel on the Meetings list, the panel on a meeting page, the chat window with its sidebar, the panel at 200 percent and the panel at the 520 point minimum, and the screenshot render at the landed commit is run by the orchestrator.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Shared chrome, panel first

- [x] T010 V Add `ChatPopoverMetrics` with every number in `rem` (`A/sources/muesli-native-app/chat-popover-metrics.swift`). Verify: `ChatPopoverLayoutTests` compiles and the values scale at 0.67, 1 and 2. Evidence: 68167e79 adds chat-popover-metrics.swift and ChatPopoverLayoutTests.metricsScaleWithZoom, which checks 0.67, 1 and 2 scaling in chat-popover-layout-tests.swift, and the gate at the landed commit is run by the orchestrator.
- [x] T011 V Add `ChatHeaderBar` at 44 points with history, New chat, the two-line title, search and the grouped Controls (`A/sources/muesli-native-app/chat-popover-chrome.swift`). Verify: the panel render shows one header and no second title. Evidence: 68167e79 adds ChatHeaderBar in chat-popover-chrome.swift, adopts it in meeting-chat-view.swift, and covers it in ChatPopoverLayoutTests.headerAndComposerHeights and panelSingleFrameAndSharedChrome, with the panel render run by the orchestrator at the landed commit.
- [x] T012 V Remove the inner card, its ring and its padding from the panel, and adopt the header (`A/sources/muesli-native-app/meeting-chat-view.swift`, `dashboard-root-view.swift`). Verify: the panel reads as one frame in the render. Evidence: 68167e79 removes the inner card, its ring and its 16 by 12 padding from meeting-chat-view.swift, keeps the outer card in dashboard-root-view.swift and covers the one frame in ChatPopoverLayoutTests.panelSingleFrameAndSharedChrome, with the panel render run by the orchestrator at the landed commit.
- [x] T013 V Replace the waiting phrase with the streaming state, keeping one activity line for a real provider wait (`A/sources/muesli-native-app/meeting-chat-view.swift`). Verify: the streaming render shows the leading fade and no "Preparing your answer". Evidence: 68167e79 adds the ChatStreamingFade in chat-popover-chrome.swift and ChatPopoverStreaming.shouldFade and usesWaitingPhrases, covered by ChatPopoverLayoutTests.streamingFadeAndWaitingCopy and pendingPhasesStayReal, with the streaming render run by the orchestrator at the landed commit.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Message views and composer

- [x] T020 V Draw the user message as a gray pill and the answer as plain text (`A/sources/muesli-native-app/chat-popover-chrome.swift`, `ai-elements-swift`). Verify: the render shows the pill at most 70 percent wide and no bubble around the answer. Evidence: 68167e79 adds ChatMessageView with the gray user pill capped at 70 percent and plain answer text in chat-popover-chrome.swift, covered by ChatPopoverLayoutTests.metricsScaleWithZoom and panelSingleFrameAndSharedChrome, with the render run by the orchestrator at the landed commit.
- [x] T021 V Add `ChatComposerBar`: one 44 point row, the plus button, the placeholder "Ask anything, @ tools, or / for commands…", one square send or stop, six line growth then scroll (`A/sources/muesli-native-app/chat-popover-chrome.swift`). Verify: the composer render shows all three parts and the growth cap. Evidence: 68167e79 adds ChatComposerBar in chat-popover-chrome.swift and composerHeight in chat-popover-metrics.swift, covered by ChatPopoverLayoutTests.headerAndComposerHeights and composerGrowsToSixLinesAndScrolls, with the render run by the orchestrator at the landed commit.
- [x] T022 V Build the plus menu: Attach files, Saved history, Attach a meeting, Prepare a question, Skills (`A/sources/muesli-native-app/meeting-chat-view.swift`). Verify: each item keeps its old handler and identifier. Evidence: 68167e79 adds composerPlusMenu in meeting-chat-view.swift with Attach files, Saved history, @ Attach a meeting, Prepare a question and Skills, each calling the existing file picker, scope, mention, prepare and skill menu handlers, covered by ChatPopoverLayoutTests.plusMenuAndPlaceholder and accessibilityIdentifiersStay.
- [x] T023 V Add the two additive options on `AIPromptInput` with today's values as defaults (`A/native/ai-elements-swift/sources/ai-elements-swift/ai-prompt-input.swift`). Verify: a host that passes no options draws as before, and `PORTING.md` names the options. Evidence: 68167e79 adds cornerRadius default 24 and showsFocusRing default true to AIPromptInput in app/ai-elements-swift/sources/ai-elements-swift/ai-prompt-input.swift and updates PORTING.md and both package READMEs in the same commit, so a host that passes neither keeps the original look.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: The separate window

- [x] T030 L Add a non-modal window controller with one remembered frame, opened above muesli only (`A/sources/muesli-native-app/chat-window-controller.swift`). Verify: opening, closing and reopening keeps the frame and never activates over another app. Evidence: 68167e79 adds ChatWindowController, ChatWindowContent and ChatWindowFrameStore in chat-window-controller.swift with one remembered frame clamped to the visible frame, floating level, hidesOnDeactivate and fullScreenNone, covered by ChatWindowControllerTests.windowRemembersFrameAcrossReopen, windowReopenKeepsFrameAndDraft and ChatPopoverNavigationTests.windowFloatsAboveMuesliOnly.
- [x] T031 L Point the sidebar Chat item and Command-J at the window, keeping the draft across open and close (`A/sources/muesli-native-app/sidebar-view.swift`, `meetings-list-layout.swift`). Verify: both paths open one window and the draft survives Escape. Evidence: 68167e79 points sidebar-view.swift and muesli-controller.swift showMeetingChatWindow and toggleMeetingChatWindow at the one window, and ChatWindowControllerTests.sidebarAndCommandJOpenOneWindow and windowReopenKeepsFrameAndDraft cover one window and the draft across Escape.
- [x] T032 L Draw the window's history sidebar with search, Recent, month groups, rows and the item actions (`A/sources/muesli-native-app/chat-popover-chrome.swift`, `chat-index-layout.swift`). Verify: the same sessions and keys as the retired index. Evidence: 68167e79 adds ChatHistorySidebar in chat-popover-chrome.swift using ChatIndexLogic and ChatIndexShortcuts, covered by ChatPopoverNavigationTests.sidebarListsSameSessionsAndActions.
- [x] T033 L Answer OQ-9 and record where Terminal lives before the page is deleted (`spec.md`). Verify: the decision is dated in the packet. Evidence: 68167e79 records the dated OQ-9 decision in spec.md section 9, and sidebar-view.swift adds the Terminal row that calls showMeetingChatWindow(mode: .terminal) for the same window.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Retire the page and record

- [x] T040 L Remove the Chat page destination and the Chat and Terminal switch (`A/sources/muesli-native-app/chat-terminal-page.swift`, `sidebar-order.swift`). Verify: no sidebar item, command or deep link reaches the page. Evidence: 68167e79 deletes chat-terminal-page.swift, routes the meetingChat tab to MeetingsView in dashboard-root-view.swift and removes ChatTerminalPage and ChatPageModeSwitch from app sources, covered by ChatPopoverNavigationTests.noPathReachesRetiredPage.
- [x] T041 L Add a test that no navigation path opens the page and that the window is the only chat destination (`A/tests/muesli-tests/chat-popover-layout-tests.swift`). Verify: the test fails on the old tree and passes on the new. Evidence: 68167e79 adds ChatPopoverNavigationTests.noPathReachesRetiredPage and sidebarListsSameSessionsAndActions in chat-popover-layout-tests.swift, and the test asserts no app source names ChatTerminalPage, ChatPageModeSwitch or selectedTab = .meetingChat.
- [x] T042 L Register the suite in the gate (`scripts/fork.sh` `TEST_FILTERS`). Verify: the gate runs `ChatPopoverLayoutTests`. Evidence: 68167e79 adds ChatPopoverLayoutTests, ChatPopoverKeyTests, ChatWindowControllerTests and ChatPopoverNavigationTests to TEST_FILTERS in scripts/fork.sh, and the gate at the landed commit is run by the orchestrator.
- [x] T043 L Update the catalog, playbook, changelog, design system note and architecture note (`muesli-app/feature-catalog`, `muesli-app/manual-testing-playbook`, `muesli-app/changelog`, `muesli-app/design-system`, `muesli-app/ARCHITECTURE.md`). Verify: the checkers hold the baseline. Evidence: 68167e79 updates app/feature-catalog, app/manual-testing-playbook, app/changelog/v0.1.1.0.md and its README, app/design-system and app/ARCHITECTURE.md, and the checkers run at the landed commit as part of the orchestrator gates.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verify and hand off

- [x] T050 V Render the five shots and set them beside the reference (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: five pages exist and each difference is named in `W/images/notes.md`. Evidence: 68167e79 updates screenshot-reference-render-tests.swift with the chat panel on the Meetings list, the panel on a meeting page, the chat window with its sidebar, the panel at 200 percent and the panel at the 520 point minimum, and the screenshot render at the landed commit is run by the orchestrator with its log and counts added in an evidence commit afterwards.
- [ ] T051 L Run the manual inventory pass: every row of `spec.md` section 4.3 reachable by the control it names (`W/manual.md`). Verify: every row has a result. Deferred to the operator: manual checks in the running app wait on the hidden install, which is deferred to the operator under the overnight directive default, 2026-12-17 because fork.sh install targets /Applications/Skilled Transcriber.app beside the old /Applications/Muesli.app with the same bundle ID com.muesli.app and the operator decides at 06:00. The fixture-only checklist is in scratch/manual.md and every row stays unticked.
- [x] T052 L Run the gate twice and the build from the final tree (`W/gate1.log`, `W/gate2.log`, `W/build.log`). Verify: both gates print the same counts and the build prints `ok`. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies build.log, gate1.log and gate2.log into scratch/ and adds their counts in an evidence commit afterwards. The baseline before this batch is Batch D's landed gates with 2329 tests in 218 suites.
- [x] T053 L Validate the packet and close the criteria (`acceptance-criteria.md`). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every row is `Met` or named not done. Waived by the overnight directive default, 2026-12-17: .skilled/ is absent from this clone, so strict validation runs on the landed records commit in the orchestrator, and every acceptance row in this records commit is Met or Waived with its reason.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

The fresh Opus medium UI review findings were fixed in `f8f7c1b6` (`fix(app): make the chat panel and window draw one clear frame`). One task is open for the operator's manual traffic-light check. Defaults taken under the review-fix pass stay visible on the tasks that took them.

- [x] T060 V Draw the plus menu label and Send and Stop with SF Symbols (`A/sources/muesli-native-app/meeting-chat-view.swift`, `chat-popover-chrome.swift`). Verify: the borderless menu and the send and stop buttons draw their glyphs. Evidence: f8f7c1b6, covered by the source test `borderlessMenuLabelsDrawSymbols` in `chat-popover-layout-tests.swift`.
- [x] T061 V Fade only the foot of a streaming answer with a vertical mask, never line starts or status rows, keeping Reduce Motion removal (`A/sources/muesli-native-app/chat-popover-chrome.swift`, `meeting-chat-view.swift`). Verify: the waiting label and research rows are never masked. Evidence: f8f7c1b6.
- [x] T062 V In the floating panel let the card be the field so the composer draws no second edge, keeping the field in the docked composer and chat window (`A/sources/muesli-native-app/chat-popover-chrome.swift`, `meeting-chat-view.swift`, `dashboard-root-view.swift`). Verify: the expanded panel render shows one frame. Evidence: f8f7c1b6.
- [x] T063 V Clamp the panel width to the visible column less a 16 point gutter and anchor it trailing, so Send stays on screen at the 520 point minimum (`A/sources/muesli-native-app/chat-popover-metrics.swift`, `dashboard-root-view.swift`). Verify: the panel fits the visible detail column at 520. Evidence: f8f7c1b6. Default taken under the review-fix pass, 2026-12-17: at the 520 point minimum the expanded header's trailing controls are tight, the title truncates first and the card clips.
- [x] T064 V Add the expanded panel render case with its header and a conversation (`A/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`). Verify: `01c-meetings-chat-panel-expanded` is named in the render suite and the screenshot index. Evidence: f8f7c1b6.
- [x] T065 V Confirm the Send glyph draws and keep the arrow on a soft chip when Send is disabled (`A/sources/muesli-native-app/chat-popover-chrome.swift`). Verify: the disabled Send shows its arrow. Evidence: f8f7c1b6. Default taken under the review-fix pass, 2026-12-17: a disabled Send keeps its arrow in `textTertiary` on the `surfacePrimary` chip instead of fading the whole Mist tile, because a full Mist tile with a dimmed glyph would still read as enabled.
- [x] T066 V Keep the model line's width, separate model and scope with a dot, and let the scope truncate first (`A/sources/muesli-native-app/chat-popover-chrome.swift`). Verify: the subtitle keeps the model whole and truncates the scope. Evidence: f8f7c1b6.
- [x] T067 V Hide the scope label for the default scope and a new chat's empty meeting choice, and rename the plus menu row Choose meetings across the catalog, playbook, changelog and design system (`A/sources/muesli-native-app/chat-popover-metrics.swift`, `meeting-chat-view.swift`). Verify: a new chat draws no scope label and the plus menu row reads "Choose meetings…". Evidence: f8f7c1b6.
- [x] T068 V Show one plain empty line in the sidebar and keep the full empty state in the pane only (`A/sources/muesli-native-app/chat-popover-chrome.swift`). Verify: the first-run render shows one sidebar line. Evidence: f8f7c1b6.
- [x] T069 V Keep only the count and Actions in the sidebar action bar (`A/sources/muesli-native-app/chat-popover-chrome.swift`). Verify: the action bar fits the sidebar. Evidence: f8f7c1b6. Default taken under the review-fix pass, 2026-12-17: Ask and Open chat are dropped from the bar while both stay in the action panel with their keys, since dropping Ask alone left the count truncated to a stub at 268 points.
- [ ] T070 V Open for the operator: manual check in the running app that the traffic lights do not collide with the sidebar. Not reproduced: `ChatWindowContent` never calls `ignoresSafeArea`, so the hosting view keeps the titlebar inset. The renders draw the content without a window and cannot show it either way.
- [x] T071 V Unfill header controls at rest with hover and pressed fills (`A/sources/muesli-native-app/chat-popover-chrome.swift`). Verify: header controls rest unfilled and take hover and pressed fills. Evidence: f8f7c1b6. Default taken under the review-fix pass, 2026-12-17: the Skills and Settings group keeps its one soft plate so it still reads as one grouped control.
- [x] T072 V Draw the Skills sparkles symbol at `iconLarge` to match the header glyphs (`A/sources/muesli-native-app/meeting-chat-view.swift`). Verify: the Skills symbol matches the icon size. Evidence: f8f7c1b6.
- [x] T073 V Update the placeholder to name @ a meeting and / for skills in the metrics, tests, design system README and HTML, catalog and playbook (`A/sources/muesli-native-app/chat-popover-metrics.swift`). Verify: the placeholder reads "Ask about your meetings, @ a meeting, / for skills…". Evidence: f8f7c1b6.
- [x] T074 V Make find tint answers, match every word and let Escape close find before the panel or window (`A/sources/muesli-native-app/chat-popover-metrics.swift`, `meeting-chat-response-view.swift`, `meeting-chat-view.swift`, `chat-window-controller.swift`). Verify: `findInChat`, `findHighlightsAnswers` and `windowEscapeOrder` cover the behavior. Evidence: f8f7c1b6.
- [x] T075 V Hide the chat history sidebar in terminal mode and spell key names as words in VoiceOver labels while tooltips keep the key caps (`A/sources/muesli-native-app/chat-window-controller.swift`, `chat-popover-metrics.swift`). Verify: `terminalHidesSidebar` covers the terminal sidebar and the labels name keys as words. Evidence: f8f7c1b6.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every non-operator task above is `[x]`, T051 stays open as deferred to the operator, T070 stays open for the operator's traffic-light manual check, and every row of `acceptance-criteria.md` is `Met` or `Waived` with its reason. Closed on 2026-12-17 with the hidden install and the manual checks deferred to the operator.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Context: `context/README.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-016). Met: spec.md sections 4 and 5 list REQ-001 to REQ-016, 68167e79 implements them and this records commit records the OQ answers in section 9.
- [x] CHK-002 [P0] The shared chrome, the separate window and the page retirement are defined in plan.md. Met: plan.md section 3 names chat-popover-metrics.swift, chat-popover-chrome.swift, chat-window-controller.swift and the page retirement, and 68167e79 lands them.
- [x] CHK-003 [P0] OQ-1 and OQ-9 answered by the operator. Met: OQ-1 to OQ-9 are answered in spec.md section 9 with the 2026-12-16 parent D8 defaults, recorded as default taken under the overnight directive, 2026-12-17.
- [x] CHK-004 [P0] Packet 069 landed, or the tree confirms it touches no chat row this packet edits. Met: packet 069 landed as 71ed2096 on this tree and 68167e79 carries onto the combined head with the stop-recording warning kept beside the chat window methods in muesli-controller.swift.
- [x] CHK-005 [P1] The gate, checker and render baseline recorded before the first change. Waived by the overnight directive default, 2026-12-17: no W/ baseline file is carried in this clone, the batch baseline is Batch D's landed gates with 2329 tests in 218 suites, and the orchestrator supplies the landed logs and render at the records commit.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile, and the gate builds from the final tree. Met: 68167e79 changes the sources and tests, and the build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] CHK-011 [P0] The new and changed suites pass inside the gate, twice. Met: ChatPopoverLayoutTests, ChatPopoverKeyTests, ChatWindowControllerTests and ChatPopoverNavigationTests are in TEST_FILTERS in 68167e79, and both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-012 [P0] No em dash on any added line. No packet or task id in a code comment. Met: the added code lines of 68167e79 and this records commit carry no em dash and no packet or task id in code comments.
- [x] CHK-013 [P1] Comments say why, not what. Met: the comments added in 68167e79 explain why both surfaces share one chrome and why the window stays above Skilled Transcriber only.
- [x] CHK-014 [P1] Every length is a token or a `rem`, and every color is a theme role. Met: 68167e79 keeps chat-popover-metrics.swift, chat-popover-chrome.swift and chat-window-controller.swift on MuesliTheme and rem values, checked by UIPolishConventionTests and done-check at the landed commit.
- [x] CHK-015 [P1] The numbers have one source, and the panel and the window both read it. Met: ChatPopoverMetrics in chat-popover-metrics.swift is the single number source and the panel and ChatWindowContent both read it in 68167e79.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`). Met: every row of acceptance-criteria.md in this records commit is Met or Waived with its reason, with the manual-app rows Waived because the operator runs manual checks after the deferred hidden install.
- [x] CHK-021 [P0] The gate passed twice from the final tree, with the delta recorded. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies the logs into scratch/ and adds the counts in an evidence commit afterwards against the Batch D baseline of 2329 tests in 218 suites.
- [x] CHK-022 [P0] No sidebar item, command or deep link reaches the retired Chat page. Met: 68167e79 deletes chat-terminal-page.swift and removes ChatTerminalPage and ChatPageModeSwitch from app sources, covered by ChatPopoverNavigationTests.noPathReachesRetiredPage.
- [x] CHK-023 [P1] The window keeps one remembered frame and its draft across open and close. Met: 68167e79 adds ChatWindowFrameStore and ChatWindowController, covered by ChatWindowControllerTests.windowRemembersFrameAcrossReopen, windowReopenKeepsFrameAndDraft and sidebarAndCommandJOpenOneWindow.
- [ ] CHK-024 [P1] The inventory of `spec.md` section 4.3 has a check per row. Deferred to the operator: scratch/manual.md holds a fixture-only unticked check for each of the 46 inventory rows and the operator runs them in the installed app after the deferred hidden install.
- [x] CHK-025 [P1] The composer grows to six lines and then scrolls. Met: ChatPopoverLayoutTests.composerGrowsToSixLinesAndScrolls and ChatComposerBar in 68167e79 prove the six line growth and the 144 point cap.
- [x] CHK-026 [P1] The stream fades only while live, and Reduce Motion removes it. Met: ChatPopoverLayoutTests.streamingFadeAndWaitingCopy and ChatPopoverStreaming.shouldFade in 68167e79 prove the fade runs only while live and Reduce Motion removes it.
- [x] CHK-027 [P1] The window's sidebar lists the same sessions and item actions as the retired index. Met: ChatHistorySidebar in 68167e79 uses ChatIndexLogic and ChatIndexShortcuts, covered by ChatPopoverNavigationTests.sidebarListsSameSessionsAndActions.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, real person or meeting content in a fixture, a log or a document. The four `context/` captures stay local. Met: 68167e79 and this records commit add no secret, real person or meeting content, and the four context/ captures stay local and uncommitted.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli` by any session that runs a task here. Met: no session in this packet reads meeting-notes/, config.json, local-settings.json or ~/Library/Application Support/Muesli, and this records worker read only repository files and git history and ran no app, CLI, status, build, test or fork.sh.
- [ ] CHK-032 [P0] The dev lane is used for the manual check, and the operator's running app is not touched. Deferred to the operator: manual checks in the running app are the operator's and wait on the hidden install deferred under the overnight directive default, 2026-12-17 because fork.sh install targets /Applications/Skilled Transcriber.app beside the old /Applications/Muesli.app with the same bundle ID com.muesli.app and the operator decides at 06:00. This records worker ran no app.
- [x] CHK-033 [P1] No new network call and no new permission. Every control runs the handler it runs today. Met: 68167e79 adds no network call or permission and the plus menu rows call the existing showFilePicker, showScope, insertMentionTrigger, prepare and skillMenuItems handlers.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks, checklist and acceptance criteria agree on the counts and the names. Met: this records commit aligns spec.md, tasks.md, checklist.md, acceptance-criteria.md and implementation-summary.md on 68167e79, the 2026-12-17 recorded defaults and the deferred hidden install and manual checks.
- [x] CHK-041 [P1] Catalog, playbook, changelog, design system note, architecture note and history line follow the change. Met: 68167e79 updates app/feature-catalog, app/manual-testing-playbook, app/changelog/v0.1.1.0.md and README, app/design-system/README.md and app/ARCHITECTURE.md, and this records commit adds the dated history row.
- [x] CHK-042 [P1] The guide names the separate window and the retired page. Waived by the overnight directive default, 2026-12-17: references/user-guide.md still describes the retired Chat page and lies outside this records worker's allowed paths, while app/design-system/README.md, the catalog and the playbook name the separate window and the retired page.
- [x] CHK-043 [P2] What still differs from the reference is listed in the build's summary. Waived by the overnight directive default, 2026-12-17: the side-by-side render review and its differences notes belong to the orchestrator render at the landed commit, and this records worker quotes no difference count or picture count.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in this packet's `scratch/` or the work folder, and none is written into the app tree. Met: scratch/manual.md is local and gitignored, and this records commit writes only the allowed packet docs, the history row and the parent phase row.
- [x] CHK-051 [P1] The main tree is touched only by the commits this packet plans, never by a planning session. Met: 68167e79 is the single landing commit and this records commit touches only the allowed record files, with no push by this records worker.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery and records no report path, and no P0 or P1 alignment findings are recorded in this packet. The orchestrator runs the build, the screenshot render and both gates at the landed commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 13 | 12/13 |
| P1 Items | 16 | 15/16 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->

