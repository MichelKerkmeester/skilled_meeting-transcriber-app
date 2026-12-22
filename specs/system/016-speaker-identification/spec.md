---
title: "Feature Specification: Speaker Identification for the Skilled Transcriber Fork"
description: "Automatic person identification for the forked Skilled Transcriber app: stored voiceprints linked to existing people, names for recorded meetings resolved at read time on every surface, a review pass over older meetings, a People page, and provisional names during a meeting."
trigger_phrases:
  - "speaker identification phase parent spec"
  - "Skilled Transcriber speaker identification"
  - "voiceprint people page live names"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification"
    last_updated_at: "2026-12-09T07:40:00Z"
    last_updated_by: "round8-verify"
    recent_action: "Round 8 fix pass verified, committed as 537a404 to ff66b23 and pushed"
    next_safe_action: "Run the manual checks of the round 8 report in the installed app after the next install"
    blockers: []
    key_files:
      - "decision-record.md"
      - "001-voiceprint-store-and-matcher/plan.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "stage-1-plan"
      parent_session_id: null
    completion_pct: 85
    open_questions: []
    answered_questions:
      - "Q17 to Q27 round 4 answers (2026-12-08)"
      - "Q28 to Q32 round 5, taken as recommended overnight (2026-12-08)"
      - "Q33 to Q35 round 7 and the merge, taken as recommended overnight (2026-12-09)"
      - "Q36 to Q41 speaker catalog run and round 8 review, taken as recommended overnight (2026-12-09)"
      - "Q42 to Q44 round 8 answers (2026-12-09)"
      - "Q1 to Q5 route, names and defaults (2026-12-08)"
      - "Q6 to Q11 round 3 answers (2026-12-08)"
      - "Q12 to Q16 forget wording, ADR-007 rule, memory off prints, P1-3, P1-6 (2026-12-08)"
---
<!-- SPECKIT_TEMPLATE_SOURCE: phase-parent-spec | v2.3 -->

<!-- SPECKIT_LEVEL: 2 -->
<!-- CONTENT DISCIPLINE: PHASE PARENT
  FORBIDDEN content (do NOT author at phase-parent level):
    - merge/migration/consolidation narratives (consolidate*, merged from, renamed from, collapsed, X→Y, reorganization history)
    - migrated from, ported from, originally in
    - heavy docs: plan.md, tasks.md, decision-record.md, implementation-summary.md, these belong in child phase folders only
  REQUIRED content (MUST author at phase-parent level):
    - Root purpose: what problem does this entire phased decomposition solve?
    - Sub-phase list: which child phase folders exist and what each one does
    - What needs done: the high-level outcome the phases work toward
-->

# Feature Specification: Speaker Identification for the Skilled Transcriber Fork

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | In Progress |
| **Created** | 2026-12-08 |
| **Branch** | `worktrees/001-speaker-identification`, worktree `.worktrees/001-speaker-identification`, from `main` at `e5ec3d2` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/016-speaker-identification |
| **Predecessor** | The speaker identification research in the app fork improvements packet |
| **Successor** | None |
| **Handoff Criteria** | Stage 1 ends with this plan, a triaged review and the operator's answers, given on 2026-12-08. Stage 2 builds only after a new brief |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Skilled Transcriber separates speakers in a meeting but does not know who they are. The other side of a call reads `Speaker 1`, `Speaker 2`, and the operator names them by hand in every meeting. The app computes a voice embedding for each speaker during diarization and throws it away (`meeting-recording-transcriber.swift:227`), so nothing remembers a voice from one meeting to the next. During a meeting every remote line reads `Others`.

### Purpose
The fork recognises people the operator has named before. It names them after a meeting, applying a name on its own above the automatic floor and suggesting it below. It shows those names wherever the transcript is read, offers the same for older meetings with a kept recording, manages people and their voice samples on one page, and shows a provisional name while a meeting runs.

> **Phase-parent note:** This spec.md is the ONLY authored document at the parent level, beside the cross-phase `decision-record.md` that phase-definitions allows. All detailed planning, task breakdowns and checklists live in the child phase folders listed in the Phase Documentation Map below.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Keep one voiceprint per meeting speaker, with a model key, route and speech seconds, in local-only tables linked to the app's existing people
- A pure matcher with a floor, a margin, one person per speaker, rejections and locks, and thresholds as settings with placeholder defaults
- Voice memory, automatic naming and live names on by default, with off switches in Settings and on the People page header
- Automatic naming above the automatic floor, suggest-before-apply below it, "who is this" on a speaker label
- A read-time name layer that resolves applied names in the meeting view, exports, `transcriber-cli` output and the transcript sent to the summary step. The saved transcript keeps `Speaker N`
- A People page as its own sidebar destination, with voice samples, playback, per-sample delete, forget, an unnamed-voices list, a backfill review pass with undo, and a calibration readout
- Provisional names on the live system chunks, replaced by the pass at stop
- Round 3, by the operator's answers of 2026-12-08: names in the first summary at stop and at import, names in meeting chat excerpts, a matcher rerun after sample delete and forget, re-matching by voice after re-transcription, and a live failure rule that skips one chunk
- Round 4, by the operator's answers of 2026-12-08: dropped confirmed names shown with reassign and dismiss, names in citation popovers and the history SQL tool, backfill Start that waits for a cancelled run's undo, a merge undo that covers a re-transcribed meeting, and speaker rows written only after the save (ADR-008)
- Round 5, by the operator's answers of 2026-12-08: resume labels that keep an earlier label only on a matching print (ADR-009), a merge undo that moves a dropped name back, a dropped-name picker that offers unnamed labels only, names on the sources list previews, the "Referenced passage" banner and the chat export Sources, and a capture that skips a label with a confirmed sample

### Out of Scope
- Writing names into the saved transcript. Names resolve at read time instead (`decision-record.md` ADR-002)
- Meeting-app names through Accessibility, owner enrollment for `You`, streaming diarization. Upstream drafts cover these
- Running the new playbook scenarios in the installed app. The 12 catalog entries and 12 scenarios were written after the merge
- Any upstream release or FluidAudio upgrade

### Files to Change
Per-phase detail and the hunk list per file live in each child's `plan.md`. `S` is `transcriber-app/native/sources`, `T` is `transcriber-app/native/tests/transcriber-tests`.

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| `S/transcriber-core/speaker-voiceprint-matcher.swift` | Create | 1 | Pure matcher |
| `S/transcriber-core/speaker-identity-store.swift` | Create | 1, 2 | Store extension for the speaker tables. Phase 1 built four, round 4 adds the fifth, `meeting_speaker_dropped_names`, round 5 adds the sixth, `meeting_people_merge_dropped_names` |
| `S/transcriber-core/dictation-store.swift` | Modify | 1 | Migration call, meeting delete, clear, merge, undo |
| `S/native-app/speaker-print-accumulator.swift` | Create | 1 | Centroids per speaker across windows |
| `S/native-app/meeting-recording-transcriber.swift` | Modify | 1 | Session feeds the accumulator before dropping embeddings |
| `S/native-app/speaker-identity-capture.swift` | Create | 1 | Persist prints and suggestions after a meeting or an import |
| `S/native-app/transcription-runtime.swift` | Modify | 1, 3 | Diarize with prints. Embed a chunk |
| `S/native-app/transcript-formatter.swift` | Modify | 1 | Label map readable by the capture |
| `S/native-app/meeting-session.swift` | Modify | 1, 3 | Prints at stop. Live chunk embedding |
| `S/native-app/audio-file-import-controller.swift` | Modify | 1 | Prints for imports |
| `S/native-app/controller.swift` | Modify | 1, 2, 3 | Wiring, names for regenerated summaries and automatic export |
| `S/native-app/models.swift`, `settings-definitions.swift`, `settings-view.swift` | Modify | 1 | Thresholds and three switches |
| `S/transcriber-core/speaker-name-layer.swift` and eleven more new files | Create | 2 | Name layer, summary input, assignment, backfill, sample player, calibration, People views |
| `S/native-app/speaker-resume-labels.swift` | Create | 2 | Resume rule for a new session's labels that collide with an earlier session, applied before the two transcripts are joined (ADR-009) |
| `S/native-app/meeting-detail-view.swift` | Modify | 2 | Names through the layer, "who is this", suggestion chips, names passed to export |
| `S/native-app/meeting-exporter.swift`, `meeting-markdown-auto-exporter.swift` | Modify | 2 | Export resolves the transcript through the layer |
| `S/transcriber-cli/cli.swift` | Modify | 2 | `meetings get` and `meetings update-notes` resolve the transcript through the layer |
| `S/native-app/app-state.swift`, `sidebar-order.swift`, `sidebar-view.swift`, `dashboard-root-view.swift`, `feature-tour.swift`, `feature-tour-view.swift` | Modify | 2 | People tab |
| `S/transcriber-core/live-speaker-grouper.swift`, `system-chunk-purity.swift`, `S/native-app/live-speaker-naming.swift` | Create | 3 | Live grouping and naming |
| `S/native-app/live-transcript-view.swift` | Modify | 3 | Provisional names |
| `T/` one new test file per new source file | Create | 1, 2, 3 | Synthetic fixtures only |
| `transcriber-app/database-schema.md` | Modify | 1, 2 | The speaker tables. Slice 1B wrote the first four, round 4 adds the fifth, round 5 adds the sixth |
| `scripts/fork.sh`, `transcriber-app/fork/README.md`, `features.tsv`, `markers.json` | Modify | 1, 2, 3 | Test filters, feature rows, markers. Orchestrator only |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | 001-voiceprint-store-and-matcher/ | Keep prints, store them linked to people, match them, the display-name store call, settings, privacy test. No UI | Committed on the worktree branch and pushed. Whole gate 981 tests in 50 suites and build `ok`. Round 3 added re-matching after re-transcription. Operator checks pending |
| 2 | 002-people-page-and-assignment/ | Read-time names on the meeting view, exports, the CLI and summary input, "who is this", suggestions, People page with its switches, playback, sample delete, backfill review with undo, calibration | Rounds up to 4 committed and pushed up to 287b412. Whole gate 1076 tests in 62 suites and build `ok`. Round 3 added names in the first summary, chat and `transcribe --summarize`, the forget rerun and the late Cancel undo. Round 4 added the five operator items of 2026-12-08. Its whole gate passed 1234 tests in 83 suites on 9 of 10 runs. Round 5 built the five operator items, and its whole gate passed 1256 tests in 88 suites three times, not committed. Operator UI check pending |
| 3 | 003-live-provisional-names/ | Embed system chunks, group voices, provisional names, replaced at stop, chunk purity count | Committed on the worktree branch and pushed. Whole gate 1110 tests in 65 suites and build `ok`. Round 3 added the failed embedding rule and display map tests. Round 3 whole gate 1203 tests in 75 suites passed. Operator live checks pending |
| 4 | 004-cli-speaker-assignment/ | `transcriber-cli speakers`: list people and speaker labels, assign, rename and clear a name, run the older meetings review and decide it, with the app's own rules while the app runs | Build complete on `main` at 02883c7, not committed. 13 commands, the two speaker services moved to `TranscriberCore`, six new suites. Whole gate 1472 tests in 120 suites passed with all 1547 baseline names, build `ok`, `scratch/p4.patch` rebuilt with 0 differing files. Independent review on OpenScale triaged and six fixes made. Not closeable: 11 of 28 acceptance rows unmet, among them the existing CLI exit-code issue. Open for the operator: the `AGENTS.md` boundary for these commands and a batch id on rejection rows. Commit go-ahead pending |

### Phase Transition Rules

- Each phase MUST pass `validate.sh` independently before the next phase begins
- A phase merges into the build worktree only after its full gate and build pass there
- Phase 2 and 3 slices compile against phase 1's merged store and matcher
- Run `validate.sh --recursive` on parent to validate all phases as integrated unit

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| 001-voiceprint-store-and-matcher | 002-people-page-and-assignment | Store, matcher, capture and settings merged. Whole gate and build green in the worktree | `gate "$(gate_list)"` prints `gate exit=0` with the baseline count plus phase 1's tests, and `fork.sh build` ends with `ok` |
| 002-people-page-and-assignment | 003-live-provisional-names | People page, name layer on every surface, assignment and backfill merged | The same two checks, plus the manual People page check in phase 2's `tasks.md` |
| 003-live-provisional-names | 004-cli-speaker-assignment | Phases 1 to 3 on `main` and the speaker services unchanged since. The whole gate passes before any phase 4 change | Met 2026-12-09: `gate.sh` printed `gate exit=0` with 1422 tests in 114 suites, and `names.sh` printed `missing: 0` against 1547 baseline names |
| 004-cli-speaker-assignment | None, last phase | The whole gate passes with no baseline name missing, `fork.sh build` ends with its `ok` line, `scratch/p4.patch` rebuilds the tree with 0 differing files, and the operator gives the commit go-ahead | Gate, names, build and rebuild met on 2026-12-09 (`004-cli-speaker-assignment/implementation-summary.md`). The commit go-ahead is the operator's and has not been given |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS

- Q1. Upstream route. Answered 2026-12-08: "we have to assume we can do it better, take inspiration but we have unique implementation". The fork's own design, upstream as inspiration only. See `decision-record.md` ADR-001
- Q2. Should a confirmed name reach recaps, exports, the CLI and summaries? Answered 2026-12-08: "Everywhere, at read time". The saved transcript keeps `Speaker N` and a read-time layer resolves names. See ADR-002
- Q3. Consent and retention of stored voiceprints. Answered 2026-12-08: "Auto and live on". Voice memory is on by default, a meeting's samples go with the meeting, and there is no other retention limit. See ADR-004
- Q4. Automatic naming default. Answered 2026-12-08: "Auto and live on". Automatic naming is on above the automatic floor, and suggests first below it. See ADR-004
- Q5. Live names default. Answered 2026-12-08: "Auto and live on". Live names are on by default, with a measurement task for their cost. See ADR-004 and ADR-005
- Q6. Should the first summary at meeting stop wait for capture and matching, so it carries names? Answered 2026-12-08: yes. The stop summary runs after capture and matching and reads applied names. The import summary reads a read-only matcher preview. Built in round 3. See ADR-002
- Q7. Should meeting chat prompts also use the name layer? Answered 2026-12-08: "Yes, chat uses names". Chat reads excerpts through the layer at request time. Built in round 3. See ADR-002
- Q8. What happens to names when a sample is deleted or a voice forgotten? Answered 2026-12-08: "Rerun and remove". The matcher reruns on that person's automatic names, and confirmed or locked names stay. Built in round 3. See ADR-003
- Q9. What happens to names when a meeting is re-transcribed? Answered 2026-12-08: "Capture prints, re-match". Built in round 3. See ADR-007
- Q10. What does one failed live embedding do? Answered 2026-12-08: "Skip that chunk only". Three in a row stop live names for the meeting. Built in round 3. See ADR-005
- Q11. What happens to the window appearance suite that crashed headless? Answered 2026-12-08: the crash is fixed in test code only and the suite joined the gate. Built in round 3
- Q12. Forget wording. Confirmed or locked names now survive forget voice and forget all. Does that match what the operator means by forget? Answered 2026-12-08: "Keep confirmed names". See ADR-003
- Q13. Does the operator confirm the exact re-transcription rule in ADR-007? Answered 2026-12-08: "Confirm, and show dropped names". Built in round 4. See ADR-007
- Q14. With voice memory off, a re-transcription removes the meeting's prints. Is that wanted? Answered 2026-12-08: "Keep removing prints". See ADR-007
- Q15. Review finding P1-3: a re-transcription gives prints new row ids, so an older merge undo misses that meeting. Fix or accept? Answered 2026-12-08: "Both next round". Built in round 4. See ADR-007
- Q16. Review finding P1-6: the stop stores names before the save, so a failed save of a resumed meeting can show them on the restored transcript. Fix or accept? Answered 2026-12-08: "Both next round". Built in round 4. See ADR-008
- Q17. Do you confirm ADR-008? Speaker rows are written only after the save, and the stop step names in memory. Answered 2026-12-08: "Confirm". See ADR-008
- Q18. On a successful resume, a new session's `Speaker 2` renames the earlier session's unlocked `Speaker 2`. Should that become its own item? Answered 2026-12-08: "Own item next round"
- Q19. After a merge, a dropped-name entry moves to the merged person. Should a merge undo move it back? Default: no. Answered 2026-12-08: "Move it back", next round
- Q20. Should forgetting a person's voices, or all voices, also clear their dropped-name entries? Default: keep. Answered 2026-12-08: "Keep them"
- Q21. After a re-transcription, a merge undo keeps the target's copied rejections on their new labels. Should they follow the voice back? Default: keep, the safe side. Answered 2026-12-08: "Keep the safe side"
- Q22. The dropped-name label picker offers every numbered label, named ones included. Should it offer unnamed labels only? Answered 2026-12-08: "Unnamed labels only", next round
- Q23. A merge hides a dropped-name entry when the target is already named in that meeting. Should it delete the entry instead? Answered 2026-12-08: "Keep it hidden"
- Q24. Should the other citation surfaces also show names? These are the source list previews, the "Referenced passage" banner and the Sources section of a chat export. Answered 2026-12-08: "Names there too", next round
- Q25. The history SQL tool also names notes lines that start with a speaker label. Is that acceptable? Answered 2026-12-08: "Fine"
- Q26. A capture can still overwrite a confirmed teaching sample on an unlocked label. Should the capture skip a label whose print is confirmed? Answered 2026-12-08: "Skip confirmed", next round
- Q27. The speaker picker render test still fails about once in ten whole gates. Fix it next round? Answered 2026-12-08: "Retry plus saved pictures". The round 3 fix did not hold and no probe reproduced the failure. Fixed in 287b412
- Q28. Confirm the resume rule (ADR-009), also with voice memory off, where the same person shows as a new number after a resume. Decided 2026-12-08 by the orchestrator under the operator's overnight instruction to take the recommended option: "Confirm". A wrong name on another voice is worse than one person under two numbers
- Q29. Capture now neither stores nor names a label with a confirmed sample. Should it still name the label and only keep the sample? Decided 2026-12-08 by the orchestrator under the operator's overnight instruction to take the recommended option: "Keep as built". A confirmed sample already carries its confirmed name
- Q30. Confirm the merge undo rule for a dismissed entry in item B. Decided 2026-12-08 by the orchestrator under the operator's overnight instruction to take the recommended option: "Confirm"
- Q31. Should an already open sources list refresh after a rename? Decided 2026-12-08 by the orchestrator under the operator's overnight instruction to take the recommended option: "Refresh", built in round 6
- Q32. Commit the five commits that make up round 5? Decided 2026-12-08 by the orchestrator under the operator's overnight instruction to take the recommended option: "Commit", landed as 0c12f1c to ff5c4ac and pushed
- Q33. Round 7 decisions, taken as recommended by the round 7 build session under the operator's overnight instruction and accepted by the orchestrator on 2026-12-09: a confirmation made after a merge wins over that merge's undo. A failed rename rolls a sample delete or a forget back and the page says it failed. An address-only contact shows as `Speaker N` wherever transcript text is built, live names included, while the review sheet and the People page keep the address. A re-transcription with no usable new label clears names, lists confirmed people and keeps samples. The People sidebar symbol is `person.text.rectangle`. Six test files with a review label in their names were renamed
- Q34. Commit the two commits that make up round 7? Decided 2026-12-09 by the orchestrator under the operator's overnight instruction to take the recommended option: "Commit", after a rebuild from 2076112 with 0 differing files, a gate of 1335 tests in 105 suites with every round 6 name present and 55 new, and `violations=0`. Landed as b77e217 and 99ef90b and pushed
- Q35. Merge the speaker branch into `main` once phase 026 is in? Decided 2026-12-09 by the orchestrator under the operator's overnight instruction to take the recommended option: "Merge". Landed as 0dd826c and pushed. Conflicts in `features.tsv` and the fork README took both sides (19 features, 13 markers). The merged tree passed the gate with 1335 tests in 105 suites and every name of both sides, `fork.sh build` printed its `ok` line with `fork markers` and `Shortcuts metadata`, and 97 catalog anchors that the speaker changes moved were set to their new lines. The two speaker features still lack catalog entries and playbook scenarios, which a follow-up run writes
- Q36. Which catalog folders hold the new entries? Decided 2026-12-09, taken as recommended under the operator's overnight instruction: the existing `meeting-recording` and `meetings-library` folders, with no new category. The new ids are MUE-230 to MUE-241.
- Q37. Existing catalog entries now left out or contradicted what the two features do. Edit them too? Decided 2026-12-09, taken as recommended under the operator's overnight instruction: yes. 22 entries gained the behavior, 15 of them re-marked from upstream to fork-changed, and the sidebar scenario gained its People row.
- Q38. Two scenarios could change real data. Decided 2026-12-09, taken as recommended under the operator's overnight instruction: the forget scenario never confirms Forget all voices, and the older meetings review starts only when fixture meetings are the only candidates.
- Q39. How are the counts of the earlier catalog and playbook phases updated in the fork README? Decided 2026-12-09, taken as recommended under the operator's overnight instruction: the rows keep what each phase proved and add today's count.
- Q40. Commit the 51 catalog and playbook files of the speaker catalog run? Decided 2026-12-09 by the orchestrator under the operator's overnight instruction to take the recommended option: "Commit", after the catalog checker with `--features` printed `entries=241 anchors=599 violations=0`, the playbook checker `scenarios=241 entries=241 violations=0`, the convention check `violations=0`, no Swift or script change, and the added text held no name, address or domain of the operator. Landed as 54dd684 and pushed
- Q41. Run a fix pass for the round 8 review? The review-only round 8 of 2026-12-09 read b77e217 and 99ef90b on two routes and found 0 new P0, 1 new P1 that holds by reading (the two `.onReceive` handlers of `meeting-detail-view.swift` write view state from a notification posted off the main actor; fix with `.receive(on: DispatchQueue.main)` and a hosted test that posts from a detached task) and new P2s: merge-journal keys not pruned on clear, reject, retract and batch delete; a stop after `play()` audible until the main actor resumes; `forgetAllVoices` clearing state after a failed write; People page states after a failed read; tests that cannot fail. Report: `report-015-round8-review.md` in the orchestrating session's scratchpad. Decided 2026-12-09 by the orchestrator under the operator's overnight instruction: the fix pass is recommended and deferred to the next run, because it could not be built, gated and verified before the night window closed at 07:00. Nothing was changed
- Q42. Should a contact with only a phone number show as `Speaker N`, as an address-only contact does since round 7? Answered 2026-12-09: "Speaker N (Recommended)". One shared test for an identifier that is not a name, used by the name layer and live naming; the review sheet and People page keep the number
- Q43. Run the round 8 fix pass now? Answered 2026-12-09: "Start it now (Recommended)". The P1 and the P2s of the round 8 review, each with a test that fails first, then the gate, the build and a review, stopping before the commit
- Q44. Closing the older meetings review sheet after a finished pass removes the only Undo button for that review. Intended? Answered 2026-12-09: "Keep Undo reachable (Recommended)". The last review stays undoable after the sheet closes, built in the round 8 fix pass
- Q45. Where does the undo of the last older meetings review live once the sheet closes? Taken as recommended in the round 8 fix pass (operator's answer to Q44 left the design open): the People page, under "Review older meetings", as the row "Undo last review". The report and decisions of the newest finished review are kept in memory per database, so a quit ends the undo and a newer finished review replaces the entry. Recorded as ADR-010
- Q46. Which round 8 findings stay unchanged? Taken as recommended in the round 8 fix pass: the participants handler keeps reloading on every meeting's change (a person's name is one shared row, so a rename in another meeting must reach this one), the dead `displayedExcerpt` and its five tests stay so no test name is retired, the re-transcription save order and the no-usable-print `keepRows` case stay (outside the reviewed range, round 3 chose the order on purpose), and the CI shard script still does not list the fork's suites (the fork's gate is `scripts/fork.sh`)
- Q47. The P1 of the round 8 review did not reproduce. Taken as recommended: a hosted test posts the notification from a detached task and the probe in both handlers reported the main thread on the unfixed code, so SwiftUI already delivers `onReceive` on the main thread. The `.receive(on: DispatchQueue.main)` hop stays, with the hosted tests and a control test that proves the post itself is off the main thread
- Q48. Commit the round 8 fix pass after a gate that failed under load? Answered 2026-12-09: "Quiet gate first (Recommended)". The verifying session rebuilt the 8 patches on 54dd684 with 0 differing files, the checkers printed `violations=0`, tool tests 318 OK, the build printed its `ok` line and all 1494 baseline names were present. Its first gate failed one test (the sources list refresh timeout, at its first wait, load average 10 to 14). Skilled Transcriber was idle at 0.0% CPU, so it was quit, the gate passed with 1388 tests in 110 suites in 31.6 s, and Skilled Transcriber was reopened. The 8 commits landed as 537a404 to ff66b23 and were pushed to `origin/main`
- Q49. Round 9 request, 2026-12-09: "set dedicated opus high on live people recognition, assigning and management page. He can use deepseek flash max agents as need and run review, test, remedia, research, improve loop on it that allows convergence when perfected". Built as a review, triage, research, remediate and test loop over the three surfaces, which stops after two clean iterations in a row or after iteration 6. Evidence lives in `scratch/round9/`
- Q50. How does the People page follow a name change made elsewhere? Taken as recommended in round 9: only while the page's view task runs, through one loop that folds a burst of changes into one re-read, and an awaited read keeps its result unless a newer read already landed. The first version listened from the model's `init`, and the whole gate then failed 32 expectations, because every model in the test process re-read on every other test's change
- Q51. The G5 `vibe` lineage of iteration 2 wrote its iteration row after its stop row, and the review runner marked it untrusted. Use its findings? Taken as recommended in round 9: its findings registry was still triaged like every other, since each finding is rechecked against the code before it counts
- Q52. Iterations 5 and 6 reviewed the same tree, because iteration 5 held nothing to fix. Do they count as two clean iterations? Taken as recommended in round 9: yes. Each was a new, independent review on both routes, and the convergence rule asks for two clean iterations, not two different trees
- Q53. Reviewers raised H16, D8, D9 and D11 as P1. Taken as recommended in round 9: each is held as P2. H16 needs a new suggestion to land between the read that drew the chip and the press, and the next read shows the applied name (it was fixed anyway). D8 goes wrong only after the Mac's time zone changed between the meeting and the review, and writes suggestions only. D9 needs a crash in the middle of a review and leaves suggestions the operator can still accept or reject, with no name written. D11 needs a merge, a sample delete and a later undo, each an operator action
- Q54. Which held findings wait? Taken as recommended in round 9: D1 to D11 in `scratch/round9/convergence.md`, each needing more than a small fix (a schema field, a persisted batch record, a design or copy decision, or a fixture larger than the fix)
- Q55. The catalog anchor fix moved line anchors in catalog entries outside speaker identification, because their anchors point into source files this round changed. Taken as recommended in round 9: keep those anchor-only edits in the catalog commit, since the catalog checker fails without them
- Q56. Round 9 changed two steps of the `/deep:review` workflow. Taken as recommended: the per-group synthesis report was replaced by the triage leg, which rechecks every finding against the code, and the lineages ran with the runner's default sandbox so they could keep their own state, with the code under review in a read-only snapshot and `git status` checked after each wave
- Q57. How are the round 9 changes proposed for commit? Taken as recommended in round 9: two commits, the app fixes with their tests and the new suite in `scripts/fork.sh`, then the catalog entries with the history line, since one new test file covers most of the fixes and cannot be split without breaking the build of an earlier commit. The history line was written before the checkpoints so the patches rebuild the final tree
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Phase children**: See sub-folders `[0-9][0-9][0-9]-*/` for per-phase spec.md, plan.md, tasks.md
- **Cross-phase decisions**: See `decision-record.md`
- **Graph Metadata**: See `graph-metadata.json` for `derived.last_active_child_id` pointer
