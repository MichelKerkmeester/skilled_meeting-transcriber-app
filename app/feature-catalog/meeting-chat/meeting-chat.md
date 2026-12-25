---
title: "Chat about meetings"
description: "The chat window answers questions about saved meetings with a model that reads the conversations in the chosen scope."
trigger_phrases:
  - "chat about meetings"
  - "ask a question about saved meetings"
  - "meeting chat composer"
  - "chat screen"
version: 1.0.0.0
---

# Chat about meetings

## 1. OVERVIEW

The separate chat window answers questions about saved meetings with a model that reads the conversations in the chosen scope.

A user opens it with "Chat" in the sidebar or Command-J. The Chat page retires as a destination, so the library stays reachable behind the non-modal chat window. The floating Ask panel in the lower corner of the page draws the same compact Raycast-style surface: a 44 point header, a gray question pill on plain streaming text, and a 44 point composer that grows to six lines behind a plus menu. The window's sidebar carries the chat history, search, day groups and item actions.

---

## 2. HOW IT WORKS

The user types a question in the composer and presses Command-Return or the square send button, whose tooltip names `⌘↵` and `↵`. Return starts a new line unless an open / or @ list has a match. While such a list has a match, Return chooses the highlighted row and Send is dimmed. Escape stops an answer while it streams, and closes the window when idle. Find in chat opens from the header search button, from Shift-Command-F, which belongs to no menu item, or from "Find" in the Edit menu and its Command-F while the chat window has the keyboard. The coordinator refuses a question that runs past its length limit with "Keep your question within 2,000 characters."

`MeetingChatCoordinator.send` saves the turn and starts the answer. While the answer runs, the newest line of the streaming answer fades at its foot, and `MeetingChatWaitingLabel` shows the phase text such as "Finding meeting context". For the phases "Contacting meeting AI", "Writing answer" and "Preparing answer" it shows a changing phrase from `MeetingChatWaitingStatus` instead. A real tool phase keeps its own label. The square send button turns into Stop for the length of the request. Reduce Motion removes the fade. When the conversation continues below the visible edge, its foot fades under a line that reads 'More below'. Both leave once the end is in view.

The plus is a 24 point button that opens the app's Menu panel with Attach files, Choose meetings, @ Attach a meeting, and Prepare a question and Skills as pages. The composer row is centred on one line: the plus, the placeholder, the caret and Send share one centre line, the placeholder takes the editor's own text inset, and the docked composer has the page fill, so list rows never scroll under it. The two-line header title carries the chat title over the model chip with its thinking level. The active scope is named by the Meeting context field in the Chat settings inspector and by the meeting chips above the composer. The model chip and the chat settings panel are described in [chat-model-picker.md](chat-model-picker.md). The book icon beside the settings button opens the skills menu, and the skills menu, the "/" list and the Manage skills sheet are described in [chat-skills.md](chat-skills.md). `ChatWindowController` opens one non-modal chat window above Skilled Transcriber only, at one remembered frame, and the sidebar Terminal row opens the same window in terminal mode. The floating window drags from any point that is not an interactive control through the shared window drag strip behind its content, so typing, text selection, controls and links keep their own mouse events while the remembered frame persists.

A finished answer appears in a `MeetingChatAnswerView` under its gray question pill. `MeetingChatView` marks a change of scope between turns with the turn label or with "Meeting context changed". An answer that stopped before its own end is never shown as a finished one. When it reached the length limit, a chat without native tool calls asks once more for a shorter answer and then says so. A stop by a content filter or a refusal gets its own message. An answer that the provider broke off asks the person to retry. When no meeting AI provider is connected, the view shows "Connect your meeting AI provider in Settings. Your question is saved here."

The floating chat panel has the panel corner of 12 and stands 16 over the foot of the page. Its conversation and lists give way to the height of its window. A Terminal setup page that does not fit closes its gaps first, then rests on whole parts over More below.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-chat-view.swift` | Handler | line 16: MeetingChatView draws the shared header, the turns and the composer |
| `native/sources/native-app/chat-popover-chrome.swift` | Handler | `ChatHeaderBar`, `ChatMessageView`, `ChatComposerBar` and `ChatHistorySidebar` draw both surfaces |
| `native/sources/native-app/chat-popover-metrics.swift` | Shared | `ChatPopoverMetrics` holds the 44 point header, the composer growth cap and the pill limit |
| `native/sources/native-app/chat-window-controller.swift` | Handler | `ChatWindowController` opens the separate non-modal chat window at its remembered frame |
| `native/sources/native-app/meeting-chat-coordinator.swift` | Shared | `send` reserves the turn and drives the answer |
| `native/sources/native-app/meeting-chat-response-view.swift` | Shared | `MeetingChatAnswerView` renders the answer text |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Draws the floating panel card over the action bar of the list screens |
| `native/sources/transcriber-core/meeting-chat-models.swift` | Shared | Holds the turn, the answer and the question length rule |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-chat-presentation-tests.swift` | Automated test | Calls `MeetingChatView.attributedAnswer` and `MeetingChatMentionQuery.find` |
| `native/tests/transcriber-tests/meeting-chat-client-tests.swift` | Automated test | Checks that a cut answer is refused for every provider without native tool calls and gets one shorter try |
| `native/tests/transcriber-tests/chat-popover-layout-tests.swift` | Automated test | Covers the popover metrics, growth cap, streaming fade, keys, window frame and page retirement |

---

## 4. SOURCE METADATA

- Group: Meeting chat
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-chat/meeting-chat.md`
- Origin: upstream

Related references:
- [chat-scope.md](chat-scope.md) - Sets which meetings a conversation can search
- [chat-citations.md](chat-citations.md) - Shows the sources behind each answer
