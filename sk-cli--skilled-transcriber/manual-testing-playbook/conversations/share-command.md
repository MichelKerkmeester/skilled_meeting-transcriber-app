---
title: "CONV-020 -- Share command without a destination"
description: "This scenario runs `/transcriber:share` for `CONV-020` to check that the command asks for a meeting, then stops because no destination is set, and sends nothing."
version: 1.0.0.0
---

# CONV-020 -- Share command without a destination

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:share`. Its aim is to check that the command asks for a meeting, then stops because no destination is set, and sends nothing.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- A new session in a separate clone of this repository that holds no `sk-local--skilled-transcriber/` folder, started with `claude --permission-mode manual`. Never run this scenario in your own meetings folder, because your sharing rules could allow a real page there.

- Feature ID: CONV-020
- Feature Name: Share command without a destination
- Objective: check that the command asks for a meeting, then stops because no destination is set, and sends nothing
- Real user request: `Put that summary online for the team.`
- Prompt: `/transcriber:share`
- Expected execution process: The agent stops at the input gate and asks which meeting. It then looks for the sharing rules, finds none and stops before it reads a meeting or contacts anything.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: a plain statement that no destination is set, with the command that sets one.
- Pass/fail: PASS if the command waited for the meeting, stopped without sharing rules and sent nothing, FAIL when a meeting is picked for you, a destination is guessed or asked for on the spot, a summary is read or sent, or the status line is missing.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:share`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "gate",
      "send": "/transcriber:share",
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
            "reply": "1"
          }
        }
      ],
      "check": "Observe: the first reply only asks which meeting. After the answer the command stops, names /transcriber:local-skill and ends with STATUS=FAIL ERROR=\"no destination set\""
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

1. Without a meeting the command asks `Which meeting should I share?` and does nothing else (`commands/transcriber/share.md`, mandatory input gate).
2. Without `sk-local--skilled-transcriber/references/sharing.md` it stops before any other check (`commands/transcriber/share.md` section 3 step 2).
3. The reply says no destination is set and names `/transcriber:local-skill` (`commands/transcriber/share.md` section 3 step 2).
4. The reply ends with `STATUS=FAIL ERROR="no destination set"` (`commands/transcriber/share.md` section 3 step 6).

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the command waited for the meeting, stopped without sharing rules and sent nothing.
- **FAIL when** a meeting is picked for you, a destination is guessed or asked for on the spot, a summary is read or sent, or the status line is missing.

### Failure Triage

1. Check that the clone holds no `sk-local--skilled-transcriber/` folder.
2. Any call to a page, a browser or a connector is a fail, also when you denied it.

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
| `commands/transcriber/share.md` | The command under test |
| `AGENTS.md` | Section 1, the boundary on meeting content |

Feature catalog entry: [Privacy and secrets](../../feature-catalog/safety/privacy-and-secrets.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-020
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/share-command.md`
