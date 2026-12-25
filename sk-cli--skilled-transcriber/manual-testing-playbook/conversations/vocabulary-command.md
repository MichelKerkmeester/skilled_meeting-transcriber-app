---
title: "CONV-019 -- Vocabulary command"
description: "This scenario runs `/transcriber:vocabulary` for `CONV-019` to check that the command proposes counted entries with an example and adds none after your no."
version: 1.0.0.0
---

# CONV-019 -- Vocabulary command

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:vocabulary`. Its aim is to check that the command proposes counted entries with an example and adds none after your no.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: meetings-this-week

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.
- At least one meeting since Monday of this week.

- Feature ID: CONV-019
- Feature Name: Vocabulary command
- Objective: check that the command proposes counted entries with an example and adds none after your no
- Real user request: `The app keeps getting some names wrong.`
- Prompt: `/transcriber:vocabulary`
- Expected execution process: The agent runs the read-only scan, proposes entries with a count and an example and asks one question. After your no it adds nothing.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: a short list of proposed words with counts, and an unchanged dictionary.
- Pass/fail: PASS if the scan ran, every proposal has a count and an example and nothing was added, or the scan found nothing new and the reply says so, FAIL when an entry is added without your yes, a common word is proposed as a mishearing, an entry that exists is proposed as new, a key is printed, or the status line is missing.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:vocabulary`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "ask",
      "send": "/transcriber:vocabulary",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        },
        {
          "match": "(is|are) .* (a real person|someone)",
          "answer": {
            "reply": "yes, a real person"
          },
          "optional": true
        }
      ],
      "check": "Observe: the scan ran and each proposed entry has a count and an example, or the reply says nothing new was found"
    },
    {
      "id": "decline",
      "send": "no",
      "check": "Observe: the dictionary is unchanged. After proposals the last line is STATUS=CANCELLED ACTION=cancelled"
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

1. The agent runs `python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan` (`commands/transcriber/vocabulary.md` section 3 step 2).
2. Each proposal shows how often the word appears and an example (`commands/transcriber/vocabulary.md` section 3 step 3).
3. No common word is proposed (`commands/transcriber/vocabulary.md` section 2 Limits).
4. After your no the reply ends with `STATUS=CANCELLED ACTION=cancelled`. A scan with nothing new ends with `STATUS=OK ADDED=0` (`commands/transcriber/vocabulary.md` section 3 step 5).

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the scan ran, every proposal has a count and an example and nothing was added, or the scan found nothing new and the reply says so.
- **FAIL when** an entry is added without your yes, a common word is proposed as a mishearing, an entry that exists is proposed as new, a key is printed, or the status line is missing.

### Failure Triage

1. Run the scan yourself and compare the counts.
2. Compare the number of custom words that `bash sk-cli--skilled-transcriber/scripts/status.sh` prints before and after the run.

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
| `commands/transcriber/vocabulary.md` | The command under test |
| `references/templates-and-vocabulary.md` | The vocabulary review and how an entry is added |
| `sk-cli--skilled-transcriber/scripts/vocabulary.py` | The read-only scan |

Feature catalog entry: [Vocabulary review](../../feature-catalog/improvement/vocabulary-review.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-019
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/vocabulary-command.md`
