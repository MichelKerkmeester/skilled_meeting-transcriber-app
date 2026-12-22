---
title: "Feature Specification: Phase 10: meeting-chat-cap-stop-words"
description: "Meeting chat filters question words with an English-only list. The excerpt cap half was dropped by the operator on 2026-12-05."
trigger_phrases:
  - "meeting chat cap stop words"
  - "phase 10 meeting chat cap stop words"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 10: meeting-chat-cap-stop-words

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Done: closed on 2026-12-18 in the recA lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 10 of 10 |
| **Predecessor** | 009-chunk-rotation-word-splits |
| **Successor** | 011-meeting-custom-words |
| **Handoff Criteria** | `transcriber-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` is saved and applied to the tree, the gate filter `MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 10** of the Skilled Transcriber app fork improvements specification. It covers the stop-word half of the meeting chat research item and ships as one fork patch. The excerpt cap half was dropped by the operator's decision of 2026-12-05, which `decision-record.md` holds as ADR-001. The folder and the patch keep their names, which still say cap.

**Scope Boundary**: The question tokens in `MeetingChatRetrieval.swift` and the stop-word table in `InsightsWordAnalyzer.swift`. The selection loop, the coverage flag, the 12,000 byte limit and `MeetingChatClient.swift` stay untouched.

**Dependencies**:
- Phase 009 only for patch order

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

**Upstream overlap**: #644 and #648 change `MeetingChatClient.swift`, which holds the other two checks of the 12,000 byte limit. This phase leaves that file alone for that reason. None of #638, #642, #611, #413 or #526 covers chat retrieval. The research found no upstream issue for the cap or the stop words.

**Repin conflict risk**: Low. `MeetingChatRetrieval.swift` and `InsightsWordAnalyzer.swift` are absent from the file lists of #642, #644 and #648 as read on 2026-12-05. The patch does not touch the excerpt limit.

**User-visible check after install**: Ask meeting chat a question in Dutch, full of common function words: the answer cites the right meeting. Ask a question of the same kind in English: the answer is as good as before the install.

**Worth patching**: Yes for the stop words, by the operator's decision of 2026-12-05: the operator asks chat questions in other languages, Dutch among them. The cap half is dropped.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`MeetingChatRetrieval.retrieve` filters the question's tokens with 28 English words (`MeetingChatRetrieval.swift:32-34`), so a question in another language keeps all its function words, and those match almost every passage. The operator asks chat questions in Dutch and in other languages.

### Purpose
Chat filters the function words of the question's own language, and an English question is tokenized exactly as today.

### Research Claims Checked
- Excerpt cap, confirmed and then dropped from this phase by the operator on 2026-12-05. `12_000` appears once in `MeetingChatRetrieval.swift` at line 81 and twice in `MeetingChatClient.swift` at lines 141 and 157. All three must agree, or `makePrompt` throws `promptTooLarge`.
- Hidden, confirmed for ordinary questions and left as it is. Line 93 sets `isPartialRecap` only when `broadRecap` or `supplyingContext` is true. `MeetingChatCoordinator.swift:241` does set it for a later budget cut, so the flag already has the meaning of an omission elsewhere.
- English-only stop words, confirmed. Line 32 holds a literal set of 28 English words.
- The research says ranking changes silently without FTS. Confirmed at lines 43-55: the FTS path ranks by `bm25` and the fallback by recency. Not in scope: the fallback only runs when content privacy forbids the index.
- A per-language stop-word table already exists: `InsightsWordAnalyzer.queryStopWords` at `InsightsWordAnalyzer.swift:45-49`, with English, Spanish, French, German, Italian, Portuguese and Hindi. It holds no Dutch. The research did not mention it.
- The lineages disagreed: one called meeting chat mature, the other found these gaps. Both hold. The budget model is sound and the retrieval has the two gaps above.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -c 12_000 transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingChatRetrieval.swift transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingChatClient.swift
transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingChatRetrieval.swift:1
transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingChatClient.swift:2
$ sed -n 32p transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingChatRetrieval.swift | cut -c1-110
                let stopWords: Set<String> = ["what", "when", "where", "who", "how", "did", "do", "we", "i", "
$ grep -c '\.dutch' transcriber-app/native/TranscriberNative/Sources/TranscriberCore/InsightsWordAnalyzer.swift
0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Filter question tokens with today's 28 English words plus, for a question detected as another language, that language's list from `InsightsWordAnalyzer.queryStopWords`
- Keep the tokens of an English question byte-identical to today's, proven by a test that compares with a copy of today's expression
- Add a Dutch list to the stop-word table

### Out of Scope
- A higher or configurable excerpt limit - it would add `MeetingChatClient.swift`, which #644 and #648 change, and no failing answer is recorded
- Ranking parity for the path without FTS - it only runs when content privacy forbids the index
- Semantic or vector retrieval - retrieval is lexical by design
- The excerpt cap disclosure - dropped by the operator on 2026-12-05, because it would flag almost every ordinary question. The selection loop and the coverage flag get no hunk

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberCore/MeetingChatRetrieval.swift` | Modify | Lines 32-34 become two static functions, stop words by language. No other hunk |
| `$S/TranscriberCore/InsightsWordAnalyzer.swift` | Modify | Lines 5-13, a Dutch stop-word list in the table |
| `$T/MeetingChatRetrievalTests.swift` | Modify | Tests for byte-identical English tokens and stop words by language |
| `$T/InsightsTests.swift` | Modify | Test that Dutch function words are left out of word frequencies |
| `scripts/fork.sh` | Modify | Three suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Dropped on 2026-12-05 by ADR-001. Was: an ordinary question that matches more passages than fit sets `coverage.isPartialRecap`. |
| REQ-002 | Dropped on 2026-12-05 by ADR-001. Was: `isPartialRecap` stays false when every matching passage fits. |
| REQ-003 | The selection loop, the coverage expression and the 12,000 byte limit are unchanged, and `MeetingChatClient.swift` has no hunk in the patch. |
| REQ-004 | An English question, and any question whose language is not detected with a confidence of 0.6 or more, produces tokens byte-identical to today's. `questionStopWords` returns exactly today's 28 words for no code, for `en` and for a code the table lacks. A test proves both. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | A question in a language of the stop-word table has that language's function words removed in addition to the English ones. A question whose language is not detected with confidence keeps today's behavior. |
| REQ-006 | The stop-word table holds a Dutch list, and a Dutch question has its function words removed. |
| REQ-007 | Dropped on 2026-12-05 by ADR-001. Was: the wording of the partial coverage note is read and recorded. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point C a Dutch chat question full of function words cites the right meeting.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `NLLanguageRecognizer` on a short question | It can guess the wrong language | Apply a language list only at a confidence of 0.6 or more, and always keep the English list as the base |
| Risk | The recognizer assigns an English question to another language at 0.6 or more, and the question then loses that language's function words | Low | Measured on this Mac on 2026-12-05: 12 English questions of one to ten words all came back as English or under 0.6. The same 12 are the corpus of test `englishQuestionTokensAreUnchanged` |
| Risk | A stop word of one language is a content word in another, such as German `die` | Low | Only the detected language's list is added, never the union of all lists |
| Risk | The Dutch list also changes the Insights word cloud | Low | That is the same table by design. A test in `InsightsTests` shows the effect |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: Language detection runs once per question on at most a few hundred characters.

### Security
- **NFR-S01**: Nothing new is logged or sent. The question text stays in memory, as today.

### Reliability
- **NFR-R01**: A recognizer that returns no language leaves today's behavior.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: A question made only of stop words falls back to the trimmed question as one term, as line 47 does today.
- Maximum input: A question of several hundred words: language detection runs once, on the question alone.
- Failure path: A question that mixes two languages gets the English list plus the dominant language's list.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 4/25 | 2 source files, about 80 lines with tests |
| Risk | 5/25 | Language guessing can be wrong. English is guarded by a test against today's expression |
| Research | 9/20 | Two lineages disagreed, the research advised no patch and an existing table was missed |
| **Total** | **20/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-05: the operator asks chat questions in other languages, Dutch among them. The stop words stay.
- Answered on 2026-12-05: the cap half is dropped and the decision gate in `tasks.md` is cleared. See ADR-001 in `decision-record.md`.
<!-- /ANCHOR:questions -->

---
