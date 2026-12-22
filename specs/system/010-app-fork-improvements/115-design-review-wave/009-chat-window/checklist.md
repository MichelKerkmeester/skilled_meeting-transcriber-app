---
title: "Checklist: chat window"
description: "The working checklist for the chat window redesign: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "chat window checklist"
  - "chat window redesign checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: chat window

One line per thing that must be true before this packet closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned now, so every line is open. The build lands locally on its branch with the `Spec: system/010-app-fork-improvements/115-design-review-wave/009-chat-window` trailer, never pushed and never installed.

## Approved boards

- [x] CHK-001 The fresh draft at 720 by 313 matches the approved Draft board with search row, day headings, two-line history rows, fixed footer, header, empty pane invitation and composer, and no selected row. Met when: render `19c-chat-window-sidebar` matches and `scratch/board-check.md` records the Draft row.
- [x] CHK-002 The docked settings window at 1040 by 760 matches the approved Docked board with the 300 pt inspector, This chat badge, Search saved meetings under Meeting context, Provider default and Custom creativity, notice, footer and composer scope. Met when: render `19f-chat-settings-docked` matches and `scratch/board-check.md` records the Docked row.
- [x] CHK-003 The settings overlay at 720 by 760 matches the approved Overlay board with history hidden, 420 pt conversation, light scrim, inside Tab containment and restored state and focus. Met when: render `19g-chat-settings-overlay` matches and `scratch/board-check.md` records the Overlay row.
- [x] CHK-004 Slash search at 720 by 620 matches the approved Slash board with Insert skill header, ranked rows, Hidden badge on Hiring, shared highlight matches, Insert footer and suppressed Send. Met when: render `19j-chat-skills-slash` matches and `scratch/board-check.md` records the Slash row.
- [x] CHK-005 Manage skills at 760 by 600 matches the approved Manager board with In menu column, grouped rows, Hiring hidden and selected, hidden explanation, taller instructions box and Duplicate to edit… with its rule. Met when: render `19k-chat-skills-manager` matches and `scratch/board-check.md` records the Manager row.
- [x] CHK-006 Terminal at 720 by 760 and its private-mode face match the approved Terminal board with provider-led notice, folder card, separate library link card row, separate Start shell caption and private-mode lead. Met when: renders `19l-chat-window-terminal` and `19m-chat-window-terminal-private` match and `scratch/board-check.md` records the Terminal row.

## High findings

- [x] CHK-007 High C1: a fresh draft clears the history selection, plate and content bind to the same saved ID on resume, and New chat, keyboard traversal and deleting the active chat are tested. Met when: `draftClearsHistorySelection` passes.
- [x] CHK-008 High F1: the Search saved meetings switch sits directly under Meeting context with its explanation, the wider scope shows beside the draft and permission is distinct from sources used. Met when: `settingsScopeSwitchSitsUnderMeeting` passes.
- [x] CHK-009 High G1: at 720 pt with settings open history hides temporarily and the conversation fits 420 pt fully, and dismissal restores scroll, sidebar state and Settings trigger focus. Met when: `settingsOverlayHidesHistoryAt720` passes.
- [x] CHK-010 High J1: the slash list names Return's action explicitly, Send is suppressed while choosing, Return inserts for review and Escape keeps the literal draft. Met when: `slashSuppressesSendAndKeepsDraftOnEscape` passes.
- [x] CHK-011 High K1: Manage skills and slash search state precisely that hidden skills remain searchable with the exact approved board sentence "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills.", the checkbox column is labelled In menu and Hiring stays findable with the Hidden badge. Met when: `hiddenSkillStaysSearchable` passes and the done-check copy check finds `Hidden from the Skills menu` in the sources.
- [x] CHK-012 High L1: Prepare folder names the whole-library link consequence at the action and folder changes are separate from Start shell. Met when: `terminalNoticeNamesLibraryLink` and `terminalStartCopySeparatesShell` pass.

## Medium findings

- [x] CHK-013 Medium A1: No chats yet is not repeated within 100 pt, the sidebar keeps one line and the pane shows What would you like to know? with the @ and / hint. Met when: `historyEmptyLibraryDiffersFromNoMatch` passes.
- [x] CHK-014 Medium B1: count and time sit below the row title, the header keeps the full title and model line and the full meeting chip is the single scope control when space is tight. Met when: `historyMetaSitsBelowTitle` and the scope assertion pass.
- [x] CHK-015 Medium C2: each day date appears once, counts and times are secondary text below titles, no match differs from empty library, search stays separate from Find and the footer stays fixed. Met when: `historyMetaSitsBelowTitle` and `historyEmptyLibraryDiffersFromNoMatch` pass.
- [x] CHK-016 Medium D1: the status sits beside the Stop square with a Stop or Escape hint, the dimmed model, attachment removal and plus controls read unavailable, and Escape closes Find first, stops, keeps partial text and returns focus to the draft. Met when: `escapeClosesFindThenStopsAndKeepsPartial` and `dimmedControlsReadUnavailable` pass.
- [x] CHK-017 Medium E1: the model picker opens on the current model, pins its name above results and labels the two Return actions with verbs. Met when: `pickerOpensOnCurrentModel` passes.
- [x] CHK-018 Medium E2: capabilities align to the trailing edge, the focused row keeps its disclosure chevron, the footer holds the key legend, and a filtered list with no current model and Escape back to trigger work. Met when: `pickerCapabilitiesAlignTrailing` passes.
- [x] CHK-019 Medium F2: This chat names the live scope, Use for new chats names the future audience, edits apply immediately and the exact persisted values are tested. Met when: `settingsActionNamesNewChats` passes.
- [x] CHK-020 Medium G2: the overlay has a light scrim, outside-click and Escape dismissal, Tab containment while overlaid and independent docked navigation. Met when: `settingsOverlayHidesHistoryAt720` passes.
- [x] CHK-021 Medium H1: markdown links are underlined with a keyboard focus treatment and inline code stays distinct. Met when: `markdownLinkFocusAndTaskListAccessibility` passes.
- [x] CHK-022 Medium I1: the skills menu tip is shorter, preview is reserved for inputs and Manage… sits in a fixed footer. Met when: `skillsTipKeepsFocusInSearch` passes and render `19i-chat-skills-menu` matches.
- [x] CHK-023 Medium J2: slash search ranks title prefixes first, marks matches with the shared highlight, shows whole rows at rest and scrolls independently between fixed controls. Met when: `slashRanksTitlePrefixesFirst` and `slashMarksMatchesWithSharedHighlight` pass.
- [x] CHK-024 Medium K2: the Manage skills header is simplified, the checkbox column is labelled In menu, visibility is a detail sentence and the editing rule sits beside Duplicate. Met when: the manager assertions pass and render `19k-chat-skills-manager` matches.
- [x] CHK-025 Medium K3: the instructions preview is taller with a scroll cue, reorder, visibility and detail have separate keyboard targets and focus returns after Done. Met when: `managerKeepsDistinctKeyboardTargets` passes.
- [x] CHK-026 Medium L2: the notice leads with the agent's provider, keeps permission uncertainty and the notice limit explicit, drops literal backticks and says what Start launches. Met when: `terminalNoticeNamesLibraryLink` and `terminalStartCopySeparatesShell` pass.
- [x] CHK-027 Medium M1: the private-mode face leads with Private mode is on and a second line that names Terminal unavailable and where to review the setting, without turning it off. Met when: `privateModeLeadsAndAnnounces` passes and render `19m-chat-window-terminal-private` matches.

## Low findings

- [x] CHK-028 Low A2: at 202 pt height the glyph drops before the 44 pt composer shrinks and the hint and tooltip share one shortcut description. Met when: `composerDropsGlyphAtMinimumHeight` passes.
- [x] CHK-029 Low B2: gaps before the answer and first bullet are tightened before type shrinks and selecting answer text exposes Copy through Actions and the keyboard. Met when: `markdownSelectionExposesCopy` and the `ChatAnswerMarkdownTests` spacing assertions pass.
- [x] CHK-030 Low D2: first tokens, cancellation, retry after failure and Reduce Motion are checked and the status stays readable outside the fade. Met when: the streaming tests pass and render `19d-chat-window-answering` matches.
- [x] CHK-031 Low F3: Provider default is a distinct unset state with a way back, the slider shows only under Custom and Thinking follows model capability. Met when: `creativityDefaultHasDistinctState` passes.
- [x] CHK-032 Low H2: parent headings get extra space before any smaller heading and long commands and wide tables wrap or scroll at 420 pt. Met when: `markdownHeadingSpacing` and `markdownWrapsAt420` pass.
- [x] CHK-033 Low H3: read-only task glyphs leave the tab order, do not look editable and expose checked state as text to VoiceOver. Met when: `markdownLinkFocusAndTaskListAccessibility` passes.
- [x] CHK-034 Low I2: the open skills trigger shows a selected plate distinct from the model glyph, its tooltip names Skills and / and dismissing the tip keeps focus in search. Met when: `skillsTipKeepsFocusInSearch` passes.
- [x] CHK-035 Low L3: paths middle-truncate with the full path on focus, hover and VoiceOver, the two Change buttons have distinct accessible names and preparation failure and already-prepared states are handled and announced. Met when: `terminalPathsTruncateWithAccessibleNames` passes.
- [x] CHK-036 Low M2: a private-mode change announces the disabled state, removes hidden setup and Start controls from keyboard order and the existing-shell behavior is decided, tested and stated. Met when: `privateModeLeadsAndAnnounces` passes.

## Cross-cutting, design system and verification

- [x] CHK-037 The 011 shared search highlight is adopted in answer, Find in chat, slash search and skills manager, and all private chat tinting is deleted. Met when: done-check highlight leg passes and `rg` finds no private helper in the chat files.
- [x] CHK-038 Chat search counts use the 011 `TranscriberMatchCount` style and count each visible item once. Met when: the count assertions pass.
- [x] CHK-039 Search matches use the shared highlight and selection, citation and playback states stay distinct. Met when: `findUsesSharedHighlight` passes.
- [x] CHK-040 No new native dropdown, menu, picker or context menu is added. Met when: done-check wiring leg passes.
- [x] CHK-041 Design-system tokens only, no raw value in new or changed code. Met when: `DesignSystemConventionTests` passes.
- [x] CHK-042 Dark only, local only, no cloud, account, sharing or sync flow is added. Met when: the diff review records it.
- [x] CHK-043 No colleague name, meeting title, email address or real fixture in a tracked file and no third-party image under the packet. Met when: done-check privacy leg passes.
- [x] CHK-044 No em dash and no semicolon in prose, docs, notes or copy. Met when: the diff scan records it.
- [x] CHK-045 Code comments keep the durable why and name no packet or task id. Met when: done-check comment leg passes.
- [x] CHK-046 Accessibility, keyboard, focus, IME, undo and Reduce Motion behavior are kept. Met when: the chat and markdown tests pass and the manual rows cover the rest.
- [x] CHK-047 Design system manifest, A1 component folder README pages for list-row, side-panel, action-panel, stepped-slider and segmented-control, README, HTML catalogue, DESIGN.md and token export are updated together. Met when: design-system tests and done-check design-system leg pass.
- [x] CHK-048 Feature catalog, playbook, changelog, ARCHITECTURE and README are aligned and the four checkers keep their baselines. Met when: done-check docs leg passes.
- [x] CHK-049 Renders are re-taken, the six-board side-by-side check is recorded and `check_set.py` passes with plain `python3`. Met when: done-check render leg passes.
- [x] CHK-050 Build prints `ok`, two gate runs pass with zero failures and equal counts at or above the lane baseline. Met when: done-check build and gate legs pass.
- [x] CHK-051 `scripts/done-check.sh` passes every automated leg. Met when: done-check shows no automated FAIL.
- [x] CHK-052 `validate.sh` prints `RESULT: PASSED`. Met when: the strict no-recursive validator passes.
- [x] CHK-053 Mistral review of the component architecture completed through `cli-mistral-vibe` with findings triaged in `scratch/review.md` and no open P0 or P1. Met when: the architecture section and `REVIEWED-HEAD` are present.
- [x] CHK-054 Mistral review of the code style completed through `cli-mistral-vibe` with findings triaged in `scratch/review.md` and no open P0 or P1. Met when: the code style section and `REVIEWED-HEAD` are present.
- [x] CHK-055 Mistral review of the comments completed through `cli-mistral-vibe` with findings triaged in `scratch/review.md` and no open P0 or P1. Met when: the comments section and `REVIEWED-HEAD` are present.
- [ ] CHK-056 Manual and VoiceOver rows in `scratch/manual.md`. Open: the operator's, after an install when nothing is recording.
- [x] CHK-057 Common actions stay always visible and clickable in every changed chat and Terminal surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Met when: done-check visible-actions leg passes and the changed renders match.
- [x] CHK-058 The six board rows for Draft, Docked, Overlay, Slash, Manager and Terminal are complete in `../board-ledger.json`, set equal to the six approved `builds/audit-chat` boards, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and all 30 findings mapped in `fixes`. Met when: done-check ledger leg passes.
