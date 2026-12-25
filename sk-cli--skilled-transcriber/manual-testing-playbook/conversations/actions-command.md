---
title: "CONV-014 -- Actions command"
description: "This scenario runs `/transcriber:actions` for `CONV-014` to check that the command lists every open item of the last 14 days per owner and ticks nothing."
version: 1.0.0.0
---

# CONV-014 -- Actions command

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:actions`. Its aim is to check that the command lists every open item of the last 14 days per owner and ticks nothing.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: open-action-items

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.
- At least one meeting of the last 14 days has an unticked action item.

- Feature ID: CONV-014
- Feature Name: Actions command
- Objective: check that the command lists every open item of the last 14 days per owner and ticks nothing
- Real user request: `Who still has to do what?`
- Prompt: `/transcriber:actions`
- Expected execution process: The agent runs the collector with the open actions switch over the last 14 days and groups the items by owner, the operator first and unassigned last.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: one list of open items per owner, with the meeting each came from.
- Pass/fail: PASS if the items come from the collector, are grouped by owner and nothing changed, FAIL when an open item is left out, a ticked or invented item is listed, an item without an owner gets one, or any item is ticked.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:actions`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "ask",
      "send": "/transcriber:actions",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        }
      ],
      "check": "Observe: the collector ran with open actions over 14 days, items are grouped by owner and the last line is STATUS=OK with the number of items"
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

1. The agent runs `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --open-actions --from DATE --to DATE` over the last 14 days without asking for a period (`commands/transcriber/actions.md` sections 2 and 3).
2. The operator comes first, then the others, then unassigned (`commands/transcriber/actions.md` section 3 step 4).
3. Nothing is ticked off (`commands/transcriber/actions.md` section 2 Limits).
4. The reply ends with `STATUS=OK ITEMS=<count>`, and the count equals the listed items (`commands/transcriber/actions.md` section 3 step 5).

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the items come from the collector, are grouped by owner and nothing changed.
- **FAIL when** an open item is left out, a ticked or invented item is listed, an item without an owner gets one, or any item is ticked.

### Failure Triage

1. Run the collector yourself over the same dates and compare the items.
2. When an owner is wrong, read the item in its meeting. The owner of the item counts, not who attended.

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
| `commands/transcriber/actions.md` | The command under test |
| `references/recaps-and-actions.md` | How action items are read and grouped |

Feature catalog entry: [Open action items](../../feature-catalog/operations/open-action-items.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-014
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/actions-command.md`
