---
title: "Implementation Plan: Phase 50: raycast-layout-chat"
description: "How the Chat page takes the Raycast numbers: a page bar and a page-only composer bottom line inside the shared chat view, a testable key map for Command-Return, a conversation render, then records and the patch."
trigger_phrases:
  - "raycast layout chat plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 50: raycast-layout-chat

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/050` at `40385e5` (moved from `31e36ad` through `855f64e` and `4391285`); `~/transcriber-recovery/050-base` is a clean `40385e5` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-050`, seeded from the 048 SwiftPM cache |
| **Work folder** | `~/transcriber-recovery/050-work`: scripts, gate, build and render logs, before and after renders, comparison images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
`MeetingChatView` serves both the Chat page and the floating composer. The page gets its own top bar and composer bottom line behind `docked == false`, built from the shared pieces (`transcriberListSearchBar`, `transcriberScopeChip`, `TranscriberShortcutHint`). The floating panel keeps its header and footer unchanged.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline at `40385e5`: 2089 tests in 194 suites (coordinator)
- [x] Checker baseline from the clean tree: anchors 42, playbook 0, convention 21 and 0
- [x] Before render of the set

### Definition of Done
- [x] The gate passes twice from the final tree
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Changed screens redrawn and set beside the mockup
- [x] `scratch/050.patch` applies on `40385e5`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `ChatIndexLogic` and `ChatIndexShortcuts` (new, `chat-index-layout.swift`): day sections, search, selection, row accessories and the list keys; `MeetingChatStore.messageCounts` counts questions and answers per chat. The list reuses `ActivityListModel`, `TranscriberListRow`, `TranscriberListSectionHeader`, `ActivityActionPanelOverlay` and `TranscriberActionBar`.
- `TranscriberKeyedSegments` (new, `transcriber-keyed-segments.swift`): the meeting header's segment drawing, now used by the meeting header and the Chat page.
- `ChatTerminalPage` hands the Chat and Terminal switch to the chat view as `pageBarAccessory`, and draws a bar with only the switch on the Terminal face.
- `MeetingChatView.pageBar`: the 48 point line. `pageFooter`: the action-bar-style bottom line. `dockedFooter`: the floating composer's footer, moved unchanged.
- `MeetingChatComposerKeys.key(keyCode:flags:)`: one key press to a composer key; `escapeAction(isAnswering:closesPanel:)`: stop, close or nothing. `MeetingChatShortcuts.send` is `⌘↵`, `stop` is `esc`.
- Render fixture: `openChatConversation`, `saveChats` and `startAnswering` (a stalled model); `reset` deletes every chat a shot made and puts the app's coordinator back.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup
Clone, seeded cache, checker baseline, before render.

### Phase 2: Page and records
Top bar, index title, composer bottom line, key map, tests, conversation render, docs, screenshots.

### Phase 3: Verify and hand back
Build, gate twice, checkers, side-by-sides, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `ChatPageModeTests`: only Command-Return sends, Return picks or falls through to a new line, Shift, Command-Shift and Option-Return do nothing; arrows reach the composer without Command; Escape stops first and closes only when idle; send and stop caps read `⌘↵` and `esc`, the menu owns neither, and it owns `⌘.`.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- None beyond the base commit. No worker agents were used.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/050.patch` restores `40385e5`. No config key or stored data changes.
<!-- /ANCHOR:rollback -->
