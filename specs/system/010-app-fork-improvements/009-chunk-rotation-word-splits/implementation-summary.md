---
title: "Implementation Summary"
description: "A forced chunk cut at the 5 second maximum waits for the next end of speech when speech is active and is forced at most 3 seconds later, while silence cuts at once. Patch 0011 was saved, tested and staged, then retired with the patch workflow by 014-fork-model-switch, the feature lives in app/fork/features.tsv:12. Closed on 2026-12-18 in the recC lane with manual checks in the running app deferred to the operator."
trigger_phrases:
  - "chunk rotation word splits implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/009-chunk-rotation-word-splits"
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "Operator runs the installed app check and proves the original push"
    packet_purpose: "Purpose: A forced chunk cut waits for the next end of speech, within a hard limit, so a word is transcribed whole."
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/spec.md"
      - "specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/plan.md"
      - "specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/tasks.md"
      - "specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/acceptance-criteria.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-009-chunk-rotation-word-splits"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "5562E1EE-0AAE-4166-9D8B-0EF03B7B9AD5"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions"
      savedAt: "2026-12-05T11:31:28Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 95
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
| **Spec Folder** | 009-chunk-rotation-word-splits |
| **Status** | Closed on 2026-12-18 in the recC lane. Manual checks in the running app deferred to the operator |
| **Completed** | 2026-12-18, closed in the recC lane. Implemented 2026-12-06, manual check in the running app deferred to the operator |
| **Level** | 2 |

### Closure in the recC lane (2026-12-18)

Code, tests and feature records are at HEAD: `hardLimitExtension` is 3.0 seconds at `app/native/sources/native-app/streaming-vad-controller.swift:136,147`, the deferral during speech at `:237-243`, the forced second fire and timer reset at `:237-241,254-260`, the silence cut at `:237-241`, the flag resets at `:164-165,192-193,220` and the cut at speech end at `:319-323`. The suite at `app/native/tests/transcriber-tests/streaming-vad-controller-tests.swift` holds 11 `@Test` cases including the five existing tests and the six later tests (`:162,195,234,271,319,359,405,451,482,531,580`), and is listed at `scripts/fork.sh:119`. The feature record is `app/fork/features.tsv:12`, `app/fork/markers.json:9` and `app/fork/README.md:60`. The saved patch `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` was retired on purpose by `014-fork-model-switch` (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`), the rest of the repin tooling by `076-retire-upstream-repin`, and the paths moved by 015, 074 and 078. The parent phase map records Done, 8888d38, ac95720 (`specs/system/010-app-fork-improvements/spec.md:238`).

Operator items left unticked:

1. Record a meeting of five minutes or more with long stretches of continuous speech in the installed app, confirm no word is split by a space at a chunk boundary in the transcript, and record it in the git-ignored `scratch/user-check.txt` (T020, SC-002, CHK-023, goal criterion 6). The playbook proxy is MUE-052 (`app/manual-testing-playbook/meeting-recording/forced-chunk-rotation.md`), a roughly seven second reading.
2. Record the install point C undo line in the git-ignored `scratch/install-C.txt` (T019), phase 010 recorded install point C reached under the operator's answer Q101, "Install now".
3. Prove the push of the original phase commit from the operator's public remote and finish the T023 commit-and-push go-ahead (the code is in the fresh public history and this lane does not push).
4. Optionally re-run the build and both gate runs at current HEAD.
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Patch `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` is saved and applied to the tree. A forced chunk cut at the 5 second maximum now waits for the next end of speech when speech is active, and is forced at most 3 seconds later. In silence it still cuts at once. A stop, a start or `notifyRotation` clears a waiting cut.

### Phase 9: chunk-rotation-word-splits

A word is no longer cut in half at a chunk boundary when speech ends within 3 seconds of the maximum. The live transcript can lag up to 3 seconds more than before.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `transcriber-app/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift` | Modified | Speech tracking, the deferred cut and the hard limit |
| `transcriber-app/native/TranscriberNative/Tests/TranscriberTests/StreamingVadControllerTests.swift` | Modified | Six new tests and a scripted event helper |
| `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` | Created | The saved patch, 2 files |
| `transcriber-app/fork/markers.json` | Modified | Build marker `waiting for speech end` |
| `transcriber-app/fork/README.md` | Modified | Patch row, patch count, marker count |
| `scripts/fork.sh` | Modified | `StreamingVadControllerTests` in the test filter list |
| `references/history-and-open-items.md` | Modified | Timeline line |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The source change went to cli-pi on `deepseek-v4.1-flash-1017` at max and the tests to cli-mistral-vibe on `deepseek-flash`, each in the authoring clone, with the main session running every gate. The first test failed on the unpatched code with a count of 2 against 0, so the inferred cause held. The short deep review ran in packet 013 as part 03 and its fixes went into the patch through `resave_patch`.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Fix the cut in the VAD controller and leave the three join helpers alone | The join cannot know whether two tokens were one word. The cut can wait for a pause, and its file is outside the upstream speaker stack |
| Add a build marker | The patch adds one stderr literal of 22 bytes that only it holds, so the build proves the patch landed |
| Review fixes went into patch 0011 | The patch is not committed yet, so no extra patch is needed |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `gate 'StreamingVadControllerTests'` | `Test run with 11 tests in 1 suite passed`, `gate exit=0` |
| Whole test list | `Test run with 610 tests in 27 suites passed`, baseline 599 in 26 |
| `bash scripts/fork.sh build` | `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers` |
| Patches 0001 to 0010 | `git diff --quiet` clean for each |
| Mutants | Six scratch mutants each failed one test and were restored |
| Deep review | Part 03: 0 P0, 2 P1 and 15 P2 after merge. Both P1 findings fixed, 4 P2 findings fixed, 9 are notes |
| Load fix, 2026-12-06 | The whole gate failed on the upstream test `serializes streaming VAD processing to a single in-flight chunk` (`await probe.processedCount == 10`). The pre-0011 tree failed it too: 4 of 60 whole-gate runs at load 18 (0 of 20 at load 12), all in that test. The 0011 tree failed 3 of 60 at load 18, all in the 0011 test `a pending rotation does not survive stop and start`, and 1 of 20 at load 12 in the upstream test. So 0011 did not make the upstream test worse. Its 2 second deadline is the cause. The deadline of that one test is now 20 seconds and the loop still exits at 10. The five 0011 timer tests that raced a 0.2 second timer now use 1.0 second timers and wider waits, with an early exit where the wait ends on a count. Patch 0011 was written again and 0012 came out byte-identical. 30 of 30 whole-gate runs passed at load 18 and the unloaded gate printed `Test run with 697 tests in 30 suites passed` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Lost speech end** If the VAD never reports an end of speech, every cut waits the full hard limit, so chunks are 8 seconds. The result stays bounded.
2. **Shipped values** The 5 second maximum and 3 second extension are not asserted by a test, because the convenience initializer needs a real VAD manager.
3. **Timer tests** The new timer tests use 1.0 second timers and waits of 1.5 seconds or more, after 0.2 second timers failed on a loaded Mac. Their suite takes about 15 seconds instead of 7. Under load a test that asserts that nothing happened by a wall-clock time can still pass for the wrong reason, but it can no longer fail for it.
4. **Operator items** Install point C after phase 010, the five minute user check in the installed app and the original push are operator items left unticked in `scratch/install-C.txt` and `scratch/user-check.txt`.
<!-- /ANCHOR:limitations -->

---
