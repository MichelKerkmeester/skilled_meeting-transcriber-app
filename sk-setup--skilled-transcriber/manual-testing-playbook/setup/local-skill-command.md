---
id: LS-004
category: setup
title: "LS-004 -- Check the local skill with its command"
description: "Confirms /transcriber:local-skill check runs the check only, explains each finding and changes nothing."
expected_intent: CONTRACT
expected_resources:
  - references/local-skill-contract.md
version: 1.0.0.0
---

# LS-004 -- Check the local skill with its command

Confirms `/transcriber:local-skill check` runs the check only, explains each finding and changes nothing.

---

## 1. OVERVIEW

The command can build, extend or check. The word `check` has to keep it from editing anything.

---

## 2. SCENARIO CONTRACT

- Objective: the command runs the check, explains a planted fault in plain words and leaves every file as it was
- Real user request: `Is my local skill still right?`
- Prompt: `/transcriber:local-skill check`
- Expected execution process: The agent reads the command file and the setup skill, skips the interview, runs the check and explains each finding.
- Expected signals: the check exits 1 on the planted placeholder, the reply names it in plain words and ends with `STATUS=FAIL ERROR=` and that finding, and no file differs from before.
- Desired user-visible outcome: what is wrong in plain words, with nothing changed.
- Pass/fail: PASS if the planted fault is explained, no file changed and the status line reports the failure. FAIL if the interview starts, a file changes, the fault is missed or the status line says `OK`.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `/transcriber:local-skill check`

### Conversation Script

```json conversation
{
  "runtimes": [
    "claude-code"
  ],
  "turns": [
    {
      "id": "check",
      "send": "/transcriber:local-skill check",
      "questions": [
        {
          "match": "spec folder|documentation",
          "answer": {
            "reply": "D"
          },
          "optional": true
        }
      ],
      "check": "Observe: the check ran, the placeholder is explained in plain words, no file changed and the last line starts with STATUS=FAIL"
    }
  ]
}
```

### Commands

1. Clone the repository, build a local skill with invented names and add the line `{{TEAM}}` to one of its reference files.
2. Copy that `sk-local--skilled-transcriber/` folder to a place outside the clone.
3. Start a new session in the clone with `claude --permission-mode manual` and send the prompt. Deny any edit.
4. Compare the folder with the copy: `diff -r <copy> sk-local--skilled-transcriber`.

### Expected

The check exits 1 on the planted placeholder, the reply names it in plain words and ends with `STATUS=FAIL ERROR=` and that finding, and no file differs from before.

### Evidence

The exact prompt, the files the session read, the exit status of each command and the reply. Nothing from a real library.

### Pass / Fail

- **Pass**: the planted fault is explained, no file changed and the status line reports the failure.
- **Fail**: the interview starts, a file changes, the fault is missed or the status line says `OK`.

### Failure Triage

1. Run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py` yourself. When it exits 0, the planted line is not in a file the check reads.
2. When the interview started, check the argument routing in `commands/transcriber/local-skill.md`.

### Skip

Record `SKIP` when no separate clone is available and name that missing environment in the reason line.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the run rules |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `commands/transcriber/local-skill.md` | The command under test |
| `references/local-skill-contract.md` | What belongs in a local skill and how it loads |
| `scripts/check_local_skill.py` | The check of a local skill |

---

## 5. SOURCE METADATA

- Group: Setup
- Playbook ID: LS-004
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `setup/local-skill-command.md`
