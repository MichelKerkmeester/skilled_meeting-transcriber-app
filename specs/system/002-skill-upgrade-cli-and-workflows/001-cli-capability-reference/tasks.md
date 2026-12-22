---
title: "Tasks: Phase 1: cli-capability-reference"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "cli capability reference tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 1: cli-capability-reference

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`CLI` is `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli`. `REF` is `references/cli-capabilities.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Copy the three files this phase edits into the phase scratch folder (`scratch/`). Verify: `ls scratch` listed `system-map.md`, `ROUTER.md` and `SKILL.md`. The copies now sit in `context/spec-scratch/` (git-ignored).
- [x] T002 Capture the CLI contract (`scratch/`). Verify: `$CLI spec` reports 20 commands and `$CLI transcribe --help` names 24 models.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Write the CLI capability reference (`references/cli-capabilities.md`). Verify: `rg -c '^\| `' $REF` prints at least 20.
- [x] T004 Point the CLI section at the reference (`references/system-map.md`). Verify: `rg -n 'cli-capabilities.md' references/system-map.md` prints a line.
- [x] T005 Add the `CLI` intent and resource entry (`ROUTER.md`). Verify: `rg -c 'cli-capabilities.md' ROUTER.md` prints at least 1.
- [x] T006 List the reference and use it in workflow step 3 (`SKILL.md`). Verify: `rg -n 'cli-capabilities.md' SKILL.md` prints at least one line.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T007 Run the coverage check against the installed CLI (`references/cli-capabilities.md`). Verify: it prints `missing commands: []` and `missing models: []`.
- [x] T008 Run the router on a CLI request (`ROUTER.md`). Verify: "which transcription models does transcriber-cli have" selects `references/cli-capabilities.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] The coverage check printed two empty lists
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
