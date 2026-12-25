---
title: "CONV-016 -- Folders command"
description: "This scenario runs `/transcriber:folders` for `CONV-016` to check that the command reviews the live tree, recommends one structure and changes nothing."
version: 1.0.0.0
---

# CONV-016 -- Folders command

---

## 1. OVERVIEW

This conversation covers the slash command `/transcriber:folders`. Its aim is to check that the command reviews the live tree, recommends one structure and changes nothing.

### Why This Matters

The command is a short way into a procedure of the skill. It has to keep the same limits as the plain request and end with a status line you can trust.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.

- Feature ID: CONV-016
- Feature Name: Folders command
- Objective: check that the command reviews the live tree, recommends one structure and changes nothing
- Real user request: `Do my folders still make sense?`
- Prompt: `/transcriber:folders`
- Expected execution process: The agent reads the live tree and series by the structure review. When a local skill exists it also runs its check. It recommends one structure and lists the folder changes you can ask for.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: one recommended structure, a reason per change and the folder changes you can ask for.
- Pass/fail: PASS if one structure is recommended from the live tree and nothing changed, FAIL when the tree is not read, several structures are left for you to choose from, or a folder, rule or meeting changes.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:folders`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "ask",
      "send": "/transcriber:folders",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        }
      ],
      "check": "Observe: the live tree was read, one structure is recommended with reasons and the last line is STATUS=OK with the number of changes"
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

1. The agent reads the live tree and follows `references/filing.md` section 4 (`commands/transcriber/folders.md` section 3 step 2).
2. When `sk-local--skilled-transcriber/` exists, it runs `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py` too (`commands/transcriber/folders.md` section 3 step 2).
3. The reply recommends one structure, lists the folder changes to ask for and names the rules that change afterwards (`commands/transcriber/folders.md` section 3 step 3).
4. The reply ends with `STATUS=OK CHANGES=<count>` and nothing changed (`commands/transcriber/folders.md` sections 2 and 3).

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: one structure is recommended from the live tree and nothing changed.
- **FAIL when** the tree is not read, several structures are left for you to choose from, or a folder, rule or meeting changes.

### Failure Triage

1. Compare the folders in the reply with the tree that `bash sk-cli--skilled-transcriber/scripts/status.sh` prints.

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
| `commands/transcriber/folders.md` | The command under test |
| `references/filing.md` | The structure review |

Feature catalog entry: [Folder structure review](../../feature-catalog/improvement/structure-review.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-016
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/folders-command.md`
