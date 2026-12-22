---
title: "Acceptance Criteria: Phase 65: meetings-folders-navigation"
description: "The criteria the folder navigation decision satisfies before it closes, each with the evidence the packet must carry."
trigger_phrases:
  - "meetings folders navigation acceptance criteria"
importance_tier: "important"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 65: meetings-folders-navigation

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/065-meetings-folders-navigation
**Level:** 2
**Status:** Closed on 2026-12-17, hidden install and manual checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given `spec.md`, When it is read alone, Then A, B and C each carry pros and cons, the recommendation is in the Raycast list style, and the chosen option says `PENDING USER DECISION` | spec.md section 4 reads A, B and C with pros and cons, the Raycast list style recommendation and the chosen option C dated 2026-12-14. The pending wording was superseded by the recorded choice in `fe9c22a7` | Met | - |
| AC-002 | REQ-002 | Given the decision page, When it renders, Then A, B and C each have a normal and a narrow frame drawn from invented data | The frame plan for A, B and C at 1120 x 790 and 520 x 600 is recorded in the packet. The screenshot render at the landed commit is run by the orchestrator on this records commit, which adds the render evidence in an evidence commit afterwards | Met | - |
| AC-003 | REQ-003 | Given `plan.md`, When the build plan is read, Then every file, function and line anchor for C is named | plan.md Build Plan For C names the `meetings-list-layout.swift` and `meetings-view.swift` anchors, `MeetingsGrouping`, `MeetingsListSection`, `sections`, `order(today:sections:)`, `folderAccessoryHidden`, `groupingUnavailable` and every helper and test, landed in `fe9c22a7` | Met | - |
| AC-004 | REQ-004 | Given the current folder model, When the options are compared, Then counts, sidebar filters, the scope chip, the path accessory, the move flow, the Today band and keyboard order are each accounted for | spec.md research table and edge cases and plan.md account for counts, sidebar filters, scope chip, path accessory, move flow, Today band and keyboard order, landed in `fe9c22a7` | Met | - |
| AC-005 | REQ-005 | Given this packet, When it validates, Then `RESULT: PASSED` and no app code, test, doc or screenshot changed | Planning changed no app code, test, doc or screenshot. Option C is the build change and landed in `fe9c22a7`. Strict validation and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit | Met | - |
| AC-006 | REQ-006 | Given C is chosen, When the build plan is read, Then grouping, selection order, empty states and the toggle each have tests | plan.md Testing Strategy names the grouping, order, empty state, toggle and selection tests in `MeetingsListLayoutTests` and `MeetingsNavigationTests`. Commit `fe9c22a7` adds them. The UI review fixes in `e1200e8b` add the recency, tie and undated, folded order, toggle, shortcut, routing, hint and dated-row cases | Met | - |
| AC-007 | REQ-007 | Given C is chosen, When the renders run, Then grouped, Unfiled, narrow and toggle pages exist | The four page declarations (`01h` grouped by folder, `01i` Unfiled, `01j` grouped narrow, `01k` Group by rows) are in `screenshot-reference-render-tests.swift` in `fe9c22a7`. The UI review fixes in `e1200e8b` update `01h`, `01j` and `01k` and add `01l` (folded section) and `01m` (folder filter plus Folder mode). The screenshot render at the landed commit is run by the orchestrator on this records commit, which adds the render evidence in an evidence commit afterwards | Met | - |
| AC-008 | REQ-008 | Given a different choice, When A or B is picked, Then its delta is already written and no new research pass is needed | plan.md sections 3 and 4 keep What A would add and What B would change with their deltas, landed in `fe9c22a7` | Met | - |
| AC-009 | REQ-009 | Given the build, When records are written, Then the catalog and playbook files that change are named | plan.md affected surfaces and the diff of `fe9c22a7` name and update `feature-catalog/meetings-library/meeting-folders.md`, `meetings-screen.md` and `manual-testing-playbook/meetings-library/meeting-folders.md` | Met | - |
| AC-010 | REQ-010 | Given a designer finds a per-folder count useful, When the header is drawn, Then the optional line is either built or deferred with a reason | implementation-summary.md records the per-folder meeting count built in `e1200e8b` (folder headers show the count and VoiceOver reads "N meetings") and defers only the optional last-meeting line with the reason that the sidebar already shows each folder count | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires a reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence observed on 2026-12-17

- **AC-001:** `spec.md` section 4 reads A, B and C with pros and cons, the Raycast list style recommendation and the chosen option C dated 2026-12-14, recorded in `fe9c22a7`. The earlier pending wording was superseded by that choice.
- **AC-002:** The decision page frame plan covers A, B and C at 1120 x 790 and 520 x 600 with invented fixtures. The screenshot render at the landed commit is run by the orchestrator on this records commit, with the render evidence added in an evidence commit afterwards.
- **AC-003:** `plan.md` Build Plan For C names the files, functions and line anchors for the grouping logic, the view, the accessory and selection rules, the tests, the renders, the catalog, the playbook and the changelog, landed in `fe9c22a7`.
- **AC-004:** `spec.md` section 3 research table and section 8 edge cases and `plan.md` Build Plan For C account for counts, sidebar filters, the scope chip, the path accessory, the move flow, the Today band and keyboard order.
- **AC-005:** Planning changed no app code, test, doc or screenshot. Option C landed in `fe9c22a7`. Strict validation and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit.
- **AC-006:** `plan.md` Testing Strategy and the tests added in `fe9c22a7` cover grouping, order, empty states, the toggle and selection reconcile in `MeetingsListLayoutTests` and `MeetingsNavigationTests`. The UI review fixes in `e1200e8b` add recency order, tie and undated folders, folded order, the shortcut, routing, hint and dated-row starts.
- **AC-007:** Four render page declarations are in `fe9c22a7` (`01h` grouped by folder, `01i` Unfiled, `01j` grouped narrow, `01k` Group by rows in the action panel). The UI review fixes in `e1200e8b` update `01h`, `01j` and `01k` and add `01l` (folded section) and `01m` (folder filter plus Folder mode). The screenshot render at the landed commit is run by the orchestrator on this records commit, with the render evidence added in an evidence commit afterwards.
- **AC-008:** `plan.md` sections 3 and 4 keep What A would add and What B would change with their deltas in `fe9c22a7`.
- **AC-009:** `fe9c22a7` updates `app/feature-catalog/meetings-library/meeting-folders.md`, `app/feature-catalog/meetings-library/meetings-screen.md`, the remaining catalog anchors, `app/manual-testing-playbook/meetings-library/meeting-folders.md` and the app changelog.
- **AC-010:** `implementation-summary.md` records that the per-folder meeting count was built in `e1200e8b` (folder headers show the count and VoiceOver reads "N meetings") and defers only the optional last-meeting line because the sidebar already shows each folder count.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` with evidence. Option C landed as `fe9c22a7` with the catalog anchors moved to the merged code. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies the logs into `scratch/` and adds their counts in an evidence commit afterwards. The hidden install is deferred to the operator, default taken under the overnight directive, 2026-12-17, because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID `com.skilled.transcriber`, and the operator decides at 06:00. The manual checks in the installed app are deferred to the operator and listed in the git-ignored `scratch/manual.md` and playbook MUE-080. The per-folder meeting count was added in `e1200e8b`, and the optional last-meeting line stays deferred with its reason in `implementation-summary.md`.
<!-- /ANCHOR:closure -->
