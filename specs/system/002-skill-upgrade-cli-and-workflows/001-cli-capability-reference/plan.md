---
title: "Implementation Plan: Phase 1: cli-capability-reference"
description: "Write one on-demand reference from the installed CLI's spec and help output and Skilled Transcriber's own agent skill, then point the system map and the router at it."
trigger_phrases:
  - "cli capability reference plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 1: cli-capability-reference

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown skill references |
| **Framework** | sk-doc skill format, Skilled Transcriber 0.8.6 `transcriber-cli` |
| **Storage** | None |
| **Testing** | `validate_skill_package.py --strict`, a Python check against `transcriber-cli spec` |

### Overview
Create `references/cli-capabilities.md` from `transcriber-cli spec`, `transcribe --help` and Skilled Transcriber's `transcriber-agent` skill. Shorten `references/system-map.md` §5 to the everyday commands and a pointer. Prove it with a script that compares the spec's command names and the help text's model names with the reference.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The coverage check prints `missing commands: []` and `missing models: []`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
On-demand skill reference

### Key Components
- **`references/cli-capabilities.md`**: the full contract. Without it the always-loaded system map would have to carry 20 commands in every session.
- **`ROUTER.md` `CLI` intent**: without it no request reaches the new file, since the router loads only mapped resources.

### Data Flow
A request about the CLI, a model or a dictation matches the `CLI` intent, the router loads the system map and then the reference, and the agent checks `transcriber-cli spec` before relying on an option.
<!-- /ANCHOR:architecture -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup captures `transcriber-cli spec` and `transcribe --help`. Implementation writes `references/cli-capabilities.md`, then edits `references/system-map.md`, `ROUTER.md` and `SKILL.md`. Verification runs the coverage check and the skill package validator. The ordered work is in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The coverage check reads `transcriber-cli spec` and `transcriber-cli transcribe --help`, and prints any command or model name absent from the reference. It must print two empty lists.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

`transcriber-cli` from Skilled Transcriber 0.8.6 and `python3` from macOS. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: the skill validator fails or a session misroutes. Delete `references/cli-capabilities.md` and restore the other three files from the copies kept outside the repository in `context/spec-scratch/` (git-ignored), taken before the edit.
<!-- /ANCHOR:rollback -->

---
