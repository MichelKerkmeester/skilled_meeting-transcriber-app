---
title: "sk-code-skilled-transcriber Benchmark Reports"
description: "Index of benchmark runs for the Skilled Transcriber sk-code surface, one row per completed run folder."
trigger_phrases:
  - "sk-code-skilled-transcriber benchmark reports"
  - "transcriber surface run index"
importance_tier: "normal"
contextType: "general"
version: 1.0.0.0
---

# sk-code-skilled-transcriber Benchmark Reports

Curated index of completed runs, newest first. Raw run evidence stays inside each run folder.

---

## 1. OVERVIEW

Each row is one complete run folder. The recorder is the sole run-folder writer. It validates the `scenario_id,verdict,reason,evidence` input CSV and writes `results.csv`, `README.md` and `source.md`. A run whose result changes gets a new folder.

---

## 2. RUN INDEX

| Executed | Folder | Runtime | Result | Verdict | Source |
|---|---|---|---|---|---|
| none yet | - | - | - | - | - |

---

## 3. STORAGE RULE

Run folders are named `<YYYY-MM-DD>--manual-testing-playbook--<variant>`, dated by execution. A routing-scoped run uses `<YYYY-MM-DD>--manual-testing-playbook--routing/`, substituting the actual execution date when the run occurs. The recorder writes the folder and its index row. No run is invented here.
