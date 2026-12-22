---
title: "Acceptance Criteria: Skilled Transcriber Meetings system and operator skill"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "Skilled Transcriber meetings skill acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/001-skilled-transcriber-meetings-skill"
    last_updated_at: "2026-11-28T18:40:00Z"
    last_updated_by: "claude-opus-5-5"
    recent_action: "Added the folder-root criterion after moving the skill"
    next_safe_action: "None; packet closeable"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "transcriber-meetings-2026-11-28"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Skilled Transcriber Meetings system and operator skill

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/001-skilled-transcriber-meetings-skill
**Level:** 2
**Status:** Complete
**Date:** 2026-11-28
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the finished skill, When `validate_skill_package.py sk-cli-skilled-transcriber --strict` runs, Then it prints `PASS (exit 0)` | `SKILL.md:5` frontmatter; strict run on 2026-11-28 printed `package_skill.py --check --strict: PASS (exit 0)`, before and after the review fixes | Met | - |
| AC-002 | REQ-002 | Given the live library, When `bash scripts/status.sh` runs, Then no line reads `FAIL`, it exits 0 and no file changes | `scripts/status.sh:35` opens the database `mode=ro`; live run printed eight `ok` lines, no `FAIL`, exit 0 in 0.3 s | Met | - |
| AC-003 | REQ-003 | Given Skilled Transcriber open, When `move_meetings.py` runs on the live library, Then it exits 1 and writes nothing; Given a copy, When it moves one meeting, Then it prints a backup path and only that meeting changes | `scripts/move_meetings.py:114` refusal; live run printed `Error: Skilled Transcriber is running`, exit 1, the meeting still in its folder. Copy run: `Updated 2 of 2. Backup: ...before-move.db` with both meetings in the target folder | Met | - |
| AC-004 | REQ-004 | Given the AI Systems repository, When `git check-ignore -v "AI Systems/Skilled Transcriber Meetings"` runs, Then it names the ignore line | `../../.gitignore:117` reads `AI Systems/Skilled Transcriber Meetings`; `git check-ignore -v` printed that line | Met | - |
| AC-005 | REQ-005 | Given the library, When `collect_meetings.py --from 2026-11-24 --to 2026-11-28` runs, Then it lists that week's meetings with folder, people, decisions and actions | `scripts/collect_meetings.py:129` collect(); JSON held 15 meetings with the Key Discussion Points section; `--person` with one colleague returned 4 meetings; an empty range printed `No meetings match.` | Met | - |
| AC-006 | REQ-006 | Given the history reference, When it is read, Then every 2026-11-28 change and the operator's open items are there | `references/history-and-open-items.md:32` lists five open items and line 58 starts the dated timeline | Met | - |
| AC-007 | REQ-007 | Given a redacted copy of the skill and Skilled Transcriber's source, When a DeepSeek review runs through `vibe`, Then each confirmed finding is fixed or rejected with evidence | `goal.md:78` logs the run: `export.json` exit_code 0, outcome finished; 15 findings (7 P1, 8 P2), all confirmed and fixed, two checked against Skilled Transcriber source first | Met | - |
| AC-008 | REQ-008 | Given the skill, When the catalog, playbook, README and skill validators run, Then all pass, every catalog feature has a scenario and the README capability rows match the catalog | `feature-catalog/feature-catalog.md:1` root catalog; `validate_catalog_package.py` printed `PASS: 0 violations`, `validate-playbook-package.cjs` printed `PASS ... violations=0` for 9 scenarios in 4 categories, the skill check printed `PASS (exit 0)`, 22 documents had 0 issues and the cross-check passed all eight alignment rules. DeepSeek review: exit_code 0, outcome finished, 9 findings fixed, 1 rejected (no `notes_layout_version` column in the live schema) | Met | - |
| AC-009 | REQ-009 | Given the skill moved to the folder root, When paths, links, scripts and validators are checked, Then no file outside `specs/` names `sk-cli-skilled-transcriber/`, every link resolves and every check passes | `SKILL.md:1` sits at the root and `AGENTS.md:7` says so; the path grep outside `specs/` printed nothing, 117 relative links resolved with 0 broken, `status.sh` exit 0 with no `FAIL`, the collector and a dry-run move ran from `scripts/`, the catalog printed `PASS: 0 violations`, the playbook `PASS ... violations=0`, the README 0 issues and the skill check on a named copy `PASS (exit 0)` | Met | - |
| AC-010 | REQ-010 | Given the router, When its Python block runs on the nine playbook prompts and "status", Then each loads the reference its scenario names and an unrelated request returns `UNKNOWN_FALLBACK` | `ROUTER.md:66` adds `STATUS`; the extracted `route_resources()` passed 10 of 10 cases and returned `UNKNOWN_FALLBACK` for "hello" (before the fix, "status", OPS-001, OPS-003 and SAFE-001 fell through). `ci-skill-root-metadata.cjs` on a named copy printed `passed=2 failed=0` after RRC-004 asked for a `STATUS` resource | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met with observed evidence.
<!-- /ANCHOR:closure -->
