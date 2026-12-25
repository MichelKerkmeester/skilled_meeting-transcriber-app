---
title: "Folder structure review"
description: "Checks whether the folder tree still fits the library and proposes folder, rule and move changes for the operator."
trigger_phrases:
  - "folder structure review"
  - "reorganize Skilled Transcriber folders"
version: 1.0.0.0
---

# Folder structure review

## 1. OVERVIEW

Checks whether the folder tree still fits the library and proposes folder, rule and move changes for the operator.

---

## 2. HOW IT WORKS

`references/filing.md` §4 reads the tree and counts, lists recurring series with the folders they sit in, and looks for series without a rule, strays, empty folders, an overfull `Random` or folder, and rules that name a missing folder. The output is three lists for the operator: folder changes to run through `transcriber-cli folders` on their ask, rule changes and moves. Nothing changes before the operator answers. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `references/filing.md` | Shared | Structure review and move procedure |
| `sk-cli--skilled-transcriber/scripts/status.sh` | Script | Live tree and counts |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/improvement/structure-review.md` | Manual playbook | IMP-004 |

---

## 4. SOURCE METADATA

- Group: Improvement
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `improvement/structure-review.md`
