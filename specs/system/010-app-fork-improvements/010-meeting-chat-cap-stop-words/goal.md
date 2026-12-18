---
title: "Goal: Meeting chat stop words by language"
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
    packet_pointer: "system/010-app-fork-improvements/010-meeting-chat-cap-stop-words"
    last_updated_at: "2026-12-05T15:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Amended the durable directive"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Goal: Meeting chat stop words by language

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Filter meeting chat question tokens with the function words of the question's own language while an English question keeps exactly today's tokens, as fork patch 0012.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The excerpt cap disclosure is dropped by the operator's decision of 2026-12-05. The selection loop, the coverage flag, the 12,000 byte limit and `MeetingChatClient.swift` get no hunk |
| D2 | Question tokens are filtered with today's 28 English words plus, for a question detected as another language at a confidence of 0.6 or more, that language's list from `InsightsWordAnalyzer.queryStopWords`, which gains a Dutch list |
| D3 | An English or undetected question produces tokens byte-identical to today's. The table's own English list is never added |
| D4 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'` exits 0 with a `passed` line
- [x] Test `englishQuestionTokensAreUnchanged` passes: for 12 English questions, among them `can we get the budget for all teams`, `budget status` and `roadmap`, `questionTokens` equals the output of a copy of today's expression, with and without prior questions
- [x] Superseded on purpose by packet 076: the patch file is gone, and the feature is verified in the tree at `app/muesli-native/sources/muesli-core/meeting-chat-retrieval.swift:33` with no change to `meeting-chat-client.swift`
- [x] Test `questionStopWordsFollowDetectedLanguage` passes: the stop words for `de` hold `der`, `die` and `und`, and for `en`, no code or the unknown code `xx` they equal today's 28 words exactly
- [x] Test `dutchQuestionStopWordsAreRemoved` passes, so `de`, `het` and `een` are removed, and `grep -c '\.dutch' app/muesli-native/sources/muesli-core/insights-word-analyzer.swift` prints 1
- [ ] Operator item: the feature landed in the fresh history published by packet 108, and the push stays with the operator. Deferred to the operator on 2026-12-18
- [ ] Operator item: install point C was retired on purpose by packets 076 and 078. The recA lane gates pass at HEAD and the build command stops at the baseline README image stale check, and the running app check stays with the operator. Deferred to the operator on 2026-12-18
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG
<!-- FILL: Record each step with its command output. Keep this table current. GOOD: T001 Done. `ls logs/archive | wc -l` printed 3. WEAK: Progress is good. -->

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-05 from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Goal amended | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `amend`, from the amended spec.md, plan.md, tasks.md and acceptance-criteria.md |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decisions of that day, after the final review. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
