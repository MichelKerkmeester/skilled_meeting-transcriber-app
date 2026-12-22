---
title: "Feature Specification: Phase 58: transcriber-cli-ui-inspection"
description: "A debug-gated transcriber-cli ui command group that has the running Skilled Transcriber picture, describe and drive its own windows, so an agent checks the real app without computer-use tools or a window picker prompt."
trigger_phrases:
  - "Skilled Transcriber cli ui inspection"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 58: transcriber-cli-ui-inspection

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-12 |
| **Branch** | main, built in the clone `~/transcriber-recovery/058`, rebased to `d81a564`, handed back as `scratch/058.patch`, and landed in the fresh public history `6ebeae95`, kept working by `093-settings-modal` in `7fc6926f` |
| **Parent Spec** | ../spec.md |
| **Phase** | 58 of 58 |
| **Predecessor** | 056-raycast-models-list |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `d81a564`, the gate passes twice, `fork.sh build` prints its `ok` line and the checkers hold the baseline |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: a new `ui` command group in `transcriber-cli`, its request and reply types in `TranscriberCore`, the in-app server started from the app delegate, tests, the fork registries, both catalogs and playbooks, the CLI reference, READMEs, the user guide and both changelogs. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `d81a564`.
- The existing CLI to app channel: distributed notices posted for immediate delivery, as the dictionary and speaker commands do.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Agents checked the real Skilled Transcriber window with macOS computer-use tools. An unsigned helper that captures the screen makes macOS ask "unknown is requesting to bypass the window picker", and harness renders do not show the live state.

### Purpose
Let the installed app, which already holds the Screen Recording and Accessibility grants, draw, read and drive its own windows on request from `transcriber-cli`, off by default and with no network listener.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate (85782c0, same code as d81a564)
Test run with 2099 tests in 194 suites failed after 118.586 seconds with 3 issues.   (MeetingHookRunner load flake)
$ checkers (85782c0)
anchors: violations=41   playbook: violations=0   convention: violations=0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- `ui snapshot`, `ui tree`, `ui focus`, `ui key`, `ui click`, `ui navigate` and `ui windows`, with `--json`, `--timeout` and `--app`.
- The gate: `TRANSCRIBER_UI_INSPECTION=1` or the default `TranscriberUIInspection`, read once at launch.
- Tests for parsing, gating, the tree and focus encoding, the snapshot and the client.
- Catalog entries, playbook scenarios, `references/cli-capabilities.md`, READMEs, the user guide and changelog bullets.

### Out of Scope
- A Settings toggle: the defaults key avoids touching the Settings screens other designers own.
- A live run against the installed app: launching Skilled Transcriber is barred by the brief.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The seven `ui` commands reach the running app over the existing notice channel and the app does the capture and input itself |
| REQ-002 | Off by default; with the gate off the app touches no window and answers `ui_inspection_disabled` |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Tests for argument parsing, gating and the tree and focus encoding |
| REQ-005 | Snapshots go only to the path given, with a warning, and never overwrite by default |
| REQ-006 | Catalogs, playbooks, CLI reference, READMEs and changelogs follow; checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `UIInspectionTests` passes inside both gate runs.
- **SC-002**: `git apply --check` of `scratch/058.patch` exits 0 on a fresh `d81a564`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Two Skilled Transcriber apps run (installed and a dev lane) | Both answer one request | `--app` targets a bundle id; replies use an exclusive rename so the first wins; an app that is off waits half a second |
| Risk | Any local process can post a request | It could drive the app or write a PNG | Off by default; reply files only in a `transcriber-ui-` folder; snapshots refuse existing files without `--force` |
| Risk | Not run against the installed app | A live difference from the in-process tests | The playbook scenario MUE-270 and IMP-005 cover the live run |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Open for the operator: should a Settings > Experimental toggle replace the `TranscriberUIInspection` defaults key? Left out of scope to keep the Settings screens untouched (section 3), and no later packet added such a toggle.
<!-- /ANCHOR:questions -->
