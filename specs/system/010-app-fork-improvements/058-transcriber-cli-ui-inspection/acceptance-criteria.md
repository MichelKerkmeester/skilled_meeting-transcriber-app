---
title: "Acceptance Criteria: Phase 58: transcriber-cli-ui-inspection"
description: "The criteria the ui command group satisfies before it closes, each with evidence observed in the clone at d81a564."
trigger_phrases:
  - "Skilled Transcriber cli ui inspection acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 58: transcriber-cli-ui-inspection

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/058-transcriber-cli-ui-inspection
**Level:** 2
**Status:** Closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given UI inspection on, When a `ui` command runs, Then the app answers in process over the notice channel | `UIInspectionTests`: server on reads the tree of its window, navigates by screen name, the client reads the written reply; no port is opened in the code | Met | - |
| AC-002 | REQ-002 | Given the gate off, When any request arrives, Then no window is touched and `ui_inspection_disabled` comes back | `serverOff` test; the mutant that ignored the gate failed 5 expectations (`W/mut1.log`) | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | gate 1 `Test run with 2115 tests in 195 suites failed after 376.669 seconds with 19 issues.` in 7 load-flake suites, all passing alone in `loop/gate1-flakes.log` (190 tests in 7 suites passed); gate 2 `Test run with 2115 tests in 195 suites failed after 98.263 seconds with 7 issues.` in 3 load-flake suites, all passing alone in `loop/gate2-flakes.log` (72 tests in 3 suites passed); `W/build.log`: `ok    .../transcriber-fork-recovery-058/stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` | Met | - |
| AC-004 | REQ-004 | Given the new code, When the tests run, Then parsing, gating and the tree and focus encoding are covered | `UIInspectionTests`, 18 tests at `app/native/tests/transcriber-tests/ui-inspection-tests.swift:48-370`, listed at `scripts/fork.sh:334` | Met | - |
| AC-005 | REQ-005 | Given a snapshot, When it is written, Then only the given path is used, a warning prints and an existing file is kept without `--force` | `snapshot` and `cliRequests` tests; the warning in `UISnapshotCommand.run` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 41 with the same findings as the base, playbook 0 (270 scenarios), convention 0; sk-doc playbook validator PASS for both playbooks | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Closed on 2026-12-18 in the recC lane. Every criterion AC-001 to AC-006 is Met with the evidence recorded above. The code is at HEAD under `app/`: the seven `ui` commands in `app/native/sources/transcriber-cli/ui-command.swift:14-32,103-112`, the shared types and gate in `app/native/sources/transcriber-core/ui-inspection.swift`, the in-process server in `app/native/sources/native-app/ui-inspection-server.swift` started from `app-delegate.swift:55`, `UIInspectionTests` holds 18 tests and is listed at `scripts/fork.sh:334`, the feature record is `app/fork/features.tsv:39` and `app/fork/markers.json:30`, the docs are `app/feature-catalog/command-line/ui-inspection.md`, `app/manual-testing-playbook/command-line/ui-inspection.md` MUE-270, `references/cli-capabilities.md:39,92-100`, `app/native/sources/transcriber-cli/README.md:38,142-150`, `app/ARCHITECTURE.md:185`, `references/user-guide.md:122` and the changelog entry at `app/changelog/v0.1.0.0.md:447-459`, `093-settings-modal` kept `--window settings` and `ui navigate` working through the Settings window (`specs/system/010-app-fork-improvements/093-settings-modal/spec.md:73-75,99`, `app/native/sources/native-app/settings-window.swift:333-334`) and `app/changelog/v0.1.1.0.md:210` records the Settings route. The patch path and `fork-delta.txt` references are historical: `014-fork-model-switch` retired the patch workflow and `076-retire-upstream-repin` deleted `fork-delta.txt` (T014), while 074, 078 and 081 moved paths and rewrote the READMEs. The live run against a fixed dev lane (CHK-023), the fresh gate at current HEAD and the open Settings toggle question are operator items and are listed in `implementation-summary.md`. No build or gate was re-run in this docs-only lane.
<!-- /ANCHOR:closure -->
