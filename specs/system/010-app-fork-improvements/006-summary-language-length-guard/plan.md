---
title: "Implementation Plan: Phase 6: summary-language-length-guard"
description: "Add two config keys and apply both in the one function every summary passes through."
trigger_phrases:
  - "summary language length guard plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 6: summary-language-length-guard

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | Foundation. No UI |
| **Storage** | Two keys in the app config, read only. The operator sets them in `config.json` with Skilled Transcriber closed and a backup taken |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'MeetingSummaryClientTests'` |

### Overview
Add two config keys and apply both in the one function every summary passes through. The language key appends one sentence to the template prompt and the cap trims the transcript before the backends see it. Defaults leave every prompt byte-identical, which a test proves.

### Patch
- **File**: `transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch`
- **Size estimate**: M, about 55 source lines and 60 test lines in 2 source files the upstream speaker stack also changes
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: This phase adds a new patch and does not amend 0001. It touches `Models.swift` beside `customMeetingTemplates` at lines 2386, 2583 and 2865. Patch 0001 touches lines 2307-2313, 2526-2529 and 2755-2758, so no hunk overlaps. `TranscriberController.swift` is untouched.

### Unknowns
- Whether `summarize` at line 230 is the only path that reaches the summary backends. `rg -n 'summarizeOnce\(' $S` in Setup answers it. The cleanup and title calls are separate and stay untouched.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 7, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'MeetingSummaryClientTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Single entry adjustment

### Key Components
- **`AppConfig.meetingSummaryOutputLanguage`**: Without a key the language cannot be fixed without editing every template.
- **`AppConfig.meetingSummaryMaxTranscriptCharacters`**: Without it a long transcript goes out whole. Off by default, because no failing run is recorded for this setup.
- **`MeetingSummaryClient.summarize`**: The one place both keys are applied.

### Data Flow
`summarize` receives the transcript, the template and the config. It builds a template snapshot with the language sentence when the key is set, trims the transcript when the cap is set and passes both on to `summarizeOnce` and the backends unchanged in shape.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **Config.** `var meetingSummaryOutputLanguage: String = ""` and `var meetingSummaryMaxTranscriptCharacters: Int = 0` on `AppConfig`, each added beside `customMeetingTemplates` at its three places: the property at line 2386, the coding key at line 2583 and a tolerant decode line at line 2865 in the form of its neighbours. The key names are `meeting_summary_output_language` and `meeting_summary_max_transcript_characters`. The encoder is synthesized, so there is no fourth place.
- **Language.** `static func templateSnapshot(_ template: MeetingTemplateSnapshot, outputLanguage: String) -> MeetingTemplateSnapshot`. It trims the value and cuts it to 40 characters. An empty result returns the template unchanged. Otherwise it returns a copy whose prompt is the old prompt plus two newlines plus `Write the notes in <value>.` `summaryInstructions` ends with the template prompt (`MeetingSummaryClient.swift:618-641`), so the system prompt then ends with that sentence.
- **Cap.** `static func cappedTranscript(_ transcript: String, maxCharacters: Int) -> String`. A value of 0 or below returns the transcript unchanged. Otherwise the cap is `max(maxCharacters, 200)`. A transcript at or under the cap is unchanged. A longer one becomes the first `cap * 60 / 100` characters, a line `[... <n> characters omitted ...]` and the last `cap - cap * 60 / 100` characters, where n is the transcript length minus the cap.
- **Wiring.** In `summarize`, after the `hasNothingToSummarize` guard, shadow both parameters: `let template = templateSnapshot(template, outputLanguage: config.meetingSummaryOutputLanguage)` and `let transcript = cappedTranscript(transcript, maxCharacters: config.meetingSummaryMaxTranscriptCharacters)`. When the capped transcript is shorter than the original, write one stderr line `[summary] transcript capped: <n> characters omitted`. The line holds the number only, never transcript text.
- **Scope.** `summarize` is the one place, so every backend behind `summarizeOnce` gets both keys. `transcriber-cli transcribe --summarize` does not, because it has its own client.
- **Tests.** All six call the two static functions and need no network:
  - `defaultConfigLeavesPromptsUnchanged`: with an empty language the snapshot equals the input, and with a cap of 0 the transcript equals the input.
  - `outputLanguageAppendsOneSentence`: with `Dutch`, `summaryInstructions(for:)` of the returned snapshot ends with `Write the notes in Dutch.`
  - `outputLanguageIsTrimmedAndCutToForty`: spaces around the value are dropped, a value of 60 letters is cut to 40 and a value of spaces only changes nothing.
  - `transcriptCapKeepsHeadAndTail`: 1,000 characters with a cap of 500 give the first 300, the marker with `500 characters omitted` and the last 200.
  - `transcriptAtCapIsUnchanged`: 500 characters with a cap of 500 are unchanged, and so are 500 characters with a cap of -1.
  - `transcriptCapBelowTwoHundredIsRaised`: 1,000 characters with a cap of 50 keep 200 characters around the marker.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `MeetingSummaryClient.summarize` | Producer of every summary request | update | Tests `outputLanguageAppendsOneSentence` and `transcriptCapKeepsHeadAndTail` |
| `summaryInstructions` and `summaryUserPrompt` | Prompt builders with 8 call sites | unchanged | Test `defaultConfigLeavesPromptsUnchanged` |
| `AppConfig` coding | Producer of the config format | update | `AppConfigTests` |
| `resummarize` in `TranscriberController.swift:6951-6983` | Consumer that calls `summarize` | unchanged | It passes the config through |
| `transcriber-cli transcribe --summarize` | Separate path, not a consumer | unchanged, does not gain the keys | `TranscribeCommand.swift:1160,1295` holds its own `CLISummaryConfig` and `CLISummaryClient.summarize` and never calls `MeetingSummaryClient.summarize` |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone and confirms that `summarize` is the single entry in `MeetingSummaryClient.swift`. Implementation adds two keys to `Models.swift`, applies them in `summarize` and saves patch 0008. Verification runs `MeetingSummaryClientTests` with `AppConfigTests` and `bash scripts/fork.sh build`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'MeetingSummaryClientTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Sentence, cap, boundary and unchanged defaults in `MeetingSummaryClientTests`. Key defaults and round trip in `AppConfigTests` | Swift Testing |
| Integration | None. No backend is called in a test | N/A |
| Manual | One re-summarize with the language key set after install point B | Skilled Transcriber and the operator's edit of `config.json` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |
| Operator's edit of `config.json` with Skilled Transcriber closed | Internal | Operator step | The manual check waits. The tests do not |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: Notes come out in the wrong language with the key empty, or a summary loses content with the cap at 0.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. The operator can also empty both keys in `config.json`, which restores today's prompts without a rebuild.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 005 for patch order, patch 0001 for the base of `Models.swift` | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 007 |
<!-- /ANCHOR:phase-deps -->

---
