---
title: "Design review 2: Phase 50, Chat page"
description: "Second independent read-only design review of the Chat page on 4391285: the list index the operator decided, the keys, the earlier must-fixes and the fixture renders."
trigger_phrases:
  - "raycast layout chat review 2"
importance_tier: "normal"
contextType: "review"
---
# Design review 2: Chat page (050-raycast-layout-chat)

Reviewer: independent design review, Opus high. Read only: no build, no test run, no app launch, no screen capture.
Inputs: `scratch/050.patch` and its file list, the applied clone `~/transcriber-recovery/050` at `4391285` (HEAD `439128562`), the shipped renders in `transcriber-app/assets/screenshots/screens/dark/` (01, 01c, 03, 04, 15, 19, 19b to 19f, 20), the side-by-sides in `~/transcriber-recovery/050-work/sbs439/`, the logs in `050-work/r439/`, the first `review.md`, `spec.md`, `implementation-summary.md`, `acceptance-criteria.md`, and the Style Reference `transcriber-app/design-system/styles/raycast/DESIGN.md` with `styles/mapping.md`. Line numbers are in the applied clone, `transcriber-app/native/` prefix dropped.

Method note: `sk-design` (SKILL.md section 1, When NOT to Use) routes "reviewing a screen" to `sk-code`, and its three modes (extract, chart, diagram) have no compare pass. The yardstick here is the Style Reference, the mapping ledger, and the landed Meetings, Dictations and Meeting detail screens, whose values are treated as locked.

---

## 1. Verdict

**Land after fixes.** The operator's decisions are built as asked and read as one family with Meetings and Dictations. The search bar is the same code as both other lists. The rows, section headers, paddings and action bar come from the shared list parts. The switch is the Meeting header switch, lifted verbatim. Three items stand between this and landing. Escape stops an answer only while the caret is in the composer, though Stop always shows an `esc` cap. Closing the Command-K panel through Ask or New chat most likely puts the caret back in the search field instead of the composer. And the coral Delete in the new panel has no render, while every other list ships one.

### Must fix before landing

1. **Escape must stop a streaming answer wherever focus is on the Chat page.** Today only the composer's own key handler stops it (`sources/native-app/meeting-chat-view.swift:1038-1043`), so clicking into the conversation and pressing Escape does nothing while Stop shows `esc` (`meeting-chat-view.swift:774-782`; known limitation 3 in the summary). This was a must-fix in the first review and is only half met. Fix: on the conversation face, add a monitor to the `VStack` in `chatContent` (`meeting-chat-view.swift:116`):
   `.transcriberKeyMonitor(isActive: !docked && !showsIndex && coordinator.isBusy) { command, _ in guard command == .escape else { return false }; coordinator.stop(); return true }`.
   With the composer focused the monitor yields (`TranscriberKeyRouting.command` returns nil for Escape in a multi-line editor, `list-keyboard.swift:63-66`), so the composer path stays as it is. Alerts are skipped by the `attachedSheet` guard and popovers by the window check (`list-keyboard.swift:136-137`). Add a routing test beside the existing `escapeAction` test.
2. **Closing the action panel steals focus from the composer.** `meeting-chat-view.swift:447` sets `indexSearchFocused = true` whenever the panel closes. The panel's "Ask about meetings" action (`meeting-chat-view.swift:519-523`, also reached by Command-J while the panel is open) and "New chat" (`:515-518`) close the panel and then call `focusComposer()`. The `onChange` fires after them and moves focus to the search field. Dictations has the same `onChange` (`dictations-view.swift:124-126`), but its Ask opens a separate chat panel, so the conflict is new here. Fix: `.onChange(of: index.panel.isOpen) { _, open in if !open && !composerFocused { indexSearchFocused = true } }`. `focusComposer()` sets `composerFocused` synchronously (`meeting-chat-view.swift:982-986`), so the guard holds. Inferred from code; confirm with one live Command-K, Ask.
3. **Render the chat list with the Command-K panel open.** The decision names a coral Delete with Control-X and Rename with Command-R. The code routes Delete through `role: .destructive`, which the shared panel draws in `destructiveText` coral (`list-components.swift:756`; `mapping.md` row `destructiveText`), but nothing shows it. Every other list ships its panel picture (01b, 04b, 12b, 14b, 15b). Fix: add `19g-chat-index-action-panel` in `tests/transcriber-tests/screenshot-reference-render-tests.swift` after 19e. Have the index read the fixture's existing `meetingsListOpenPanel` environment in its `onAppear` (`meeting-chat-view.swift:449-452`) the way Dictations does (`dictations-view.swift:133-138`), then look at it: coral label, `⌘R` and `⌃X` caps, section title = chat title.

---

## 2. Decisions checked against the build

| Decision | Status | Evidence |
|---|---|---|
| "Search chats…" plain bar from the shared pieces, no focus ring | Met | `meeting-chat-view.swift:281-289`: `TextField` + `.transcriberField("Search chats…", …, chrome: .bare)` inside `.transcriberListSearchBar()` (`:332`), the same call shape as Meetings (`meetings-view.swift:633-642`) and Dictations (`dictations-view.swift:171-187`). 19, 19c, 19e show no ring; placeholder at x 241 like "Search meetings…" in 01 |
| Full-width 36 pt one-line rows, grouped Today, Yesterday, by day | Met | `TranscriberListRow(icon: nil, …)` under `TranscriberListSectionHeader` (`:459-465, :480-493`), list padding 6 / 4 / 12 identical to Meetings (`meetings-view.swift:724-726`) and People. In 19e the rows step 36 pt (97, 133) and the selection plate starts at x 203 as in 01 |
| Title left, message count and date in Ash right | Met | `ChatIndexLogic.accessories` (`chat-index-layout.swift:88-103`) feeds `.text` accessories, which the shared row draws gray. 19c/19e: "2 messages  12 Dec" |
| Up and down, Return opens | Met (code) | Shared `index.handle` through `transcriberKeyMonitor(isActive: showsIndex, editorShortcuts: [ask])` (`:433-442`). The composer is a multi-line editor, so arrows and Return stay in it, which is the right split. Not pressed live |
| Command-K panel: Open, Rename Command-R, Delete Control-X coral, confirmed | Met in code, unrendered | `chatActions` (`:529-545`) reuses `MeetingsBottomEdge.renameShortcut` / `deleteShortcut` (`chat-index-layout.swift:15-16`); Delete sets `deletingChat`, which raises the existing "Delete this chat?" alert (`:188-190`). Must-fix 3 |
| Action bar like the other lists | Met | `TranscriberActionBar` with count, "Open chat ↵", Ask ⌘J, Actions ⌘K (`:549-559`). 19e against 01: same right-aligned groups, hairlines and caps; "12 chats" / "0 chats" as "9 meetings" / "0 meetings" in 03 |
| Only Command-Return sends, Return types a new line | Met | `MeetingChatComposerKeys.key` (`:1488-1503`): ⌘↵ is `.send`, bare Return `.choose` (picks a suggestion, else falls through to a new line), Shift- and Option-Return go to the text view. Tests cover the mapping and that no menu owns ⌘↵. Floating line now "⌘↵ Send · ↵ New line" (01c) |
| Escape stops streaming | Partly | Composer focus only. Must-fix 1 |

## 3. Earlier must-fixes

| First review item | Status | Evidence |
|---|---|---|
| Chat switch drawn like the Meeting header switch | Met | `TranscriberKeyedSegments` (`transcriber-keyed-segments.swift:9-58`) is the removed `documentSwitch` body moved verbatim (diff of `meeting-detail-view.swift:2612-2650`). `r439/before` and `r439/after` 04 are byte-identical, and the shipped 04 matches the after render (`cmp`). 19 to 20 show the Mist plate with a dark label; caps left off by a recorded decision |
| Empty index uses `TranscriberEmptyState`, centred above the composer | Met | `:418-425`; 19 centres "No chats yet" at about y 350 in the 48 to 648 band. No-match state copies Dictations' "Try another search" |
| Render the missing states | Mostly met | 19b conversation, 19c three chats, 19d streaming, 19e twelve chats, 19f search are new. Still unrendered: the Command-K panel (must-fix 3), the error line, the attachments note, a pending rename or delete row, a narrow window |
| Escape stops streaming | Partly | Must-fix 1 |

## 4. Fixture data in the renders

All visible values are fixture or app defaults. Chat titles are the invented `Fixture.chatQuestions` (`screenshot-reference-render-tests.swift:455-463`), answers are invented, the context chip is the fixture meeting "Zorvane quarterly planning", and the model "gpt-6.1-sol · Medium" is the app's first preset (`models-tests.swift:841`). The streaming shot uses a stalled generator and `AppConfig()` defaults, and `reset` deletes every chat a shot saved, so global search (46b) stays clean. No personal data seen.

One leak of the render clock: `saveChats` dates chats from `Date()` (`screenshot-reference-render-tests.swift:470`), and the view groups with `ChatIndexLogic.sections(…, now: Date())` by default (`meeting-chat-view.swift:407`). So 19c, 19e and 19f say "Today … 12 Dec" while Meetings in the same set say "Today, Thursday 9 October" (01). Every re-render rewrites these three pictures. It is not private, but the set is no longer reproducible. Should fix: back-date from `Fixture.base` and pass a `now` through an environment value, the way `meetingsTodayNow` already does (`:515, :530`).

## 5. Should fix or note (not blocking)

| # | Item | Where | Suggestion |
|---|---|---|---|
| 1 | Render clock in the chat list pictures | section 4 | Pin to `Fixture.base` |
| 2 | Date repeats the section header: under "Today" or "Thursday, 10 December" every row also says "12 Dec" / "10 Dec". Meetings put the time there instead | `chat-index-layout.swift:100` | Operator decision as built. Option: time for Today and Yesterday, date for older days. Leave as is unless the operator wants it |
| 3 | In 19e the selection plate ends at x 1201, in 19f at 1217; the 16 pt gap appears only when the list scrolls | 19e vs 19f | Most likely a legacy scroller gutter in the render host. Check once in the live app with a trackpad; if it shows there, Meetings has the same behaviour and it is app-wide, not Chat's |
| 4 | 19f draws the preset query "planning" as selected text | `meeting-chat-view.swift:449-452` | Render artefact of setting the text and focus together. Cosmetic; place the caret at the end if the picture should look typed |
| 5 | The Terminal face bar is empty on the left | `chat-terminal-page.swift:51-58` | Accept, or a 14 pt "Terminal" title. Low |
| 6 | The bottom edge changes between index (composer plus action bar) and conversation (composer only) | `meeting-chat-view.swift:157` | Known limitation 1. Accept for now |
| 7 | Composer wider than the 752 pt turn column (19b) | known limitation 4 | Carried over from the first review, optional |

## 6. Unconfirmed claims

| Claim | Status |
|---|---|
| Gate passes twice, 2087 tests in 191 suites | Logs read: `r439/gate2.log` and `gate3.log` end "passed", exit 0. `gate1.log` failed with 4 issues, all in `dictionary-external-change-tests.swift:92-97` and `dictionary-cli-write-tests.swift:1422`, and `flakes.log` shows that pair green alone. Not rerun here |
| `fork.sh build` ok | `r439/build.log` ends with the `ok` line. Not rerun |
| `git apply --check` on a clean `4391285` exits 0 | Unconfirmed: not run here |
| Up, down and Return work on the list; Command-Return reaches the composer | Code and unit tests only; no live key press |
| Focus after Ask or New chat from the panel lands in the search field | Inferred from code (must-fix 2); not observed |
| Delete is coral in the panel | Code path only (`role: .destructive` to `destructiveText`); no render |
| Message counts (question plus answer) are right for failed and streaming turns | Unit test `chat-page-mode-tests.swift` covers answered and empty chats; failed and streaming not seen in a render |
| Checkers hold the baseline (anchors 42, playbook 0, convention 21, tests 0) | Not rerun |
