---
title: "Tasks: Phase 112: merged meetings browser"
description: "The task list for the merged meetings browser, one line per step, each done line naming its evidence."
trigger_phrases:
  - "merged meetings browser tasks"
  - "person card tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 112: merged meetings browser

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Review of the interrupted build

- [x] T001 The interrupted run's diff read against the brief, its gutted catalog, playbook and architecture versions replaced by the base versions and then updated by hand. Evidence: `git diff 40697b68` and the restored docs
- [x] T002 The compile repaired: the sidebar count formatter, the exhaustive Today scope switch, the browser context type, the main-actor person closure and the retired gallery types. Evidence: `scratch/build.log`
- [x] T003 The two failing gate tests repaired: the sidebar hit-area source check and the item menu convention, now on the browser's folder rows. Evidence: `scratch/gate1.log`
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Browser, header, sidebar and people

- [x] T004 The grouping switch, key, hint, preference and 15 grouping tests removed, and column 1 lists All meetings, Unfiled and the top-level folders. Evidence: `meetings-list-layout.swift`, `MergedMeetingsBrowserTests.mergedColumns`
- [x] T005 Day groups with folder chips for All meetings and Unfiled, subfolders then week and month groups inside a folder, compact rows in a parent column. Evidence: `FolderBrowserLogic.sections`, `MergedMeetingsBrowserTests.weeklySections`
- [x] T006 The width-driven default view, the picked view, Use as defaults and the one-time migration. Evidence: `MergedMeetingsBrowserTests.responsiveView`, `migrationKeepsSortAndSize`
- [x] T007 The one 40 point header with `MuesliPathBar`, its Menu panel parts, the meta figure, the slider and the view switch, and the foot path bar removed. Evidence: `meetings-folder-browser.swift`, render `01q-folder-browser-path-menu`
- [x] T008 The sidebar's folder tree removed, and folder drops move to the browser's rows. Evidence: `sidebar-view.swift`, `UpdateFailureGuidanceTests`
- [x] T009 Avatar stacks, preview chips, the person card with its three actions, the person filter chip and the Control-Command-P key. Evidence: `muesli-person-card.swift`, `MergedMeetingsBrowserTests.avatarOverflow`, `personFilterByIdentity`, `personKey`, render `01x-browser-person`
- [x] T010 The All meetings preview reads the library summary, and the figures line with the Privacy switch stays under the search row. Evidence: render `01y-browser-columns-root`, `01-meetings-list`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Design system and docs

- [x] T011 Columns browser, Path bar, Avatar stack and Person card registered in `components.json`, README entries naming Untitled UI, shadcn/ui, Radix and React Aria, and HTML specimens, and the Sidebar entry drops its folder rows. Evidence: `app/design-system/`, `DesignSystemManifestTests`
- [x] T012 Catalog, playbook, pending changelog, changelog index, ARCHITECTURE and test README aligned, catalog anchors re-pointed, checkers at baseline. Evidence: done-check docs leg
- [x] T013 Mockup copies use placeholder names and titles, and no third-party image is tracked. Evidence: done-check privacy leg
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Renders and verification

- [x] T014 Full render re-taken, the Group by render retired, five browser renders added, indexes and contact sheet updated and `check_set.py` passed with plain `python3`. Evidence: `scratch/render.log`, `scratch/check-set.log`
- [x] T015 Build prints its `ok` line on the final app tree. Evidence: `scratch/build.log`
- [x] T016 Two gate runs pass at or above 2928 tests. Evidence: `scratch/gate1.log`, `scratch/gate2.log`
- [x] T017 `scripts/done-check.sh` fails only on the manual and VoiceOver rows. Evidence: `scratch/done-check.log`
- [O] T018 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T018 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md` and the artboards in `mockups/`
- [x] CHK-103 [P1] The interrupted build's diff read and the checker baseline captured at `40697b68`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and browser metrics only in the new and changed code, no raw colour
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new native dropdown, menu, picker or context menu is added
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `MergedMeetingsBrowserTests` passes and is in `TEST_FILTERS`
- [x] CHK-121 [P0] `DesignSystemManifestTests`, `ItemContextMenuConventionTests` and `UpdateFailureGuidanceTests` pass
- [x] CHK-122 [P0] Two gate runs pass with zero failures at or above 2928 tests
- [x] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P1] No colleague name, meeting title or email address in a tracked file
- [x] CHK-131 [P1] No third-party reference image is tracked under the packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned
- [x] CHK-141 [P0] Design system manifest, README and HTML aligned
- [x] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] The new shared component file lives in `app/muesli-native/sources/muesli-native-app/`
- [x] CHK-151 [P1] Packet docs, scripts, mockups and scratch logs live in the packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks pass. The only open items are the operator's manual and VoiceOver rows in `scratch/manual.md`.
<!-- /ANCHOR:summary -->
