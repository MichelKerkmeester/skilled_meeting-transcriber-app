---
title: "sk-cli-skilled-transcriber Benchmark Artifacts"
description: "Benchmark inputs and run reports for sk-cli-skilled-transcriber, kept inside the skill folder."
trigger_phrases:
  - "sk-cli-skilled-transcriber benchmark"
  - "sk-cli-skilled-transcriber benchmark artifacts"
importance_tier: "important"
contextType: "general"
version: 1.0.0.0
---

# sk-cli-skilled-transcriber Benchmark Artifacts

> Inputs and reports for benchmarking `sk-cli-skilled-transcriber`, kept inside the skill folder.

---

## 1. OVERVIEW

This skill is measured against its manual testing playbook in [`../manual-testing-playbook/`](../manual-testing-playbook/): operator scenarios across operations, filing, notes and templates, safety, improvement and conversations, at least one per feature in [`../feature-catalog/`](../feature-catalog/). A run is recorded with `record-playbook-run.cjs`, which writes one dated folder under `reports/`. No run has been recorded yet.

---

## 2. LAYOUT

| Path | Contents |
|---|---|
| [`reports/`](./reports/) | One folder per run, indexed by `reports/README.md` |
