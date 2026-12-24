---
title: "Chat citations"
description: "Each chat answer keeps the meeting passages it used and the app shows the excerpt behind every numbered marker."
trigger_phrases:
  - "chat citations"
  - "sources behind an answer"
  - "open a cited passage"
  - "meeting chat sources"
version: 1.0.0.0
---

# Chat citations

## 1. OVERVIEW

Each chat answer keeps the meeting passages it used and the app shows the excerpt behind every numbered marker.

A reader follows a marker in the answer or a passage in the source list below it, then jumps into the meeting if the passage still stands.

---

## 2. HOW IT WORKS

`MeetingChatView.attributedAnswer` turns each source marker in the answer into a numbered link that carries the `transcriber-citation` scheme, and it removes any other link the model wrote. Selecting a link in the answer opens `MeetingChatCitationView` in a popover. The popover shows its excerpt through `SpeakerNameCitationText`, which applies the meeting's current speaker names while the stored text still sits in the transcript. A later rename reaches the next display.

The popover repeats the source kind from `MeetingChatSourceKind.label`, the meeting title, the date and the excerpt, which can be selected. On appearance it reads the meeting again through `MeetingChatCoordinator.source` and compares `revision` with the citation. A changed meeting shows "This source changed since the answer was written." and a missing one shows "This source is no longer available.". The "Open in meeting" button stays disabled while the meeting is missing.

Under the answer, `MeetingChatSourcesView` groups the citations by meeting through `MeetingChatSourceGroup.grouped` and titles the disclosure through `MeetingChatSourceGroup.label`, which counts meetings and passages. Each row keeps the number of its marker in the answer. Each row shows the same named excerpt, and it follows a rename while the list is open. "Open in meeting" calls `TranscriberController.showMeetingChatSource`, which opens the meeting document and highlights the passage. When the passage no longer matches the text, the meeting screen shows "The exact passage has changed. This is the original excerpt from the answer.".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-chat-citation-view.swift` | Handler | line 33: MeetingChatCitationView shows one cited passage and its open action |
| `native/sources/native-app/meeting-chat-coordinator.swift` | Shared | `source` reads the meeting again so the popover can compare its `revision` with the citation |
| `native/sources/native-app/speaker-name-citation-text.swift` | Shared | line 53: followShownExcerpts of `SpeakerNameCitationText` keeps the shown excerpts named until the view closes |
| `native/sources/native-app/meeting-chat-view.swift` | Handler | Sends answer links to the popover and lists the sources under the answer |
| `native/sources/native-app/meeting-chat-response-view.swift` | Shared | `attributedAnswer` rewrites markers and drops links that are not citations |
| `native/sources/transcriber-core/meeting-chat-models.swift` | Shared | `MeetingChatCitation` and `MeetingChatSourceKind` hold the evidence |
| `native/sources/native-app/controller.swift` | Handler | `showMeetingChatSource` opens the meeting at the cited passage |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | Highlights the passage and reports a passage that changed |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-chat-notes-action-tests.swift` | Automated test | Checks `MeetingChatSourceGroup` grouping, numbering and label text |
| `native/tests/transcriber-tests/meeting-chat-presentation-tests.swift` | Automated test | Checks that `MeetingChatView.attributedAnswer` keeps only real citation links |

---

## 4. SOURCE METADATA

- Group: Meeting chat
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-chat/chat-citations.md`
- Origin: fork-changed (speaker-identification)

Related references:
- [meeting-chat.md](meeting-chat.md) - Asks and answers questions about saved meetings
- [chat-retrieval.md](chat-retrieval.md) - Finds the passages an answer cites
- [speaker-names-in-outputs.md](../meetings-library/speaker-names-in-outputs.md) - Where speaker names reach the cited excerpts
