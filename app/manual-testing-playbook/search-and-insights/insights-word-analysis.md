---
title: "MUE-145 -- Insights word analysis"
description: "This scenario checks Insights word analysis for MUE-145: the Meetings chip row keeps the fixture content words and drops speaker labels, and a Dutch question still reaches the fixture meeting."
version: 1.0.0.0
---

# MUE-145 -- Insights word analysis

---

## 1. OVERVIEW

This scenario checks the two word chip rows on the Insights screen, which count the words of dictations and meeting transcripts after dropping stop words, single letters and speaker labels. It then asks a Dutch question in chat, which is where the analyzer's language lists are used a second time to drop a question's own filler words before retrieval. The words a person reads in those chip rows, and the meeting an answer cites, are the only visible part of the analysis.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend, api-key

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording exists in the library and its meeting shows **Completed**, so its transcript is stored.
- A cloud meeting AI provider with a key is configured in settings, so **Chat** can answer.
- A dictation exists that holds the word `lantern`.
- The period picker is left at its default **30 days**.
- The fixture recording and that dictation are the only records inside the range, so the chip rows are built from them alone.

- Feature ID: MUE-145
- Feature Name: Insights word analysis
- Scenario Objective: The Meetings chip row carries the fixture content words and no label, and the Dutch question is answered from the fixture meeting.
- Exact Prompt: `I want to see which words come up most in my meetings and then ask about them in Dutch.`

### Exact Command Sequence

1. Open Skilled Transcriber, click **Meetings** in the sidebar and click the **words** figure.
2. Scroll to **Most-used words** and read the **Meetings** chip row.
3. Look for the fixture words and for any speaker label.
4. Read the count beside `kestrelite` in the Meetings chip row.
5. Click **Back to Meetings**, then click **Chat** in the sidebar.
6. Type `@` into the composer and choose the fixture meeting from the list.
7. Type `Wat is het besluit over de Kestrelite frames?` and press Return.
8. Read the answer and the source card under it.

### Expected Signals

- Step 1: the Insights screen opens with the **Meetings** then **Insights** breadcrumb header.
- Step 2: the card is titled **Most-used words** with a **Dictations** chip row and a **Meetings** chip row.
- Step 3: `kestrelite`, `frame`, `lantern` and `south` appear in the **Meetings** chip row, which shows a plural as its singular, and the word `speaker` does not appear in either row.
- Step 4: the chip shows the number of times that word was used and its accessibility label reads it out.
- Step 5: the chat window opens with the composer at the bottom, showing the placeholder `Ask about your meetings, @ a meeting, / for skills…`.
- Step 6: a chip naming the fixture meeting appears above the composer.
- Step 7: the question appears as a sent message and an answer follows after a short wait.
- Step 8: open the source list under the answer and click one passage. The card that opens has the button **Open in meeting**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the Meetings chip row holds the fixture content words with no label and the Dutch question is answered from the fixture meeting.
- FAIL when a speaker label appears in a chip row, a fixture content word is missing or the answer cites a meeting that does not hold the fixture words.

### Failure Triage

1. Click the refresh button in the Insights header, because a new recording reaches the chip rows only when the snapshot reloads.
2. Click **All time** in the range picker, because the default range may not cover the fixture recording.
3. Check that the fixture meeting shows **Completed** and has a transcript, because the chip rows count a finished transcript only.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting AI provider is configured, so **Chat** cannot answer.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`search-and-insights/insights-word-analysis.md`](../../feature-catalog/search-and-insights/insights-word-analysis.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Search and insights
- Playbook ID: MUE-145
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `search-and-insights/insights-word-analysis.md`
