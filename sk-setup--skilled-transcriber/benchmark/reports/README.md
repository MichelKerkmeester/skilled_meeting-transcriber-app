---
title: "sk-setup-skilled-transcriber Benchmark Reports"
description: "Index of benchmark runs for the local skill setup, one row per completed run folder."
trigger_phrases:
  - "sk-setup-skilled-transcriber benchmark reports"
  - "local skill run index"
importance_tier: "normal"
contextType: "general"
version: 1.0.0.0
---

# sk-setup-skilled-transcriber Benchmark Reports

Curated index of completed runs, newest first. Raw run evidence stays inside each run folder.

---

## 1. OVERVIEW

Each row is one complete run folder. A run folder holds `verdicts.csv` with the header `scenario_id,verdict,reason,evidence`. A run whose result changes gets a new folder.

---

## 2. RUN INDEX

| Executed | Folder | Subject | Variant | Result | Verdict |
| --- | --- | --- | --- | --- | --- |
| 2026-12-25 | [2026-12-25--routing--mistral-5-flash-high](./2026-12-25--routing--mistral-5-flash-high/verdicts.csv) | routing | mistral-5-flash-high | 2 of 2 | PASS |

---

## 3. STORAGE RULE

Run folders are named `<YYYY-MM-DD>--<subject>--<variant>`, dated by execution.
