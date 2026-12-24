---
title: "Upstream Ideas: Reviewing the Upstream Project for Ideas Only"
description: "How to review upstream releases, issues and diffs for ideas worth porting by hand into this fork."
trigger_phrases:
  - "upstream ideas"
  - "review upstream releases"
  - "upstream project ideas"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# Upstream Ideas: Reviewing the Upstream Project for Ideas Only

The upstream project at the project it grew from is an ideas reference only. The fork's source is `app/` and it is edited directly. The base this fork was built from is upstream `v0.8.6`, noted here once.

---

## 1. OVERVIEW

### Purpose

How to review the upstream project for ideas worth porting by hand into Skilled Transcriber.

### When to Use

Read upstream release notes, issues and diffs occasionally for ideas or logic that would improve a feature this fork uses or add something new it wants. There is no schedule and no obligation to follow every upstream release.

---

## 2. HOW TO TAKE AN IDEA

Port the idea by hand into the fork's own code and tests. Follow the fork's code conventions in [`code-conventions.md`](./code-conventions.md) and keep every legal notice byte-identical: `LICENSE`, `app/LICENSE`, `app/NOTICE` and the package notices. Write new code and tests for the idea rather than copying upstream files wholesale.

---

## 3. LEAVE A TRACE

When an idea lands, record it in the feature catalog, the manual testing playbook and the app changelog. Add a row to `app/maintenance/features.tsv` and a marker in `app/maintenance/markers.json` when the feature adds a new literal of 16 bytes or more.

---

## 4. RELATED

- [`system-map.md`](./system-map.md): where the fork sits in the system
- [`../../app/maintenance/README.md`](../../app/maintenance/README.md): the fork layer, its records and its commands
