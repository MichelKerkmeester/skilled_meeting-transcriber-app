---
title: "MUE-179 -- Sample history"
description: "This scenario checks Sample history for MUE-179: a fixed interval samples the selected source and refuses a call with no source, an unknown source name or a timestamp without a zone."
version: 1.0.0.0
---

# MUE-179 -- Sample history

---

## 1. OVERVIEW

This scenario checks that a chosen interval returns a bounded sample of the source the caller selects and that a call with no source is refused.
It also checks two more refusals a caller meets, an unknown source name and a timestamp without a timezone.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is open and dictation works in this install, with a local dictation model downloaded.
- Skilled Transcriber holds the Microphone, Accessibility and Input Monitoring permissions.
- Note the day of your dictation. In every command below, replace `2026-02-01` with the day before it and `2026-02-04` with the day after it.

- Feature ID: MUE-179
- Feature Name: Sample history
- Scenario Objective: A dictation falls inside the sampled interval and is returned when its source is selected, while a call with no source, an unknown source and a timestamp without a zone are refused.
- Exact Prompt: `I want to pull a bounded sample of my own saved history for a time range and see which source names the command accepts.`

### Exact Command Sequence

1. Start a dictation and say `We keep the frames and drop the painted glass.` then stop.
2. Click **Dictations** in the sidebar and check the newest row.
3. Run `transcriber-cli history sample --from 2026-02-01T00:00:00Z --until 2026-02-04T00:00:00Z`.
4. Run `transcriber-cli history sample --from 2026-02-01T00:00:00Z --until 2026-02-04T00:00:00Z --sources dictations`.
5. Run `transcriber-cli history sample --from 2026-02-01T00:00:00Z --until 2026-02-04T00:00:00Z --sources podcasts` with that source name as written.
6. Run `transcriber-cli history sample --from 2026-02-01T00:00:00 --until 2026-02-04T00:00:00Z --sources dictations` with the first timestamp left without a zone.

### Expected Signals

- Step 2: the newest row shows the sentence you dictated.
- Step 3: the command exits with status 4, `ok` is `false`, `error.code` is `invalid_input` and the message is `Choose at least one source with --sources, such as meetings,dictations.`
- Step 4: `history` holds one entry with a `kind` of `dictations` and a `text` that repeats the sentence you dictated.
- Step 5: the command exits with status 4 and an error code of `invalid_input` with the message `Unknown history source: podcasts`.
- Step 6: the command exits with status 4 and an error code of `invalid_input` with the message `Timestamp must include a timezone.`

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the interval returns the dictated sentence when the dictations source is selected. A call with no source, a bad source name and a timestamp without a zone are refused.
- FAIL when the selected source returns no entry for a dictation inside the interval or a call with no source is accepted or an unknown source name is accepted or a timestamp without a zone is accepted

### Failure Triage

1. Move the two dates one day out on each side and run step 4 again, because a timezone can shift a recording out of a narrow window.
2. Run `transcriber-cli dictations list --limit 1` and check that the `timestamp` of the newest dictation falls inside your interval.
3. Run `transcriber-cli history read dictations <id>` with the id from that list to check the record itself.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example dictation is not set up, so there is no saved source to sample.
- Undo: Select the dictation row in **Dictations**, press Control-X and confirm **Delete** in the **Delete dictation** alert.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`command-line/history-sample.md`](../../feature-catalog/command-line/history-sample.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Command line
- Playbook ID: MUE-179
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `command-line/history-sample.md`
