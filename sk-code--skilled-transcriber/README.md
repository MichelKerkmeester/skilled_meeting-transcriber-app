---
title: "sk-code-skilled-transcriber: Skilled Transcriber sk-code surface"
description: "The private read-only sk-code TRANSCRIBER surface for the Skilled Transcriber app fork: what it covers, how routing works, how to verify it and related documents."
trigger_phrases:
  - "sk-code-skilled-transcriber"
  - "skilled transcriber sk-code surface"
  - "transcriber surface mode"
version: 0.1.3.0
---

# sk-code-skilled-transcriber: Skilled Transcriber sk-code surface

A private local `sk-code` surface for the Skilled Transcriber app fork. It carries the app-specific rules that the shared `sk-code` hub does not own and points at shared doctrine for everything generic.

---

## 1. OVERVIEW

### Purpose

`sk-code-skilled-transcriber` is the `sk-code TRANSCRIBER` surface for this repository. It holds the Swift, SwiftUI, testing, build, privacy, docs and script rules of the app fork. The mode is read-only evidence: `allowed-tools` lists `Read`, `Bash`, `Grep` and `Glob` only.

### What it covers

- Swift header, comment, divider, naming and language rules.
- The design system, component tiers and Finite Settings definitions.
- swift-testing conventions, the filtered gate and the screenshot render harness.
- Build, install and land rules.
- Privacy boundaries and docs alignment.
- App internals, debugging and verification.

### How routing works

`graph-metadata.json` declares `family: sk-code` and a `surface_detection` block with label `TRANSCRIBER`, role `specific`, repository path markers and content markers. The advisor reads `domains` and `intent_signals`. The shared `sk-code` hub reads the `surface_detection` block ahead of its `SKILLED` fallback. `ROUTER.md` holds the machine-readable `INTENT_SIGNALS` and `RESOURCE_MAP`.

### Related documents

- [`SKILL.md`](./SKILL.md): contract, detection markers and routing map.
- [`ROUTER.md`](./ROUTER.md): machine-readable intent signals, resource map and router pseudocode.
- [`graph-metadata.json`](./graph-metadata.json): advisor identity and surface detection.
- [`references/verification.md`](./references/verification.md): the checks before a completion claim.
- [`changelog/v0.1.0.0.md`](./changelog/v0.1.0.0.md): first release.
- [`manual-testing-playbook/manual-testing-playbook.md`](./manual-testing-playbook/manual-testing-playbook.md): routing and verification scenarios.
- [`benchmark/README.md`](./benchmark/README.md): run layout.
