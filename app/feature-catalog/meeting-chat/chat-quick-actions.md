---
title: "Chat quick actions"
description: "The Chat composer offers prepared questions for next steps, decisions, a follow-up email and a weekly recap."
trigger_phrases:
  - "chat quick actions"
  - "prepare a question"
  - "weekly recap question"
  - "draft follow-up prompt"
version: 1.0.0.0
---

# Chat quick actions

## 1. OVERVIEW

The Chat composer offers prepared questions for next steps, decisions, a follow-up email and a weekly recap.

A user meets the actions on the "Prepare a question" page of the composer's plus menu. Each action writes a question into the composer so the user can review and edit it before sending.

---

## 2. HOW IT WORKS

The menu lists the actions by label: "My next steps", "Decisions", "Draft follow-up" and "Weekly recap". Selecting one calls `prepare` with the current scope and the configured user name. `applyPreparedPrompt` applies the prompt scope and writes the prepared text into the composer. The view then moves focus to the composer. The app does not send the question.

"My next steps" needs a name. When the configured name is empty, the app shows the alert "Whose next steps?" with a "Participant name" field and a "Prepare question" button. The prepared question then names the entered participant and asks for assigned next steps with owners and deadlines.

"Weekly recap" narrows the current date filter to the last seven days and names the start and end dates in the question. When the filter does not overlap those days, Weekly recap prepares the question 'The selected date range does not overlap the past seven days. Adjust the date filter to prepare a weekly recap.' with an empty range (endDateExclusive equals startDate), so applying it is refused with 'Choose a valid date range ending today or earlier.' and the composer keeps its draft.

A new chat also shows four first questions. They stand in one row only where each column has 160 points, else in two rows of two, else in one column of four rows.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-chat-quick-action.swift` | Shared | line 14: MeetingChatQuickAction declares the prepared prompts and their labels |
| `native/sources/native-app/meeting-chat-view.swift` | Handler | line 987: prepare fills the composer from the selected action |
| `native/sources/native-app/meeting-chat-coordinator.swift` | Handler | line 749: applyPreparedPrompt applies the prompt scope and text to the composer |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-chat-exporter-tests.swift` | Automated test | Checks that "Draft follow-up" sets `isDraft` and that "My next steps" asks for a participant name |
| `native/tests/transcriber-tests/meeting-chat-review-tests.swift` | Automated test | Checks that a delayed weekly recap prompt does not overwrite a newer chat selection |

---

## 4. SOURCE METADATA

- Group: Meeting chat
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-chat/chat-quick-actions.md`
- Origin: upstream

Related references:
- [meeting-chat.md](meeting-chat.md) - Chat about meetings
- [chat-scope.md](chat-scope.md) - Chat scope
