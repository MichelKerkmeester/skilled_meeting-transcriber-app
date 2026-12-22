---
title: "Feature Specification: Phase 37: screenshot-reference"
description: "A redrawable picture of every screen, panel and shared component of the installed Skilled Transcriber build, drawn from invented fixture data in Light, Dark and Ultra Dark and kept in the app's assets folder."
trigger_phrases:
  - "screenshot reference"
  - "phase 37 screenshot reference"
  - "Skilled Transcriber screenshots"
  - "Skilled Transcriber component pictures"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 37: screenshot-reference

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Complete |
| **Created** | 2026-12-11 |
| **Branch** | none; the harness is built in the clone `~/transcriber-recovery/shots`, the pictures land uncommitted in the main tree |
| **Parent Spec** | ../spec.md |
| **Phase** | 37 of 37 |
| **Predecessor** | 036-merge-and-land |
| **Successor** | None |
| **Handoff Criteria** | Every picture the indexes link exists, every PNG is linked, the contact sheet shows as many pictures as there are files, no picture is blank, and the harness run and the full gate pass on the captured HEAD |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: one render harness test file and its `TEST_FILTERS` entry in `scripts/fork.sh`, and the new folder `transcriber-app/assets/screenshots/` with its pictures, two index files and a contact sheet. Nothing else in the main tree changes. Nothing is committed, pushed or installed.

**Dependencies**:
- Phase 036 lands the merged 034 and 035 work on main and installs it. The pictures are drawn from that exact HEAD, so they match the installed build.
- The render cache `~/Library/Caches/transcriber-fork-recovery-shots`, an APFS clone of the 036 cache.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The forked app has no picture reference. A reviewer who wants to see what a page, a sheet or a shared control looks like in each theme has to launch the app, and the running app shows the operator's private meetings, so its windows cannot be published in this public repo.

### Purpose
Draw every page and component from code with invented data, in the layout the Skilled bots set uses for its terminal screen, so the set can be redrawn with one command whenever the design changes.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ ls transcriber-app/assets/screenshots   (main at 62dd209, before this packet)
ls: transcriber-app/assets/screenshots: No such file or directory
$ gate.sh on main's code, without the new filter
Test run with 1954 tests in 164 suites passed after 47.182 seconds.
```
The only earlier renders were the 035 build's private check pictures under `~/transcriber-recovery/035-work/renders/`, eight pages at two sizes, drawn by a harness that was never part of the repo.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add `screenshot-reference-render-tests.swift`, a suite that is off unless `TRANSCRIBER_SCREENSHOT_RENDER=1`, and name it in `TEST_FILTERS`.
- Draw every main window page in each of its states, every Settings section, every Models category, the onboarding steps, the sheets and the floating surfaces the harness can host, in Light, Dark and Ultra Dark.
- Draw a gallery of every shared component in its states.
- Write `screens/index.md`, `screens/contact-sheet.html` and `components/index.md` with a provenance header that names the captured HEAD and the installed build.

### Out of Scope
- Shots of the running app's windows, because they would show the operator's meetings.
- The status bar menu and other AppKit menus, which only draw while open in a live menu session.
- Any change to the app's own code.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Create | The render harness |
| `scripts/fork.sh` | Modify | `ScreenshotReferenceRenderTests` in `TEST_FILTERS` |
| `transcriber-app/assets/screenshots/` | Create | Pictures, indexes and the contact sheet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every picture is drawn from fixture data only; the harness refuses the real home and never reads the operator's library or config |
| REQ-002 | The pictures are drawn from the main HEAD that was built and installed, and the provenance header names it |
| REQ-003 | Every picture the indexes link exists, every PNG is linked, and the contact sheet count equals the PNG count |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | No picture is blank: each has pixel variance above a floor |
| REQ-005 | The set is redrawable with one documented command, and the full gate still passes with the harness in it |
| REQ-006 | A surface the harness cannot draw is listed in the index as not captured, with the reason |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `scratch/check_set.py` reports zero missing links, zero unlinked files, a contact sheet count equal to the file count and zero blank pictures.
- **SC-002**: The harness run ends with `Test run with 1 test in 1 suite passed`, and the full gate passes with the new filter.
- **SC-003**: The provenance header names the HEAD that `references/history-and-open-items.md` records as installed.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The 036 merge and install has to land first | No HEAD to capture from | Build and check the harness on the merged clone meanwhile; poll main for the install row |
| Risk | A view reads the home folder or the real config | Private data in a public picture | `CFFIXED_USER_HOME` points at a fresh temporary folder and the suite refuses the real home; every fixture name is invented |
| Risk | A view keeps moving, such as a waveform or a spinner | The picture differs per run | The harness marks such a picture `moving` in its manifest and the index says so |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocks the work.
<!-- /ANCHOR:questions -->
