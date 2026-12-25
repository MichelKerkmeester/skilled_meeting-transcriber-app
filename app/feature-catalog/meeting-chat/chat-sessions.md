---
title: "Chat sessions"
description: "Meeting chat keeps each conversation as a session that can be reopened, renamed or deleted."
trigger_phrases:
  - "chat sessions"
  - "reopen a chat"
  - "rename a chat"
  - "delete a chat"
version: 1.0.0.0
---

# Chat sessions

## 1. OVERVIEW

Meeting chat keeps each conversation as a session that can be reopened, renamed or deleted.

A user meets sessions in the chat window's sidebar and in the floating panel's "Conversations" popover. Each saved chat keeps its title, its meeting scope and its turns.

---

## 2. HOW IT WORKS

The first send from an untitled composer creates a session through `createSession` with the title "New chat". The store records the meetings of a meeting selection and links an anchor meeting when the scope names a single meeting. The first turn then sets the automatic title from the first 64 characters of the question's first non-empty line. When an answer completes without insufficient evidence, the app asks the model for a 3 to 7 word title of at most 80 characters and saves it once, replacing the provisional automatic title unless the chat was renamed or the scope changed. A manual rename is never overwritten.

The chat window's sidebar lists saved sessions with a "Search chats…" field as one-line rows grouped by day (Today, Yesterday, then each earlier day), each with its message count from `MeetingChatStore.messageCounts` and its time. The search keeps the chats whose titles hold every word (`ChatIndexLogic`). Up and down move the selection, Return opens the chat, and Command-K lists Open chat, Rename (Command-R) and Delete chat (Control-X, after a confirmation). Selecting one calls `selectChat`, which shows the conversation while the turns load on the worker. The row menu offers "Rename…" and "Delete chat…". Rename stores a manual title, and Delete removes the session and clears its drafts. The header "New chat" button clears the selection and starts an untitled composer. The floating panel's clock button opens the same conversations in a popover.

`sessions` returns the stored sessions ordered by the last update. The `sessions` method with a meeting identifier also returns a chat anchored to or scoped to a meeting or one whose answers used that meeting as evidence. `updateSession` moves the context start forward when the scope changes.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/meeting-chat-store.swift` | Shared | line 13: MeetingChatStore creates, lists, updates and deletes chat sessions |
| `native/sources/native-app/meeting-chat-coordinator.swift` | Handler | line 655: selectChat switches to a session and reloads its turns |
| `native/sources/native-app/chat-popover-chrome.swift` | Handler | Draws the window sidebar list under its day group headings and its "Rename…" and "Delete chat…" actions |
| `native/sources/native-app/chat-index-layout.swift` | Shared | `ChatIndexLogic` groups the sessions by day (Today, Yesterday, then each earlier day) and keeps the chats whose titles hold every search word |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-chat-store-tests.swift` | Automated test | Checks that a session, its turn and an edited draft round trip through the store |

---

## 4. SOURCE METADATA

- Group: Meeting chat
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-chat/chat-sessions.md`
- Origin: upstream

Related references:
- [chat-scope.md](chat-scope.md) - Chat scope
- [meeting-chat.md](meeting-chat.md) - Chat about meetings
