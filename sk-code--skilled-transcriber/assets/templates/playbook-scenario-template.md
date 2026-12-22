---
title: "Playbook Scenario Template"
description: "Starting shape for a Skilled Transcriber app manual testing playbook scenario that uses fixtures only."
trigger_phrases:
  - "playbook scenario template"
  - "manual testing scenario scaffold"
  - "Skilled Transcriber playbook case"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Playbook Scenario Template

Copy this shape for a scenario under `app/manual-testing-playbook/<category>/<name>.md`. It pairs one-to-one with a catalog entry.

---

## 1. OVERVIEW

### Purpose

Show the required scenario fields: needs value, preconditions, numbered steps, expected signals, pass and fail rules, link back to the catalog entry and undo.

### Usage

Copy the Markdown block into the same category folder and file name as its catalog entry. Use invented fixture data only and never read or write the app's real files.

---

## 2. TEMPLATE

```markdown
# <Scenario Title>

- **Needs:** <none|recording|calendar-event|network-backend|api-key|model-download|permission>
- **Catalog entry:** [<Feature Name>](../../feature-catalog/<category>/<name>.md)

## Preconditions

1. <fixture setup>

## Steps

1. <action in the app or one transcriber-cli command>

## Expected Signals

- <what shows on screen or in output>

## Pass When

Every expected signal shows and no fixture outside this scenario changed.

## Fail When

<one failed signal or an unexpected change>.

## Undo

<how to restore the fixture state>
```

Never name the database or settings file in a step. Never include a real meeting, name, email or key.
