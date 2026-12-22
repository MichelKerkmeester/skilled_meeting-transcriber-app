---
title: "Feature Specification: Phase 70: chat-popover-redesign"
description: "The Ask panel and a new non-modal chat window, drawn as one Raycast-style chat surface: one frame, a 44 point header with the model as the title's subtitle, a gray user pill on plain streaming text, one 44 point composer that grows to six lines behind a plus menu, the page retired and its history in the window's sidebar."
trigger_phrases:
  - "chat popover redesign"
  - "phase 70 chat popover"
  - "raycast chat window"
  - "single frame chat panel"
  - "chat composer plus menu"
  - "chat header model subtitle"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 70: chat-popover-redesign

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator's own request about the chat popover |
| **Status** | Closed on 2026-12-17: landed as 68167e79, closing records in this records commit, the build, the screenshot render and both gate runs at the landed commit run by the orchestrator, hidden install and manual checks deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main, landed as 68167e79 with closing records in this records commit and no push by this records worker |
| **Parent Spec** | ../spec.md |
| **Phase** | 70 of 70 |
| **Predecessor** | 069-item-context-menus |
| **Successor** | None |
| **Handoff Criteria** | This packet closes with OQ-1 to OQ-9 answered or recorded as default taken under the overnight directive, 2026-12-17, every acceptance row Met or Waived with its reason, the hidden install and manual checks deferred to the operator, and the closing records in this records commit. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the chrome, header, message styles and composer of the meeting chat, in both places it draws: the floating Ask panel that Command-J opens over the action bar (`dashboard-root-view.swift:453-481`) and the separate chat window that replaces the Chat page (`chat-terminal-page.swift:35-37` today). It covers the three new Swift files that hold the shared chrome, its pure numbers and the window, the edits that adopt them in `meeting-chat-view.swift`, the window controller, the additive options that let the shared AI Elements prompt bar take the reference proportions, the tests, the screenshots, the design system note and the records.

It does **not** change what the chat does. The coordinator, the store, the retrieval, the provider path, the citation policy, the scope rules, the skills catalog, attachments, export, the model picker's settings and every shortcut keep their behavior. No action is removed: section 4.3 is the inventory that says where each current feature lives afterwards.

**Dependencies**:
- `ai-elements-swift` at `transcriber-app/native/ai-elements-swift`, whose `AIPromptInput` and `AIMessage` draw the composer and the message frame today.
- The shared list pieces in `list-components.swift` (the 48 point page bar at `:403`, the scope chip at `:387-449`, the hairline) and `theme.swift` for every token.
- `design-system/styles/raycast/DESIGN.md` and `design-system/styles/mapping.md`, which hold the tokens and the rule ledger. The chat window's anatomy is not in `DESIGN.md`, so its proportions come from the reference window in the operator's screenshot plus those tokens, as section 3 says.
- `scripts/fork.sh` `TEST_FILTERS`, because a suite that is not listed never runs in the gate.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Overview

A chat popover redrawn as one compact Raycast-style window: one frame, a 44 point header with the model as the title's subtitle, a gray question pill on plain streaming text, and one 44 point composer that grows to six lines behind a plus menu. The panel, the new non-modal window and its history sidebar draw the same components, and every current feature keeps a named home in section 4.3.

### Problem Statement

The operator asked, verbatim: "Also the chat pop over should mimic raycast chat 1:1. our current popover is badly designed in some places". The app's design system already takes its look from the Raycast Style Reference, so the request is not a new style, it is a gap between the reference chat window and the app's chat surface.

Four gaps, each read in the tree:

1. **Two frames.** The floating panel draws an outer card with the raised fill, a 16 point corner, a strong hairline, a shadow and 6 points of padding (`dashboard-root-view.swift:461-471`). Inside it the chat draws a second card with its own 20 point corner, its own `surfaceBorder` ring, 16 by 12 points of padding, and a page fill behind it (`meeting-chat-view.swift:158-169`). The result is a panel inside a panel with two edges and two gutters, which is why the panel reads as padded out rather than compact.
2. **A crowded header.** One row holds a clock, a sparkles Skills menu, the title with a subtitle, an open-in-window arrow, a chevron, and New chat with a label (`meeting-chat-view.swift:239-279`). The controls are 32 points in 12 points of vertical padding, so the row is 56 points tall while it carries two text sizes and a menu whose label is a word.
3. **A boxed composer with a ring.** `AIPromptInput` draws a 24 point radius and a 2 point Mist ring when focused (`ai-prompt-input.swift:39-40`), inside a panel that already draws an edge. The reference draws a single-line bar with no ring, a plus button, a placeholder and one small square button. Skilled Transcriber's bar instead carries `@`, a scope chip, the model name with a chevron, a second quick-action plus, a paperclip and a circular send button (`meeting-chat-view.swift:630-698`), plus a hint line under it (`:621-626`).
4. **A waiting label instead of a stream.** A pending turn prints a gray phrase that cycles through four strings, among them "Preparing your answer" (`meeting-chat-view.swift:1108-1116`, `:1596-1602`), where the reference streams the answer text with a fade on its newest text.

### Purpose

Draw one compact window in the reference's proportions, built from Skilled Transcriber's own tokens, symbols and words: one frame, a 44 point header whose two-line title carries the chat title and the model, a gray pill for the question on plain answer text, and one single-line composer that grows to six lines and holds everything else behind a plus menu. Then draw the same components in the separate chat window the decisions name, and retire the page they replace, so a conversation no longer hides the library.

No Raycast logo, icon, wordmark, font file or image is copied. The reference supplies proportions and the order of controls; every value comes from `TranscriberTheme`, every glyph from SF Symbols or `AIIcon`, and every word from Skilled Transcriber's own copy.

### Operator Decisions (2026-12-14)

| Decision | Verbatim | Consequence |
|----------|----------|-------------|
| The look | "the chat pop over should mimic raycast chat 1:1, our current popover is badly designed in some places" | The reference's layout and proportions apply to both chat surfaces, with Skilled Transcriber's tokens, icons and copy, and no brand asset. |
| The home | "lets not have it be a page but let it on click always open a popover chat window exactly like raycast so you can still navigate Skilled Transcriber" | The Chat page retires as a destination. The sidebar Chat item and Command-J open a separate, non-modal chat window, so the library stays reachable behind it. |

These two decisions change the shape of this packet, not its component work. Section 3
already measured the reference, and the same one-frame chrome, message views and composer
serve the panel and the window. What changes is where the conversation draws: a window that
floats beside Skilled Transcriber, not a page that replaces it.

<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
N/A: planning only. No command's behavior changed. The reads below are the anchors
this packet cites, taken on 2026-12-14 from transcriber-app/native.

$ grep -n "strokeBorder(TranscriberTheme.surfaceBorder\|padding(.horizontal, docked\|padding(.vertical, docked" native/sources/native-app/meeting-chat-view.swift
163:                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
167:        .padding(.horizontal, docked && expanded ? rem(16) : 0)
168:        .padding(.vertical, docked && expanded ? rem(12) : 0)
$ grep -n "padding(floats\|borderStrong" native/sources/native-app/dashboard-root-view.swift
461:                    .padding(floats ? rem(6) : 0)
466:                            .strokeBorder(TranscriberTheme.borderStrong.opacity(floats ? 1 : 0), lineWidth: 1)
$ grep -n "cornerRadius: 24\|isFocused ? 2 : 1" ai-elements-swift/sources/ai-elements-swift/ai-prompt-input.swift
39:        .background(theme.surface, in: RoundedRectangle(cornerRadius: 24))
40:        .overlay(RoundedRectangle(cornerRadius: 24).stroke(isFocused ? theme.focus : theme.border, lineWidth: isFocused ? 2 : 1).allowsHitTesting(false))
$ wc -l
    1666 native/sources/native-app/meeting-chat-view.swift
      92 native/sources/native-app/meeting-chat-model-picker.swift
     134 native/sources/native-app/chat-index-layout.swift
      42 ai-elements-swift/sources/ai-elements-swift/ai-prompt-input.swift
      39 ai-elements-swift/sources/ai-elements-swift/ai-message.swift
    1973 total
```

Two nested edges and two nested paddings are confirmed at the cited lines, the composer's ring and 24 point corner are confirmed in the package, and the chat surface is one file of 1666 lines that the redesign must not grow.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:research -->
## 3. SOURCE SURVEY

### 3.0 The four captures this packet measures

The operator's four captures sit in `context/` beside this packet, with their own README: the current panel, the reference window, the current Chat page and the reference window with its sidebar opened. They are local only. Their layout is measured here, and no pixel, logo, artwork or line of their chat text is copied into a render, a test, a document or a commit.

### 3.1 The reference, as the four captures show it

| Part | Reference | Skilled Transcriber value | Token or rule |
|------|-----------|--------------|---------------|
| Frame | one window, one edge, no inner panel | one card, `cornerLarge`, one `surfaceBorder` hairline | mapping.md §6: cards 16, edges are hairlines, no shadow on panels |
| Panel width | a wide, short window | 560 point maximum, clamped to the visible column less a 16 point gutter at the 520 point minimum, subject to OQ-8 (revised by the UI review fixes, 2026-12-17) | `meetings-list-layout.swift:211` |
| Header | about 44 points | `rem(44)` | 32 point controls with 6 above and below |
| Header control | small rounded square with a subtle fill | 32 by 32, `cornerMedium` 8, unfilled at rest, `backgroundHover` on hover and `surfaceSelected` when pressed, with the Skills and Settings group keeping one soft plate (revised by the UI review fixes, 2026-12-17) | mapping.md §6: badges 6, chip fill `surfacePrimary` |
| Title | name 13 to 14, model name 11 to 12 in gray under it | 13 semibold, then 11 in `textTertiary` | mapping.md §5 |
| Right group | search, then Command shortcuts and settings as one small group | search, then a two segment group (Skills, Settings), which is the operator's mapping of that group | same 32 point square per segment |
| Question | small gray pill, right aligned | `surfacePrimary` fill, `cornerMedium` 8, 10 by 12 padding, at most 70 percent of the width | mapping.md §6: fields and buttons 8 |
| Answer | plain text, no bubble, fade on the newest text while streaming | `reading` 16 on the page, no fill, no border, with a vertical fade at the foot of a streaming answer (revised by the UI review fixes, 2026-12-17) | mapping.md §5 |
| Composer | one line pinned at the bottom | `rem(44)`, grows to 6 lines, then scrolls | 34 point editor plus `rem(5)` above and below |
| Composer edge | a rounded field with one subtle edge | in the floating panel the card is the field and the composer draws no edge, while the docked composer and the chat window keep one `surfaceBorder` hairline at `cornerMedium` (revised by the UI review fixes, 2026-12-17) | mapping.md §6: inset input field, 8 point radius |
| Composer left | plus | plus, one 24 point square | |
| Composer right | small square send or stop | one 24 point square, Mist fill and Iron glyph, Stop while busy | mapping.md §3: the primary action is neutral Mist |
| Composer focus | no ring | no focus ring; the caret is the focus mark | mapping.md §6: "Raycast draws no focus ring", caret only |
| Hint line | none | none; the key goes in the send button's tooltip | |

The reference's own window controls at the leading edge are macOS traffic lights. Skilled Transcriber's panel is not a window, so that slot holds the history toggle, which is the panel's nearest equivalent, and New chat follows it.

### 3.2 The panel and the page as they draw today

| Concern | Source | Fact |
|---------|--------|------|
| Outer panel | `dashboard-root-view.swift:453-481` | 6 point padding, `backgroundRaised`, `cornerLarge`, `borderStrong` hairline, shadow at 0.45 with an 18 point radius, 560 widest, bottom trailing, floating over the action bar |
| Inner panel | `meeting-chat-view.swift:158-169` | `backgroundDeep` when expanded, 20 point clip, `surfaceBorder` ring, 16 by 12 padding, `backgroundBase` behind it |
| Header | `meeting-chat-view.swift:239-279` | Clock, Skills menu, title and subtitle, open arrow, chevron, New chat; 32 point targets, 24 by 12 padding |
| Header, just the row | `:278` | `.padding(.horizontal, rem(24)).padding(.vertical, rem(12))` |
| Page bar | `:284-335` | 48 point bar: index search, `Chat ›` crumb, title, clock, New chat, Chat and Terminal switch |
| Turns | `:1087-1175` | `AIMessage(.user)` with the question and file previews, then `AIMessage(.assistant)` with waiting, research, reasoning, answer, sources and actions |
| User message frame | `ai-message.swift:25-32` | Right aligned, `theme.surface`, 14 by 10 padding, 14 point corner |
| Assistant message frame | `ai-message.swift:33-35` | No frame, full width leading |
| Waiting state | `:1108-1116`, `:1584-1602` | A shimmer label that cycles four phrases every 5 seconds |
| Composer frame | `ai-prompt-input.swift:31-41` | `theme.surface`, 24 point corner, 2 point ring on focus, 14 point padding |
| Docked footer | `:630-698` | `@`, scope chip, model and thinking, quick actions, paperclip, send or stop in a 32 point circle |
| Page footer | `:714-803` | `@`, scope chip, quick actions, paperclip, Skills chip, model chip, hairline, Send with `⌘↵` |
| Hint line | `:621-626` | `⌘↵ Send · ↵ New line` |
| Compact fold | `:576-580`, `design-system/README.md:426-438` | The docked composer folds to one slim row when empty and unfocused |
| Composer height | `:1607-1618` | Measured from the draft, `min(144 * zoom, max(34 * zoom, height + 16))` |
| Skills | `:246-251`, `:352-359`, `:844-900`, `:910-920` | Menu, `/` suggestions, New skill, Import SKILL.md, duplicate and edit |
| History | `:241-245`, `:361-392` | Clock popover, 280 by 340, sessions with date and rename or delete |
| Scope | `:639-650`, `:721-732`, `meeting-chat-scope-picker.swift` | Sliders chip with the scope label and the date range |
| Model | `:652-665`, `:759-775`, `meeting-chat-model-picker.swift` | Popover with provider, model, thinking slider and a Settings link |
| Attachments | `:595-597`, `:805-842`, `meeting-chat-attachment-preview.swift` | Meeting chips, file previews, "Checking attachments…", the provider note |
| Keys | `:1478-1508`, `meetings-list-layout.swift:213`, `:1510-1523` | Command-Return sends, Return types a new line or picks a suggestion, up, down, tab, Escape stops or closes, Command-J opens |

### 3.3 What the panel and the page share, and what they do not

They already share the coordinator, the draft, the editor, the turn view and the model picker. They do not share their chrome: the panel has a custom `header` and a `dockedFooter`, the page has a `pageBar` and a `pageFooter`, and the two footers repeat the same seven controls in two arrangements (`:630-698` against `:714-803`). This is the drift the redesign removes: one `ChatHeaderBar`, one `ChatComposerBar` and one set of message views, drawn twice.

### 3.4 The scoring of each gap against the design rules

| Gap | Rule it breaks | Source of the rule |
|-----|----------------|--------------------|
| Two frames | Cards take one hairline ring, not a card inside a card | mapping.md §6, Depth |
| A 24 point corner and a 2 point ring | Buttons and fields are 8; focus in the Raycast screens is the caret alone | mapping.md §6, Components and Focus |
| A hint line under the composer | Copy stays concise; a shortcut belongs on the control it explains | `transcriber-app/AGENTS.md:160-163` |
| Model in the composer | The title block carries the context; the composer carries the question | this packet, from the reference |
| A waiting phrase for a stream | Progress is real activity, never a generic status label | `transcriber-app/AGENTS.md:200-205` |
<!-- /ANCHOR:research -->

---

<!-- ANCHOR:scope -->
## 4. SCOPE

### 4.1 In Scope
- One frame: the inner card, its ring and its two paddings go. The outer card, the lift and the 560 point maximum width stay, with the width clamped to the visible column less a 16 point gutter at the 520 point minimum (revised by the UI review fixes, 2026-12-17).
- One `ChatHeaderBar` of 44 points: history, New chat, the two-line title (chat title over model and scope), search, and one grouped Skills and Settings control.
- Message views: a gray user pill, plain assistant text, and a streaming state with a vertical fade at the foot of the answer that replaces the waiting phrase (revised by the UI review fixes, 2026-12-17).
- One `ChatComposerBar`: a 44 point row with a plus button, the placeholder "Ask about your meetings, @ a meeting, / for skills…" (revised by the UI review fixes, 2026-12-17), and one square send or stop. It grows to six lines and then scrolls.
- A plus menu holding Attach files, Choose meetings (the scope picker, revised by the UI review fixes, 2026-12-17), @ Attach a meeting, Prepare a question and Skills.
- The same components in the separate, non-modal chat window that the sidebar Chat item and Command-J open, so the panel and the window cannot drift.
- The retirement of the Chat page as a destination, with its chat history moved into the window's sidebar and its index actions kept in the window.
- The window chrome: title, size, position memory, one frame, and the reference's controls.
- Additive options on `AIPromptInput` so the host sets the corner and the ring, with the package's porting notes updated; no host that does not pass them changes.
- Find in chat, opened by the header's search button and one key.
- Tests, five renders and their review beside the reference, the design system note, the catalog, the playbook and the pending changelog entry.
- Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

### 4.2 Out of Scope
- Any change to the coordinator, the store, retrieval, providers, citations, scope rules, skills, attachments, export or persistence.
- The chat history store and its queries. The window's sidebar draws the same sessions with the same actions; it adds no new query and no new field.
- The agent Terminal face. Where it lives after the page retires is OQ-9.
- Any Raycast brand asset: logo, wordmark, icon set, font file or screenshot.
- A new appearance, theme branch or color role. Every value is an existing token.

### 4.3 Feature Inventory, every current feature and its home after the redesign

Each row names where the feature lives today and where it lives afterwards. No row is dropped; the last column says how it is proven.

| # | Feature | Today | After the redesign | Proof |
|---|---------|-------|--------------------|-------|
| 1 | Outer panel card, lift, 560 width | `dashboard-root-view.swift:461-471` | Unchanged, and now the only frame | Render `19b`, `01c` |
| 2 | Inner card, ring, 16 by 12 padding | `meeting-chat-view.swift:158-169` | Removed | Render diff and a source test |
| 3 | Recent chats clock and popover | `:241-245`, `:361-392` | Header leading button, first position, same popover | Manual and `ChatPopoverLayoutTests` |
| 4 | Skills menu, New skill, Import SKILL.md | `:246-251`, `:352-359`, `:910-920` | Header grouped control, Skills segment, plus menu (Skills), and `/` in the composer | Manual, same handlers |
| 5 | Title and subtitle | `:252-257` | Two-line title: chat title, then model and scope | Render and unit test |
| 6 | Model and thinking picker | `:652-665`, `:759-775`, `meeting-chat-model-picker.swift` | The model text in the title is the button; same popover | Manual and unit test |
| 7 | Open the chat in the Chat page | `:259-262` | Header trailing button, panel only, now opens the separate chat window | Manual |
| 8 | Show and hide the conversation | `:263-273` | Header trailing chevron, panel only, same state | Manual |
| 9 | New chat | `:274-277`, `:345-350` | Header leading compose button | Render and manual |
| 10 | Page bar: search, crumb, title, clock, New chat, Chat and Terminal switch | `:284-335`, `chat-terminal-page.swift:35-36` | The page retires. The window's header carries the search, the title and New chat; the history moves to the window's sidebar | Render `19b`, window shots |
| 11 | Question pill | `:1092-1104`, `ai-message.swift:25-32` | Same pill: `surfacePrimary`, `cornerMedium`, 10 by 12, at most 70 percent | Render `19b` |
| 12 | Hover copy on the question | `:1101-1104`, `:1528-1580` | Unchanged, aligned to the pill | Manual |
| 13 | Waiting phrase and cycle | `:1108-1116`, `:1596-1602` | Replaced by the streaming state; the phrases stay only for a real provider wait | Unit test `ChatPopoverLayoutTests.streaming` |
| 14 | "Saving question" shimmer | `:589-592` | Same shimmer, in the message column | Render |
| 15 | Research steps and tool rows | `:1117-1129`, `:1181-1198` | Unchanged, under the answer | Manual |
| 16 | Reasoning summary | `:1130-1133` | Unchanged | Manual |
| 17 | Answer markdown and its citations | `:1135-1148`, `meeting-chat-response-view.swift` | Unchanged, plain on the frame, `reading` 16 | Render `19b` |
| 18 | Document coverage note | `:1149-1158` | Unchanged | Manual |
| 19 | Stopped, interrupted, deleted source, Try again | `:1159-1168` | Unchanged | Manual |
| 20 | Copy, export, edited draft | `:1200-1217` | Unchanged, hover under the answer | Manual |
| 21 | Scope change label between turns | `:138-142` | Unchanged | Manual |
| 22 | Loading a conversation | `:131-136` | Unchanged | Manual |
| 23 | Native editor: undo, IME, dictation, skill tags | `:606-610`, `:1254-1476` | Same editor and text sync; the row grows 1 to 6 lines | Existing tests plus `ChatPopoverLayoutTests` |
| 24 | Placeholder | `:601-605` | "Ask about your meetings, @ a meeting, / for skills…" (revised by the UI review fixes, 2026-12-17) | Render |
| 25 | Composer corner and focus ring | `ai-prompt-input.swift:39-40` | 8 point corner, no ring, caret only | Render and `UIPolishConventionTests` |
| 26 | `@` button | `:634-638`, `:716-720` | Plus menu row, "@ Attach a meeting…", same insert | Manual and unit test |
| 27 | Scope chip, scope label and dates | `:639-650`, `:721-732` | Title line scope text (click opens the picker), plus menu "Choose meetings…" (revised by the UI review fixes, 2026-12-17) | Manual and unit test |
| 28 | Prepare a question | `:666-674`, `:733-745` | Plus menu, "Prepare…", same actions | Manual |
| 29 | Attach files paperclip | `:675-679`, `:746-750` | Plus menu, "Attach files…" | Manual |
| 30 | Send and Stop | `:680-694`, `:777-799` | One 24 point square, Mist fill, Stop while busy | Render and unit test |
| 31 | Hint line | `:614-626` | Removed; the send tooltip names `⌘↵` and `↵` | Render and unit test |
| 32 | Provider and privacy note | `:614-620` | Unchanged, only with files | Manual |
| 33 | Compact fold | `:576-580`, `design-system/README.md:426-438` | Kept: the empty, unfocused docked bar is the 44 point row | Unit test and manual |
| 34 | Meeting chips, file chips, "Checking attachments…" | `:595-597`, `:805-842` | Unchanged, above the row | Manual |
| 35 | Skill suggestions on `/`, mention suggestions on `@` | `:587-588`, `:844-900`, `:938-984` | Unchanged, anchored above the bar | Existing tests |
| 36 | Error line | `:584-586` | Unchanged, above the bar | Manual |
| 37 | Chat index: search, day sections, rows, counts | `:286-289`, `:459-507`, `chat-index-layout.swift` | The window's sidebar: search, "Recent", month groups and rows, same counts | Existing tests |
| 38 | Chat index: action panel, action bar, keys | `:431-443`, `:515-563`, `chat-index-layout.swift:12-23` | The sidebar's action panel and keys, same actions | Existing tests |
| 39 | Empty states | `:419-426` | Kept in the sidebar and the window's empty state | Render `19` |
| 40 | Chat and Terminal switch | `chat-terminal-page.swift:63-84` | Retires with the page; where Terminal goes is OQ-9 | Decision record |
| 41 | Command-J opens and closes the panel | `meetings-list-layout.swift:213`, `:282-290` | Command-J opens the window; the panel keeps the same key | Unit test |
| 42 | Escape stops an answer or closes the panel | `:172-176`, `:1510-1523` | Unchanged, and Escape closes the window after a stop | Unit test |
| 43 | Command-Return sends, Return new line, up, down, tab | `:1478-1508` | Unchanged, and the tooltip now states it | Unit test |
| 44 | Index keys Return, Command-J, Command-K, rename, delete | `chat-index-layout.swift:12-23` | Kept in the window's sidebar list | Existing tests |
| 45 | Accessibility labels and identifiers | `chat.historyTasks`, `chat.skillSuggestions`, `chat.search`, `meeting-chat-scope`, `meeting-chat-attach-files`, `meeting-chat-mention-suggestions`, `meeting-chat-send`, plus the composer label at `:609` | All seven identifiers kept, moved onto the new controls; none renamed, and the label stays | `ChatPopoverLayoutTests` lists each identifier |
| 46 | Shortcuts table row for Ask | `shortcuts-table-layout.swift:321` | Unchanged in wording; it now opens the window, and the new find key joins it | `ShortcutsTableTests` |

### 4.4 What intentionally goes

Four things, each replaced rather than lost: the inner card (`#2`), the hint line (`#31`, now the send tooltip), the waiting phrase as the pending state (`#13`, now the streaming state plus one activity line) and the Chat page as a destination (`#10`, `#37` to `#40`, now the window plus its sidebar). No capability is removed.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The panel draws one frame: the inner card, its 20 point clip, its `surfaceBorder` ring and its 16 by 12 padding are gone, and the outer card keeps its 560 point maximum width clamped to the visible column less a 16 point gutter, its lift and the draft (revised by the UI review fixes, 2026-12-17). |
| REQ-002 | A 44 point `ChatHeaderBar` holds history, New chat, a two-line title (chat title, then model and scope as separate buttons), search, and one grouped Skills and Settings control. |
| REQ-003 | The conversation draws the user message as a gray pill and the answer as plain text, and a pending turn streams with a fade at the foot of the answer instead of printing "Preparing your answer" (revised by the UI review fixes, 2026-12-17). |
| REQ-004 | One 44 point composer row holds a plus button, the "Ask about your meetings, @ a meeting, / for skills…" placeholder and one square send or stop. It grows to six lines, then scrolls (placeholder revised by the UI review fixes, 2026-12-17). |
| REQ-005 | The plus menu holds Attach files, Choose meetings, @ Attach a meeting, Prepare a question and Skills. Every composer control in section 4.3 is reachable from it or from the header (row name revised by the UI review fixes, 2026-12-17). |
| REQ-006 | Every key keeps its behavior: Command-J, Escape, Command-Return, Return, up, down and tab, and the Chat index keys, with Escape closing find first while find is open (revised by the UI review fixes, 2026-12-17). Find in chat takes a key that no menu item owns, proven by the collision test. |
| REQ-007 | A separate, non-modal chat window draws the same header, message views, composer and history sidebar from the same components as the panel, so the library stays reachable behind it. |
| REQ-008 | The Chat page retires as a destination: the sidebar Chat item and Command-J open the window, and no navigation path lands on the page. |
| REQ-009 | The gate passes twice from the final tree and `scripts/fork.sh build` prints its `ok` line. |

### P1 - Required (complete OR a user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-010 | Every value is an existing token (`TranscriberTheme`, `rem`); no raw color, radius, shadow or unscaled point literal is added, and `TranscriberModeStyleTests`, `TranscriberColorRolesTests` and `UIPolishConventionTests` hold their baseline. |
| REQ-011 | The new pure logic and the inventory have tests in a suite listed in `scripts/fork.sh` `TEST_FILTERS`. |
| REQ-012 | Five render shots are redrawn and reviewed beside the reference: the panel on the Meetings list, the panel on a meeting page, the window with its sidebar, the panel at 200 percent and the panel at the 520 point minimum. |
| REQ-013 | The design system note, the catalog, the playbook, the architecture note when behavior changed, and the pending changelog entry follow the change. |
| REQ-014 | VoiceOver reads the title as a heading, the model and scope as two buttons, the send or stop as one button with its shortcut, and Reduce Motion removes the fade. |
| REQ-015 | The window opens at one remembered size and position, floats above the main window without taking the library away, and closes with Escape or Command-J without losing the draft. |
| REQ-016 | The window's sidebar carries the same sessions, search, month groups and item actions as the retired index, and it draws them inside the one frame, as the reference does. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: A side-by-side image of the reference window and the redrawn panel shows the same part order and the same proportions, with every remaining difference written down in the build's summary.
- **SC-002**: The panel reads as one frame at 100, 150 and 200 percent zoom, and at the 520 point window minimum.
- **SC-003**: The inventory in section 4.3 is fully reachable in the built app: each row has a manual check that names the control.
- **SC-004**: The gate passes twice and the build prints `ok`, with the suite and test counts of the final tree recorded against the baseline.
- **SC-005**: The window opens beside Skilled Transcriber at its remembered size, Command-J toggles it, Escape closes it, and the library behind it is still clickable.
- **SC-006**: No sidebar item and no command lands on the Chat page, and the window's sidebar lists the same sessions the retired index did.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | `AIPromptInput` is the shared package's public component, and its 24 point corner and 2 point ring are used by any host that draws it | Changing the default would restyle every host silently | Add two options with the current values as defaults, so only a host that passes them changes; update `PORTING.md` and the package README in the same commit |
| Risk | Moving `@`, the scope chip, the quick actions and the paperclip behind one plus menu hides four affordances | Discoverability drops, and a feature tour may point at a control that moved | The placeholder names `@` and `/`; the scope stays on the title line; the tour targets are checked in the build |
| Risk | The panel floats over the action bar, and removing the inner card can make it read as part of the page | The panel loses its separation | Keep the outer lift and the one hairline; compare both at the same window in the render |
| Risk | The model and scope share one subtitle line | One tap target would make both unreachable by keyboard and VoiceOver | Draw them as two buttons in an `HStack`, not one `Text` with two tap gestures |
| Risk | The streaming fade costs a mask on every frame | Render cost during a stream; Reduce Motion | One mask on the streaming block only, removed on completion, and Reduce Motion removes it |
| Risk | Two surfaces, one set of components | A panel-only tweak drifts the window again | Both call `ChatHeaderBar`, `ChatMessageView` and `ChatComposerBar`; a source test forbids a second header or footer in the chat files |
| Risk | A window that floats over Skilled Transcriber can cover the library it was meant to keep reachable | The person trades a page for a floating blocker | One remembered size, a narrow default, no full-screen mode, and the window never draws over the menu bar; the library stays usable beside it |
| Risk | The Chat page is removed while someone still uses it | A lost destination and a lost Terminal face | The sidebar item and Command-J open the window first, the page retires in the same commit, and OQ-9 settles Terminal before the page is deleted |
| Dependency | `ai-elements-swift` in `Package.resolved` | The options must exist before the composer adopts them | Phase 1 lands the additive options first |
| Dependency | `TranscriberTheme` metrics and `rem` | The 44 point header and composer rows must scale with zoom | Read every length through `TranscriberTheme` or `rem`, and test at 0.67, 1 and 2 |
| Dependency | The screenshot harness (`TRANSCRIBER_SCREENSHOT_RENDER=1`, a synthetic `CFFIXED_USER_HOME`) | The five shots cannot be drawn without it | Phase 1 records the harness command and the fixture names |
| Dependency | The operator's answers to OQ-1 to OQ-9 | OQ-1, OQ-2 and OQ-9 change keys, window behavior and where Terminal lives | Answer OQ-9 before the page is deleted, and OQ-1 before Phase 4 |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:context -->
## 8. CONTEXT

Four screenshots sit in `context/`, which is local-only: they show a real chat title, real
prompts and a third-party app window. They must never be copied into app docs, tests,
fixtures, a screenshot set or the public repository, and no Raycast logo, artwork or font is
reused from the reference shot. `context/README.md` describes each one.

| File | What it shows |
|------|---------------|
| `context/CleanShot 2026-12-14 at 16.27.33.png` | The current popover: double frame, crowded header, "Preparing your answer...", boxed and ringed composer, hint line; the problem |
| `context/CleanShot 2026-12-14 at 16.27.42.png` | The reference chat window: one frame, 44 point header, model under the title, gray user pill, plain answer, slim composer; the target |
| `context/CleanShot 2026-12-14 at 16.28.26.png` | The current Chat page with search, New chat, the Chat and Terminal switch and a big composer; the page the decision retires |
| `context/CleanShot 2026-12-14 at 16.28.33.png` | The reference with its history sidebar, month groups and message action icons under the answer; the sidebar the window adopts |

<!-- /ANCHOR:context -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS

Decisions taken on 2026-12-16 under the parent loop's recommended-default rule (parent D8): OQ-1 Shift-Command-F; OQ-2 above Skilled Transcriber only with one remembered frame; OQ-3 keep the compact fold at the same 44 points; OQ-4 hide the default scope on the title line; OQ-5 fade only while an answer streams; OQ-6 include the thinking level in the model line; OQ-7 find searches the open conversation; OQ-8 keep the 560 point panel width; OQ-9 a second sidebar item, Terminal, under Chat opens the same separate window in terminal mode, so no page destination remains.

Each question names a recommendation, so a "yes" answer is one word.

- **OQ-1: Which key opens find in chat?** The header's search button needs a key that no menu item owns; Command-F is the sidebar's global search (`sidebar-order.swift:114`) and Command-Option-F is the meetings column's filter (`meetings-column.swift:42`). Recommended: Shift-Command-F, proven free by the main-menu collision test, with the key cap on the search button.
- **OQ-2: Does the window float above other apps, or only above Skilled Transcriber?** The reference is a floating window. Recommended: above Skilled Transcriber only, with one remembered size and position, because a window over every app would repeat the screen-blocking behavior the meeting overlay packet already declined.
- **OQ-3: Does the empty, unfocused docked bar keep its compact fold?** Today it folds to one slim row (`design-system/README.md:426-438`), which is close to the reference's single line. Recommended: keep the fold and make the folded row the same 44 points, so folding and unfolding no longer change the height.
- **OQ-4: What does the scope read when it is "All saved meetings"?** Recommended: draw nothing on the title line for the default, so the subtitle reads only the model, and show the scope only when it is a meeting, a folder or a date range. The plus menu always names the current scope.
- **OQ-5: Does the streaming fade run on a completed answer?** Recommended: no. The fade marks the leading edge of a live stream only, and it is removed when the turn ends, so a finished answer is plain text.
- **OQ-6: Does the model line include the thinking level?** The composer chip shows "· High" today (`:657`, `:762-765`). Recommended: yes, "Claude Sonnet 4.6 · High" in the same 11 point tertiary style, since the popover already edits both.
- **OQ-7: Does find in chat search the open conversation only?** Recommended: the open conversation, because the window's sidebar already searches every chat by title. A hit scrolls the turn into view and marks the matched runs in the accent tint.
- **OQ-8: Does the panel widen from 560 now that the header holds controls?** Recommended: keep 560 and prove it at the 520 point window minimum first. The reference window is 560 wide in the capture, so the width is already 1:1. If the title truncates at the minimum, widen to 600 in the same commit that moves the width into `ChatPopoverMetrics`.
- **OQ-9: Where does the Terminal go when the Chat page retires?** The reference has no tabs and no terminal. Recommended: a second item under Chat in the sidebar that opens the same separate window in terminal mode, so no navigation path lands on a page again. Alternatives: a tab inside the window, which departs from the reference, or retiring the face, which loses the agent work.

### Recorded answers (2026-12-17)

The answers below keep the 2026-12-16 decisions taken under the parent loop's recommended-default rule (parent D8), recorded as default taken under the overnight directive, 2026-12-17.

| OQ | Answer | Source |
|----|--------|--------|
| OQ-1 | Shift-Command-F opens find in chat. The collision test proves the key is free of the main menu and the key cap sits on the search button. | default taken under the overnight directive, 2026-12-17 |
| OQ-2 | The window floats above Skilled Transcriber only, with one remembered size and position. | default taken under the overnight directive, 2026-12-17 |
| OQ-3 | The compact fold stays, and the folded docked row is the same 44 points. | default taken under the overnight directive, 2026-12-17 |
| OQ-4 | The default all-meetings scope and a new chat's empty meeting choice draw nothing on the title line. The plus menu always names the current scope, with the picker row named Choose meetings. (revised by the UI review fixes, 2026-12-17) | default taken under the overnight directive, 2026-12-17 |
| OQ-5 | The streaming fade runs only on a live stream and is removed when the turn ends and when Reduce Motion is on. It is a vertical mask at the foot of the answer only, never on line starts or status rows. (revised by the UI review fixes, 2026-12-17) | default taken under the overnight directive, 2026-12-17 |
| OQ-6 | The model line includes the thinking level, for example Claude Sonnet 4.6 · High. The model button keeps its width, a dot separates it from the scope, and the scope truncates first. (revised by the UI review fixes, 2026-12-17) | default taken under the overnight directive, 2026-12-17 |
| OQ-7 | Find in chat searches the open conversation only. A hit scrolls the turn into view and marks the matched runs in the accent tint. Every word must match, answers are tinted as questions are, and Escape closes find first. (revised by the UI review fixes, 2026-12-17) | default taken under the overnight directive, 2026-12-17 |
| OQ-8 | The panel keeps 560 points when there is room and clamps to the visible column less a 16 point gutter, so it stays on screen at the 520 point minimum. (revised by the UI review fixes, 2026-12-17) | default taken under the overnight directive, 2026-12-17 |
| OQ-9 | A second sidebar item, Terminal, under Chat opens the same separate window in terminal mode, so no page destination remains. Terminal mode hides the chat history sidebar. (revised by the UI review fixes, 2026-12-17) | default taken under the overnight directive, 2026-12-17 |
<!-- /ANCHOR:questions -->
