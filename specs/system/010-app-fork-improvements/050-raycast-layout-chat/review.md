---
title: "Design review: Phase 50, Chat page"
description: "Independent read-only design review of the Chat page against the proposal and the landed screens, with the fixes required before landing."
trigger_phrases:
  - "raycast layout chat review"
importance_tier: "normal"
contextType: "review"
---
# Design review: Chat page (050-raycast-layout-chat)

Reviewer: independent design review, Opus high. Read only, no build, no test run, no app launch.
Inputs: `scratch/050.patch` on `31e36ad`, the applied clone `~/transcriber-recovery/050`, renders in `~/transcriber-recovery/050-work/{before,after}`, side-by-sides in `050-work/sbs/`, proposal 3.6 and the decided questions in `041-raycast-full-look/layout-proposal.md` and `mockups/proposal/index.html`, the Raycast Style Reference `transcriber-app/design-system/styles/raycast/DESIGN.md`, and the landed Meeting detail and list screens. Line numbers are in the applied clone.

Method note: `sk-design` routes "review a screen" to `sk-code` (SKILL.md section 1, When NOT to Use), and its EXTRACT leaf set has no compare pass. The one rule taken from it is the handoff rule that locked values are copied verbatim, so every gap below names the value the landed screens or the proposal already fixed.

Not counted against Chat: sidebar width, selected row fill, Ash accessories, logo colour and the title bar strip, which the separate fix pass is changing app-wide.

---

## 1. Verdict

**Land after fixes.** The structure is right: the 48 point bar with hairline, the crumb and title in the Meeting detail style, the composer bottom line with dropdown chips, a hairline and Send with one key cap, and an untouched floating composer. Two visible defects stand between it and the landed screens: the Chat and Terminal switch is drawn in a different selected style from the Meeting header switch it claims to copy, and the empty index lost its layout. The non-empty index, the screen people actually see, was never rendered, so the recent-chat rows are unreviewed.

### Must fix before landing

1. Draw the Chat and Terminal switch like the Meeting header's Notes and Transcript switch (Mist plate), not the tinted outlined kind.
2. Replace the bare, top-centred empty line on the index with the app's `TranscriberEmptyState`, centred in the space above the composer.
3. Render the index with saved chats (and look at it) before landing; the 19 render only shows the empty case.

---

## 2. Gaps, ranked by visibility

| # | Gap | Expected | App (after) | File:line | Fix |
|---|-----|----------|-------------|-----------|-----|
| 1 | **Mode switch selected style differs from the Meeting header.** Visible top right on every Chat and Terminal screen. MUST | Meeting detail `documentSwitch`: raised well, 1 pt `listBorder` edge, 7 pt radius, selected segment a Mist (`accent`) plate with `onAccent` dark label (`meeting-detail-view.swift:2588-2624`); proposal `.seg span.on{background:var(--mist);color:#111}` | `ChatPageModeSwitch(inPageBar: true)` uses `selectedKind: .tinted, size: .compact`: dark plate with a light selection outline and light label (`transcriber-segmented-switch.swift:22-24, 103, 113`). In 19b and 20 the selected "Chat" / "Terminal" is an outlined dark pill; in 04 "Notes" is a light plate. Side by side they read as two different controls | `chat-terminal-page.swift:46, 64-73` | Lift the Meeting header segment drawing into one shared view (well, Mist plate, 12 pt labels, optional key cap per segment) and use it for both. Keep the Chat and Terminal glyphs only if the Meeting switch gets none; the landed one has no icons. The comment at `chat-terminal-page.swift:63-64` that it is "the compact tinted one the meeting header uses" is wrong for a finished meeting: tinted is the live recording's Notes / Live switch |
| 2 | **Empty index: one gray line glued 8 pt under the bar, centred horizontally, no glyph or title.** Visible on first use | The app's one empty state, `TranscriberEmptyState` (glyph, title, one secondary line, optional action), centred, as on Meetings (03) and Dictations (16) | "Your conversations will appear here." in `textSecondary`, top-centred. Cause: removing the title left a `VStack(alignment: .leading)` that sizes to its only Text, and `.frame(maxWidth: 752)` centres it. Before, the full-width title kept the line leading | `meeting-chat-view.swift:119-125, 378-383` | For `coordinator.sessions.isEmpty`, show `TranscriberEmptyState(symbol: "bubble.left.and.bubble.right", title: "No chats yet", detail: "Ask about your meetings below. ⌘↵ sends.")` in a `frame(maxWidth: .infinity, maxHeight: .infinity)` above the composer instead of inside the top-padded ScrollView |
| 3 | **Index top bar is empty on the left.** Visible on the index and the Terminal face | Decided question 3: page titles go and a search field tops every list screen; on a document page the crumb and title lead (Meeting detail) | Left two thirds of the 48 pt bar blank; only clock, New chat and the switch on the right | `meeting-chat-view.swift:275-319` (crumb only when `selectedSessionID != nil`), `chat-terminal-page.swift:50-57` | Operator choice. Recommended: "Search chats…" field filtering the recent chats, which matches every other list screen. Cheaper fallback: a bar title "Chat" (14 pt semibold, the crumb title style) on the index and "Terminal" on the Terminal face |
| 4 | **Recent-chat rows keep the old document-page style (not rendered).** Visible whenever chats exist | `TranscriberListRow` numbers: 36 pt rows, 13 pt title, gray date as a right accessory, `TranscriberListSectionHeader` for "Recent chats", the Mist selection plate, Return opens | 8 pt padded quiet buttons (about 32 pt), a clock glyph per row, caption section label, date in `textTertiary`, mouse only, inside a centred 752 pt column. Known limitation 2 in the summary | `meeting-chat-view.swift:378-401` | At minimum reuse the list row metrics and section header so the rows look like the other lists. Keyboard selection can stay out: the composer holds focus and Return on this page, which is a fair reason the list is not keyboard-first, but the visual row should still match. Operator decision on full-width rows versus the centred column |
| 5 | **Stop has no key cap and no key.** Visible while every answer streams; Send beside it carries a cap, Stop does not | Decided question 2: shortcut hints are part of every screen; the action bar grammar is label plus cap | "Stop" plus a 10 pt square, no cap; Escape on the page composer does nothing (`onEscape` is nil on the page) | `meeting-chat-view.swift:618-627, 881` | `⌘.` is taken by the Stop Recording menu item (`app-delegate.swift:326-331`), so use Escape: in `handleComposerKey`, when `!docked && coordinator.isBusy && key == .escape`, call `coordinator.stop()`; show "Stop" with an `esc` cap, as the search panel shows "Close esc" |
| 6 | **New-line key lost its hint on the page.** Low visibility, real learnability loss | The floating composer still shows "↵ Send · ⇧↵ New line" | The page shows only `⌘↵` on Send; nothing says Shift-Return makes a new line | `meeting-chat-view.swift:461-466, 636` | Put it in Send's help: "Send question (⌘↵). Shift Return starts a new line." or in the placeholder |
| 7 | **Composer wider than the conversation column.** Visible in 19b | One column: Raycast centres the conversation and the prompt on the same width | Turns sit in a 752 pt column (text at x 381 to 1085); the composer spans the full page (265 to 1200) | `meeting-chat-view.swift:145, 467-468` | Optional, pre-existing: cap the page composer at the same 752 pt and centre it |
| 8 | **Chat and Terminal segments carry no key caps.** Low | The Meeting header segments each carry a cap (`⌥⌘1`, `⌥⌘2`) | None | `chat-terminal-page.swift:64-77` | Optional with gap 1: give them `⌥⌘1` and `⌥⌘2` through a page key monitor, or leave caps off and note it |
| 9 | **Escape does not go back from a conversation.** Low | Meeting detail crumb: Escape goes back, help reads "Meetings (esc)" | Crumb help "Back to all chats", no key | `meeting-chat-view.swift:279-289` | Optional: when the composer is empty and nothing is streaming, Escape returns to the index; help "Chat (esc)" |
| 10 | Mixed glyph source: the presets `+` is an SF Symbol among drawn `AIIcon`s | One icon set | `Image(systemName: "plus")` at 13 pt; reads the same at 1x in the crop | `meeting-chat-view.swift:580` | Accept; the comment explains that a menu label reaches AppKit as an image. Note that the floating composer's `AIIcon(.plus)` label does not draw at all (only the menu chevron shows in 01c), a pre-existing floating-panel bug outside this scope |

Checked and matching: crumb "Chat ›" is 13 pt `textTertiary` with a 20 pt plain button, the same code as the Meeting crumb (`meeting-detail-view.swift:2472-2490`); title 14 pt semibold; bar 48 pt with the `listHairline` via `transcriberListSearchBar()`; the hairline divider before the switch and before Send uses `listBorder` 1 x 16 pt as the action bar does; Send copies `barButton` exactly (12 pt `textPrimary` label, 6 pt gap, `TranscriberShortcutHint`, 28 pt min height, quiet style); Skills and model use `transcriberScopeChip()` like "All meetings ⌄"; the key cap glyph `⌘↵` uses the same return arrow as "Copy notes ↵".

---

## 3. Behavior risks

1. **Return sends while the cap says `⌘↵` (consistency).** Both keys submit (`MeetingChatComposerKeys.key`, `meeting-chat-view.swift:1318-1334`). The cap is true but advertises the chord nobody needs. In this app's own grammar `↵` is the primary action and `⌘↵` the secondary one (Dictations: Copy `↵`, Paste to front app `⌘↵`), so showing `⌘↵` on the primary action breaks that grammar, and the floating composer for the same field still says "↵ Send". Proposal 3.6 literally asks for `⌘↵` as the send hint, so this is the operator's call, not a defect. Options: (a) keep as is and add the new-line hint (gap 6), recommended because it follows the proposal and breaks no habit; (b) show `↵` on the page to match the floating line and the app grammar, contradicting 3.6's wording; (c) make Return a new line on the page only, which would make the page and the floating composer behave differently: not recommended.
2. **Floating composer: unchanged except Command-Return. Confirmed.** Renders 01c and 04c are byte-identical before and after (`cmp`), and the docked code paths read the same as before: header condition, `backgroundDeep`, footer (moved verbatim into `dockedFooter`), compact rule and hint line all gated on `docked`. The only docked behavior change is that Command-Return now submits; Option-Return, Control-Return, Shift-Return and arrows map as before.
3. **Command-Return reaching the editor.** No menu item owns `⌘↵` (unit test), and no screen's `editorShortcuts` set includes it (Timeline, Dictations, Meetings and Meeting detail only list `⌘J` and the live mark), so the list key monitors leave it to the composer. Not verified by a live key press; the tests cover only the key mapping.
4. **Stop is mouse only** (gap 5). During a long answer there is no keyboard way out on the page.
5. **Composer always expanded on the page.** `composerIsCompact` now requires `docked`, so the page footer is always drawn. Intended; it moves the empty-state centre up by about 40 pt, which the gap 2 fix should account for.

---

## 4. Designer claims checked

| Claim | Status |
|-------|--------|
| Switch is "the compact tinted one the meeting header uses" | **False** for the finished meeting header, which draws a Mist plate with caps; tinted is the live recording's Notes / Live switch (gap 1) |
| Floating composer renders match pixel for pixel | Confirmed: 01c and 04c byte-identical |
| Swift diff equals the patch | Confirmed: clone `git diff 31e36ad -- transcriber-app/native` is identical to the Swift hunks of `050.patch` |
| Gate passed twice, build ok | Logs read: `gate1.log` and `gate2.log` end "Test run with 2058 tests in 189 suites passed", `build.log` prints the `ok` line. Not rerun by this review |
| Shipped 19, 19b, 20 pictures are the after renders | Confirmed by `cmp` |
| `git apply --check` exits 0 on a fresh `31e36ad` | Unconfirmed: not run here (the shared tree is dirty) |
| AC-003 "uses the established numbers" | Partly: bar, crumb, chips, Send and divider match; the switch and the empty state do not, and the non-empty index is unrendered |
| AC-001 Stop replaces Send | Code only; no render of the streaming state |
| Recent-chat rows, error line, attachments note, narrow window | Unconfirmed: no render of any of these page states |
| Before image for "chat-conversation" side-by-side | The "before" panel is the empty 19 render, not a before conversation (none existed), so that side-by-side compares different states |

---

## 5. Suggested order

1. Gap 1 and gap 2, then rerender 19, 19b and 20.
2. Add renders for the index with three saved chats and for a streaming answer (Stop), and review them with gap 4 in mind.
3. Operator decisions: gap 3 (search field or title), gap 4 (row style and column), risk 1 (keep `⌘↵` cap).
4. Gaps 5 and 6 in the same pass; 7 to 10 optional.
