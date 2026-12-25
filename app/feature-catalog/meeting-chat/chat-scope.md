---
title: "Chat scope"
description: "The scope picker sets which saved meetings and which dates a chat conversation can search."
trigger_phrases:
  - "chat scope"
  - "meeting context picker"
  - "choose meetings for a chat"
  - "date range for chat search"
version: 1.0.0.0
---

# Chat scope

## 1. OVERVIEW

The scope picker sets which saved meetings and which dates a chat conversation can search.

A user reaches it from the Meeting context picker in the chat settings inspector or from Choose meetings in the composer plus menu. The sheet itself is titled "Meeting context".

The inspector places the Search saved meetings switch directly beneath the Meeting context picker with the explanation "This chat can search your entire meeting library, including unattached meetings." That permission sits apart from the sources an answer actually uses. When it is on, the composer shows a search glyph with "Can search all meetings" beside the full meeting chip.

A single selected meeting draws a waveform beside the inspector's Meeting context label. Multiple meeting chips scroll sideways, fading under a trailing caret while more chips follow.

---

## 2. HOW IT WORKS

A segmented control offers "All saved meetings", "Folder" and "Specific meetings". Folder mode lists the folders of the library and adds a note that the folder alone is searched and its subfolders are excluded. Specific mode lists meetings with a "Find meetings by title" field, the shared `TranscriberSearchField` with its clear button, and a checkbox per meeting, and it offers "Clear selection" once a meeting is ticked.

The "Date range" switch adds the "From" and "Through" date pickers, limited by `MeetingChatScopePolicy.dateBounds` to the days from the earliest listed meeting through today. "Apply" stays disabled while folder mode has no folder. A date typed past the other one moves that one along, whether the caret leaves the field or Apply is pressed first, a date that cannot be read keeps the sheet open with a line that says so, and `MeetingChatScopePolicy.validDates` rejects a range that reaches past today. "Cancel" closes the sheet without a change.

Applying calls `MeetingChatCoordinator.setScope`. With no conversation open the coordinator creates one with that scope, otherwise it updates the current conversation. The inspector reports the scope through `scopeLabel`, as "All saved meetings", as the folder name followed by "This folder only", as the title of a single selected meeting or as a count of selected meetings. The `@` menu adds a single meeting through `addMeetingToScope` and drops the date limits. An unused draft follows the meeting or folder on screen through `MeetingChatScopePolicy.suggestedScope`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-chat-scope-picker.swift` | Handler | line 8: MeetingChatScopePicker collects the selection and the date range |
| `native/sources/native-app/meeting-chat-view.swift` | Handler | Opens the sheet from the chat settings inspector and the plus menu and reports the active scope through `scopeLabel` |
| `native/sources/native-app/meeting-chat-coordinator.swift` | Shared | `setScope` and `addMeetingToScope` store the scope on the conversation |
| `native/sources/native-app/meeting-chat-scope-policy.swift` | Shared | `suggestedScope`, `validDates` and `dateBounds` bound the choice |
| `native/sources/transcriber-core/meeting-chat-models.swift` | Shared | `MeetingChatScope` and `MeetingChatSelection` carry the value |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-chat-navigation-tests.swift` | Automated test | Checks `MeetingChatScopePolicy.suggestedScope`, the rejected future range and `MeetingChatScopePresentation.dateLabel` |

---

## 4. SOURCE METADATA

- Group: Meeting chat
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-chat/chat-scope.md`
- Origin: upstream

Related references:
- [meeting-chat.md](meeting-chat.md) - Asks and answers questions about saved meetings
- [chat-retrieval.md](chat-retrieval.md) - Finds the passages a question reads
