---
title: "Goal: Skilled Transcriber skill upgrade: CLI capabilities and improvement workflows"
description: "The durable directive this phased packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "Skilled Transcriber skill upgrade goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/002-skill-upgrade-cli-and-workflows"
    last_updated_at: "2026-12-01T18:45:00Z"
    last_updated_by: "claude-opus-5-5"
    recent_action: "Completion criteria met, two review rounds closed"
    next_safe_action: "None, packet complete"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "transcriber-skill-upgrade-2026-12-01"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Skilled Transcriber skill upgrade: CLI capabilities and improvement workflows

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Teach the Skilled Transcriber operator skill every transcriber-cli capability and give it one checked workflow each for improving transcripts, summaries, speaker names, vocabulary and the meeting folder structure.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | `raw_transcript` is never rewritten. Transcript improvement produces a corrected reading copy and better notes, not a new transcript in the database |
| D2 | Speaker names are added only where the transcript itself ties a line to a person. Never from speaker order, the roster or a name match |
| D3 | Time Turner, screen history and Vidshot commands are documented as off by the 2026-11-28 decision and never run |
| D4 | No change to Skilled Transcriber data, settings, templates or vocabulary values in this packet. The workflows say how; the operator triggers them later |
| D5 | Release version moves by one patch step, to 1.1.2.0 |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:binding -->
## 2. BINDING

**Read the child goal before working a phase.** Each is authoritative for its
phase and binds as if written here.

| Phase | Goal document |
|-------|---------------|
| 001-cli-capability-reference | `001-cli-capability-reference/goal.md` |
| 002-transcript-summary-improvement | `002-transcript-summary-improvement/goal.md` |
| 003-vocabulary-folder-improvement | `003-vocabulary-folder-improvement/goal.md` |

**Precedence.** Decisions above outrank child detail. Child detail outranks any
summary of it. Name a conflict rather than resolving it silently.

**Stop.** Only the criteria below decide done. An evaluator sees the objective
string, not these files.
<!-- /ANCHOR:binding -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `validate.sh --recursive` on this packet prints `RESULT: PASSED` for the parent and all three children
- [x] `validate_skill_package.py` on the Skilled Transcriber Meetings skill exits 0 with `--strict`
- [x] `bash scripts/status.sh` exits 0 with no `FAIL` line after the upgrade
- [x] `rg -c 'cli-capabilities.md|improving-meetings.md' ROUTER.md` prints at least 2
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Packet scaffolded | Done | `create.sh --phase --phases 3 --level 1 --with-goal --skip-branch` wrote parent and three children |
| Phase 1 CLI reference | Done | Coverage check printed `missing commands: []` and `missing models: []` |
| Phase 2 improvement workflows | Done | Clip with the dictionary: the name right twice, misheard 0 times. Without it: right 0 times, misheard twice |
| Phase 3 vocabulary and folders | Done | `scan` finds the misheard name 28 times, export holds three fields only, skill validator exit 0, `status.sh` exit 0 |
| Implementation summaries | Done | Written in all three children 2026-12-01 |
| DeepSeek review round 1 | Done | `deepseek-flash` via `vibe` on a redacted copy: exit_code 0, finished, REQUESTED_CHANGES with 15 findings. Nine fixed, four pre-existing and out of scope, one false (the copy left out files that exist), one declined (casefolding would blind casing-only entries) |
| DeepSeek review round 2 | Done | exit_code 0, finished, COMMENTED with no P0 or P1. Every fix verified. Three of five P2s fixed, after a first attempt failed on a backend 502 |
| Continuity save | Done | generate-context.js full-auto wrote continuity to phase 3, exit 0 |
| Router and contract amendment | Done | whole-word router, synced lists, missing-file report, AGENTS boundary and load list; all gates passed |
| Review round 3 | Done | 2 P1 and 9 P2 fixed, 1 declined, gates passed |

### Deviations and findings

| Item | Note |
|------|------|
| Phases chosen over the scorer | `recommend-level.sh` printed `recommended_phases: false` at score 43; the operator chose phased decomposition at setup |
| Custom words skip meeting transcripts | 28 hits of a misheard name in five recent meetings despite a custom word for it. `transcribe --dictionary` on a 70 s clip printed the right name twice, without it the misheard form twice. Matches upstream issue #414 |
| T009 Verify clause amended | Phase 3's T009 check was rewritten during the phase. The clause now in `tasks.md`, a count above 0 in both `README.md` and `USER-GUIDE.md`, is the one that passed |
| Phase 2 check waited on phase 3 | The reading-copy command exports the dictionary with `scripts/vocabulary.py`, which phase 3 created, so phase 2's T005 ran after that script existed |
| Router round 3 | DeepSeek reviewed the amendment: 2 P1 and 9 of 10 P2 fixed, one declined with its reason, 102-prompt regression all better |
| Residual router risks, then fixed | The review's pre-existing findings (substring matching, prose and machine lists differing, a missing resource skipped silently) and the summary-call contradiction were fixed on the operator's request as an amendment to this packet, folded into 1.1.2.0 |
| Scan count corrected | An early count of 25 was an addition slip. The real count is 28, corrected in every file |
<!-- /ANCHOR:log -->
