---
title: "Implementation Plan: Phase 10: meeting-chat-cap-stop-words"
description: "Replace the literal stop-word set with a function that keeps English as it is and adds the detected language's list."
trigger_phrases:
  - "meeting chat cap stop words plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 10: meeting-chat-cap-stop-words

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | SQLite FTS5 through `MeetingChatSQL`, `NaturalLanguage` for language detection |
| **Storage** | The existing chat passage index in the app database. No schema change |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'` |

### Overview
Replace the literal stop-word set with a function that returns the same 28 words for English and adds the detected language's list from the existing table for another language. Add Dutch to that table. Leave the selection loop, the coverage flag, the limit and the chat client alone. The cap disclosure half was dropped by the operator on 2026-12-05.

### Patch
- **File**: `transcriber-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch`
- **Size estimate**: S, about 25 source lines and 55 test lines in 2 source files
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

### Unknowns
- Resolved on 2026-12-05: `NLLanguageRecognizer` returned Dutch at 1.00 for four Dutch questions of four to sixteen words on this Mac, and English or a confidence under 0.6 for the 12 English questions of the test corpus.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 11, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Reuse the existing stop-word table

### Key Components
- **`MeetingChatRetrieval.questionStopWords(languageCode:)` and `questionTokens(question:priorQuestions:)`**: Pick the English base plus one language list. Without it every non-English question keeps its function words.
- **`InsightsWordAnalyzer` Dutch list**: The table has seven languages and no Dutch.

### Data Flow
A question is lowercased, split and filtered by the stop words of its language. The tokens drive the FTS query. Nothing after the tokens changes.
### Design Contract

Added by the final review of 2026-12-05 and amended the same day for the operator's decisions. The names and the wording below are binding.

- **Dutch list.** Add `.dutch` to the private table in `InsightsWordAnalyzer.swift:5-13` with these words: `aan`, `als`, `bij`, `dan`, `dat`, `de`, `die`, `dit`, `een`, `en`, `er`, `het`, `hij`, `hoe`, `ik`, `in`, `is`, `je`, `maar`, `met`, `naar`, `niet`, `nog`, `of`, `om`, `ook`, `op`, `over`, `te`, `uit`, `van`, `voor`, `waar`, `wanneer`, `was`, `wat`, `we`, `wel`, `wie`, `wij`, `ze`, `zijn`.
- **Stop words.** `package static func questionStopWords(languageCode: String?) -> Set<String>` on `MeetingChatRetrieval`. The base is the literal set of line 32, moved into this function unchanged: the same 28 words in the same literal. For nil and for `en` it returns the base alone. For another code it returns the base plus `InsightsWordAnalyzer.queryStopWords[code]`, or the base alone when the table has no such code.
- **Why English adds nothing.** The table's English list holds words such as `can`, `for`, `get` and `all` that are not in the base. Adding it would change the tokens of an English question and break REQ-004.
- **Tokens.** `package static func questionTokens(question: String, priorQuestions: [String]) -> [String]`. It runs `NLLanguageRecognizer` on each segment alone, the question and each of the last two prior questions, takes the first of `languageHypotheses(withMaximum: 1)` and uses its code when the confidence is 0.6 or more, else nil. It then builds each segment's tokens with the unchanged expression of lines 33 and 34 and with `questionStopWords(languageCode:)` of that segment as the set, and joins them question first. The review of 2026-12-06 amended this from one detection on the question alone, because a Dutch list applied to an English prior question removed its English words. `retrieve` calls this function. Both functions sit directly above `retrieve`.
- **English stays byte-identical.** For nil and for `en` the set is today's literal and the expression is today's, so the tokens of an English or undetected question equal today's in content and order. The test `englishQuestionTokensAreUnchanged` proves it against a copy of today's expression.
- **No cap disclosure.** The operator dropped it on 2026-12-05. Lines 78 to 93 get no hunk: `grep -c 'isPartialRecap\|12_000' transcriber-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` prints 0.
- **Tests.**
  - `englishQuestionTokensAreUnchanged`: the test holds a private copy of today's expression from lines 32 to 34, with the 28 word literal, as its reference. For each of 12 English questions, once with no prior question and once with the prior questions `what about the budget` and `who owns it`, `questionTokens` equals the reference in content and order. The questions are `can we get the budget for all teams`, `what did we decide about the launch`, `who owns the pricing page`, `budget status`, `roadmap`, `summarize last week`, `which action items are open for design`, `did anyone mention the API migration`, `notes on hiring`, `when is the next release`, `what was said about Rotterdam and the Amsterdam office` and `show me decisions from the product sync`.
    The first question holds four words of the table's English list, `can`, `for`, `get` and `all`, so the test fails when that list is added by mistake. `budget status` and `roadmap` come back under 0.6 and cover the undetected path. All 12 were measured on this Mac on 2026-12-05.
  - `questionStopWordsFollowDetectedLanguage`: `questionStopWords(languageCode: "de")` holds `der`, `die` and `und`. For nil, for `en` and for the unknown code `xx` the set equals the 28 word literal exactly.
  - `dutchQuestionStopWordsAreRemoved`: the tokens of `Wat hebben we vorige week besloten over het budget van de afdeling en een nieuwe planning` hold `budget` and `besloten` and none of `de`, `het`, `een`. The recognizer returns Dutch for this sentence with a confidence of 1.00, measured on this Mac.
  - `dutchFunctionWordsAreLeftOutOfFrequencies` in `InsightsTests.swift`, as planned.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `MeetingChatRetrieval.retrieve` selection loop and coverage flag | Producer of the evidence and its coverage | unchanged | `grep -c 'isPartialRecap'` on the patch prints 0 |
| `MeetingChatClient.swift:141,157` | Same-class sites of the 12,000 byte check | unchanged | `grep -c 'MeetingChatClient.swift'` in the patch prints 0 |
| `InsightsWordAnalyzer.accumulate` | Second consumer of the stop-word table | gains Dutch | Test in `InsightsTests` |
| `ChatHistorySQL.populateRows` | Third consumer of the stop-word table: it fills the `stop_words` table that the chat history SQL surface exposes | gains Dutch rows, no other language changes | `grep -rn queryStopWords transcriber-app/native/TranscriberNative/Sources` lists three sites |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone and re-reads `MeetingChatRetrieval.swift:32-34`. Implementation edits `MeetingChatRetrieval.swift` and `InsightsWordAnalyzer.swift` and saves patch 0012. Verification runs the three suites and `bash scripts/fork.sh build`, then install point C. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | English tokens against a copy of today's expression and stop words by language in `MeetingChatRetrievalTests`. Dutch list in `InsightsTests` | Swift Testing |
| Regression | `MeetingChatContextBudgetTests`, unchanged, as a guard that the budget code is left alone | Swift Testing |
| Manual | One Dutch and one English chat question after install point C | Skilled Transcriber |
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

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: Chat answers cite clearly worse passages for the operator's questions.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. No other patch touches these files.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 009 for patch order | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Install point C |
<!-- /ANCHOR:phase-deps -->

---
