---
title: "Code Conventions"
description: "Pointer to the Skilled Transcriber sk-code surface that now owns the app code conventions, and to the shared Skilled Swift surface for generic rules."
trigger_phrases:
  - "code conventions"
  - "fork code conventions"
  - "swift header comment rules"
  - "kebab case file names"
  - "local-skilled-transcriber swift reference"
importance_tier: normal
contextType: implementation
version: 2.0.0.0
---

# Code Conventions

This file is a pointer. The app's code convention contract moved into the private local sk-code surface `local-skills/local-skilled-transcriber/`.

---

## 1. OVERVIEW

### Purpose

Send a reader to the one source that owns the Skilled Transcriber code conventions and the shared `sk-code-skilled` Swift surface for generic Swift rules.

### When to Use

- Checking or converting a Swift, Objective-C, C, shell or Python file of the app fork.
- Looking for the header form, comment rules, section dividers or kebab-case naming rule.

---

## 2. WHERE THE RULES LIVE

- [`../local-skills/local-skilled-transcriber/references/swift/skilled-transcriber-swift.md`](../local-skills/local-skilled-transcriber/references/swift/skilled-transcriber-swift.md) owns the header, comment rules, dividers, language forms, kebab-case names and what never changes.
- [`../local-skills/local-skilled-transcriber/references/python-and-shell.md`](../local-skills/local-skilled-transcriber/references/python-and-shell.md) owns the repository script rules and the `shellcheck` command.
- Generic Swift style, quality, concurrency and SwiftUI state standards live in the shared `sk-code-skilled` surface from packet `075-sk-code-alignment` Track A when it lands.
- The mechanical checker is [`../app/fork/conversion/convention_check.py`](../app/fork/conversion/convention_check.py) with exclusions in [`../app/fork/conversion/exclusions.txt`](../app/fork/conversion/exclusions.txt).

---

## 3. RELATED RESOURCES

- [`../local-skills/local-skilled-transcriber/SKILL.md`](../local-skills/local-skilled-transcriber/SKILL.md): the mode contract and routing map.
- [`../app/AGENTS.md`](../app/AGENTS.md): the app contract and pointers.
- [`../app/fork/README.md`](../app/fork/README.md): the fork layer and its checkers.
