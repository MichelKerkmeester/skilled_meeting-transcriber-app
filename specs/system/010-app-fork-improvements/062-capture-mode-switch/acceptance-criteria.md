---
title: "Acceptance Criteria: Phase 62: capture-mode-switch"
description: "The criteria the capture mode engine satisfies before it closes, each with evidence observed in the clone at branch capture-mode."
trigger_phrases:
  - "capture mode switch acceptance criteria"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 62: capture-mode-switch

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/062-capture-mode-switch
**Level:** 2
**Status:** Closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | FR1, FR2 | Given a calendar event, When nobody chose a mode, Then a meeting link records the call and no link records the room | `app/muesli-native/sources/muesli-core/meeting-capture-mode.swift:13-14,35-37,53-54,75` and the default-rule tests in `app/muesli-native/tests/muesli-tests/meeting-capture-mode-tests.swift:10` (26 tests in the file, three suites) | Met | - |
| AC-002 | FR3 | Given the setting, When it reads Automatic, Live meeting or In person, Then it resolves the same way the resolution path does | `app/muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift:699` defines the menu, `app/muesli-native/sources/muesli-native-app/models.swift:2334` holds the value, `meeting-capture-mode.swift:51-82` is `MeetingCaptureModeDefault.resolve` | Met | - |
| AC-003 | FR4 | Given a mode chosen on an upcoming event, When the recording starts, Then that mode is used and the choice is dropped | `app/muesli-native/sources/muesli-native-app/meeting-capture-mode-choices.swift:13-51` is the per-event memory, `muesli-controller.swift:790,2119` hold and mirror it | Met | - |
| AC-004 | FR5 | Given an in-person start, When the meeting runs, Then no system tap is opened and the transcript is the mic channel alone | `app/muesli-native/sources/muesli-native-app/meeting-capture-lifecycle.swift:59,162-166` skips the tap start, `meeting-session.swift:403` passes `captureMode.usesSystemAudio` | Met | - |
| AC-005 | FR6 | Given a live call, When the mode switches and switches back, Then both parts stay and the boundary is recorded | `app/muesli-native/sources/muesli-native-app/meeting-session.swift:562-589` is the switch, the three-segment ledger tests sit in `app/muesli-native/tests/muesli-tests/meeting-capture-mode-tests.swift` (`MeetingCaptureModeTraceTests` at `:79`) | Met | - |
| AC-006 | FR7 | Given a stored meeting, When `muesli-cli meetings` reads it, Then the mode and the ledger are in the JSON | `app/muesli-native/sources/muesli-cli/muesli-cli.swift:273,288` and `:322-323` read `MeetingRecord.captureMode` and `captureModeSegments`, the detail payload carries both at `:346-347` | Met | - |
| AC-007 | FR8 | Given the design step, When it reads the hook, Then it can read and set both the event choice and the live mode | `plan.md` section 5, `app/muesli-native/sources/muesli-native-app/muesli-controller.swift:10084,10104,10134` and `app-state.swift:254-256` hold the controller read and set hook and the observables | Met | - |
| AC-008 | NFR1, NFR2 | Given a refused switch, When the control re-reads, Then the mode is unchanged and nothing was written | `app/muesli-native/sources/muesli-native-app/meeting-session.swift:562-566,580-583` returns false before any ledger write, `app/muesli-native/sources/muesli-core/meeting-capture-mode.swift:170-172` writes nothing for one segment | Met | - |
| AC-009 | SC5 | Given the final tree, When the build, the gate and the release build run, Then all three pass | `implementation-summary.md` section 4 records `exit=0`, `gate exit=0` twice and the release ok line from the engine and UI hand-backs, at HEAD the four capture-mode suites are listed at `scripts/fork.sh:142-145` and the test file holds 26 tests with 13 in `meeting-capture-mode-control-tests.swift`. No build or gate was re-run in this docs-only lane | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Closed on 2026-12-18 in the recC lane. Every criterion AC-001 to AC-009 is Met with the evidence recorded above and re-checked at HEAD. The UI step built on the hook landed later in the same packet (`tasks.md` T030-T039 and the UI section of `checklist.md`, all checked) at `app/muesli-native/sources/muesli-native-app/meeting-capture-mode-control.swift:182`, `meetings-today-overview.swift:590`, `meeting-detail-chrome.swift:36,199-200` and `meeting-detail-view.swift:2402,2432`. Operator items remain unticked and are listed in `implementation-summary.md`: the manual in-app and VoiceOver checks of the control, the fresh build and gate runs at current HEAD, landing per goal D2, and the closing alignment record.
<!-- /ANCHOR:closure -->
