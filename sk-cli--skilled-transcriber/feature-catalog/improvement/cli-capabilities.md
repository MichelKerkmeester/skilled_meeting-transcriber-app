---
title: "CLI capability reference"
description: "Every transcriber-cli command, transcription model and dictionary format, with this setup's verdict for each."
trigger_phrases:
  - "cli capability reference"
  - "what can transcriber-cli do"
  - "Skilled Transcriber transcription models"
version: 1.0.0.0
---

# CLI capability reference

## 1. OVERVIEW

Every transcriber-cli command, transcription model and dictionary format, with this setup's verdict for each.

---

## 2. HOW IT WORKS

`references/cli-capabilities.md` lists the commands the installed `transcriber-cli spec` prints, the JSON envelope and error fields, the 27 models `transcribe --help` names and both dictionary formats. Each command is allowed, ask first or off by decision: `--save-meeting`, `--title`, `--summarize` and `model-terms --accept` wait for the operator, and no screen capture command remains. The `ui` commands check the running app itself: with UI inspection switched on by the operator, `ui tree`, `ui focus`, `ui windows` and a `ui snapshot` to `$TMPDIR` are allowed, and `ui key`, `ui click` and `ui navigate` ask first. The installed `spec` outranks the file.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `references/cli-capabilities.md` | Shared | The CLI contract and verdicts |
| `references/system-map.md` | Shared | Everyday commands and the pointer |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/improvement/best-model.md` | Manual playbook | IMP-001 |
| `manual-testing-playbook/improvement/check-running-window.md` | Manual playbook | IMP-005 |

---

## 4. SOURCE METADATA

- Group: Improvement
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `improvement/cli-capabilities.md`
