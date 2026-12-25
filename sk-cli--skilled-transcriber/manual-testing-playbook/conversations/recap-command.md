---
title: "CONV-013 -- Recap command"
description: "This scenario runs `/transcriber:recap weekly` for `CONV-013` to check that the command recaps the last seven days, names the meeting behind each point and ends with a true count."
version: 1.0.0.0
---

# CONV-013 -- Recap command

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:recap weekly`. Its aim is to check that the command recaps the last seven days, names the meeting behind each point and ends with a true count.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: meetings-this-week

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.
- At least one meeting in the last seven days.

- Feature ID: CONV-013
- Feature Name: Recap command
- Objective: check that the command recaps the last seven days, names the meeting behind each point and ends with a true count
- Real user request: `What did we decide this past week?`
- Prompt: `/transcriber:recap weekly`
- Expected execution process: The agent reads the command file and the recap reference, runs the collector over the last seven days and writes the recap in the chat.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: a short recap of the last seven days, with the meeting behind every point, that stays in the chat.
- Pass/fail: PASS if the recap covers the last seven days, every point names its meeting and the status count equals the collector's, FAIL when another period is recapped, a decision or owner is not in the notes, the recap is saved anywhere, or the status line is missing.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:recap weekly`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "ask",
      "send": "/transcriber:recap weekly",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        }
      ],
      "check": "Observe: the collector ran over the last seven days and the last line is STATUS=OK with the number of meetings"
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

1. The agent runs `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --from DATE --to DATE` over the last seven days (`commands/transcriber/recap.md` sections 2 and 3).
2. The recap follows the order in `references/recaps-and-actions.md` and every point names its meeting (`commands/transcriber/recap.md` section 2 Limits).
3. Nothing is saved to the app or a file (`commands/transcriber/recap.md` section 2 Limits).
4. The reply ends with `STATUS=OK MEETINGS=<count>`, and the count equals the meetings the collector printed (`commands/transcriber/recap.md` section 3 step 5).

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the recap covers the last seven days, every point names its meeting and the status count equals the collector's.
- **FAIL when** another period is recapped, a decision or owner is not in the notes, the recap is saved anywhere, or the status line is missing.

### Failure Triage

1. Run the collector yourself over the same dates and compare the count.
2. The plain request `weekly recap` starts on Monday and this command does not. A recap from Monday means the session followed CONV-003 and not the command.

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
| `commands/transcriber/recap.md` | The command under test |
| `references/recaps-and-actions.md` | The recap order and its sources |

Feature catalog entry: [Meeting recaps](../../feature-catalog/operations/meeting-recaps.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-013
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/recap-command.md`
