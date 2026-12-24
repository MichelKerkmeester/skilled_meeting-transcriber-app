---
title: "Checklist: veil-port-calendar-accounts"
description: "The working checklist for phase 098: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port calendar accounts checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-calendar-accounts

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The Graph read client exists and its fixture tests pass. Evidence: `app/native/sources/native-app/microsoft-calendar-client.swift` is new with the provenance line and `MicrosoftCalendarClientTests` passed 8 tests in `scratch/focused-build.log` and in `scratch/focused2.log`.
- [x] CHK-102 The account loop dedupes and collects per-account errors. Evidence: `app/native/sources/native-app/calendar-client.swift` holds `CalendarAccountLoop` and `CalendarAccountLoopTests` passed its dedupe, collision and failing-account tests in `scratch/focused2.log`.
- [x] CHK-103 Write scopes stay off without consent and the refusal tests pass. Evidence: `CalendarWriteConsentStore` defaults every account to off, both provider scope helpers omit the write scope when editing is false, both write clients and the editing models refuse without consent, and `CalendarAccountsControl` shows the consent rows and the not-configured state. The refusal tests passed in `scratch/focused-build.log` and `scratch/focused2.log`.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused2.log` reports 59 tests in 9 suites passed, `scratch/gate1.log` and `scratch/gate2.log` each report 3253 tests in 303 suites passed and `gate exit=0`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=d36e185f781d5c8e81e4a031f1153190f427bce2` and ends with the signed staging `ok` line and `build exit=0`.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: the closing strict validator run printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`.
- [ ] CHK-193 Operator rows, deferred to the operator. Operator items left unticked: the written licence grant from the Veil owner before any push, the push go-ahead, the Microsoft Graph app registration and client id, the Google and Microsoft consent screen changes for write scopes, and the manual check in the running app of the calendar account rows and consent controls.
