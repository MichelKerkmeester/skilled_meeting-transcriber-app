---
title: "Implementation Plan: Phase 58: transcriber-cli-ui-inspection"
description: "How the ui command group is built: shared types in TranscriberCore, an in-app server started from the app delegate, the CLI client and commands, tests, registries and docs, rebased to d81a564."
trigger_phrases:
  - "Skilled Transcriber cli ui inspection plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 58: transcriber-cli-ui-inspection

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, AppKit, ArgumentParser, Swift Testing |
| **Clone** | `~/transcriber-recovery/058` at `d81a564`; `~/transcriber-recovery/058-base` (clean `85782c0`, same code as `d81a564`) for the baseline; `~/transcriber-recovery/058-applycheck` for the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-058`, seeded from the 056 SwiftPM cache |
| **Work folder** | `~/transcriber-recovery/058-work`: gate, build, checker and mutant logs |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the sk-doc playbook validator |

### Overview
The command line posts one request as the distributed notice `com.skilled.transcriber.uiInspection.request` and waits for `reply.json` in a private temporary folder. The app answers in process: `cacheDisplay` of the window's frame view for a snapshot, the accessibility tree read in process, key and mouse events posted to its own queue.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate at `85782c0`: 2099 tests in 194 suites, failing only in the MeetingHookRunner load flake
- [x] Checker baseline: anchors 41, playbook 0, convention 0

### Definition of Done
- [x] The gate runs twice from the final tree
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] `scratch/058.patch` applies on `d81a564`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `transcriber-core/ui-inspection.swift` (new): channel names, the gate, the reply path rule, request and reply, tree, focus and snapshot results, window selector, screen names and key combo parsing.
- `native-app/ui-inspection-server.swift` (new): `UIInspectionServer` (listener, gate, bundle filter, exclusive reply write), `UIInspector` (snapshot, tree, focus, input), `AXReader` and the screen to tab mapping.
- `transcriber-cli/ui-command.swift` (new): the seven commands, the client and the failure codes.
- One line each in `app-delegate.swift` (start), `cli.swift` (subcommand and spec entries) and `scripts/fork.sh` (the suite).
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup
Clone, cache, find the CLI to app channel.

### Phase 2: Build
Core types, server, commands, tests, registries, catalogs, playbooks, references, READMEs, changelogs.

### Phase 3: Verify and hand back
Rebase to `d81a564`, gate twice, build, checkers, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `UIInspectionTests` (18 tests at HEAD): gate, reply path rule, notice payload, server off and on, bundle filter and first reply, tree frames, snapshot size and refusals, focus encoding, key and mouse events, tree encoding, combo, point, window and screen parsing, CLI requests, client reply, refusal and timeout, spec entries, plus the two review round 1 cases. The hand-back run printed 16 tests before review round 1 added two.
- Two mutants (gate ignored, reply overwrite) each failed the suite.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- None beyond the base commit. No worker agents were used.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The patch `scratch/058.patch` was retired with the patch workflow by `014-fork-model-switch` and the code landed in the fresh public history `6ebeae95`, so rollback is a revert of the landed commit on the fork branch. In the app, `defaults delete com.skilled.transcriber TranscriberUIInspection` and a relaunch switch the feature off.
<!-- /ANCHOR:rollback -->
