---
title: "Feature Specification: Phase 2: dictionary-threshold-import-diagnostics"
description: "The dictionary threshold slider offers 99 percent while the model stores at most 95, and a dictionary import clamps silently and reports one generic error."
trigger_phrases:
  - "dictionary threshold import diagnostics"
  - "phase 2 dictionary threshold import diagnostics"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 2: dictionary-threshold-import-diagnostics

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the fixA lane, the install and the manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 2 of 10 |
| **Predecessor** | 001-hook-runner-status-log-payload |
| **Successor** | 003-global-search-terms-cli-search |
| **Handoff Criteria** | `transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch` is saved and applied to the tree, the gate filter `CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests` passes and `bash scripts/fork.sh build` ends with its `ok` line. Superseded in part: the patch deliverable was retired by 014-fork-model-switch, which deleted the patch folder and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 2** of the Skilled Transcriber app fork improvements specification. It covers research items 2 and 4 and ships as one fork patch.

**Scope Boundary**: The dictionary view, the custom word model, the dictionary codec and the import operation. Matching quality itself is out, because upstream issues #772 and #792 own it.

**Dependencies**:
- Phase 001, which introduces the test filter list in `scripts/fork.sh`

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`. `DictionaryFileOperations.swift` holds an extension of `TranscriberController` in its own file.

**Upstream overlap**: None of #638, #642, #644, #648, #611, #413 or #526. Upstream #772 and #792 cover matching quality only, as the research states.

**Repin conflict risk**: Low. None of the four source files is in the file lists of #642, #644 or #648 as read on 2026-12-05.

**User-visible check after install**: Open Dictionary, open a word's threshold popover and drag the slider to the end: it stops at 95%. Import a JSON file with one threshold of 0.99: the message says one threshold was adjusted. Import a broken file: the message names the cause.

**Worth patching**: Yes. Small, collision-free and the control states a value the model never stores.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The threshold editor allows 0.70 to 0.99 (`DictionaryView.swift:518`) and labels the slider end 99% (`DictionaryView.swift:589-593`), while `CustomWord` clamps every value to 0.95 (`CustomWordMatcher.swift:44-46`). A value above 95 percent is shown, then stored as 95. An import clamps the same way with no word to the user (`CustomWordMatcher.swift:30`), and any unreadable file yields one sentence, `The file is not a valid Skilled Transcriber dictionary.` (`CustomWordDictionary.swift:25-31,34-45`).

### Purpose
The slider, the text field and the model share one threshold range, and an import says how many thresholds it adjusted and why a file could not be read.

### Research Claims Checked
- Item 2, confirmed. `DictionaryView.swift:518` reads `private static let bounds = 0.70...0.99` and `CustomWordMatcher.swift:45` reads `min(max(value, 0.70), 0.95)`.
- Item 4, confirmed. The decoder clamps at `CustomWordMatcher.swift:30`. `CustomWordDictionaryCodec.decode` at `CustomWordDictionary.swift:34-45` uses `try?` twice and throws the single case `invalidFormat`.
- The research cites `CustomWordDictionary.swift:70-97` for the import path. Those lines are the merge loop. The message the user sees is built in `DictionaryFileOperations.swift:26-37`, which the research does not name.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n 518p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift
    private static let bounds = 0.70...0.99
$ sed -n 45p transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift
        min(max(value, 0.70), 0.95)
$ sed -n 29p transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift
            "The file is not a valid Skilled Transcriber dictionary."
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Expose the model's range as `CustomWord.thresholdRange` and use it for the slider bounds, the text field clamp and the end label
- Give the codec error cases that name the cause: not JSON, wrong top-level shape, or an entry with a missing or mistyped field and its index
- Count the thresholds an import adjusted and add that count to the import message

### Out of Scope
- Raising the model's limit to 0.99 - nothing shows that a threshold above 0.95 matches differently from an exact match, so the smaller change is to make the control honest
- Matching quality - upstream #772 and #792 own it
- Applying the dictionary to meetings - upstream #414 tracks it

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberCore/CustomWordMatcher.swift` | Modify | Lines 44-46, a public `thresholdRange` the clamp uses |
| `$S/TranscriberApp/DictionaryView.swift` | Modify | Line 518 bounds and lines 589-593 end label |
| `$S/TranscriberCore/CustomWordDictionary.swift` | Modify | Lines 25-45, specific error cases and an adjusted-threshold count |
| `$S/TranscriberApp/DictionaryFileOperations.swift` | Modify | Lines 11-37, import result carries the count and the message reports it |
| `$T/CustomWordDictionaryTests.swift` | Modify | Tests for each error case and the count |
| `$T/CustomWordMatcherTests.swift` | Modify | Test that the range is 0.70 to 0.95 |
| `$T/DictionaryFileOperationsTests.swift` | Modify | Test for the import message and the changed `read` closure type |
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
| REQ-001 | `CustomWord.thresholdRange` is `0.70...0.95` and is the only place that range is written. `grep -c '0.99' $S/TranscriberApp/DictionaryView.swift` prints 0. |
| REQ-002 | A file that is not JSON, a JSON value of the wrong shape and an entry with a missing `word` each produce a different error message, and the entry message names the entry index. |
| REQ-003 | A valid portable array and a valid `config.json` shape still decode to the same words as before. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | An import whose file holds thresholds outside 0.70 to 0.95 reports the number adjusted in its message. |
| REQ-005 | `transcriber-cli transcribe --dictionary` keeps working, because `TranscribeCommand.swift:451` calls the same `decode`. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point A the slider ends at 95% and an import of a file with a 0.99 threshold reports one adjustment.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `DictionaryFileOperationsTests` inject a `read` closure | The closure type changes, so those tests must change with it | Change the tests in the same patch and keep one closure parameter |
| Risk | A test compares the thrown error with `.invalidFormat` | Low | Keep the `invalidFormat` case for the wrong-shape error and add cases beside it |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A: the import reads one small JSON file once per user action.

### Security
- **NFR-S01**: The error message quotes a field name and an entry index, never the word text of the file.

### Reliability
- **NFR-R01**: An import that fails changes no stored word, as today.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: An empty array imports nothing and keeps today's message, `The selected dictionary did not contain any entries.`
- Maximum input: A file with 10,000 entries reports one count of adjusted thresholds, not one line per entry.
- Failure path: A threshold of exactly 0.95 or 0.70 is not counted as adjusted.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 7/25 | 4 source files, about 110 lines with tests |
| Risk | 3/25 | No shared contract beyond one closure type |
| Research | 2/20 | Anchors confirmed on first read |
| **Total** | **12/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None.
<!-- /ANCHOR:questions -->

---
