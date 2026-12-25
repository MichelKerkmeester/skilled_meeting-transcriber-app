---
title: "MUE-096 -- Custom LLM endpoint"
description: "This scenario checks Custom LLM endpoint for MUE-096: the Custom LLM rows appear in Meeting Summaries and the API format choice swaps the endpoint and key placeholders"
version: 1.0.0.0
---

# MUE-096 -- Custom LLM endpoint

---

## 1. OVERVIEW

This scenario checks the rows that **Custom LLM** adds to **Meeting summaries** and how **API format** changes the placeholders of **Endpoint** and **API key**. It also adds one header row and removes it again. Sending notes to a server is not tested here, because that needs a server the user runs, which the blocker names.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- **Custom LLM** holds no endpoint, no model and no key, so its fields show their placeholders.
- The service named in the **Summary provider** pop-up is written down for Undo.
- Note the original **API format** before step 3. It must be **OpenAI-compatible** (raw value `openai`) for the expected placeholders. Record `SKIP` instead when **Anthropic Messages** (raw value `anthropic`) or another format is saved.

- Feature ID: MUE-096
- Feature Name: Custom LLM endpoint
- Scenario Objective: The **Custom LLM** rows appear, a header row can be added and removed and **Anthropic Messages** swaps both placeholders.
- Exact Prompt: `I want to point meeting notes at my own OpenAI-compatible server and see the fields I must fill.`

### Exact Command Sequence

1. Click **Settings** in the sidebar.
2. Click the **Meetings** tab in the Settings page's section navigation.
3. Click the **Summary provider** pop-up and choose **Custom LLM**.
4. Read the rows from **API format** down to **Model**.
5. Click **HTTPS setup** and read the note under it.
6. Click **Add header**.
7. Click the trash button beside the new fields, whose help reads **Remove header**.
8. Click the **API format** pop-up and choose **Anthropic Messages**.

### Expected Signals

- Step 3: **API format** appears in the first row under **Summary provider** and shows `OpenAI-compatible`.
- Step 4: **Endpoint** is empty with the placeholder `http://localhost:8080/v1` and **API key** is empty with the placeholder `Optional for local servers`. The rows **API key command**, **Headers** and **Model** are there too.
- Step 5: the note asks for HTTPS with a certificate trusted by the Mac and names a reverse proxy such as Caddy.
- Step 6: two empty fields appear with the placeholders `Header name` and `Value`.
- Step 7: the two fields are gone.
- Step 8: **Endpoint** now shows the placeholder `https://api.anthropic.com` and **API key** shows `Required for Anthropic API`.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the six Custom LLM rows appear, a header row can be added and removed and **Anthropic Messages** swaps both placeholders
- FAIL when a Custom LLM row is missing, **Add header** adds no field or the placeholders keep the OpenAI values after choosing **Anthropic Messages**

### Failure Triage

1. Check that **Endpoint** and **API key** are empty, because a saved value hides its placeholder.
2. Choose another service in **Summary provider** and back to **Custom LLM**, then read the rows again.
3. Open **HTTPS setup** again and check whether the note mentions a trusted certificate.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a Custom LLM endpoint or key is already saved or the original API format is not **OpenAI-compatible**.
- Undo: remove any header row you added with its trash button, restore the original **API format** noted before step 3 and choose the noted service in the **Summary provider** pop-up.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/custom-llm-endpoint.md`](../../feature-catalog/summaries-and-templates/custom-llm-endpoint.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-096
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/custom-llm-endpoint.md`
