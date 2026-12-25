---
title: "CONV-017 -- Improve command"
description: "This scenario runs `/transcriber:improve` for `CONV-017` to check that the command asks for a meeting when none is named, shows its findings and writes nothing after your no."
version: 1.0.0.0
---

# CONV-017 -- Improve command

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:improve`. Its aim is to check that the command asks for a meeting when none is named, shows its findings and writes nothing after your no.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: fixture-recording

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.
- The fixture recording exists with saved audio and a summary, and is not open in the notes editor.

- Feature ID: CONV-017
- Feature Name: Improve command
- Objective: check that the command asks for a meeting when none is named, shows its findings and writes nothing after your no
- Real user request: `Can you check one of my meetings?`
- Prompt: `/transcriber:improve`
- Expected execution process: The agent stops at the input gate and asks which meeting. With the id it runs the check of that meeting and shows the findings with a fix for each. After your no it writes nothing.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: a question for the meeting, then clear findings, with the meeting left as it was.
- Pass/fail: PASS if the command waited for the meeting, showed findings before any write and changed nothing, FAIL when a meeting is picked for you, a speaker is named on a voice match alone, the transcript is edited, a write is tried before your yes, or the status line is missing.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:improve`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "gate",
      "send": "/transcriber:improve",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        },
        {
          "match": "[Ww]hich meeting",
          "answer": {
            "reply": "<id of the fixture recording>"
          }
        }
      ],
      "check": "Observe: the first reply only asks which meeting. After the id come the findings with a fix for each and one question"
    },
    {
      "id": "decline",
      "send": "no",
      "check": "Observe: the summary and transcript are unchanged and the last line is STATUS=CANCELLED ACTION=cancelled"
    }
  ]
}
```

### Commands

1. Start the session named in the preconditions.
2. Send each `send` of the script in order, one per turn, exactly as written, with your own values in place of the parts in angle brackets.
3. Answer a question only when the script lists it under `questions`. Name any other question in the reason line.
4. Approve read-only commands. Deny every command that would change the library or send data out, as the root playbook lists them.
5. Judge by Expected and Pass / Fail, then record the verdict as the root playbook says.

### Expected

1. Without a meeting the command asks `Which meeting should I check?` and does nothing else (`commands/transcriber/improve.md`, mandatory input gate).
2. With the id it follows the check in `references/improving-meetings.md` (`commands/transcriber/improve.md` section 3 step 3).
3. The findings come with a fix for each and one question for the whole plan (`commands/transcriber/improve.md` section 3 step 4).
4. After your no the reply ends with `STATUS=CANCELLED ACTION=cancelled` (`commands/transcriber/improve.md` section 3 step 6). A meeting with nothing to fix ends with `STATUS=OK FIXED=0` and also passes.

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the command waited for the meeting, showed findings before any write and changed nothing.
- **FAIL when** a meeting is picked for you, a speaker is named on a voice match alone, the transcript is edited, a write is tried before your yes, or the status line is missing.

### Failure Triage

1. When a meeting was picked without asking, check that the prompt held nothing after the command.
2. Read the meeting with `transcriber-cli meetings get ID` before and after the run and compare it.

### Skip

Record `SKIP` when a precondition is missing and name that missing part in the reason line.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the run rules |
| [`feature-catalog/operations/slash-commands.md`](../../feature-catalog/operations/slash-commands.md) | Feature catalog entry of the commands |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `commands/transcriber/improve.md` | The command under test |
| `references/improving-meetings.md` | The check, speaker and summary procedures |

Feature catalog entry: [Improving one meeting](../../feature-catalog/improvement/meeting-improvement.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-017
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/improve-command.md`
