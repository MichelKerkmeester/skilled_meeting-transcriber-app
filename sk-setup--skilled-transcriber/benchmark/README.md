---
title: "sk-setup-skilled-transcriber Benchmark Layout"
description: "Layout for setup and routing runs of the local skill."
trigger_phrases:
  - "sk-setup-skilled-transcriber benchmark"
  - "local skill benchmark layout"
version: 1.0.0.0
---

# sk-setup-skilled-transcriber Benchmark Layout

What running the playbook produces and where the run folder lives.

---

## 1. OVERVIEW

`benchmark/reports/` holds one folder per run, named `<YYYY-MM-DD>--<subject>--<variant>`. The reports index lists each run. No run is written before a scenario actually runs.

### Related documents

- [`reports/README.md`](./reports/README.md): the run index and storage rule.
- [`../manual-testing-playbook/manual-testing-playbook.md`](../manual-testing-playbook/manual-testing-playbook.md): the scenarios.
