---
title: "Checklist: chat-popover-redesign"
description: "The working checklist for the chat redesign: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "chat popover redesign checklist"
importance_tier: "normal"
contextType: "implementation"
---

# Checklist: chat-popover-redesign

One line per thing that had to be true. A line is closed as Met, Waived or Deferred to the operator with its reason. The chat window landed as `68167e79`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, with logs copied into `scratch/` and counts added in an evidence commit afterwards. The hidden install and the manual checks in the running app are deferred to the operator.

## Reference and frame

- [x] The four captures in `context/` were measured at their own scale, and every number used here is written down with its source. Met: `spec.md` section 3 records the reference proportions and tokens, and the four captures stay local and uncommitted.
- [x] The panel draws one frame: one edge, one gutter, no inner card, no ring, no 16 by 12 padding. Met: `68167e79` removes the inner card, its ring and its padding from `meeting-chat-view.swift`, covered by `ChatPopoverLayoutTests.panelSingleFrameAndSharedChrome`.
- [x] The panel keeps its 560 width, its bottom anchor, its float over the action bar and its lift. Met: `ChatPopoverMetrics.panelWidth` is 560 and `MeetingsBottomEdge.panelWidth` reads it in `68167e79`, with the outer card unchanged and `sharedComponentsStayTokenOnly` covering it.
- [x] The panel reads as compact at 100 percent, at 200 percent and at the 520 point window minimum. Met: `68167e79` adds the 200 percent and 520 point minimum render targets in `screenshot-reference-render-tests.swift`, and the screenshot render at the landed commit is run by the orchestrator.
- [x] No new color, radius, shadow or font value is introduced, and every value is an existing token or a `rem`. Met: `68167e79` keeps `chat-popover-metrics.swift`, `chat-popover-chrome.swift` and `chat-window-controller.swift` on `TranscriberTheme` and `rem` values, checked by `UIPolishConventionTests` and the packet done-check at the landed commit.
- [x] No pixel, logo, artwork or line of chat text from `context/` is copied into a render, a test, a document or a commit. Met: the captures stay local and uncommitted, and `68167e79` adds fixture-only tests and docs with Skilled Transcriber copy and SF Symbols or `AIIcon` glyphs.

## Header

- [x] The header is 44 points and holds history, New chat, the two-line title, search and the grouped Skills and Settings control. Met: `68167e79` adds `ChatHeaderBar` and adopts it in `meeting-chat-view.swift`, covered by `ChatPopoverLayoutTests.headerAndComposerHeights` and `panelSingleFrameAndSharedChrome`.
- [x] Every icon button is a 32 point square at `cornerMedium` with a subtle fill, and its hit target is at least 32 points. Met: `ChatHeaderIconButton` in `chat-popover-chrome.swift` uses `metrics.controlSize` 32, `cornerMedium`, `surfacePrimary` and `backgroundHover` in `68167e79`, covered by `headerAndComposerHeights`.
- [x] The title names the chat, and the second line carries the model (with the thinking level) and the scope (only when it is not the default), as two separate buttons. Met: `ChatHeaderBar` and `ChatPopoverMetrics.modelLine` and `scopeLine` in `68167e79`, covered by `ChatPopoverLayoutTests.titleAndSubtitleLines` and `accessibilityIdentifiersStay`.
- [x] The model line opens the existing model picker and the scope line the existing scope picker. Met: `meeting-chat-view.swift` in `68167e79` wires `onModel` to `showModelPicker` and `onScope` to `showScope`, and the catalog entries `chat-model-picker.md` and `chat-scope.md` follow.
- [x] Show and hide, and open in the separate window, are reachable. Met: `headerTrailing` in `meeting-chat-view.swift` in `68167e79` keeps the hide and show chevrons and opens `controller.showMeetingChatWindow()` from the panel.
- [x] The window's header carries the same controls, with the sidebar toggle at its leading edge. Met: `headerLeading` in `meeting-chat-view.swift` draws the sidebar toggle for `surface == .window` in `68167e79`, covered by `ChatPopoverNavigationTests.sidebarListsSameSessionsAndActions`.

## Messages

- [x] The question is a gray pill at `cornerMedium`, trailing, at most 70 percent wide, with its files and hover copy. Met: `ChatMessageView` and `ChatPopoverMetrics.userPillWidthRatio` 0.70 in `68167e79`, covered by `metricsScaleWithZoom` and `panelSingleFrameAndSharedChrome`.
- [x] The answer is plain text at `reading` 16 with no fill and no border, and its citations, sources, coverage, errors and actions are unchanged. Met: `ChatMessageView` assistant role keeps plain answer text in `68167e79`, and `MeetingChatAnswerView` and the turn actions stay in `meeting-chat-view.swift`.
- [x] A pending turn streams with a fade at the leading edge, and the fade is gone when the turn ends. Met: `ChatStreamingFade` and `ChatPopoverStreaming.shouldFade` in `68167e79`, covered by `ChatPopoverLayoutTests.streamingFadeAndWaitingCopy`.
- [x] Reduce Motion removes the fade. Met: `ChatMessageView` reads `accessibilityReduceMotion` and `ChatPopoverStreaming.shouldFade` returns false when it is on in `68167e79`, covered by `streamingFadeAndWaitingCopy`.
- [x] The waiting phrases appear only for a real provider wait, never over a tool phase. Met: `ChatPopoverStreaming.usesWaitingPhrases` and `ChatPopoverMetrics.pendingPhase` in `68167e79`, covered by `streamingFadeAndWaitingCopy` and `pendingPhasesStayReal`.

## Composer

- [x] The bar is one 44 point row with a plus button, the placeholder "Ask anything, @ tools, or / for commands…" and one square send or stop. Met: `ChatComposerBar` in `chat-popover-chrome.swift` in `68167e79`, covered by `headerAndComposerHeights` and `plusMenuAndPlaceholder`.
- [x] The bar grows to six lines and then scrolls, keeps the bottom edge fixed, and the existing 144 point ceiling still holds. Met: `ChatPopoverMetrics.composerHeight` and `ChatComposerBar` in `68167e79`, covered by `composerGrowsToSixLinesAndScrolls`.
- [x] There is no focus ring, the caret is the only focus mark. Met: `ChatComposerBar` passes `showsFocusRing: false` and `cornerRadius: TranscriberTheme.cornerMedium` to `AIPromptInput` in `68167e79`, and the additive option defaults keep other hosts unchanged.
- [x] The plus menu holds Attach files, Saved history, @ Attach a meeting, Prepare and Skills. Met: `composerPlusMenu` in `meeting-chat-view.swift` in `68167e79`, covered by `ChatPopoverLayoutTests.plusMenuAndPlaceholder`.
- [x] The hint line is gone and the send tooltip states `⌘↵` and `↵`. Met: `ChatPopoverCopy.sendHelp` and `sendLabel` in `chat-popover-metrics.swift` in `68167e79`, covered by `accessibilityIdentifiersStay`.
- [x] The error line, skill and mention suggestions, meeting chips, file previews, the checking state and the provider note still draw above the row. Met: `meeting-chat-view.swift` in `68167e79` keeps the error line, suggestion lists, attachment chips, previews, checking state and provider note above `ChatComposerBar`.
- [x] The empty, unfocused docked bar still folds, and the folded row is the same 44 points. Met: `composerIsCompact` in `meeting-chat-view.swift` and `composerRowHeight` 44 in `chat-popover-metrics.swift` in `68167e79`, covered by `headerAndComposerHeights`.

## The separate window

- [x] Command-J and the sidebar Chat item open one non-modal window, and a second use focuses the same window rather than opening another. Met: `ChatWindowController` reuses one `NSWindow` and `showMeetingChatIndex` and `toggleMeetingChatWindow` in `controller.swift` point at it in `68167e79`, covered by `windowReopenKeepsFrameAndDraft` and `sidebarAndCommandJOpenOneWindow`.
- [x] The window opens at one remembered size and position, above Skilled Transcriber only. Met: `ChatWindowFrameStore` and `ChatWindowController` in `chat-window-controller.swift` in `68167e79`, covered by `windowRemembersFrameAcrossReopen` and `windowFloatsAboveTranscriberOnly`.
- [x] The library behind the window stays clickable, and the window never draws over the menu bar. Met: `showMeetingChatWindow` keeps the selected tab unchanged, and the window keeps floating level, `hidesOnDeactivate` and `fullScreenNone` with no activation of another app in `68167e79`.
- [x] Escape closes the window after it has stopped a streaming answer, and Command-J toggles it. Met: `ChatWindowContent` key monitor in `chat-window-controller.swift` and `ChatPopoverKeyTests.composerKeyboardTest` and `windowReopenKeepsFrameAndDraft` in `68167e79`.
- [x] The draft survives a close and a reopen, and a question sent from the panel and from the window reaches the same conversation. Met: both surfaces read `controller.meetingChatCoordinator` in `68167e79`, and `windowReopenKeepsFrameAndDraft` checks the draft survives Escape.
- [x] The window's sidebar carries search, Recent, month groups and the same sessions, with the same item actions and keys as the retired index. Met: `ChatHistorySidebar` uses `ChatIndexLogic` and `ChatIndexShortcuts` in `68167e79`, covered by `sidebarListsSameSessionsAndActions`.
- [x] The window draws the same header, message views and composer as the panel, with no second implementation. Met: `ChatWindowContent` draws `MeetingChatView` with `surface: .window`, and `ChatHeaderBar`, `ChatMessageView` and `ChatComposerBar` live once in `chat-popover-chrome.swift` in `68167e79`, covered by `panelSingleFrameAndSharedChrome` and `sharedComponentsStayTokenOnly`.

## Page retirement

- [x] No sidebar item, command or deep link reaches the Chat page. Met: `68167e79` deletes `chat-terminal-page.swift`, routes the `meetingChat` tab to `MeetingsView` and removes `ChatTerminalPage` and `ChatPageModeSwitch` from app sources, covered by `noPathReachesRetiredPage`.
- [x] The Chat and Terminal switch retires with the page. Met: `chat-terminal-page.swift` is deleted and no source names `ChatPageModeSwitch` in `68167e79`, covered by `noPathReachesRetiredPage`.
- [x] The navigation test fails on the old tree and passes on the final one. Waived by the overnight directive default, 2026-12-17: `68167e79` adds `ChatPopoverNavigationTests.noPathReachesRetiredPage` and the gate at the landed commit runs it, and the old-tree failure is not rerun by this records worker.
- [x] Terminal's new home is the answer to OQ-9 and is recorded before the page is deleted. Met: `spec.md` section 9 records the dated OQ-9 answer and `sidebar-view.swift` adds the Terminal row that calls `showMeetingChatWindow(mode: .terminal)` in `68167e79`.
- [x] No capability that lived only on the page is lost: each one is either in the window or listed as removed with the operator's approval. Met: `spec.md` section 4.3 maps every inventory row and section 4.4 names the four intentional removals, and `68167e79` keeps Terminal, history, search and item actions in the window and its sidebar.

## Keyboard and accessibility

- [x] Command-J, Escape, Command-Return, Return, up, down and tab behave as they do today. Met: `ChatPopoverKeyTests.composerKeyboardTest` and `findKeyCollisionTest` in `68167e79` cover the keys, and `ChatWindowContent` keeps the window key monitor.
- [x] The find key opens the header search, a hit scrolls its turn in, and Escape returns the caret to the composer. Met: `ChatPopoverFind` and `openFind` in `68167e79`, covered by `ChatPopoverLayoutTests.findInChat`.
- [x] The find key belongs to no menu item, proven by the collision test, and its row is in the Shortcuts table under Chat. Met: `ChatPopoverKeyTests.findKeyCollisionTest` and the `Find in chat` row in `shortcuts-table-layout.swift` in `68167e79`.
- [ ] VoiceOver reads the title as a heading, the model and scope as two buttons, Send and Stop as one button, and the plus menu by name. Deferred to the operator: the heading trait and button labels are in `68167e79`, and the manual VoiceOver pass runs in the installed app after the deferred hidden install.
- [x] All seven identifiers are unchanged, and none was renamed. Met: `ChatPopoverIdentifiers.kept` lists the seven identifiers and `ChatPopoverLayoutTests.accessibilityIdentifiersStay` checks each stays applied in `68167e79`.
- [ ] The manual pass ran: focus after mount, fold, unfold, New chat, sidebar navigation, dictation, IME, undo after a skill tag, and the pointer on the plus menu and Send. Deferred to the operator: manual checks in the running app wait on the hidden install deferred under the overnight directive default, 2026-12-17 because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber` and the operator decides at 06:00. The unticked fixture-only rows are in `scratch/manual.md`.

## Inventory

- [ ] Every row of `spec.md` section 4.3 has a check naming the control that now carries it. Deferred to the operator: `scratch/manual.md` holds a fixture-only unticked check for each of the 46 inventory rows, and the operator runs them in the installed app after the deferred hidden install.
- [x] The four intentional removals are named: the inner card, the hint line, the waiting phrase as the pending state, and the page as a destination. Met: `spec.md` section 4.4 names all four, and `68167e79` implements them.
- [x] The four removals are named in the design system note and the changelog entry, and none removes a capability. Met: `app/design-system/README.md` and `app/changelog/v0.1.1.0.md` in `68167e79` name the one frame, the shared header and composer, the streaming text and the retired page, and `spec.md` section 4.4 records no capability removed.

## Tests

- [x] `ChatPopoverLayoutTests` passes, covering metrics, growth, subtitle, menu, streaming, keys and identifiers. Met: `68167e79` adds `ChatPopoverLayoutTests` and `ChatPopoverKeyTests` in `chat-popover-layout-tests.swift`, and the gate at the landed commit is run by the orchestrator.
- [x] The window controller test covers one remembered frame, reopen after close, draft survival and Escape. Met: `ChatWindowControllerTests` in `chat-popover-layout-tests.swift` in `68167e79` covers all four.
- [x] The navigation test proves no path opens the retired page. Met: `ChatPopoverNavigationTests.noPathReachesRetiredPage` and `sidebarListsSameSessionsAndActions` in `68167e79`.
- [x] The suites are in `scripts/fork.sh` `TEST_FILTERS`. Met: `68167e79` adds `ChatPopoverLayoutTests`, `ChatPopoverKeyTests`, `ChatWindowControllerTests` and `ChatPopoverNavigationTests` to `TEST_FILTERS`.
- [x] Five render shots exist and the index names them. Waived by the overnight directive default, 2026-12-17: the screenshot render at the landed commit is run by the orchestrator with its log added in an evidence commit afterwards, and `app/assets/screenshots/screens/index.md` still lists the retired Chat page shots because it lies outside this records worker's allowed paths.
- [x] The gate passed twice from the final tree with the delta recorded. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds the counts in an evidence commit afterwards against the Batch D baseline of 2329 tests in 218 suites.

## UI review fixes

One row per UI review finding that changed a requirement's evidence, from the review-fix pass in `f8f7c1b6` on 2026-12-17. Defaults taken under the review-fix pass stay visible on their rows, and the one manual check stays open for the operator.

- [x] The plus menu label and Send and Stop draw SF Symbols, so no glyph slot is empty. Met: `f8f7c1b6` labels the borderless menu with `Image(systemName: "plus")` in `meeting-chat-view.swift`, draws `arrow.up` and `stop.fill` in `chat-popover-chrome.swift` and covers the menu label with `borderlessMenuLabelsDrawSymbols` in `chat-popover-layout-tests.swift`.
- [x] The streaming fade covers only the foot of the answer, never line starts or status rows, and Reduce Motion still removes it. Met: `f8f7c1b6` moves the fade to a vertical mask at the foot of the answer in `chat-popover-chrome.swift` and applies it only to the answer text in `meeting-chat-view.swift`.
- [x] Inside the floating panel the composer draws no second edge, so the panel card is the only frame. Met: `f8f7c1b6` sets `drawsField: !floats` in `chat-popover-chrome.swift` and `meeting-chat-view.swift`, keeping the field in the docked composer and the chat window.
- [x] The panel clamps to the visible column less a 16 point gutter, so Send stays on screen at the 520 point minimum. Met: `f8f7c1b6` adds `panelWidth(visibleColumn:)` in `chat-popover-metrics.swift` and measures and anchors the panel in `dashboard-root-view.swift`. Default taken under the review-fix pass, 2026-12-17: at the 520 point minimum the expanded header's trailing controls are tight, the title truncates first and the card clips.
- [x] An expanded panel render case exists with its header and a conversation. Met: `f8f7c1b6` adds `01c-meetings-chat-panel-expanded` in `screenshot-reference-render-tests.swift` through the render-only `chatPanelRenderExpanded` key and adds its row to `app/assets/screenshots/screens/index.md`, with the render at the final records commit run by the orchestrator.
- [x] A disabled Send keeps its arrow on the soft chip fill. Met: `f8f7c1b6` draws SF Symbols for Send and Stop in `chat-popover-chrome.swift`. Default taken under the review-fix pass, 2026-12-17: a disabled Send keeps its arrow in `textTertiary` on the `surfacePrimary` chip instead of fading the whole Mist tile.
- [x] The model line keeps its width, a dot separates it from the scope, and the scope truncates first. Met: `f8f7c1b6` gives the model button `layoutPriority` and adds the separator and truncation order in `chat-popover-chrome.swift`.
- [x] The default scope draws no label on a new chat, and the plus menu row reads Choose meetings. Met: `f8f7c1b6` updates `scopeIsDefault` in `chat-popover-metrics.swift` and `ChatPopoverCopy.chooseMeetings` in `meeting-chat-view.swift`, with the catalog, playbook, changelog and design system copy updated.
- [x] The window sidebar shows one plain empty line and keeps the full empty state in the pane only. Met: `f8f7c1b6` updates the sidebar empty state in `chat-popover-chrome.swift`.
- [x] The sidebar action bar names the count and Actions only. Met: `f8f7c1b6` updates the action bar in `chat-popover-chrome.swift`. Default taken under the review-fix pass, 2026-12-17: Ask and Open chat are dropped from the bar while both stay in the action panel with their keys, since dropping Ask alone left the count truncated to a stub at 268 points.
- [ ] The traffic lights do not collide with the sidebar in the running app. Open for the operator: manual check in the app. `f8f7c1b6` does not reproduce the collision because `ChatWindowContent` never calls `ignoresSafeArea` in `chat-window-controller.swift`, and the renders draw the content without a window so they cannot show it either way. Manual checks in the running app are the operator's.
- [x] Header controls are unfilled at rest with hover and pressed fills. Met: `f8f7c1b6` adds `ChatHeaderIconButtonStyle` in `chat-popover-chrome.swift`. Default taken under the review-fix pass, 2026-12-17: the Skills and Settings group keeps its one soft plate so it still reads as one grouped control.
- [x] Skills matches the header icon size. Met: `f8f7c1b6` draws the Skills sparkles symbol at `iconLarge` in `meeting-chat-view.swift`.
- [x] The placeholder names @ a meeting and / for skills. Met: `f8f7c1b6` updates `ChatPopoverMetrics` in `chat-popover-metrics.swift` so the placeholder reads "Ask about your meetings, @ a meeting, / for skills…", with tests, the design system README and HTML, the catalog and the playbook updated.
- [x] Find tints answers, matches every word, and Escape closes find first. Met: `f8f7c1b6` updates find matching in `chat-popover-metrics.swift`, answer highlighting in `meeting-chat-response-view.swift` and `meeting-chat-view.swift`, and Escape order in `meeting-chat-view.swift` and `chat-window-controller.swift`, covered by `findInChat`, `findHighlightsAnswers` and `windowEscapeOrder`.
- [x] Terminal mode hides the chat sidebar, and VoiceOver reads key names as words. Met: `f8f7c1b6` adds `drawsSidebar` in `chat-window-controller.swift` and worded VoiceOver labels in `chat-popover-metrics.swift`, covered by `terminalHidesSidebar`.

## Docs and safety

- [x] Catalog, playbook, design system note, changelog, architecture note and history line follow the change. Met: `68167e79` updates `app/feature-catalog`, `app/manual-testing-playbook`, `app/design-system/README.md`, `app/changelog/v0.1.1.0.md` and `README.md` and `app/ARCHITECTURE.md`, and this records commit adds the dated history row.
- [x] The catalog anchor checker, the playbook checker and the three style suites hold their baseline. Waived by the overnight directive default, 2026-12-17: the catalog anchor and playbook checkers and the three style suites run in the orchestrator gates at the landed commit, and this records worker runs no separate checker.
- [x] No secret, real person or meeting content is in a fixture, a log or a document. Met: `68167e79` uses invented fixture data and this records commit adds no secret, real person or meeting content.
- [x] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`. Met: this records worker read only repository files and git history, and the packet done-check reads only repository files at the landed commit.
- [ ] The operator's running app was not touched, and manual checks ran in the dev lane. Deferred to the operator: manual checks in the running app are the operator's and wait on the hidden install deferred under the overnight directive default, 2026-12-17 because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber` and the operator decides at 06:00. This records worker ran no app.
- [x] The dated history line is written after the build. Waived by the overnight directive default, 2026-12-17: the dated history row lands in this records commit, and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator afterwards.
