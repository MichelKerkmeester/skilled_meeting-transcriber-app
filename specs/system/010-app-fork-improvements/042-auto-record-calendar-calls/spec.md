---
title: "Feature Specification: Phase 42: auto-record-calendar-calls"
description: "With calendar auto-record on, a detected call whose room matches a calendar event starts recording without the prompt, late joins included, and the Aside browser is read for meeting URLs like the other Chromium browsers."
trigger_phrases:
  - "auto record calendar calls"
  - "phase 42 auto record"
  - "aside browser meeting detection"
  - "calendar call auto record"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 42: auto-record-calendar-calls

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-11 |
| **Branch** | none; built in the clone `~/transcriber-recovery/042` at `250fa18` and handed back as `scratch/042.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 42 of 42 |
| **Predecessor** | 041-raycast-full-look |
| **Successor** | None |
| **Handoff Criteria** | The patch applies to `250fa18` with `git apply --check`, the gate passes twice, `fork.sh build` prints its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the calendar auto-record decision, the detected-call auto-record path, the browser allowlists used for meeting detection, and the tests that pin them. The 15 second prompt, the suppression rules for calls that match no calendar event, theme and colors are untouched. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Nested repo main at `250fa18`.
- A theme restyle runs in another clone; this patch stays out of theme files and the accent picker.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
A call in the Aside browser started about ten minutes after its calendar event. Skilled Transcriber did not know Aside as a browser, so it raised a generic "Meeting" candidate with no room URL and asked. The prompt dismissed itself after 15 seconds, the calendar suppression held for good, and the call went unrecorded. "Auto-record calendar meetings" only starts on its own when no call is detected and only within 600 seconds of the event start, so a call that is already running always asks.

### Purpose
When the operator turns on calendar auto-record, a call that is the calendar meeting records on its own, whatever the platform and however late it joins, while calls that match no event still ask.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/042   (baseline recorded for 250fa18)
Test run with 1958 tests in 167 suites passed
```
At `250fa18`, `autoRecordDecision` returns `askBeforeRecording` whenever a call is detected, and `autoRecordDetectedMeetingIfEnabled` starts only for platforms in `autoRecordDetectedMeetingPlatforms`, which has no Settings control. `MeetingCalendarAssociation.matches` needs a room URL, and `at.studio.AsideBrowser` is in no browser list.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The detected-call path starts recording without the prompt when calendar auto-record is on and `matchingCalendarEvent(for:)` finds an event, on any platform.
- The calendar-start path records the detected call instead of asking when that call's room matches the starting event.
- `at.studio.AsideBrowser` joins the meeting browser lists, so its active tab URL is read through ScriptingBridge.
- Tests first, gate twice, build, patch.

### Out of Scope
- The 15 second prompt and the suppression of calls that match no event.
- A description line under the toggle: the Settings row has none today, and the row lives in `settings-view.swift`, which the theme work is changing.
- Installing or checking the build in the running app.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scheduled-meeting-notification-policy.swift` | Modify | `recordDetectedCall` decision and `shouldAutoRecordDetectedCall` |
| `controller.swift` | Modify | Both auto-record paths use the policy |
| `meeting-detector.swift`, `meeting-candidate-resolver.swift`, `browser-meeting-activity-collector.swift`, `settings-options.swift` | Modify | Aside listed as a meeting browser |
| Three test files | Modify | Policy, late join and Aside tests |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | With calendar auto-record on, a detected call that matches a calendar event starts recording without the prompt on any platform; with it off, or with no matching event, the prompt stays |
| REQ-002 | The calendar-start path records a detected call whose room matches the starting event instead of asking |
| REQ-003 | A call that joins after the start window, while its event still runs, still records |
| REQ-004 | No second recording starts while one runs; one automatic attempt per detected session; a failed start falls back to the prompt |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Aside is recognized as a meeting browser wherever the other Chromium browsers are listed for meeting detection |
| REQ-006 | The gate passes twice and `fork.sh build` prints its `ok` line |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The new tests fail to build on the `250fa18` sources and pass after the change.
- **SC-002**: The gate passes twice from the final tree with the counts recorded in `implementation-summary.md`.
- **SC-003**: `git apply --check` of `scratch/042.patch` on a fresh `250fa18` checkout exits 0.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A call in another room while an event runs records by mistake | An unwanted recording | Matching needs the call's room URL to equal the event's room; a call without a URL never matches |
| Risk | Reading Aside's tab URL needs macOS Automation consent | Without consent the call stays URL-less and keeps the prompt | Same consent path as Chrome; a denied probe already reports a failure and invents no meeting |
| Dependency | The theme clone edits `settings-options.swift` near the accent presets | A merge conflict | The Aside line sits beside Brave, eight lines above the presets |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- A calendar-proximity candidate with no room URL, as in the observed call before Aside was known, still asks, because the binding match is by room. Whether such calls should also record is the operator's call.
<!-- /ANCHOR:questions -->
