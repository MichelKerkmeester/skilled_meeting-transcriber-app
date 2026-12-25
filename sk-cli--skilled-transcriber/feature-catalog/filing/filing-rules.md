---
title: "Filing rules"
description: "The operator's standing rules for which folder a meeting belongs in, applied in a fixed order, with the edge cases that need a question instead of a move."
trigger_phrases:
  - "filing rules"
  - "file my new meetings"
  - "which folder does this meeting go in"
  - "strategy person rule"
version: 1.0.0.0
---

# Filing rules

## 1. OVERVIEW

The operator's standing rules for which folder a meeting belongs in, applied in a fixed order, with the edge cases that need a question instead of a move.

The rules came from the operator and change when the operator states a new one. The session records a new rule in `references/filing.md` before it applies it.

---

## 2. HOW IT WORKS

### Rule Order

`references/filing.md` lists the rules in the order they apply. The first rule that matches decides the folder. The rules themselves sit in `filing_rules` in the git-ignored `local-settings.json`, and the tracked `local-settings.example.json` shows rules 1 to 10 with invented folders. In the example, Partnerships comes first, so a partnership meeting stays there even when the strategy person attended. The strategy person rule follows: a meeting the strategy person took part in goes to Roadmap Planning. The Daily rules split stand-ups into their subfolders. Rule 11 (Random) is never written down in `filing_rules`, so the hook never applies it and what nothing else claims stays unfiled for the hook. In a manual "file my new meetings" pass the session still decides from the rule table in `references/filing.md` §2, which lists rule 11 as Random.

### Reading the Live Tree

The operator renames and restructures folders through `transcriber-cli folders` or in the app, so the session reads the live tree from `status.sh` before filing. It picks the meetings with `collect_meetings.py --unfiled`, `--person` or `--folder`. It shows the plan when it moves more than a few meetings.

### Edge Cases

A meeting that matches two rules, a person named only in the title and a rule whose folder no longer exists each stop the session with a question. Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `references/filing.md` | Shared | The ordered rules, the settings keys and the filing procedure |
| `local-settings.example.json` | Config | The rules with invented folders and titles. The real ones stay in the git-ignored `local-settings.json` |
| `sk-cli--skilled-transcriber/scripts/collect_meetings.py` | Script | Picks meetings by person, folder or no folder |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/filing/strategy-person-rule.md` | Manual playbook | Applies the strategy person rule and its Partnerships exception on a copy |

---

## 4. SOURCE METADATA

- Group: Filing
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `filing/filing-rules.md`

Related references:
- [guarded-folder-move.md](guarded-folder-move.md) - the write path the rules end in
