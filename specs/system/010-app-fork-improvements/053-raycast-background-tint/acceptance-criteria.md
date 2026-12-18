---
title: "Acceptance Criteria: Phase 53: raycast-background-tint"
description: "The criteria the warm surface ladder satisfies at HEAD, each with evidence in this repository and the fixB lane verification."
trigger_phrases:
  - "raycast background tint acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 53: raycast-background-tint

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/053-raycast-background-tint
**Level:** 2
**Status:** Closed on 2026-12-18 in the fixB lane, manual checks in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the warm ladder, When the screens render, Then every surface, sheet, panel and the floating composer shows it | `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift:15-27` defines the primitives and `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:203-237` maps them, with `backgroundRaisedNSColor` at `:217`. `app/muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift:180`, `app/muesli-native/tests/muesli-tests/window-appearance-tests.swift:72` and `:102` pass in both gates, and the fixB lane retook the affected Appearance and recording-indicator renders | Met | - |
| AC-002 | REQ-002 | Given every text role, When it is measured on every surface, Then it reads 4.5:1 | `app/muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift:161` measures every text role on every surface and passes in both gates. `app/design-system/styles/mapping.md:262-288` records the contrast figures with tertiary lowest at 4.74:1 | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | `specs/system/010-app-fork-improvements/053-raycast-background-tint/implementation-summary.md:92-94` records the fixB lane build `ok` and both gates each `3179 tests in 290 suites passed` at head `c2dbdb47` | Met | - |
| AC-004 | REQ-004 | Given the theme, When the role map is read, Then they agree | `app/muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift:99` and `:141` pass in both gates, and `app/design-system/styles/mapping.md:33-61` holds the role map | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied | `app/assets/screenshots/screens/index.md:15` names Head `fb093240`. The fixB lane copied the four affected pictures and `check_set.py` printed `RESULT: PASS` with 219 linked pictures. The original handoff copied 113 and left `23-about-full` out | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | fixB lane checkers: catalog anchors 147 before and 147 after, playbook 0, convention 55 before and after, README images `RESULT: PASS` with `stale=0`. This clone's parent already carried those catalog and convention counts and this lane added no finding | Met | - |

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

Every criterion is met with cited evidence at HEAD and the fixB lane verification. Nothing was waived. Manual checks in the running app are deferred to the operator and stay unticked.
<!-- /ANCHOR:closure -->
