---
title: "Implementation Plan: Phase 48: raycast-layout-people"
description: "How the People screen joins the Raycast layout: store reads first, then the list logic and the shared avatar, the screen and its pane, tests, records, renders measured against the mockup and the patch."
trigger_phrases:
  - "raycast layout people plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 48: raycast-layout-people

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/048` at `31e36ad`; `~/transcriber-recovery/048-base` is a clean checkout for the checker baseline and the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-048`, its package checkouts copied from the 038 cache with an identical `Package.resolved` |
| **Work folder** | `~/transcriber-recovery/048-work`: scripts, logs, the mockup, before and after renders, comparison images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the anchor, playbook and convention checkers, the screenshot render, `measure.py` and `measure_x.py` against the mockup |

### Overview
The mockup CSS gives the numbers and the Raycast Style Reference the tokens behind them, following the values discipline of `sk-design`: each number traces to the mockup or a Style Reference token, or is named as a difference. The screen reuses the shared list pieces of the fidelity pass as they are: the search bar and scope chip, the row, the section header, the action bar, the action panel and its key handling.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Checker baseline from the clean tree: anchors 42, playbook 0, convention 21 and 0
- [x] Before render at `31e36ad`: `wrote 105 pictures`
- [x] Mockup read: `people.html` CSS and `people.png`

### Definition of Done
- [ ] The gate passes twice from the final tree
- [ ] `fork.sh build` prints `ok`
- [ ] Checkers at the baseline
- [ ] People list and pane measured beside the mockup, differences listed
- [ ] `scratch/048.patch` applies on `31e36ad`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `DictationStore.meetingCountsByPerson`, `personMeetings`, `contactNamedPeople`, `renamePerson`: one subquery of participants, named speakers and confirmed voices feeds the counts and the list.
- `PeopleListLogic`, `PeopleScope`, `PeopleShortcuts`: sections, filtering, row and pane words, the keys.
- `PeopleViewModel`: meeting counts and the Contacts flag on each person; meetings and merge candidates loaded with the samples; `rename` and `merge`.
- `PeopleView`: the list screen, publishing its bar through `MeetingsListChrome` and reusing `ActivityListModel` for selection, panel, toast and keys.
- `PersonVoiceDetailView`, `UnnamedVoiceDetailView` and the pane pieces, set in the mockup's 1.55 line boxes.
- `TranscriberListAvatar` and `TranscriberListIcon.swatch`, drawn in the new `listIron` token (Raycast Iron).
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup
Clone, cache, before render, checker baseline, mockup and Style Reference read.

### Phase 2: Build and records
Store, logic, view model, screen and pane; tests; catalog, playbook and user guide; screenshots.

### Phase 3: Verify and hand back
Measure against the mockup, gate twice, build, checkers, comparison images, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `PeopleListLayoutTests`: sections and scope, search across name, label and meeting, accessories with singular and zero counts, bar and pane words, sample length with and without a range, Return and the first selection, the keys against the app menu, the bottom edge.
- `PeopleStoreTests`: meeting counts and the meeting list with a deleted meeting, rename with its four refusals, the model's rename and merge with a refused merge, the detail loaded on selection.
- The existing People, speaker and render suites unchanged apart from the pane's new arguments.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- None beyond the base commit. No worker agents were used.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/048.patch` restores `31e36ad`. No schema or stored data format changes: a rename writes `meeting_people.display_name`, which the store already holds.
<!-- /ANCHOR:rollback -->
