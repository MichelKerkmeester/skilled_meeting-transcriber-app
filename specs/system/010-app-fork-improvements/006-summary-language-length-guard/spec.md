---
title: "Feature Specification: Phase 6: summary-language-length-guard"
description: "Meeting summaries have no setting for their output language and send the whole transcript to the model whatever its length."
trigger_phrases:
  - "summary language length guard"
  - "phase 6 summary language length guard"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 6: summary-language-length-guard

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 6 of 10 |
| **Predecessor** | 005-chime-detection-calendar-window |
| **Successor** | 007-auto-export-overwrite-log-rotation |
| **Handoff Criteria** | `transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch` is saved and applied to the tree, the gate filter `MeetingSummaryClientTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 6** of the Skilled Transcriber app fork improvements specification. It covers research items 13 and ships as one fork patch.

**Scope Boundary**: Two config keys in `Models.swift` and one entry point in `MeetingSummaryClient.swift`. No settings screen, no change to the eight backend functions.

**Dependencies**:
- Patch 0001, which also adds a key to `Models.swift` and is applied first

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `MeetingSummaryClientTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: This phase adds a new patch and does not amend 0001. It touches `Models.swift` beside `customMeetingTemplates` at lines 2386, 2583 and 2865. Patch 0001 touches lines 2307-2313, 2526-2529 and 2755-2758, so no hunk overlaps. `TranscriberController.swift` is untouched.

**Upstream overlap**: #526, whose second half is the summary timeout on long meetings. The length guard addresses that symptom from the client side. #644 and #648 both change `MeetingSummaryClient.swift`, `Models.swift` and `ModelsTests.swift`. The language control itself is untracked upstream per the research, which places a language filter with #733.

**Repin conflict risk**: High. All three files of this patch are in the file lists of #644 and #648 as read on 2026-12-05, and #648 attributes action items in the summary prompt this patch extends.

**User-visible check after install**: The operator closes Skilled Transcriber, backs up `config.json`, sets `meeting_summary_output_language` to the language of choice and reopens the app. A re-summarize of one meeting returns notes in that language. With the key empty, notes come out as before.

**Worth patching**: The language key: yes, by the operator's decision of 2026-12-05, because notes sometimes come out in the wrong language. The length guard: low value on a large-context backend. It is planned off by default.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`summaryInstructions` builds the system prompt from fixed English text and the template (`MeetingSummaryClient.swift:618-641`) and nothing states a language, so the model picks one per meeting. `summaryUserPrompt` appends the full transcript (`MeetingSummaryClient.swift:686`) with no length check, so a long meeting can pass a backend's limit or its time budget.

### Purpose
One config key fixes the language of meeting notes and a second, off by default, caps the transcript characters sent to the summary model.

### Research Claims Checked
- Item 13, confirmed. `grep -ci language` prints 0 for `MeetingSummaryClient.swift`. Line 686 reads `prompt += "Raw transcript:\n\(transcript)"` with no guard above it.
- The research cites lines 618-641 and 643-688, which are the two prompt builders. They are called from 8 places. `summarize` at line 230 is the one entry point that sees the transcript, the template and the config together, so the change belongs there and not in the builders.
- The research note that the summary prompt forbids speaker attribution refers to line 657, which is about the participant roster. Speaker attribution in notes is upstream PR #648 and is out of scope here.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -ci language transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift
0
$ sed -n 686p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift
        prompt += "Raw transcript:\n\(transcript)"
$ grep -c 'summaryInstructions(' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift
9
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add the config key `meeting_summary_output_language`, a string that is empty by default
- Append one sentence, `Write the notes in <language>.`, to the template prompt inside `summarize` when the key is set
- Add the config key `meeting_summary_max_transcript_characters`, an integer that is 0 by default and means no cap
- When the cap is set and the transcript is longer, keep the first 60 percent and the last 40 percent of the cap and put one marker line between them
- Cover both keys in `AppConfigTests`

### Out of Scope
- A settings screen for the keys - `TranscriberSettingsDefinitions.swift` is in #644 and #648, and patch 0001 already set the pattern of a config-only key
- A fallback provider, retry jitter or a second retry for local backends - the research found no priced patch for them
- Speaker attribution in notes - upstream PR #648 owns it
- A language filter for transcription - the research places it with upstream #733
- An entry in `transcriber-app/fork/settings.json` - the install would then force a language the operator did not choose

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/Models.swift` | Modify | Lines 2386, 2583 and 2865, two properties, two coding keys, two decode lines |
| `$S/TranscriberApp/MeetingSummaryClient.swift` | Modify | Lines 230-262, apply the language sentence and the cap once in `summarize` |
| `$T/MeetingSummaryClientTests.swift` | Modify | Tests for the sentence, the cap and unchanged defaults |
| `$T/ModelsTests.swift` | Modify | `AppConfigTests` defaults and round trip for both keys |
| `scripts/fork.sh` | Modify | `MeetingSummaryClientTests` added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row, patch count and the two config keys |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | With both keys at their defaults, the system prompt and the user prompt are byte-identical to today's for the same inputs. |
| REQ-002 | With `meeting_summary_output_language` set to a non-empty value, the system prompt ends with `Write the notes in <value>.` and the value is trimmed. |
| REQ-003 | Both keys decode with their defaults from a config that lacks them, and survive an encode and decode round trip. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | With `meeting_summary_max_transcript_characters` above 0 and a longer transcript, the transcript sent holds the first 60 percent and the last 40 percent of the cap with one line `[... N characters omitted ...]` between them, and one stderr line states N. |
| REQ-005 | A cap of 0, a negative cap or a transcript at or under the cap sends the transcript unchanged. |
| REQ-006 | The staged binary knows both keys. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'MeetingSummaryClientTests|AppConfigTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point B a re-summarize with the language key set returns notes in that language.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Patch 0001 in `Models.swift` | This patch is saved on top of it | The new lines sit 79 lines below the nearest 0001 hunk |
| Risk | Upstream PRs #644 and #648 rewrite the summary client | High at repin | Keep the change to one block in `summarize`. Record in the parent spec that this patch is the first to check at a repin |
| Risk | The cap removes the part of a meeting that held a decision | Med | The cap is off by default and the marker line tells the model and the reader that text is missing |
| Risk | A language value is used to inject instructions | Low | The value comes from the operator's own config file. It is trimmed and cut to 40 characters |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The cap is one string slice per summary. No timing budget is needed.

### Security
- **NFR-S01**: Neither key is logged with meeting content. The stderr line states a character count only.

### Reliability
- **NFR-R01**: A summary with default keys behaves exactly as before.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: An empty or whitespace language value appends nothing.
- Maximum input: A language value longer than 40 characters is cut to 40.
- Failure path: A cap smaller than 200 characters is treated as 200, so the marker never outweighs the text.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 8/25 | 2 source files, about 110 lines with tests |
| Risk | 12/25 | Both files are rewritten by the upstream speaker stack, and the change reaches every summary |
| Research | 4/20 | Entry point found by reading the 8 call sites |
| **Total** | **24/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-05: the phase stays, because notes sometimes come out in the wrong language. The language value itself is the operator's to set after install point B, and the key stays empty until then.
- Does the operator's summary backend ever hit a length limit? If not, the cap stays at 0 and only costs a few lines.
<!-- /ANCHOR:questions -->

---
