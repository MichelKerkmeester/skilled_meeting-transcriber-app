---
title: "MUE-097 -- Ollama and LM Studio servers"
description: "This scenario checks Ollama and LM Studio servers for MUE-097: the Ollama and LM Studio rows show their default server addresses and a re-summary reaches the local Ollama server"
version: 1.0.0.0
---

# MUE-097 -- Ollama and LM Studio servers

---

## 1. OVERVIEW

This scenario checks the **Ollama URL** and **LM Studio URL** rows in **Meeting summaries** and one re-summary through the Ollama server on this Mac. The re-summary must finish without an alert and the notes must keep their template headings. A local server that is not running is the one thing that stops it.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend

Preconditions:
- Skilled Transcriber is installed and open.
- Ollama runs on this Mac and holds the `qwen3.5` model.
- A fixture recording is in the library. Record the fixture script through the app or use the fixture recording.
- The service named in the **Summary provider** pop-up is written down for Undo.
- Before step 3, **Ollama URL** is `http://localhost:11434`, **Ollama Model** is `qwen3.5`, **LM Studio URL** is `http://localhost:1234` and **LM Studio Model** is empty. These code defaults are required for the expected signals. Record `SKIP` instead when any value is customized.

- Feature ID: MUE-097
- Feature Name: Ollama and LM Studio servers
- Scenario Objective: Both local server rows show their defaults and a re-summary of the fixture recording with **Ollama** finishes without an alert.
- Exact Prompt: `I want to send meeting notes to the Ollama server on my Mac and see the notes it writes.`

### Exact Command Sequence

1. Click **Settings** in the sidebar.
2. Click the **Meetings** tab in the Settings page's section navigation.
3. Choose **Ollama** in the **Summary provider** pop-up and read the two rows under it.
4. Choose **LM Studio** in the **Summary provider** pop-up and read the two rows under it.
5. Choose **Ollama** in the **Summary provider** pop-up, then click **Meetings** in the sidebar.
6. Open the fixture recording.
7. Press Command-K, choose **Regenerate with** and then **Use Settings (Ollama)**.
8. Wait a few seconds, then read **Notes**.

### Expected Signals

- Step 3: **Ollama URL** shows `http://localhost:11434` and **Model** shows `qwen3.5`.
- Step 4: **LM Studio URL** shows `http://localhost:1234` and **Model** is empty with the placeholder `Select a loaded LM Studio model`.
- Step 7: the menu holds **Use Settings (Ollama)** and an **Ollama** submenu that reads **qwen3.5 (default)**.
- Step 8: no alert is on screen and the notes still show the template headings.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when both URL rows show their defaults, the meeting menu offers **Use Settings (Ollama)** and the re-summary ends with the notes still under their template headings and no alert
- FAIL when a URL row is missing or shows another address, the menu lacks **Use Settings (Ollama)** or an alert named **Couldn't Save Summary** appears after the re-summary

### Failure Triage

1. Check that Ollama answers on this Mac and holds the `qwen3.5` model.
2. Read the **Ollama URL** row. If it differs from the noted value, record `SKIP` rather than overwriting a customized URL. Restore the noted provider and any URL actually changed during triage.
3. Open the meeting again and repeat the re-summarize once before reporting a failure.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Ollama is not running on this Mac with the `qwen3.5` model or a saved local URL or model differs from the code defaults.
- Undo: choose the noted service in the **Summary provider** pop-up and restore any URL actually changed during triage to its noted value. Delete the fixture recording after every run, whether you recorded it for this run or reused an earlier fixture: open it, press Command-K, choose **Delete meeting…** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/local-llm-servers.md`](../../feature-catalog/summaries-and-templates/local-llm-servers.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-097
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/local-llm-servers.md`
