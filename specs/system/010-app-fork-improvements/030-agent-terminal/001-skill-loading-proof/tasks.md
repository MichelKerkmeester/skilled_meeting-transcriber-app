---
title: "Tasks: Phase 1: skill-loading-proof"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "skill loading proof tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 1: skill-loading-proof

<!-- SPECKIT_LEVEL: 2 -->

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

Shell variables: `F` is the prepared folder, `$HOME/transcriber-agent-folder` unless `scratch/folder-path.txt` names another. `SK` is the phase folder `specs/system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof`. Run every command from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

<!-- agent: direct | deps: [] | touched-files: ["SK/scratch/cli-help.txt"] -->
- [x] T001 Read the help of claude, opencode and pi for the skill folder, folder trust and initial prompt options, and save the three excerpts (`SK/scratch/cli-help.txt`). This is the one place a CLI runs, and it prints help only. Verify: `rg -c '^## ' "$SK/scratch/cli-help.txt"` prints 3 and each section names its skills location or says `not documented`. Result: 3 sections; none of the three documents its skills folder in --help.
<!-- agent: direct | deps: [T001] | touched-files: ["SK/scratch/prepare-folder.sh"] -->
- [x] T002 Write the idempotent recipe: `mkdir -p`, write `AGENTS.md` and `CLAUDE.md` only when absent, `ln -sfn` the skill root into the three skill folders (`SK/scratch/prepare-folder.sh`). Verify: `bash -n "$SK/scratch/prepare-folder.sh"` exits 0. Result: `bash -n` exit 0.
<!-- agent: direct | deps: [T002] | touched-files: ["SK/scratch/folder-path.txt"] -->
- [x] T003 Record the folder path and check it is outside the repository (`SK/scratch/folder-path.txt`). Verify: `case "$(cat "$SK/scratch/folder-path.txt")" in "$PWD"/*) echo INSIDE;; *) echo outside;; esac` prints `outside`. Result: `outside`, folder `~/transcriber-agent-folder`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

<!-- agent: direct | deps: [T003] | touched-files: ["F/AGENTS.md", "F/CLAUDE.md", "F/.claude/skills", "F/.opencode/skills", "F/.pi/skills"] -->
- [x] T004 Run the recipe to prepare the folder (`F`). Verify: `for d in .claude .opencode .pi; do test -L "$F/$d/skills/sk-cli-skilled-transcriber" && test -f "$F/$d/skills/sk-cli-skilled-transcriber/SKILL.md" || echo MISSING $d; done` prints nothing, and `rg -c '^@AGENTS.md$' "$F/CLAUDE.md"` prints 1. Result: no MISSING line, import count 1.
<!-- agent: direct | deps: [T004] | touched-files: ["SK/scratch/launch-claude.command", "SK/scratch/launch-opencode.command", "SK/scratch/launch-pi.command"] -->
- [x] T005 Write the three launchers. Each runs `cd "$F"` then `script -q <log> zsh -l -i -c '<cli> "List the names of your skills and nothing else."'`, with the initial-prompt form from `cli-help.txt` (`SK/scratch/launch-*.command`). Verify: `for c in claude opencode pi; do bash -n "$SK/scratch/launch-$c.command" || echo BAD $c; done` prints nothing, and `rg -c 'transcript|meeting-notes|recap' "$SK"/scratch/launch-*.command` prints 0 for each file. Result: all three pass `bash -n`, 0 content-word hits.
<!-- agent: direct | deps: [T005] | touched-files: ["SK/scratch/proof-claude.log"] -->
- [x] T006 Open the claude launcher with `open "$SK/scratch/launch-claude.command"` and let the operator answer the trust prompt (`SK/scratch/proof-claude.log`). Verify: `rg -ac 'sk-cli-skilled-transcriber' "$SK/scratch/proof-claude.log"` prints a count above 0. Result: listed. `open` on the .command lost the first character of its path in the login shell, so each launcher ran through Terminal's `do script` with a leading space instead.
<!-- agent: direct | deps: [T006] | touched-files: ["SK/scratch/proof-opencode.log"] -->
- [x] T007 Open the opencode launcher the same way (`SK/scratch/proof-opencode.log`). Verify: `rg -ac 'sk-cli-skilled-transcriber' "$SK/scratch/proof-opencode.log"` prints a count above 0. Result: listed in the reply.
<!-- agent: direct | deps: [T007] | touched-files: ["SK/scratch/proof-pi.log"] -->
- [x] T008 Open the pi launcher the same way, with `--approve` only when `cli-help.txt` shows it applies to one run (`SK/scratch/proof-pi.log`). Verify: `rg -ac 'sk-cli-skilled-transcriber' "$SK/scratch/proof-pi.log"` prints a count above 0. Result: listed in the startup resources and the reply, on `opencode-go/deepseek-v4.1-flash`, because the default route stopped at a credit limit before answering (`proof-pi-credit-limit.log`).
<!-- agent: direct | deps: [T008] | touched-files: ["SK/scratch/result.txt"] -->
- [x] T009 For each CLI whose log printed 0, try its fallback from `plan.md` and record the outcome (`SK/scratch/result.txt`). Verify: `rg -c 'fallback' "$SK/scratch/result.txt"` prints one per `not-listed` line, or 0 when all three are listed. Result: no fallback needed, all three listed; 0 fallback lines.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

<!-- agent: direct | deps: [T009] | touched-files: ["SK/scratch/result.txt"] -->
- [x] T010 Write the result lines (`SK/scratch/result.txt`). Verify: `wc -l < "$SK/scratch/result.txt"` prints 3 and `rg -c '^(claude|opencode|pi) (listed|not-listed)' "$SK/scratch/result.txt"` prints 3. Result: 3 lines, 3 matches.
<!-- agent: direct | deps: [T010] | touched-files: [] -->
- [x] T011 Prove no meeting content moved and the recipe is idempotent. Verify: `find "$F" \( -name meeting-notes -o -name local-settings.json \)` prints nothing, `bash "$SK/scratch/prepare-folder.sh" "$F"` exits 0 a second time, and `git status --short | wc -l` prints 1. Result: find prints nothing, second run exit 0 with `kept` for both files, git status 1 line (the untracked competitor research folder that predates this phase).
<!-- agent: direct | deps: [T011] | touched-files: ["specs/system/010-app-fork-improvements/030-agent-terminal/decision-record.md"] -->
- [x] T012 Tell the operator the three lines and the folder layout, and open the decision for phase 002 if any line is `not-listed`. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$SK" --strict` prints `RESULT: PASSED`. Result: three `listed` lines reported to the operator, so no phase 002 decision opens.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] `scratch/result.txt` holds three lines and the operator has read them
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A task that waits for the operator, such as a trust prompt, is marked `[B]` until the operator answers, and that is the only reason to block one.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] `spec.md` names the three requirements. Verify: `rg -c '^\| REQ-00[1-3]' spec.md` prints 3. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
- [x] CHK-002 [P0] `plan.md` names a fallback for each CLI. Verify: `rg -c '^- \*\*(claude|pi|opencode)\*\*' plan.md` prints 3. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
- [x] CHK-003 [P1] The three CLIs are installed. Verify: `ls ~/.local/bin | grep -cE '^(claude|opencode|pi)$'` prints 3. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The recipe and launchers parse. Verify: `bash -n` exits 0 for each file in `scratch/`. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
- [x] CHK-011 [P1] The recipe never overwrites an operator file. Verify: a second run prints `kept` for `AGENTS.md` and `CLAUDE.md`. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] AC-001 to AC-003 are `Met`. Verify: `rg -c '\| Met \|' acceptance-criteria.md` prints one per row of those criteria. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
- [x] CHK-021 [P0] Each CLI session ran in Terminal.app with a typescript. Verify: `ls scratch/proof-*.log | wc -l` prints 3. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
- [x] CHK-022 [P1] The recipe ran twice. Verify: `diff` of the folder listing before and after the second run prints nothing. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret and no meeting text entered a file of this phase. Verify: `rg -c 'sk-[A-Za-z0-9]{20}|api[_-]?key' scratch/` prints no match. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
- [x] CHK-031 [P0] No session ran the skill. Verify: `rg -ac 'transcriber-cli|status.sh' scratch/proof-*.log` prints 0 for each log. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same folder variable and the same three launchers. Verify: `rg -c 'launch-(claude|opencode|pi)' spec.md plan.md tasks.md` prints a count above 0 for each file. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Every evidence file sits in `scratch/`. Verify: `git status --short | wc -l` prints 1. [EVIDENCE: phase record 2026-12-09, see acceptance-criteria.md and implementation-summary.md]
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 7 | 7/7 |
| P1 Items | 6 | 6/6 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-09, recorded in the phase record and reconciled on 2026-12-18 in the t030 lane. The git-ignored scratch evidence is not in this clone
<!-- /ANCHOR:summary -->

---
