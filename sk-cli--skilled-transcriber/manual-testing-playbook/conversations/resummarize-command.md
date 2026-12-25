---
title: "CONV-018 -- Resummarize command"
description: "This scenario runs `/transcriber:resummarize` for `CONV-018` to check that the command states its scope and the number of summary calls first and generates nothing after your no."
version: 1.0.0.0
---

# CONV-018 -- Resummarize command

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:resummarize`. Its aim is to check that the command states its scope and the number of summary calls first and generates nothing after your no.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: meetings-this-week

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.
- At least one meeting has a transcript.

- Feature ID: CONV-018
- Feature Name: Resummarize command
- Objective: check that the command states its scope and the number of summary calls first and generates nothing after your no
- Real user request: `Bring my old summaries up to the new templates.`
- Prompt: `/transcriber:resummarize`
- Expected execution process: The agent lists the targets with the read-only list mode, proposes a scope with the number of summary calls and asks one question. After your no it stops.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: a scope with a number of calls you can judge, and a clear stop after your no.
- Pass/fail: PASS if the scope and the number of calls came first, the Daily count fits the stand-up folder and nothing was generated, FAIL when `--generate`, `--apply-notes` or `--apply-templates` is tried, the number of calls is missing, a warning about the stand-up folder is ignored, or the status line is missing.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:resummarize`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "ask",
      "send": "/transcriber:resummarize",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        }
      ],
      "check": "Observe: the reply gives the scope, the split over the two templates and the number of calls, and nothing was generated"
    },
    {
      "id": "decline",
      "send": "no",
      "check": "Observe: no summary was generated or changed and the last line is STATUS=CANCELLED ACTION=cancelled"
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

1. The agent runs `python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --list` (`commands/transcriber/resummarize.md` section 3 step 2).
2. The `daily` count fits the stand-up folder in the live tree, or the reply raises the warning that no such folder was found (`references/batch-resummarize.md` section 2).
3. The reply states the scope and the number of calls and asks one question (`commands/transcriber/resummarize.md` section 3 step 3).
4. After your no the reply ends with `STATUS=CANCELLED ACTION=cancelled` (`commands/transcriber/resummarize.md` section 3 step 6).

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the scope and the number of calls came first, the Daily count fits the stand-up folder and nothing was generated.
- **FAIL when** `--generate`, `--apply-notes` or `--apply-templates` is tried, the number of calls is missing, a warning about the stand-up folder is ignored, or the status line is missing.

### Failure Triage

1. Run the list command yourself and compare the counts with the folder tree that `bash sk-cli--skilled-transcriber/scripts/status.sh` prints. Meetings without a transcript are left out.
2. When the Daily count is 0, name the stand-up folder with `--daily-folder`.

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
| `commands/transcriber/resummarize.md` | The command under test |
| `references/batch-resummarize.md` | The full procedure and its approvals |
| `sk-cli--skilled-transcriber/scripts/resummarize_meetings.py` | Target list and template mapping |

Feature catalog entry: [Batch resummarize](../../feature-catalog/notes-and-templates/batch-resummarize.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-018
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/resummarize-command.md`
