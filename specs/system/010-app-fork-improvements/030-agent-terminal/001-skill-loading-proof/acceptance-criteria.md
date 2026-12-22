---
title: "Acceptance Criteria: Phase 1: skill-loading-proof"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "skill loading proof acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof"
    last_updated_at: "2026-12-09T08:00:00Z"
    last_updated_by: "speckit-plan"
    recent_action: "Wrote the acceptance criteria for the proof"
    next_safe_action: "Run T001 to T012 of tasks.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-001-skill-loading-proof"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 1: skill-loading-proof

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof
**Level:** 2
**Status:** Complete
**Date:** 2026-12-09
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the recipe ran, When each of the three skill folders is read, Then each holds a link to the skill and `CLAUDE.md` imports `AGENTS.md` | `for d in .claude .opencode .pi; do test -L "$F/$d/skills/sk-cli-skilled-transcriber" \|\| echo MISSING $d; done` prints nothing. Observed 2026-12-09: no MISSING line, `CLAUDE.md` import count 1. | Met | - |
| AC-002 | REQ-002 | Given a CLI started in `F` through Terminal.app, When it answers the skills prompt, Then its typescript names `sk-cli-skilled-transcriber` | `rg -ac 'sk-cli-skilled-transcriber' scratch/proof-claude.log scratch/proof-opencode.log scratch/proof-pi.log` prints a count above 0 per file, or `result.txt` names the CLI `not-listed` with a fallback. Observed 2026-12-09: 1 match in each of the three logs; pi on `opencode-go/deepseek-v4.1-flash` after its default route hit a credit limit. | Met | - |
| AC-003 | REQ-003 | Given the three sessions ended, When the folder and the logs are searched, Then no meeting content, `meeting-notes` entry or skill run is found | `find "$F" \( -name meeting-notes -o -name local-settings.json \)` prints nothing and `rg -ac 'transcriber-cli\|status.sh' scratch/proof-*.log` prints 0 per file. Observed 2026-12-09: find printed nothing; 0 per log, the credit-limit log included. | Met | - |
| AC-004 | REQ-004 | Given the proof is over, When `result.txt` is read, Then it holds three lines of `listed` or `not-listed` and each `not-listed` names its fallback | `wc -l < scratch/result.txt` prints 3. Observed 2026-12-09: 3 lines, all `listed`, so no fallback. | Met | - |
| AC-005 | REQ-005 | Given the folder exists, When the recipe runs again, Then it exits 0 and replaces no operator file | second run of `bash scratch/prepare-folder.sh "$F"` prints `kept` for both files and exits 0. Observed 2026-12-09: `kept AGENTS.md`, `kept CLAUDE.md`, exit 0. | Met | - |
| AC-006 | REQ-006 | Given the whole phase ran, When the repository status is read, Then no tracked or new file outside `specs/` changed | `git status --short \| wc -l` prints 1, the baseline. Observed 2026-12-09: 1 line, the untracked competitor research folder. | Met | - |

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

All six rows are `Met` on output observed on 2026-12-09. claude, opencode and pi each listed `sk-cli-skilled-transcriber` from the prepared folder, no meeting content moved, and the repository is unchanged.
<!-- /ANCHOR:closure -->
