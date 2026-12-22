---
title: "Acceptance Criteria: Phase 37: screenshot-reference"
description: "The criteria the screenshot reference packet satisfies before it closes, each one met with the evidence observed on the main tree at the installed HEAD."
trigger_phrases:
  - "screenshot reference acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 37: screenshot-reference

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/037-screenshot-reference
**Level:** 2
**Status:** Complete
**Date:** 2026-12-11
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the render suite, When it runs, Then it draws from a temporary store and config only and refuses the real home | The suite's `#require` stops when the home folder is the real one; `render.sh` sets `CFFIXED_USER_HOME` to a fresh `mktemp -d` folder; every fixture name in the harness is invented; no window of the running app was captured and `status.sh` was not run | Met | - |
| AC-002 | REQ-002 | Given the install row on main, When the set is drawn, Then it comes from that HEAD and the header names it | `shots-work/logs/final.log` prints `head: 62dd209d0d46ca1a736041ba9cc7d2d7a17daa4c`; `git diff --stat 86611c6 62dd209` touches only the history file, whose row names `86611c6` as installed; the bundle binary is dated 08:08:29 and passes `codesign --verify --deep --strict`; both index headers carry Head, tree and installed lines | Met | - |
| AC-003 | REQ-003 | Given the published folder, When it is checked, Then every link resolves, every PNG is linked and the contact sheet count equals the file count | `python3 scratch/check_set.py transcriber-app/assets/screenshots` prints `pngs=273 linked=273 missing_links=0 unlinked=0`, `contact_sheet_images=273 contact_sheet_missing=0`, `RESULT: PASS` | Met | - |
| AC-004 | REQ-004 | Given every picture, When its luminance variance is measured, Then none falls below the blank floor | The same run prints `blank=0 floor=20.0 lowest=160.9 (components/light/text-button.png)` | Met | - |
| AC-005 | REQ-005 | Given the harness in the repo, When the set is redrawn and the gate runs, Then both pass | The final render prints `Test run with 1 test in 1 suite passed` and `wrote 273 pictures`, every manifest row `stable`; the gate on the main tree prints `1955 tests in 165 suites passed` with the suite skipped, against a baseline of `1954 tests in 164 suites passed`; the convention checker prints `convention tests: violations=0` | Met | - |
| AC-006 | REQ-006 | Given a surface the harness cannot draw, When the index is read, Then it is listed with its reason | `screens/index.md`, section Not captured, seven rows: AppKit menus, onboarding steps 5 to 7, the private notch views, the floating transcript panel, hover and press looks, native panels, a live chat answer and agent terminal | Met | - |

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
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met on the main tree at `62dd209`, with the new files left uncommitted for the operator.
<!-- /ANCHOR:closure -->
