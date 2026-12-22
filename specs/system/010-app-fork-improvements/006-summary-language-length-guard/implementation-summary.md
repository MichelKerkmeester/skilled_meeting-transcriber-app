---
title: "Implementation Summary"
description: "Two config keys steer meeting summaries: meeting_summary_output_language appends the language sentence to the template prompt and meeting_summary_max_transcript_characters caps the transcript, off by default. Patch 0008 was saved and applied, then retired with the patch workflow by 014-fork-model-switch, the feature lives in app/fork/features.tsv:9. Closed on 2026-12-18 in the recC lane with manual checks in the running app deferred to the operator."
trigger_phrases:
  - "summary language length guard implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/006-summary-language-length-guard"
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "Operator runs the installed app check and proves the original push"
    packet_purpose: "Purpose: One config key fixes the language of meeting notes and a second, off by default, caps the transcript characters sent to the summary model."
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/006-summary-language-length-guard/spec.md"
      - "specs/system/010-app-fork-improvements/006-summary-language-length-guard/plan.md"
      - "specs/system/010-app-fork-improvements/006-summary-language-length-guard/tasks.md"
      - "specs/system/010-app-fork-improvements/006-summary-language-length-guard/acceptance-criteria.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-006-summary-language-length-guard"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "5562E1EE-0AAE-4166-9D8B-0EF03B7B9AD5"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions"
      savedAt: "2026-12-05T11:31:25Z"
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
| **Spec Folder** | 006-summary-language-length-guard |
| **Status** | Closed on 2026-12-18 in the recC lane. Manual checks in the running app deferred to the operator |
| **Completed** | 2026-12-18, closed in the recC lane. Implemented and built 2026-12-05, manual check in the running app deferred to the operator |
| **Level** | 2 |

### Closure in the recC lane (2026-12-18)

Code, tests and feature records are at HEAD: both keys with defaults, coding keys and tolerant decode sit at `app/native/sources/native-app/models.swift:2433-2434,2660-2661,2981-2982`, `templateSnapshot` appends the language sentence at `app/native/sources/native-app/meeting-summary-client.swift:242-253` and the cap with the marker inside it sits at `:255-271`, wired once in `summarize` at `:307,313` and returned through `notesWithCapNotice` at `:341`, the six planned tests and the amended cap tests are at `app/native/tests/transcriber-tests/meeting-summary-client-tests.swift:2062-2200` and `MeetingSummaryCapNoticeTests` at `:2273`, the gate lists `MeetingSummaryClientTests` at `scripts/fork.sh:112`, the feature record is `app/fork/features.tsv:9` and `app/fork/README.md:57`. The patch file `transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch` was retired on purpose by `014-fork-model-switch` (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`), and the paths moved by 015, 074 and 078. The cap wording follows the operator's approval D of 2026-12-06 (parent `decision-record.md` Q099): the marker counts inside the cap and capped notes end with one notice line. The parent phase map records Done, 99562c2 (`specs/system/010-app-fork-improvements/spec.md:235`).

Operator items left unticked:

1. Close the app, back up `config.json`, set `meeting_summary_output_language` to the language of choice, reopen, re-summarize one meeting and confirm the notes language, then record the result in the git-ignored `scratch/user-check.txt` (T020, CHK-023, SC-002). With the key empty the notes come out as before.
2. Record install point B in the git-ignored `scratch/install-B.txt` (T019).
3. Prove the push of the original phase commit from the operator's public remote and finish the T023 commit-and-push go-ahead (the code is in the fresh public history and this lane does not push).
4. Optionally re-run the build and both gate runs at current HEAD.
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Patch `transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch` (14,123 bytes) is saved on top of patches 0001 to 0007 and applied to the tree.

### Phase 6: summary-language-length-guard

Two config keys now steer every meeting summary that goes through `MeetingSummaryClient.summarize`. The operator sets them in `config.json` with Skilled Transcriber closed and a backup taken. There is no settings screen and no entry in `settings.json`.

- `meeting_summary_output_language` is an empty string by default. When it holds a value, the system prompt ends with `Write the notes in <value>.` The value is trimmed, cut to 40 characters and trimmed again. An empty or whitespace only value changes nothing.
- `meeting_summary_max_transcript_characters` is 0 by default, which means no cap, and a negative value means the same. A positive value caps the transcript sent to the model. The cap keeps the first 60 percent and the last 40 percent of the cap characters with one line `[... N characters omitted ...]` between them, and writes one stderr line `[summary] transcript capped: N characters omitted`. A cap under 200 counts as 200. A transcript at or under the cap goes out unchanged.

With both keys at their defaults the prompts are the same as before the patch. `transcriber-cli transcribe --summarize` has its own client and does not read either key.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `$S/TranscriberApp/Models.swift` | Modified | The two properties, coding keys and tolerant decode lines beside `customMeetingTemplates` |
| `$S/TranscriberApp/MeetingSummaryClient.swift` | Modified | `templateSnapshot(_:outputLanguage:)` and `cappedTranscript(_:maxCharacters:)`, called once in `summarize` after the empty guard, plus the stderr line |
| `$T/MeetingSummaryClientTests.swift` | Modified | Six tests |
| `$T/ModelsTests.swift` | Modified | Default, missing field, round trip and snake_case asserts for both keys inside four existing tests of `AppConfigTests`, no new test |
| `scripts/fork.sh` | Modified | `MeetingSummaryClientTests` added to `TEST_FILTERS` |
| `transcriber-app/fork/README.md` | Modified | Patch row that names both keys and `8 patch(es)` in the status example |
| `references/history-and-open-items.md` | Modified | Dated timeline row |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The code was written in the authoring clone by DeepSeek V4.1 Flash at max thinking through the Mistral Vibe CLI, in four build dispatches (the config keys with their test asserts, the two functions with the wiring, the six tests, then the script with the README row and the timeline row), one read-only review of the saved patch and one small fix dispatch after it. No dispatch needed a retry or a self-fix. The review found no P0, no P1 and five P2. One P2 was fixed in this phase: the snapshot copy could drop `id`, `name` or `kind` without a test noticing, so three asserts were added to `outputLanguageAppendsOneSentence` and the patch was saved again with `resave_patch`. The orchestrator checked each diff and ran every `Verify:` itself.

The build ran after the gates and staged the app. Install point B is not part of this entry yet.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Apply both keys in `summarize` and leave the prompt builders alone | The builders have 8 call sites in a file two upstream PRs rewrite, and one block is the smallest surface to carry across a repin |
| Write the stderr line when the capped text differs from the original | The Design Contract said when it is shorter. A transcript a few characters over the cap grows by the marker line, so the contract wording would have hidden a cap that was applied. The count in the line is the transcript length minus the effective cap, the same number the marker holds |
| Trim the language value again after the cut at 40 characters | A cut can end on a space and the sentence would then read `in <value> .`. The Design Contract named one trim before the cut. Test `outputLanguageIsTrimmedAndCutToForty` pins the second trim |
| Headings stay as the template writes them | The sentence asks for the notes in the chosen language. Section titles come from the template text, so a built-in template can keep English headings above notes in another language. A custom template in the chosen language removes that |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Gate over `MeetingSummaryClientTests` and `AppConfigTests`, on the clone and on the tree | Test run with 152 tests in 2 suites passed, gate exit=0 (baseline 146 plus 6) |
| `gate 'MeetingSummaryClientTests'` on the tree | Test run with 100 tests in 1 suite passed, gate exit=0 |
| Three suites outside the gate list that call the summary client | Test run with 41 tests in 3 suites passed, gate exit=0, the same count as at the pin |
| Whole filter list from `scripts/fork.sh` | 456 tests in 18 suites passed, gate exit=0. The plan said 442. The list held 356 tests after phase 005, and this phase adds the 94 tests of the suite plus 6, so 456 is the sum. No suite is missing |
| Mutants in the clone, each restored byte for byte | 15 mutants of the planned code, each failed at least one named test. The list is in `scratch/baseline.txt`. Two mutants that removed the shadowing lines in `summarize` failed no test |
| Warnings in the four changed files | 0 each |
| `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` | No output, exit 0 |
| Patch checks | `git apply --reverse --check` exit 0, 0 hits for `REQ-` or `specs/personal`, `fputs` count in the summary client 22 before and 23 after |
| `bash scripts/fork.sh build` | Exit 0, last line `ok    .../stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings` |
| Staged binary | `grep -caF` printed 1 for each of the two key names |
| Strict validation of this folder | See the last row of the report that closed this pass |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The wiring in `summarize` has no unit test.** The function sends to real backends, so a test cannot call it without a network. Two mutants that removed the shadowing of `template` and of `transcript` passed every test. The logic of both keys sits in the two static functions, which have six tests. The grep of the diff and the operator check at install point B guard the wiring.
2. **The stderr line repeats the effective cap.** The count in the line is computed again next to the call, `max(cap, 200)`, and not read from `cappedTranscript`. Both places sit in the same file and the tests pin the marker count. A later change to the minimum cap must touch both.
3. **The user-visible check is the operator's.** Install point B (phase 007), the operator's edit of `config.json` and a re-summarize with the key set are operator items and stay unticked in `scratch/user-check.txt`. The phase commit is in the fresh public history and its push is an operator item.
4. **Upstream overlap.** #644 and #648 change all three source files of this patch. This is the first patch to check at the next repin.
<!-- /ANCHOR:limitations -->

---
