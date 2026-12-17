---
title: "Implementation Summary"
description: "Phase 2 shows the stored speaker names. A read-time name layer reaches the meeting view, exports, the CLI and regenerated summaries, and the operator can name, accept, reject, review older meetings and manage voices on a People page. It is landed in the build worktree, the whole gate and the build pass, and the visual check is the operator's."
trigger_phrases:
  - "people page and assignment implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/002-people-page-and-assignment"
    last_updated_at: "2026-12-09T13:07:29Z"
    last_updated_by: "generate-context"
    recent_action: "Round 9 loop converged at iteration 6; 17 findings fixed, gate 1406/111 passed"
    next_safe_action: "Run the round 9 final checks listed in the handoff note"
    packet_purpose: "Purpose: The operator names a speaker once, sees that name on every surface that reads the transcript, and keeps every voice sample and every speaker switch under control on one page."
    blockers: []
    key_files:
      - "scratch/round9/iteration-1.md"
      - "scratch/round9/scope.md"
      - "scratch/state.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-002-people-page-and-assignment"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "4f3cb37d-6792-43db-9db8-c4088f251047"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Muesli Meeting Transcriptions"
      savedAt: "2026-12-09T13:07:29Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 85
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 3 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 002-people-page-and-assignment |
| **Completed** | Built and landed 2026-12-08. Rounds up to 4 are committed and pushed up to 287b412. Round 5 built the same day, not committed. Round 6 is committed up to 2076112. Rounds 7 and 8 are committed and pushed up to ff66b23. Round 9 is built 2026-12-09, not committed. Closure waits on the operator's UI checks |
| **Level** | 3 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Stored speaker names now show wherever the transcript is read. One read-time layer swaps an exact `Speaker N` or `Local speaker N` prefix for the applied name. The saved transcript keeps its labels. The operator can name a speaker, accept or reject a suggestion, review older meetings in one undoable batch and manage people, samples and the three speaker switches on a People page. Nothing is committed, pushed or merged. The code sits in the build worktree only.

### Phase 2: people-page-and-assignment

Thirteen landed diffs in three waves.

- **2A name layer.** The pure layer that resolves exact label prefixes.
- **2B assignment.** Assign, accept, reject and the automatic rerun, with locks and remembered rejections.
- **2C alignment.** Maps a re-diarized speaker to a label by a clear overlap majority, else nothing.
- **2D sample player.** The stored sample range clamped to the kept recording.
- **2E calibration.** Replays the thresholds over confirmed samples and reports counts only.
- **2F accessors and summary input.** Controller accessors and the helper that resolves names for the three regenerate summary calls.
- **2F second pass.** The names on the automatic export call.
- **2G People page.** The `people` tab, the page with its header switches and calibration readout, and the person detail.
- **2H meeting view.** The label drawn through the layer, the person picker, the label menu and the chip row.
- **2I backfill.** The review pass over kept recordings with one undo per batch.
- **2J export.** Names in Markdown and PDF export and the automatic export.
- **2K CLI.** Names in `rawTranscript` for `meetings get` and `meetings update-notes`.
- **2M surfaces.** One suite that checks a name, a rename and an undo reach every surface and no voice data does.

The run also landed phase 1 fix-up 1G, the import capture with route `mixed`, and a follow-up to `window-appearance-tests.swift`. `TEST_FILTERS` gained 12 suites. The feature row `people-page 0018`, its marker and README rows for speaker-identification and people-page were added.

### Files Changed

The `land-2*.diff` files in `scratch/` plus the registry and the test follow-up. The parent `scratch/checkpoints/phase-2.files` lists 57 files cumulative from `e5ec3d2`, phase 1 included.

| File | Action | Purpose |
|------|--------|---------|
| `muesli-app/native/muesli-native/sources/muesli-core/speaker-name-layer.swift` | Created | 2A name layer |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-name-layer-tests.swift` | Created | 2A tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/speaker-assignment-service.swift` | Created | 2B assignment service |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-assignment-service-tests.swift` | Created | 2B tests |
| `muesli-app/native/muesli-native/sources/muesli-core/speaker-backfill-alignment.swift` | Created | 2C alignment |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-backfill-alignment-tests.swift` | Created | 2C tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/speaker-sample-player.swift` | Created | 2D sample player |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-sample-player-tests.swift` | Created | 2D tests |
| `muesli-app/native/muesli-native/sources/muesli-core/speaker-threshold-calibration.swift` | Created | 2E calibration |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-threshold-calibration-tests.swift` | Created | 2E tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/speaker-name-summary-input.swift` | Created | 2F summary input helper |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-name-summary-input-tests.swift` | Created | 2F tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Modified | 2F accessors and summary calls, +44 -3. 2F second pass, one line |
| `muesli-app/native/muesli-native/sources/muesli-native-app/people-view-model.swift` | Created | 2G view model |
| `muesli-app/native/muesli-native/sources/muesli-native-app/people-view.swift` | Created | 2G People page |
| `muesli-app/native/muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Created | 2G person detail |
| `muesli-app/native/muesli-native/tests/muesli-tests/people-view-model-tests.swift` | Created | 2G view model tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/people-sidebar-order-tests.swift` | Created | 2G sidebar order tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/app-state.swift` | Modified | 2G `people` tab, +1 |
| `muesli-app/native/muesli-native/sources/muesli-native-app/sidebar-order.swift` | Modified | 2G default order, +3 -1 |
| `muesli-app/native/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Modified | 2G routes to the page, +2 |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-speaker-assignment-view.swift` | Created | 2H person picker |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Modified | 2H label, menu, chips and names on export and copy, +34 -9 |
| `muesli-app/native/muesli-native/sources/muesli-native-app/speaker-backfill-service.swift` | Created | 2I backfill service |
| `muesli-app/native/muesli-native/sources/muesli-native-app/speaker-backfill-review-view.swift` | Created | 2I review view |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-backfill-service-tests.swift` | Created | 2I tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-exporter.swift` | Modified | 2J names in export |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-markdown-auto-exporter.swift` | Modified | 2J names in the automatic export |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-name-export-tests.swift` | Created | 2J tests |
| `muesli-app/native/muesli-native/sources/muesli-cli/muesli-cli.swift` | Modified | 2K names in the CLI payload, +6 -4 |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-name-cli-tests.swift` | Created | 2K tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-name-surface-tests.swift` | Created | 2M cross-surface tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/window-appearance-tests.swift` | Modified | Expects `.people` after the saved order, suffix 3 |
| `scripts/fork.sh` | Modified | 12 suites added to `TEST_FILTERS` |
| `muesli-app/fork/README.md` | Modified | Rows for speaker-identification and people-page |
| `muesli-app/fork/features.tsv` | Modified | Feature `people-page 0018` |
| `muesli-app/fork/markers.json` | Modified | Feature marker |

### Round 3

Round 3 built the operator's answers of 2026-12-08. The first summary at stop now waits for capture and matching (`speaker-stop-naming.swift`), and the import summary reads a matcher preview that writes nothing. Sample delete, forget voice and forget all rerun the matcher on that person's automatic names and keep confirmed or locked names. Forget all keeps the merge journal rows of the names it keeps. Meeting chat reads excerpts through the name layer per request (`speaker-name-chat-input.swift`). `muesli-cli transcribe --summarize` passes its summary input through the same seam. A late Cancel in the backfill review now undoes that run. The headless crash of `WindowAppearanceTests` is fixed in test code only, and it joined the gate with a new suite "Speaker view rendering". The source is `../scratch/round3/evidence.md`. Round 3 is committed locally as bd96de4, cd44b05 and b974ffe.

### Round 4

Round 4 built the operator's answers of 2026-12-08 to Q017, Q018, Q021 and Q022. The source is `../scratch/round4/evidence.md`. Committed as a9f36f8, ad77ec8, 39d3612 and d7b5b60, with the render test fix 287b412, and pushed. Each commit has a checkpoint patch in `../scratch/checkpoints/`.

- **Dropped confirmed names are shown.** A re-transcription records each confirmed person it drops in a new local table, `meeting_speaker_dropped_names`. The meeting view lists them under "Not matched after re-transcription", with reassign to a label and dismiss (`meeting-dropped-speaker-names-view.swift`). Commit 2.
- **Merge undo covers a re-transcribed meeting.** The re-transcription replace rewrites the meeting's merge journal keys in the same transaction. A key follows its person to the new label only at or above the suggest floor. Review finding P1-3 of round 3. Commit 2.
- **Names in citation popovers and the history SQL tool.** Both read names at read time (`speaker-name-citation-text.swift`, `speaker-name-history-sql.swift`). A citation shows names only while its excerpt is still in the current transcript. Commit 3.
- **Backfill Start waits for the undo.** Start stays off after Cancel until the cancelled run's undo ends, also in a reopened review. Commit 4.
- **A failed save leaves the speaker rows as they were.** The stop step names in memory and writes nothing. The save stores the prints once, after the meeting is saved (parent ADR-008). Review finding P1-6 of round 3. Commit 1.

The round 4 review gave 0 P0, 2 P1 and 8 P2. P1-1, P1-2, P2-1, P2-4, P2-5, P2-7 and P2-8 were fixed with a red-first test each. Routes: 38 one-file briefs, 12 on `go` and 26 on `vibe`, no 429 and no retries. Five orchestrator fix-ups are listed in the evidence.

### Round 5

Round 5 built the operator's answers of 2026-12-08 to Q025, Q026, Q029, Q031 and Q033. The source is `../scratch/round5/evidence.md`. Nothing is committed. Five commits are proposed, item E then A, B, C and D, with a checkpoint patch each in `../scratch/checkpoints/`.

- **Capture skips confirmed samples.** `confirmedLabels` in `speaker-identity-capture.swift` makes `proposal()` skip any label with a confirmed print, so capture and stop neither store a print nor propose a name for it. `speaker-backfill-service.swift` skips the same labels. Re-transcription keeps its own rule (ADR-007). Suite "Speaker capture keeps confirmed samples", 3 tests. One round 4 test is retired and replaced. Commit 1.
- **A resumed session keeps an earlier label only for the same voice.** A new file `speaker-resume-labels.swift` runs inside `mergedResumeResult` before the two transcripts are joined. An earlier label is taken only when the print matches that label's stored print at the automatic floor with the margin, both prints at least the suggest minimum of speech, and one earlier label per new label, closest voice first. Every other colliding label takes the next number no earlier session uses. With voice memory off every colliding label is renumbered. A prefix the earlier meeting never numbered is left alone. The prints follow the renumbered lines through `relabels` in `SpeakerRoutePrints`. Suite "Speaker resume labels", 4 tests. Commit 2.
- **A merge undo moves a dropped name back.** `speaker-identity-store.swift` gains a local table `meeting_people_merge_dropped_names`, written by the merge and consumed by the undo in the same transaction. Where the target had no entry of its own, the moved entry returns only while it still exists, so a dismissed or confirmed one stays gone. Where the target had its own entry, the source gets its entry back whatever happened to the target's, which fixes round 5 review finding P2. Six speaker tables now, and `database-schema.md` is updated. Suite "Speaker merge undo of dropped names", 5 tests. Commit 3.
- **Only unnamed labels are offered.** In `meeting-dropped-speaker-names-view.swift` a label with an applied name is not offered, since a suggestion is not a name. The menu also drops names applied while the list is open, and reassign re-reads before it writes. A menu with no label is disabled. Suite "Speaker dropped name label options", 3 tests. Commit 4.
- **Names reach the other citation surfaces.** `speaker-name-citation-text.swift` gains `shownExcerpts`, one read per meeting, and `excerpt(for:currentTranscript:names:)`, under the same rule as the popover. The source list previews, the "Referenced passage" banner and a chat export's Sources show names. The lookup still uses the stored excerpt. Suite "Speaker names on citation surfaces", 7 tests. Commit 5.

The round 5 review gave 1 P1 and 3 P2. The P1 was rejected, one P2 was fixed with a test, and two P2 are left open as limitations.

### Round 6

Round 6 built the operator's overnight decisions of 2026-12-08 to 2026-12-09 on base ff5c4ac of branch `worktrees/001-speaker-identification`. The source is `../scratch/round6/evidence.md`. Nothing is committed, staged, pushed or installed.

- **An open sources list refreshes its names.** The list updates while it stays open. A new notification `SpeakerNameChanges` is posted by the speaker store writes and by the people merge and undo (`speaker-identity-store.swift`, `dictation-store.swift`). `SpeakerNameCitationText.followShownExcerpts` reads again on it and on a participants change (`speaker-name-citation-text.swift`, `meeting-chat-citation-view.swift`). Suite "Speaker sources list refresh", 3 tests.
- **A resumed stop sends exactly one summary request.** The request comes from the resume join, after the labels are set apart. `MeetingSession.summaryLeftToCaller` in `meeting-session.swift` is set by `MuesliController.attachStopSummaryHooks` in `muesli-controller.swift`. A resume with no new speech sends none. Suite "Speaker resume stop summary", 3 tests.
- **The controller call that applies the resume rule is tested.** `mergedResumeResult` and `pendingResumePriorTranscript` are internal. With the rule call removed in a copy, the test fails and the earlier label takes the later words.
- **The history SQL tool reads all applied names in one query.** The query runs from the attached source (`speaker-name-history-sql.swift`, `chat-history-sql.swift`). With 200 synthetic meetings, the median of 7 runs was 90.959 ms before and 25.105 ms after. Suite "Speaker names in history SQL over many meetings", 1 test.
- **The chat export reads names off the main thread.** The text is the same (`meeting-chat-exporter.swift`). Suite "Speaker names in chat export off the main thread", 2 tests.

The whole branch review of `e5ec3d2..ff5c4ac` read 13 file groups, each on `go` and on `vibe`, 26 answers. It gave 0 P0. The code fixes each have a test that fails first, 11 tests in the suites "Speaker review fixes in the store" and "Speaker review fixes in the views".

- **Chip routes.** Accept and reject acted on the first route of a label. They now pass the chip's route.
- **The label menu.** "Not this person" and "Clear name" did the same. The applied row now wins. The review of this round's diff found this one.
- **A late names load.** It could show another meeting's names after a quick switch. It no longer does.
- **A failed re-transcription plan.** It deleted confirmed names silently. They are now listed as not matched.
- **The Notes pane and Copy.** Both showed `Speaker N` after a rename on a meeting without structured notes. The editor still holds the stored text.
- **The backfill review sheet.** Closing it during a run left rows that nothing could undo. It now cancels the run.
- **"Clear name".** It left the label's own print teaching, so a rerun put the name back. It now stops that print teaching.
- **Reject and capture.** Both wrote in several transactions. Each is one transaction now.
- **"Last heard".** It showed the time a print was written. It shows the meeting date.
- **The skipped line of a review.** It named only the recording.
- **Documentation.** A wrong sentence about forgetting voices in `database-schema.md` and a history comment in the auto exporter were corrected.

21 test files were strengthened where a test could not fail for what it named. Each strengthened test fails under a one-line source mutation, except the privacy marker change for the second stored vector, whose mutation did not compile.

The open decisions were taken as recommended under the operator's overnight instruction. ADR-009, the resume label rule, is confirmed, also with voice memory off.

### Round 7

Round 7 built on base 2076112 of branch `worktrees/001-speaker-identification`. The source is `../scratch/round7/evidence.md`. Nothing is committed, staged, pushed or installed. 71 files changed.

- **A confirmation wins over a merge undo.** A name confirmed after a people merge stays on the merged person when that merge is undone, and the rest of the undo applies. Tests: `SpeakerMergeConfirmUndoTests`.
- **Removal and the rerun are one transaction.** Sample removal, forget voice, forget all and the matcher rerun run in `SpeakerNameTransaction`. A failed rename rolls the removal back and the page says it failed. Tests: `SpeakerSampleRemovalAtomicTests`.
- **A resumed stop keeps the stored notes.** A resume with no new speech keeps the stored notes, also when the meeting read fails before the write. Tests: `SpeakerResumeEmptyNotesTests`.
- **Five view wiring points have a small seam and a hosted test.** The points are the sources list follower, the resume hooks at recording start, now attached in `installMeetingCapture`, the backfill sheet close, the notes pane fallback and the late names load. Tests: `SpeakerViewWiringTests` and `SpeakerDetailWiringTests`.
- **The second stored vector marker is proven by mutation.** The mutation compiles and appends the stored vector of the second speaker to the meeting notes read. The current privacy test fails on it, CLI JSON and markdown export, 3 issues. The ff5c4ac version of the same test file passes 6 of 6.
- **Sample playback left the main actor.** Main actor timings on a synthetic library of 40 people and 2000 samples with a one hour meeting, optimized code, median and maximum in ms before the move: stop naming 16/24, re-transcription prepare 16/16, apply 17/19, capture on save 12/14, WAV playback 21/215 and AAC playback 32/36. Only sample playback crossed 100 ms. The file open, the player build and the play call now run off the main actor. After: stop naming 13/18.6, prepare 12.1/12.5, apply 14.8/15.6, capture 11/11.2, WAV playback 10.5/10.6 and AAC playback 10.5/10.6. Live embedding runs on the transcription actor, not the main actor, and was not timed because it needs the model. Tests: `SpeakerPlaybackExportTests`.

The second whole-branch review of `e5ec3d2..2076112` gave 32 answers and 0 P0. Six P1 were fixed: clear and reject act on every route of a label, an address-only contact name never enters text, a re-transcription with no numbered label keeps stored samples, a dropped-name reassign cannot name a person twice, the meeting view follows renames, and "Local speaker" is reserved.

The review of this round's diff read 11 file groups on `go` and on `vibe`, 22 answers, 0 P0 and 2 P1 claims. One holds and is fixed, an address-only contact name could show as a live provisional name. One is refuted, clearing a label cannot unconfirm another person on the microphone route, because microphone labels are "Local speaker N" and system labels are "Speaker N".

P2 fixed from that review:

- **A failed backfill undo.** It kept rejections apart from the batch. Both are one transaction now.
- **A rejection made again.** A rejection made again after a confirmation or a forget now survives the merge undo.
- **A refused overwrite.** A refused overwrite of a confirmed print is not counted.
- **Transcripts with carriage returns.** Backfill reads them.
- **Voice memory off.** A re-transcription with no usable label still removes prints.
- **An opening sample.** It shows stop and can be stopped.
- **A failed forget.** It keeps the calibration summary.
- **A rename during the first names read.** It now reaches the meeting view.
- **Weak tests.** Several were strengthened.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->

### Round 8

Round 8 built on base 54dd684 of `main`. The source is `../scratch/round8/evidence.md`. Nothing is committed, staged, pushed or installed. 46 files changed and 5 new test files.

- **The suspected main-thread write did not reproduce.** SwiftUI already ran both `.onReceive` handlers of the meeting view on the main thread. The explicit hop stays, with hosted tests and a control test. Tests: `SpeakerNameChangeThreadTests`.
- **Merge-journal keys follow their rows.** Clear, reject, retract, batch delete, confirm on another route, clear of a meeting's names and delete of a meeting prune the key with the row. Tests: `SpeakerJournalPruneTests`.
- **A stopped sample falls silent at once.** The background task silences a player a stop could not reach, and a replaced play returns `superseded`. Tests: `SpeakerPlaybackExportTests`.
- **People page states stay true.** A failed forget all keeps the page, a failed calibration read says so, a person's count shows before the list loads, and a deleted sample leaves the list. Tests: `SpeakerPeopleFailedReadTests`.
- **A phone-only contact shows as `Speaker N`.** One shared test, `SpeakerNameLayer.isIdentifierNotName`, serves the name layer and live naming (ADR-002 amended, Q42). Tests: `SpeakerIdentifierNameTests`.
- **The last older meetings review stays undoable.** The People page offers "Undo last review" after the sheet closes (ADR-010, Q44, Q45). Tests: `SpeakerBackfillLastReviewTests`.
- **Weak tests strengthened** in 10 existing files, each with a mutation that now fails it.

### Round 9

Round 9 was a review and fix loop on base ff66b23 of `main` over live names, assigning and the People page (Q49). It converged at iteration 6: iterations 5 and 6 held nothing to fix. 376 findings raised, 17 held and fixed (H1 to H17), 11 deferred (D1 to D11). The source is `../scratch/round9/`. Nothing is committed, staged, pushed or installed. 9 source files, 2 test files and `scripts/fork.sh` changed, and 1 test file is new.

- **A meeting switch no longer shows the previous meeting's names.** The chips, the dropped-name list and the transcript take a names model only when it belongs to the meeting shown, so a label menu cannot write the previous meeting's names. Tests: `SpeakerDetailWiringTests`.
- **The People page follows name changes while it is shown.** A `.task` loop re-reads the people and the open person's samples, folds a burst into one read and drops a read older than one that landed (Q50).
- **The calibration card says what is happening.** It waits for its read, says when the People read failed, also after a forget whose re-read failed, and clears its failure note once a later read works.
- **Failures stay visible.** A sample whose sound cannot start says so and drops its stop control. A failed candidate reload clears the count, so Start turns off. A failed People read keeps its note when a person is picked, and Forget all voices stays enabled. A failed "Undo last review" shows its line only under that review.
- **Assigning is exact.** A repeated accept of a suggestion is done, not a failure, and an accept applies only for the person its chip showed. The "Who is this" picker waits for its first read instead of saying there are no people. A review that could use no meeting says so.
- **Two test fixes and a comment.** The journal test helper requires the end of its read, a test vector uses the model's width, and the live grouper's comment says a late voice gets no slot when every slot holds a confirmed voice.
Tests for the above, unless named: `SpeakerSurfaceStateTests` (new, 17 tests).
## How It Was Delivered

Each slice ran in its own copy and landed into the build worktree as a saved diff, `scratch/land-2A.diff` to `land-2M.diff`, with `land-2F2.diff` for the second pass. 2F, 2J and 2K were built on copies holding 2A. 2D, 2J, 2K and the 2F second pass ran on `vibe`. Both canaries answered OK and no log holds a real 429. There were no retries. Workers ran builds despite the brief, so every gate was rerun after they stopped. The window appearance follow-up is saved as `scratch/2G-window-appearance-followup.diff`. The parent checkpoint `phase-2.patch` reverses cleanly.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Option C, the fork's own design with upstream as inspiration only | The operator chose it on 2026-12-08 |
| A read-time name layer on the meeting view, exports, the CLI and summary input | The operator's answer "Everywhere, at read time" of 2026-12-08 |
| The layer splits lines with `components(separatedBy:)` | Swift treats CRLF as one character |
| `WindowAppearanceTests` stays out of `TEST_FILTERS` | The suite crashes headless on the clean base `e5ec3d2` too. Superseded in round 3: the crash is fixed in test code and the suite joined the gate |
| Confirmed or locked names survive sample delete and forget | The operator's answer "Rerun and remove" of 2026-12-08 |
| Meeting chat reads names at request time | The operator's answer "Yes, chat uses names" of 2026-12-08 |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

All result lines come from `scratch/evidence.md`.

| Check | Result |
|-------|--------|
| Baseline gate, phase 1 landed | `Test run with 981 tests in 50 suites passed`, `gate exit=0` |
| Canaries | `go` answered OK, `vibe` finished with OK |
| 2A name layer | 10 tests, `gate exit=0` |
| 2B assignment | 28 tests in 3 suites (12 new), `gate exit=0` |
| 2C alignment | 29 tests in 2 suites (11 new), `gate exit=0` |
| 2D sample player | 9 tests, `gate exit=0` |
| 2E calibration | 27 tests in 2 suites (9 new), `gate exit=0` |
| 2F accessors and summary input | 224 tests in 6 suites (6 new), `gate exit=0` |
| 2J export | 98 tests in 3 suites (5 new), `gate exit=0` |
| 2K CLI | 59 tests in 2 suites (6 new), `gate exit=0` |
| Whole gate after wave 1 | 1049 tests in 58 suites passed, `gate exit=0` |
| 2H meeting view | Build through 5 suites, 92 tests, `gate exit=0` |
| 2I backfill | 31 tests in 3 suites (8 new), `gate exit=0` |
| 2F second pass | 68 tests in 3 suites, `gate exit=0` |
| 2M surfaces, rename assertion inverted | Failed, `gate exit=1`. 5 tests passed once restored |
| 1G import capture, route `mixed` | 10 capture tests |
| Whole gate after wave 2 | 1064 tests in 60 suites passed, `gate exit=0` |
| 2G People page | 37 tests in 5 suites passed (12 new), `gate exit=0` |
| Whole gate after phase 2 | `Test run with 1076 tests in 62 suites passed`, `gate exit=0`. No baseline test name missing |
| Build | `ok .../muesli-fork-015/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers` |
| Privacy and surface run | 28 tests in 5 suites passed, `gate exit=0` |
| convention_check over the worktree `muesli-app` | `violations=0` |
| Checkpoint | `phase-2.patch` and `phase-2.files` (57 files) reverse cleanly |
| Round 3 window appearance, before at b229db1 | `SwiftUICore/Logging.swift:232: Fatal error: no current update to enqueue action to`, `gate exit=1` |
| Round 3 window appearance, after | `Test run with 33 tests in 2 suites passed`, `gate exit=0` |
| Round 3 red B, b229db1 with the tests that compile there | `Test run with 1138 tests in 68 suites failed ... with 25 issues`, 14 tests fail by assertion |
| Round 3 new suites | "Speaker stop naming" (7), "Speaker sample removal" (7), "Speaker sample removal with voice memory off" (1), "Speaker forget and merge" (1), "Speaker name chat input" (4), "Speaker view rendering" (5), three new tests in "Speaker backfill service" |
| Round 3 whole gate after review fixes | `Test run with 1203 tests in 75 suites passed`, `gate exit=0`. 1104 baseline names checked, 1 missing, the retired live naming test |
| Round 3 privacy run | `Test run with 246 tests in 30 suites passed`, `gate exit=0` |
| Round 3 convention_check over the worktree `muesli-app` | `violations=0` |
| Round 3 checkpoints | `round3-window-appearance.patch` (3 files) and `round3-main.patch` (34 files) each reverse cleanly. Both reversed give b229db1 with 0 differing files |
| Round 4 baseline, b974ffe | `Test run with 1203 tests in 75 suites passed after 23.556 seconds.` 1202 distinct names |
| Round 4 red B, b974ffe plus the six test files that compile there | `Test run with 19 tests in 6 suites failed after 0.522 seconds with 23 issues.` 13 tests fail by assertion |
| Round 4 red A, b974ffe plus every new and changed test file | 25 compile errors on the new symbols |
| Round 4 red C, before the review fixes plus the fix tests | `Test run with 31 tests in 5 suites failed after 0.742 seconds with 14 issues.` 7 tests fail by assertion |
| Round 4 fixed and neighbour suites | `Test run with 177 tests in 15 suites passed after 3.619 seconds.` |
| Round 4 whole gate, run 1 | `Test run with 1234 tests in 83 suites failed after 23.407 seconds with 1 issue.` The speaker picker render test, pixel sizes 14059 against 13994 |
| Round 4 whole gate, runs 2 to 10 | Each `Test run with 1234 tests in 83 suites passed`, gate exit=0. 1 baseline name missing, the retired "the summary input carries a name applied at stop" |
| Round 4 b974ffe control, runs 1 to 5 | Each `Test run with 1203 tests in 75 suites passed`, gate exit=0 |
| Round 4 per commit | After commit 1, 1210 tests in 76 suites passed. After commit 2, 1224 in 79. After commit 3, 1230 in 81 |
| Round 4 privacy run | `Test run with 277 tests in 38 suites passed after 8.064 seconds.` |
| Round 4 build | `ok    .../muesli-fork-015/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers`, rc=0 |
| Round 4 convention_check over the worktree `muesli-app` | `violations=0`, `comment-history=91 (advice)`, the same 91 as b974ffe |
| Round 4 checkpoints | `round4.patch` (25 files) reverses cleanly. The four commit patches applied in order on a clean b974ffe export give 0 differing files |
| Round 5 baseline, 287b412 | `Test run with 1234 tests in 83 suites passed after 25.609 seconds.` All 1393 names of the last gate present |
| Round 5 before run, 287b412 plus the new tests alone | 16 compile errors on the new symbols |
| Round 5 before run, pass-through stubs for those symbols | `Test run with 31 tests in 6 suites failed` with 40 issues. 16 tests fail by assertion, 15 new and 1 rewritten. 6 new tests pass both ways as guards |
| Round 5 review fix, before and after | "Undoing a merge returns the source's own dropped name after the target's was dismissed" failed with 1 issue, then 30 tests in 5 suites passed |
| Round 5 per commit | After commit 1, 1237 tests in 84 suites passed. After commit 2, 1241 in 85. After commit 3, 1246 in 86. After commit 4, 1249 in 87. Each `gate exit=0` |
| Round 5 whole gate, three runs on the final worktree | Each `Test run with 1256 tests in 88 suites passed`, after 24.946, 24.607 and 24.981 seconds, `gate exit=0`. 1393 names checked, 1 missing, the retired one. No "No two renders" line |
| Round 5 privacy run | `Test run with 299 tests in 43 suites passed after 9.405 seconds.` `gate exit=0` |
| Round 5 build | `ok ... signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers`, cache `~/Library/Caches/muesli-fork-015` |
| Round 5 convention_check over the worktree `muesli-app` | `violations=0`, `comment-history=91 (advice)`, the same 91 as before |
| Round 5 hygiene grep | 1935 added lines, 0 hits |
| Round 5 checkpoints | `round5.patch` (19 files) reverses cleanly. The five commit patches (5, 5, 4, 3, 7 files) applied to 287b412 rebuild the worktree with 0 differing files |
| Round 6 whole gate, three runs on the final worktree | Each `Test run with 1280 tests in 94 suites passed`, `gate exit=0`. All 1415 baseline names present. No "No two renders" line |
| Round 6 commit states in order | 1259 tests in 89 suites, 1262 in 90, 1263 in 91, 1265 in 92, 1276 in 94 and 1280 in 94, each `gate exit=0`. The patches rebuild the worktree from ff5c4ac with 0 differing files |
| Round 6 red run, ff5c4ac plus stubs for the new symbols | 5 new item tests fail by assertion (3 refresh, 1 resumed stop, 1 off main) |
| Round 6 red run, pre-fix state | The 10 review fix tests fail, and the later route test fails with 2 issues |
| Round 6 guards that pass both ways | Ordinary stop writes one summary, resumed summary once with set apart names (proven by mutation), history batch naming, export text unchanged |
| Round 6 build | `ok` line with the fork markers |
| Round 6 privacy run | `Test run with 323 tests in 49 suites passed` |
| Round 6 convention_check over the worktree `muesli-app` | `violations=0`, `comment-history=91 (advice)` |
| Round 6 hygiene grep | 2363 added lines, 0 id or spec path hits, 0 email hits |
| Round 6 checkpoints | `round6.patch` (45 files) reverses cleanly |
| Round 7 whole gate, three runs on the final worktree | Each `Test run with 1335 tests in 105 suites passed`, `gate exit=0`. All 1439 baseline names of `r6-names.txt` present, no test retired, no "No two renders" line |
| Round 7 commit states in order | 1285 tests in 95 suites, then 1335 in 105, each `gate exit=0`. The two commit patches rebuild the worktree from 2076112 with 0 differing files. `round7.patch` (71 files) reverses cleanly |
| Round 7 before run, 2076112 plus the seams | 42 of the 55 new tests fail. The 13 that pass are the 5 view wiring tests of item 4, playback result unchanged, automatic export name, live grouping setting, three alignment boundary tests, one route suggestion test and the memory-off removal test, which fails on the pre-fix state |
| Round 7 review fix tests, on the pre-fix state | The 10 tests written for the diff review fixes fail, then pass |
| Round 7 mutations | 49 distinct mutants for the strengthened tests, all caught by their target tests. One first hit the wrong occurrence of a line and was rerun on the intended one |
| Round 7 build | `ok` line with the fork markers, cache `muesli-fork-015`, not installed |
| Round 7 privacy run | `Test run with 415 tests in 68 suites passed` |
| Round 7 convention_check over the worktree `muesli-app` | `violations=0`, `comment-history=91 (advice)` |
| Round 7 hygiene grep | 5412 added lines, 0 id or spec path hits, 0 email hits |
| Round 8 whole gate on the final tree | 6 runs, each `1388 tests in 110 suites`, 0 of 1494 baseline names missing. Runs 2, 5 and 6 passed (`gate exit=0`, 27 to 86 seconds). Runs 1, 3 and 4 failed in slow runs of 76 to 130 seconds under load: the sources list refresh test (1 and 3), computer use settings, the meeting hook runner and the streaming VAD tests (3 and 4). The sources list test passes alone in 2 to 5 seconds |
| Round 8 before run, 54dd684 source plus seams | 16 of the new tests fail. The P1 tests pass there too, because the defect did not reproduce |
| Round 8 mutations | 35 mutants of the new and strengthened tests, all caught by their target tests |
| Round 8 convention_check, catalog checker with `--features`, playbook checker | `violations=0`, `entries=241 anchors=603 violations=0`, `scenarios=241 entries=241 violations=0` |
| Round 9 baseline, ff66b23 | `Test run with 1388 tests in 110 suites passed after 31.633 seconds.` 0 of 1547 baseline names missing |
| Round 9 red runs, each fix reverted with its test in place | Iteration 1: 14 tests, 11 failed at the expectation of their fix. Iteration 2: 3 of 14 failed. Iteration 3: 1 of 26 failed. Iteration 4: 2 of 17 failed. The reverts are also the mutants. A separate follow-loop mutant failed both follow tests |
| Round 9 whole gate after each iteration | 1400, 1403, 1404, 1406, 1406 and 1406 tests in 111 suites passed, `gate exit=0`, 0 of 1547 baseline names missing. The last run, on the final source, took 31.367 seconds |
| Round 9 build | `ok ... signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, exit 0, not installed |
| Round 9 privacy run, the 65 speaker suites of `TEST_FILTERS` | `Test run with 438 tests in 65 suites passed after 13.132 seconds.` `gate exit=0` |
| Round 9 convention_check, catalog checker with `--features`, playbook checker, tool tests | `violations=0`, `entries=241 anchors=603 violations=0`, `scenarios=241 entries=241 violations=0`, 318 `OK` |
| Round 9 hygiene scan | 759 added lines, 0 emails, 0 ids or spec paths, 0 hits for the operator's name or domain, 0 em dashes |
| Round 9 checkpoints | `round9.patch` (31 files) reverses cleanly. The two commit patches (13 and 18 files) applied to ff66b23 in a scratch clone give 0 of 1720 files differing |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The first summary waits for names since round 3.** A rename reaches a stored summary only when it is regenerated. Voice memory off, automatic naming off or a failing store keep `Speaker N`. Since round 4 the stop step names in memory and the save stores the rows, so P1-6 is fixed (parent ADR-008, which waits for the operator's confirmation).
2. **A re-transcription re-matches by voice since round 3.** See parent ADR-007. Since round 4 the dropped confirmed names are shown and a merge undo covers the meeting, so P1-3 is fixed.
3. **`transcribe --summarize` goes through the layer since round 3.** A fresh transcription has no meeting id, so nothing resolves there.
4. **A late Cancel in the backfill review undoes that run since round 3.**
5. **All UI is unchecked visually.** T033 is the operator's step. "Speaker view rendering" proves the views render headless, not how they look.
6. **`WindowAppearanceTests` is in the gate since round 3.**
7. **Thresholds are unmeasured.** The defaults are placeholders until calibration runs on the operator's own confirmed samples.
8. **Deviation in T024.** The mutation proof inverted the rename assertion instead of removing a layer call from one surface.
9. **T032 is partly proven.** convention_check reports 0 violations. The hygiene grep result is not recorded.

10. **Forget no longer clears confirmed names.** Forget voice and forget all keep confirmed or locked names. The operator kept that wording on 2026-12-08.
11. **Round 3 review items left open.** P2-2 and P2-4 to P2-9.
12. **Round 4 review items left open.** P2-2 (a merge undo leaves a moved dropped name on the target) and P2-3 (copied rejections stay after an undo) are operator questions. P2-6 (one database connection per meeting row in the history SQL tool) is unmeasured.
13. **The speaker picker render test is flaky.** It failed once in ten round 4 whole gates and passed in the other nine.
14. **The resumed summary projection has no test.** Its function is private and calls the summary client.
15. **Other citation surfaces keep generic labels.** The source list previews, the "Referenced passage" banner and a chat export's Sources. An operator question.
16. **The resume rule is tested with synthetic vectors only.** No test covers the one-line call inside the private `mergedResumeResult`. The operator has not confirmed the rule (ADR-009).
17. **An open sources list keeps an old name until collapsed and reopened since round 5.** The list re-reads on each expand, as the popover re-reads on each open. No names-changed signal exists.
18. **The chat export reads the database on the main thread since round 5.** Unmeasured.
19. **Round 6 closes limitations 16, 17 and 18.** A test now covers the resume rule call, `mergedResumeResult` and `pendingResumePriorTranscript` are internal, and ADR-009 is confirmed. An open sources list refreshes on a name change. The chat export reads names off the main thread.
20. **Four round 6 findings stay as designed.** A dropped name can be cleared by a suggestion (ADR-003). Live names are provisional: one live name per chunk, names are never withdrawn, and the live line key collides for equal text in one second (ADR-005). Backfill still skips a meeting that has any print. Done after a finished review keeps the suggestions.
21. **A merge undo can move a label back.** It returns a label confirmed after the merge to the source person. The operator's intent is unclear, so it is an open question.
22. **Some work still runs on a busy actor.** Stop naming, re-transcription planning, sample playback and live embedding do disk or model work there. A larger concurrency change is needed and is unmeasured. `rerunMatcher` and sample removal are not one transaction, and a later rerun repairs automatic names.
23. **Two edge cases remain.** A resume with no new speech and a failed meeting read would save empty notes. An open sources list re-reads cited transcripts on any name change, but only while it is expanded.
24. **Small findings are left as they are.** The chat prompt byte estimate counts stored labels and the margin to the cap is large. The CLI transcribe summary has an unused named branch. Skipped voice segments are not logged. The person detail shows "No voice samples" while it loads. Several render, privacy type walk and temp file test findings are left, and the picker render test is frozen by the operator.
25. **Round 7 closes the first part of limitation 23.** A resume with no new speech keeps the stored notes, also when the meeting read fails before the write.
26. **The refused round 7 finding stands.** Clearing a label cannot unconfirm another person on the microphone route, because microphone labels are "Local speaker N" and system labels are "Speaker N".
27. **Round 7 findings not changed, with reasons.** Voice memory off still removes prints at a re-transcription, which the operator confirmed in round 3. An empty live embedding is neutral and live names are never withdrawn, which the operator also confirmed. Completing a live meeting is several statements in upstream code, and so is the start time and duration that a failed meeting read at a resumed stop keeps. Forgetting a person named in very many meetings holds one write lock for all reruns, which item 2 requires, and it is not measured. Two overlapping name reloads could finish out of order, and there is no deterministic test seam. The backfill review sheet and the People page show an address-only contact by its address, because it is the only identifier there. Keeping rejections after a failed re-transcription plan errs on the safe side. Backfill offers again a meeting with no alignable label, and a cancel clears its state after a failed undo. CLI notes are not resolved. A CLI name read failure is silent. The history SQL memory use and the cancel check are open. The "Who is this" list can flash empty. The `play()` result is ignored. The CI shard script does not list the fork's suites, which holds at 2076112 too, and the fork's gate is `scripts/fork.sh`.

What is left: the operator's UI checks (T033 and T048), the hygiene grep (T032), the round 4 questions Q17 to Q27 in the parent `spec.md`, and the commit go-ahead for round 4. Round 5 waits for its commit go-ahead. Round 6 is committed up to 2076112. Round 7 waits for its commit go-ahead.
<!-- /ANCHOR:limitations -->

---
