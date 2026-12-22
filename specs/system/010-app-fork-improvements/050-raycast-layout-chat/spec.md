---
title: "Feature Specification: Phase 50: raycast-layout-chat"
description: "The Chat page of the Skilled Transcriber Raycast redesign: no page title, a 48 point top bar with the chat crumb and title, history, New chat and the Chat and Terminal switch, and the composer's bottom line in the action bar style with Skills and model pickers and Send with one Command-Return key cap."
trigger_phrases:
  - "raycast layout chat"
  - "phase 50 raycast"
  - "Skilled Transcriber chat page raycast"
  - "chat send command return"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 50: raycast-layout-chat

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Superseded: replaced by 070-chat-popover-redesign, closed on 2026-12-18 |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/050`, first at `31e36ad`, then moved to `855f64e`, `4391285` and finally `40385e5`, and handed back as `scratch/050.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 50 |
| **Predecessor** | 047-raycast-layout-fidelity |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `40385e5`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the changed screens sit beside the mockup in `~/transcriber-recovery/050-work/sbs/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Chat page (screens 19 and 20): its top bar, the index without a page title, and the composer's bottom line on that page; their tests, screenshots and records. The floating Command-J composer keeps its look. People, Settings and Models are built by other designers and are not touched. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `40385e5`, which carries the fidelity pass, People, the review-fix pass and Settings and Models.
- Section 3.6 of the 041 layout proposal and option A of its mockups.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The Chat page still looked like the old document pages: a centered Chat and Terminal switch above a second header row, a large "Chat" page title, the Skills menu in the header and a composer whose pickers and round send button only showed once the field had focus.

### Purpose
Bring the page to the numbers the other Raycast screens use, put the model and skill pickers in the action bar style with Command-Return as the send hint, and keep the conversation layout and every chat feature working.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate (40385e5, coordinator baseline)
Test run with 2089 tests in 194 suites passed.
$ checkers (40385e5, measured on a clean checkout)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Top bar: one 48 point line with a gray "Chat ›" crumb and the chat title in a conversation, then history, New chat, a hairline and the Chat and Terminal switch on the right, drawn by the same keyed-segments view as the meeting header (Mist plate); the Terminal face gets the same bar.
- Index (operator decision): a plain 48 point "Search chats…" bar that filters the saved chats; full-width 36 point one-line rows grouped Today, Yesterday and by day, title on the left and message count and date as gray accessories; up and down, Return opens, Command-K with Open chat, Rename (Command-R) and Delete chat (Control-X, confirmed) in coral; the list action bar under the composer; `TranscriberEmptyState` with no chats.
- Composer bottom line on the page: @, context, question presets and attachments as gray icons on the left; Skills and model pickers as Raycast dropdown chips, a hairline and Send with one `⌘↵` key cap on the right; Stop with an `esc` cap in its place while an answer runs; the line stays drawn when the field is empty.
- Only Command-Return sends, on the page and in the floating composer; Return types a new line (and still picks from an open suggestion list). Escape stops a streaming answer and otherwise still closes the floating panel.
- Tests, renders of a conversation (19b), the index with saved chats (19c) and a streaming answer (19d), screenshots, user guide, catalog and playbook.

### Out of Scope
- The floating Command-J composer's look, apart from its key hint and tooltips.
- The conversation turns, citations and answer layout.
- People, Settings and Models screens.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every chat feature stays reachable: model picker, skills, @ attachments, context, presets, files, send, stop, history, rename and delete, New chat, Terminal |
| REQ-002 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-003 | The page uses the established numbers: no page title, a 48 point top bar, one key cap per shortcut, gray secondary labels, Raycast dropdown chips |
| REQ-004 | Changed behavior has tests: composer key mapping, the Escape decision, the send and stop shortcuts against the menu bar, the chat list sections, search, row accessories and keys, and the message counts |
| REQ-005 | Changed screenshots redrawn and set beside the mockup; records follow and the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The comparison images in `~/transcriber-recovery/050-work/sbs/` show the mockup, before and after.
- **SC-002**: `git apply --check` of `scratch/050.patch` exits 0 on a fresh `40385e5`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The floating composer shares `MeetingChatView` | Restyling it by accident | The new bar and bottom line apply only when the view is not docked; in 01c and 04c only the hint line changed, to "⌘↵ Send · ↵ New line" |
| Risk | Return no longer sends | Habit break for every user | Operator decision; the hint, tooltips, user guide and playbook name Command-Return |
| Risk | Command-Return taken by a menu item | The key would never reach the composer | A test checks the main menu does not own it |
| Risk | Parallel designers change the screenshot index counts | Merge conflict on `index.md` and the contact sheet | The coordinator rebases one patch at a time |
| Dependency | Patch on `40385e5` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still differs from the mockup is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
