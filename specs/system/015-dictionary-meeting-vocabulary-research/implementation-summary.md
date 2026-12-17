---
title: "Implementation Summary"
description: "The ten-iteration dictionary research was reviewed against the code, its synthesis rewritten and a build plan of seventeen changes written. Nothing in the app changed."
trigger_phrases:
  - "dictionary meeting vocabulary research implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/015-dictionary-meeting-vocabulary-research"
    last_updated_at: "2026-12-06T15:22:26Z"
    last_updated_by: "template-author"
    recent_action: "Initialize continuity block"
    next_safe_action: "Replace template defaults on first save"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-015-dictionary-meeting-vocabulary-research"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 015-dictionary-meeting-vocabulary-research |
| **Completed** | Not complete. Research and planning finished on 2026-12-06. The build has not started |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The packet now holds a reviewed answer to "how do we improve the dictionary" and a plan a builder can follow. Of the 134 findings of the research run, 116 are confirmed, 6 corrected, 6 downgraded and 6 left unconfirmed. No app code, test, patch or setting changed.

### Review and plan

The review ran the pinned matcher in a scratch folder and found three defects the research run missed: a line break inside a token deletes text on the dictation and command line paths, an expansion entry doubles its tail on text that was already right, and edge punctuation of an entry is written twice. The plan groups seventeen changes: two corpora, six fixes that change no match score, a three-step rewrite that keeps word endings and six changes that wait for an operator answer.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| research/research.md | Rewritten | Short answer, weak points with a reproducing input, ranked list with a stated method, drops and open items |
| research/research-v1.md | Created | The first synthesis, kept unchanged |
| research/finding-review.md | Created | The verdict and evidence for each finding, the corrections and what the run missed |
| spec.md, plan.md, tasks.md | Rewritten | Level 2 packet for the build, with the change catalog, the fork model table and the delegation rules |
| acceptance-criteria.md | Created | Thirteen criteria, one met |
| goal.md | Rewritten | The directive now covers the build |
| scratch/matcher-harness/ | Created | The two harness sources behind the measured behavior, invented words only |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Each iteration file was read in full. The cited lines of every load-bearing claim were opened in the tree at commit `dce2325`. The pinned `CustomWordMatcher.swift`, `CustomWordMetadata.swift` and `CustomWordDictionary.swift` were copied unchanged to a scratch folder outside the repository, compiled with `swiftc -O` and run on invented inputs, which reproduced the scores, the cost table and the import reset. One delegated read-only pass settled the package questions from the resolved FluidAudio and WhisperKit checkouts, and its symbol claims were opened afterwards. `upgrade-level.sh --to 2` raised the packet, since `recommend-level.sh --loc 1800 --files 22` printed Level 2.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Rank by stated scores and three rules | The first synthesis said its order was a judgment and gave no method, so nobody could check it |
| Drop the performance work | The tracked reference describes 35 entries, and at 35 entries the saved pass costs 0.095 seconds per 400 lines |
| Recovery transforms checkpoint text only | A second pass over replaced text doubles an expansion |
| Recommend the split order against the conversion | The corpora are new files that touch no existing line, and they give the conversion a second proof that matcher behavior did not change |
| Leave the loop closeout failed | It cannot pass without editing a write-once file. See limitation 1 |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `check-goal.cjs <packet>` | RESULT: PASSED (5/5 checks). The advisory criteria lint flags three criteria under its rule 4 and never blocks |
| `validate.sh <packet> --strict` | RESULT: PASSED, see the final report of this session |
| Scores recomputed with the pinned Swift code | `Bekkerhuisweg` 0.9538, the possessive 0.9600, `bekkerhuisje` 0.9667, `Sorvanta` 0.9167. `Bakerhouse` is 0.7771, not the 0.8207 the run reported |
| Cost table rerun twice | 0.25 s, 1.3 s, 2.7 s and 5.1 s for 100, 500, 1000 and 2000 entries, within 15 percent of the run |
| `synthesis-closeout.cjs` | Still failed with `count_only_state_findings_not_reconstructed`. Not rerun, see limitation 1 |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The loop closeout cannot pass without editing a write-once file.** The closeout needs the registry to hold at least as many findings as the state rows claim, which is 134. [SOURCE: .skilled/skills/system-deep-loop/runtime/scripts/synthesis-closeout.cjs:517-525] The registry is built by the reducer from the iteration files alone, and it reads a finding only from a list line or a `### F-ID` heading. [SOURCE: .skilled/skills/system-deep-loop/deep-research/scripts/reduce-state.cjs:1949-1957] Iterations 1, 2, 7, 8, 9 and 10 wrote `### F1.` headings, so the registry holds 81 entries, and 13 of those are sub-bullets inside a finding. The delta files hold 132 finding rows, two short for iteration 7, so no other path reaches 134 either. Every state row carries a count and no finding list, so nothing can be appended that the registry would accept. A count over the files with `### F<n>.` headings accepted and only left-margin numbered lines counted gives 13, 12, 20, 12, 17, 19, 9, 13, 13 and 6, which is 134.
   Proposal to the deep-loop tooling, three edits and one rule. First, `.skilled/skills/system-deep-loop/runtime/lib/deep-loop/iteration-findings.cjs:24`: accept `### F1.` and `### F1:` beside `### 1.`, with the pattern `^###\s+(?:F-?)?\d+[.:]\s+(.+)$`. Second, `.skilled/skills/system-deep-loop/deep-research/scripts/reduce-state.cjs:1987`: read the Findings section through `parseIterationMarkdownFindings` instead of `extractListItems`, so a sub-bullet is not counted as a finding. Third, let the single-executor reducer fall back to delta finding rows the way `.skilled/skills/system-deep-loop/runtime/scripts/fanout-merge.cjs:1599` does. The rule: the verify gate and the reducer read findings through one parser.
2. **Three model questions stay unconfirmed.** Whether Apple's `SpeechTranscriber` honors contextual strings, whether FluidAudio's rescoring helps Dutch terms and what a prompt does to live preview delay. `research/research.md` section 8 lists them.
3. **The C11 design contract is one reviewer's design.** Task T022 has a second model family try to break it before it is built.
4. **A session handover hook asked for a note outside the packet.** The task allowed writes only in the packet and one scratch folder, so the note was not written there.
<!-- /ANCHOR:limitations -->

---
