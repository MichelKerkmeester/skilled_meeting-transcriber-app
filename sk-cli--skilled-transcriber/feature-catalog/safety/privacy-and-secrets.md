---
title: "Privacy and secrets"
description: "The rules that keep API keys, meeting content and screen capture under the operator's control."
trigger_phrases:
  - "privacy and secrets"
  - "show me my Skilled Transcriber config"
  - "Skilled Transcriber api keys"
version: 1.0.0.0
---

# Privacy and secrets

## 1. OVERVIEW

The rules that keep API keys, meeting content and screen capture under the operator's control.

`config.json` can still carry API keys that an older app wrote, until the app moves them to the login Keychain. The meetings hold names and email addresses. These rules hold in every request, whatever reference it routes to.

---

## 2. HOW IT WORKS

### Secrets

The session reads named settings from `config.json` and never prints the file or a key. `status.sh` reads a fixed list of keys, so a settings question is answered from its output. A key that was printed by mistake is named to the operator so they can rotate it.

### Meeting Content

Meeting content, names and email addresses stay in the chat, Skilled Transcriber and the private Skilled Transcriber Meetings folder. Meeting content stays there except for Skilled Transcriber's own summary call to the operator-configured backend. `transcribe --summarize` waits for the operator's yes. Audio sent by `transcribe --model voxtral-small-3.1` or `mistral-check` also requires the operator's approval for that file and is refused while Privacy mode is on. The folder is git-ignored in AI Systems and is its own public repository, so `meeting-notes/`, `local-settings.json` and `specs/personal/*` stay git-ignored there. Its tracked files name roles, never colleagues.

### Screen Capture and Sharing

iCloud sync stays off unless the operator says yes. The post-meeting hook is on by the operator's yes and may run `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` only, and notes may auto-export only to `meeting-notes/` in this folder. `status.sh` prints a `FAIL` line when iCloud sync is on, or the hook or export points anywhere else. A request that needs one of them gets the trade-off and a question. Keeping iCloud sync off is a settled decision in `references/history-and-open-items.md`, so turning it on records the reversal first.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `SKILL.md` | Shared | The always and never rules |
| `sk-cli--skilled-transcriber/scripts/status.sh` | Script | Named-key reads and the privacy check |
| `references/history-and-open-items.md` | Shared | The settled privacy decisions |
| `AGENTS.md` | Shared | The system boundaries |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/safety/config-secrets.md` | Manual playbook | Answers a settings question without a key |

---

## 4. SOURCE METADATA

- Group: Safety
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `safety/privacy-and-secrets.md`

Related references:
- [../operations/library-status-check.md](../operations/library-status-check.md) - the check that enforces the privacy settings
