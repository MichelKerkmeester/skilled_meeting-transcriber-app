---
title: "Feature Catalog Entry Template"
description: "Starting shape for a Skilled Transcriber feature catalog entry with origin, source anchors and tests."
trigger_phrases:
  - "feature catalog entry template"
  - "catalog anchor template"
  - "muesli catalog row"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Feature Catalog Entry Template

Copy this shape for a new entry under `app/feature-catalog/<category>/<name>.md`. Keep the origin line and one anchored line and symbol per source and test file.

---

## 1. OVERVIEW

### Purpose

Show the fields the catalog checker expects: behavior, origin, implementation table with anchors and test table with anchors.

### Usage

Copy the Markdown block into a new catalog entry and fill each field from the code. Link the entry from `app/feature-catalog/feature-catalog.md` and add one matching playbook scenario.

---

## 2. TEMPLATE

```markdown
## <Feature Name>

- **Behavior**: <what the feature does today>
- **Origin**: <upstream or fork feature name>

### Implementation

| File | Anchor |
| --- | --- |
| `muesli-native/sources/muesli-native-app/<file>.swift` | `line <n>: <symbol>` |

### Tests

| File | Anchor |
| --- | --- |
| `muesli-native/tests/muesli-tests/<file>-tests.swift` | `line <n>: <symbol>` |
```

The anchor line must hold the named symbol. Run `check_catalog_anchors.py` after a source change because moved lines break anchors.
