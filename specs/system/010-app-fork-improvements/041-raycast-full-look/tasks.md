---
title: "Tasks: Phase 41: raycast-full-look"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast full look tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 41: raycast-full-look

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`C` is the clone `~/transcriber-recovery/041`. `W` is the work folder `~/transcriber-recovery/041-work` with its scripts, briefs, worker logs, gate logs and renders.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the Raycast `DESIGN.md` in full, the mapping ledger, the theme and the cli-pi SKILL.md. Verify: `route -n get default` shows `en0`.
- [x] T002 Clone main at `250fa18` into C and APFS-copy the 039 cache to `~/Library/Caches/transcriber-fork-recovery-041` without its module caches. Verify: `W/logs/gate-baseline.log` prints `1958 tests in 167 suites passed`.
- [x] T003 Write `neutral-accent-tests.swift` and register it in `TEST_FILTERS`, the core CI shard, the tests README and `fork-delta.txt`; run it on the old source. Verify: `W/logs/red.log` fails with 30 issues in 4 tests.
- [x] T004 Write the sidebar edge test; run it on the old layout. Verify: `W/logs/red-sidebar.log` fails with 4 issues, the content starting at -72 points.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Theme: Mist accent, Iron label, Ash switch, coral, amber, green and blue roles; palette without overrides (`theme.swift`, `accent-palette.swift`).
- [x] T011 Remove the presets, the setting, the config key, the picker and their wiring (`models.swift`, `settings-options.swift`, `settings-definitions.swift`, `controller.swift`, `settings-view.swift`).
- [x] T012 Replace every raw system hue on a view with a ledger role; coral for the indicator and notch live state (`recording-indicator-palette.swift` and 15 views). Verify: the grep audit prints no system hue.
- [x] T013 Bundle Inter 4.1, register it with tabular figures, move the scale to Raycast sizes and cap weight at semibold (`app-fonts.swift`, `resources/fonts/`).
- [x] T014 Pin the sidebar column behind a hairline (`dashboard-root-view.swift`). Verify: the sidebar test passes.
- [x] T015 Rewrite `mapping.md` (22-role map, color ledger, type scale, rule ledger) and append the Skilled Transcriber extension to `raycast/DESIGN.md`.
- [x] T016 Move the existing tests to the single neutral accent (color roles, mode style, window appearance, models, indicator, metrics, typography).
- [x] T017 [P] Worker B updates `design-system.html`. Verify: no old hex, Nunito or preset left; em dash entity count unchanged at 9.
- [x] T018 By hand: catalog and playbook theme entries, `AGENTS.md`, `docs/typography.md`, design README, source and script READMEs, screenshot indexes, fork records, history.
- [x] T019 Review fixes: the green success button kind removed; Processing status amber, not accent; meeting media glyph on a text role.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate from the final tree. Verify: `gate-final-1.log` 1 issue in a dictionary CLI notification test; `gate-final-2.log`, `gate-final-3.log` and `gate-final-4.log` print `1958 tests in 168 suites passed`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/logs/build.log` ends with the `ok` line.
- [x] T032 Checkers. Verify: anchors 1, playbook 0, convention 21 and 0, as at baseline, after repointing 74 shifted anchors.
- [x] T033 Redraw the Dark set and review it. Verify: `W/logs/render-3.log` prints `wrote 91 pictures`.
- [x] T034 Write `layout-proposal.md`.
- [x] T035 Write `scratch/041.patch`. Verify: `git apply --check` on a fresh checkout of `250fa18` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Proposal: `layout-proposal.md`.
- Predecessor: `../039-dark-only-raycast/`, whose role map, ledger and suites this packet extends.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A blocked task stays `[B]` with the reason and the evidence beside it.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-009)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: Inter 4.1, the clone cache, the OpenScale worker route
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile in the gate build; the convention checker reports 21 for the sources and 0 for the tests, as at baseline
- [x] CHK-011 [P0] The new suite and the sidebar test fail on the old source and pass after
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed from the final tree; the 9 missing baseline names are removed or renamed accent tests
- [x] CHK-022 [P1] Edge cases: seven stored accent values, a file loaded through the config store, a removed setting applied, content wider than the sidebar column, collapse and zoom widths
- [x] CHK-023 [P1] Pictures reviewed: meetings list, meeting notes, timeline, settings appearance, buttons, segmented switch, switch, sidebar
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, private path or real person in the code, docs or pictures; fixtures are invented and the render uses a temporary home
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook, fork records, design reference, AGENTS.md and history follow the change
- [x] CHK-042 [P2] The layout proposal lists open questions for the operator
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-11
<!-- /ANCHOR:summary -->
