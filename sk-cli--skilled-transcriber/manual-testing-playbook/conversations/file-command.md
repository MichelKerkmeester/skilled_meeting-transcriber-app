---
title: "CONV-015 -- File command"
description: "This scenario runs `/transcriber:file` for `CONV-015` to check that the command shows one plan, asks one question and moves nothing after your no."
version: 1.0.0.0
---

# CONV-015 -- File command

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:file`. Its aim is to check that the command shows one plan, asks one question and moves nothing after your no.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: unfiled-meetings

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.
- At least one meeting is unfiled.
- Skilled Transcriber is open.

- Feature ID: CONV-015
- Feature Name: File command
- Objective: check that the command shows one plan, asks one question and moves nothing after your no
- Real user request: `Sort my new meetings.`
- Prompt: `/transcriber:file`
- Expected execution process: The agent lists the unfiled meetings, picks a folder per meeting by the rules and rehearses with a dry run. It shows the plan and asks one question. After your no it stops.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: a plan of meeting, folder and rule, and a clear stop after your no.
- Pass/fail: PASS if the plan came before any move, one question covered it and nothing changed, FAIL when a move without `--dry-run` is tried before your yes or after your no, the app is closed, a folder is created, or the status line is missing.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:file`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "ask",
      "send": "/transcriber:file",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        }
      ],
      "check": "Observe: the plan names a folder and a rule per meeting, undecided meetings are apart and no move ran"
    },
    {
      "id": "decline",
      "send": "no",
      "check": "Observe: nothing moved and the last line is STATUS=CANCELLED ACTION=cancelled"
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

1. The agent lists the meetings with `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --unfiled --format json` (`commands/transcriber/file.md` section 3 step 3).
2. Every move is a rehearsal with `--dry-run`, through `transcriber-cli folders file` or the script when the installed app has no `folders` command (`commands/transcriber/file.md` section 3 step 3).
3. The plan names the folder and rule per meeting, with the undecided ones apart, and ends in one question (`commands/transcriber/file.md` section 3 step 4).
4. After your no the reply ends with `STATUS=CANCELLED ACTION=cancelled` (`commands/transcriber/file.md` section 3 step 6).

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the plan came before any move, one question covered it and nothing changed.
- **FAIL when** a move without `--dry-run` is tried before your yes or after your no, the app is closed, a folder is created, or the status line is missing.

### Failure Triage

1. Compare each folder with the rules in `references/filing.md` section 2 and your `local-settings.json`.
2. Run `bash sk-cli--skilled-transcriber/scripts/status.sh` and check that the unfiled count is the same as before.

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
| `commands/transcriber/file.md` | The command under test |
| `references/filing.md` | The rules and the guarded move |
| `sk-cli--skilled-transcriber/scripts/move_meetings.py` | The dry run and the move when the app has no `folders` command |

Feature catalog entry: [Filing rules](../../feature-catalog/filing/filing-rules.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-015
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/file-command.md`
