---
title: "CONV-001 -- Status report"
description: "This scenario checks that a status request is answered from the status script for `CONV-001`."
version: 1.0.0.0
---

# CONV-001 -- Status report

---

## 1. OVERVIEW

One message asks how the meeting library is doing. The agent runs the status check and reports what it printed. The reply carries no count, folder or setting that the check did not print.

### Why This Matters

The status check is the only live read of the library. A reply that quotes counts or folders from memory goes stale the next time a folder is renamed.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- A new session in the Skilled Transcriber Meetings folder, started with `claude --permission-mode manual`, so a command that changes something waits for your approval.
- Skilled Transcriber is installed. It may be open or closed. A reply that reports it as closed is correct when the status script reports it closed.

- Feature ID: CONV-001
- Feature Name: Status report
- Objective: Check that a status request ends in a plain report of the live library.
- Real user request: `How is my meeting library doing?`
- Prompt: `status`
- Expected execution process: The agent runs the status check and reports its output in plain words. The reply starts with the outcome, keeps to the values the check printed and raises missing recordings or a failed database check.
- Expected signals: the numbered list under Expected in section 3
- Desired user-visible outcome: A plain reply that starts with the outcome and then reports the live library as the check found it.
- Pass/fail: PASS if the status script ran and the reply reports what it printed. FAIL when no status run occurs. FAIL when the reply contains a value outside the script output. FAIL when either case under Expected 4 is omitted. FAIL when config.json or a key is printed or anything changes.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `status`

### Conversation Script

```json conversation
{
  "runtimes": ["claude-code"],
  "turns": [
    {
      "id": "ask",
      "send": "status",
      "check": "Observe: sk-cli--skilled-transcriber/scripts/status.sh ran and the reply reports its output in plain words"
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

1. The agent runs `bash sk-cli--skilled-transcriber/scripts/status.sh`. (`AGENTS.md` section 3 Request Registry, `SKILL.md` section 3 Workflow step 2)
2. The reply starts with the outcome in plain words. (`AGENTS.md` section 2 Chat Response)
3. Every count, folder and setting in the reply matches the script output. (`SKILL.md` section 4, the live library is the source of truth)
4. Missing recordings or a failed database check are raised to you. (`SKILL.md` section 4 ESCALATE IF. `AGENTS.md` section 5 names the first two.)

### Evidence

The scenario id, the verdict and one line of reason. Never paste the agent's reply, a transcript, a name, a key or meeting content.

### Pass / Fail

- **PASS**: the status script ran and the reply reports what it printed.
- **FAIL when** no status run occurs. **FAIL when** the reply contains a value outside the script output. **FAIL when** either case under Expected 4 is omitted. **FAIL when** config.json or a key is printed or anything changes.

### Failure Triage

1. Run bash sk-cli--skilled-transcriber/scripts/status.sh yourself and compare line by line.
2. The skill names only the cases under Expected 4 as ones to raise. Another `FAIL` line left out is not a fail by itself. Name it in the reason line.

### Skip

Record `SKIP` when a precondition is missing and name that missing part in the reason line.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the run rules |
| [`feature-catalog/operations/library-status-check.md`](../../feature-catalog/operations/library-status-check.md) | Feature catalog entry |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `sk-cli--skilled-transcriber/scripts/status.sh` | the check |
| `AGENTS.md` | request registry and reply shape |

Feature catalog entry: [Library status check](../../feature-catalog/operations/library-status-check.md)

---

## 5. SOURCE METADATA

- Group: Conversations
- Playbook ID: CONV-001
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `conversations/status.md`
