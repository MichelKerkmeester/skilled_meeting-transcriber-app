---
title: "Goal: Phase 79: public-release-and-licensing"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/079-public-release-and-licensing"
    last_updated_at: "2026-12-16T05:05:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 79: public-release-and-licensing

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Plan the public release and licensing posture of the Skilled Transcriber fork: correct the upstream MIT premise, inventory every license, notice and obligation, measure originality by area, rank rewrite candidates, and set out the release checklist, open questions and phases 0 to 6 owned by DeepSeek.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Open questions Q1 to Q8 take the proposed defaults in `spec.md` section 13; no write rests on an unanswered question. |
| D2 | One-way decisions held by this packet: none while it stays planning only. Stop for the operator on a history rewrite or new public repo, the bundle ID change, a repo or folder rename, and any deletion of user data; its phases 4 and 6 defer the history rewrite or fresh public repo (`080` Q6; Q2 and Q8), the phase 6 bundle ID change and the tagged release publish to the operator. |
| D3 | The upstream project is never repinned again. This packet carries no repin decision and retires no merge tooling; `076-retire-upstream-repin` owns that retirement. |
| D4 | Premise and boundary: the repository is already PUBLIC, root `LICENSE` is our MIT for Michel Kerkmeester, the upstream project is MIT for Pranav Hari, and the Apache-2.0 code is vendored third-party code (FluidAudio Qwen3 ASR, AI Elements Swift, Gemma audio port). This packet is engineering planning, not legal advice; tweaks do not remove copyright and only fresh expression is solely ours. It writes only its seven packet documents and changes no license, NOTICE, code, asset, config or git state. Planned app paths use `app/` after `074` and `078`. |
| D5 | Done and landing: this packet changes no app code, so `scripts/fork.sh build` with its `ok` line, two runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh`, and a hidden install do not apply. Done means `validate.sh --strict` prints `RESULT: PASSED`, every acceptance row is `Met`, `Waived` or `Superseded`, and the closing `/local-skilled-alignment` report-only run is recorded with its report path in `implementation-summary.md`. Landing is commit, push the public repo, AI Systems mirror commit and push, and a hidden install after the no-recording check only where the app changed. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `spec.md` section 2 cites `transcriber-app/LICENSE:1-3`, `transcriber-app/fork/UPSTREAM.json:2-4`, `transcriber-app/NOTICE:1-17`, root `LICENSE:1-3` and a `PUBLIC` `gh repo view` result with dates, and section 4 gives every component and `Package.resolved` pin a path, license, obligations, modification status and evidence or a named phase 0 task
- [ ] `spec.md` section 5 and `plan.md` section 3 specify root `LICENSE` with an upstream MIT notice block, retained Apache LICENSE and NOTICE files, one top-level `THIRD-PARTY-NOTICES`, and SPDX rules that keep provenance comments byte-identical and forbid packet or task ids in comments
- [ ] `spec.md` section 6 states that tweaks do not remove upstream copyright, records the `fad49d6` import baseline, and classifies 19 areas with line counts and class counts of 3 MOSTLY OURS, 8 MIXED and 8 MOSTLY UPSTREAM
- [ ] `spec.md` section 7 ranks five rewrite candidates by value over effort, ties them to the Raycast redesign, `061`, `064` to `071` or `078`, and names areas not worth rewriting because MIT attribution is cheap
- [ ] `spec.md` section 8 covers privacy and history with `080-public-history-privacy-scan` as scan owner, trademarks, README credit, community files, signing and update feed, About license display, and CI
- [ ] `spec.md` sections 9 and 13 and `plan.md` section 4 give phases 0 to 6 owner DeepSeek with first tasks, Q1 to Q8 including vendored FluidAudio versus package dependency, a lawyer confirmation list, and state it is engineering planning, not legal advice
- [ ] `git status --porcelain` shows only seven new packet files under `specs/system/010-app-fork-improvements/079-public-release-and-licensing/` with `git diff --stat` empty, re-running `gh repo view`, `git rev-list --count HEAD`, `git ls-files`, `git grep` and blame baseline matches `spec.md`, `validate.sh specs/system/010-app-fork-improvements/079-public-release-and-licensing --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md`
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child` from `spec.md`, `acceptance-criteria.md`, `plan.md`, `tasks.md` and `checklist.md` |
| Licence layout and SPDX pass | Done 2026-12-17 at the operator's request | Commits `b074d23` (T010, T011, T013), `0ccf614` (T020, T021, T022) and `e6d14270` (anchor repoint); `check_licenses.sh` prints `pins=24`, `notices_source=root`, `notices=complete`, `missing=0`, exit 0; `convention_check.py app` prints `spdx-missing=0`, `violations=0`; `check_catalog_anchors.py` prints `entries=276 anchors=991 violations=0`; 70 convention tests and 118 conversion tests pass |

### Deviations and findings

| Item | Note |
|------|------|
| Source documents | `spec.md`, `plan.md`, `tasks.md`, `checklist.md` and `acceptance-criteria.md` agree on scope and phase structure; no `decision-record.md` is present |
| Operator approval 2026-12-17 | The operator approved the three parked licence-layout items (root `LICENSE` upstream block, complete root `THIRD-PARTY-NOTICES`, SPDX headers with the `spdx-missing` rule); T010, T011, T013 and T020 to T022 are applied, while the lawyer review L1-L12 and T062 stay parked in `spec.md` section 15 |
| Operator runbook | Loop context, open-question defaults and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet stays planning only and holds no one-way decision itself |
<!-- /ANCHOR:log -->
