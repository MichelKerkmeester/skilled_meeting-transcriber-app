---
title: "Feature Specification: Phase 32: design-pass"
description: "The People page, the Dictionary page and the segmented switches of the forked app were redesigned and gated in clones but not in the main tree. This phase lands that design pass in the main tree, keeps the fork delta list true and corrects the catalog and playbook text the redesign made stale. Reopened on 2026-12-10 for browser-style rem zoom of the main window and an approved People UI patch."
trigger_phrases:
  - "design pass"
  - "phase 32 design pass"
  - "Skilled Transcriber segmented switch"
  - "people page redesign"
  - "dictionary page redesign"
  - "main window zoom"
  - "rem zoom"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 32: design-pass

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the fixA lane, the install and the manual checks in the running app deferred to the operator |
| **Created** | 2026-12-10 |
| **Branch** | `main` (uncommitted working tree, no branch made) |
| **Parent Spec** | ../spec.md |
| **Phase** | 32 of 32 |
| **Predecessor** | 031-cli-dictionary |
| **Successor** | None |
| **Handoff Criteria** | The design-pass code matches the design clone byte for byte, the 100% renders of the zoomed tree equal the pre-zoom renders, the gate and `fork.sh build` pass, the review leg is triaged, and `scratch/032.patch` reverses cleanly. Superseded in part: the patch deliverable was retired by 014-fork-model-switch, which deleted the patch folder and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 32** of the `010-app-fork-improvements` specification: it lands the design pass for the People page, the Dictionary page and a shared segmented switch.

**Scope Boundary**: The design-pass code files, `transcriber-app/fork/conversion/fork-delta.txt`, the catalog and playbook files the redesign made stale, one timeline row in `references/history-and-open-items.md`, this packet and the parent's phase map. The zoom reopening adds the main window's view and theme files, `app-delegate.swift`, the new `zoom.swift` and its tests, the zoom suites in `scripts/fork.sh` and `transcriber-app/scripts/run_ci_test_shard.sh`, the fork bookkeeping, the zoom docs, and the four files of the approved People UI patch. Every other uncommitted file of the earlier phases stays byte for byte as it was.

**Dependencies**:
- The design clone `/private/tmp/transcriber-ui-people/repo` at `6da9dc3` and the patch `/private/tmp/transcriber-ui-switches/switches.patch`
- The main tree with the agent terminal screen, P4 and P31 already in it, uncommitted

**Deliverables**:
- The merged code, the updated delta list and the corrected docs in the main tree
- `scratch/032.files` and `scratch/032.patch`, the reversible record of this phase
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The People page, the Dictionary page and eleven stock segmented pickers were redesigned and gated in clones, but the main tree still holds the old views. The operator's installed build already shows the redesign without the switch change, so the main tree and the installed app disagree.

### Purpose
The main tree holds the whole design pass, its gate and build pass, and the catalog and playbook describe the pages as they now look.

The zoom reopening adds browser-style zoom: Command =, Command - and Command 0 scale the whole main window from 67 to 200 percent through rem-based sizes, the level survives a relaunch, and 100 percent looks exactly as it did before.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ swift test ... --filter "$F"   (main tree before the merge, main cache)
Test run with 1535 tests in 125 suites failed after 30.382 seconds with 2 issues.
$ bash /private/tmp/Skilled Transcriber-015/r9/bin/names.sh gate-before.log
baseline names: 1547 missing: 0 new: 284
$ git apply --check <diff d8171b7 c33dcc7>   (People and Dictionary)
exit 0
```
The two issues were timing waits at `speaker-sources-refresh-tests.swift:158` and `speaker-cross-process-tests.swift:68`, recorded at a load average of 18 while two other loops ran Swift builds.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Apply the People and Dictionary redesign, the Chat / Terminal switch, the Dictations record-source filter and the 11 converted pickers with their test change
- Add the 13 design-pass lines to `fork-delta.txt` in sorted position and keep every earlier line
- Correct the catalog and playbook sentences the redesign made untrue and re-point the moved line anchors
- Record the changed files and a reversible binary patch in `scratch/`
- Zoom: the `TranscriberZoom` model and ladder, the View menu items, rem-based theme tokens, every hard-coded size of the main window's views converted to `rem`, the exempt surfaces pinned at 100 percent, and the zoom tests
- Apply the approved People UI patch (picker height and keyboard, label chevron, chip weight, "Voice samples" heading) and convert those files to rem

### Out of Scope
- Installing, starting or quitting Skilled Transcriber - the operator decides installs
- Running any manual playbook scenario - this phase changes no data and the operator runs scenarios
- The missing catalog entry for the `agent-terminal` marker - it predates this phase and belongs to the agent terminal phase
- An "Add person" row in the speaker picker - the orchestrating session builds it later
- The speaker and dictionary command-line code - two loop patches land there later

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/sources/native-app/transcriber-segmented-switch.swift` | Create | The shared switch drawn from the app's own buttons |
| `transcriber-app/native/sources/native-app/` (18 more Swift files) | Modify | People, Dictionary, Chat / Terminal, record source and the 11 pickers |
| `transcriber-app/native/tests/transcriber-tests/feedback-capture-lifecycle-tests.swift` | Modify | Presses the segment by its accessibility label |
| `transcriber-app/fork/conversion/fork-delta.txt` | Modify | 13 lines added |
| `transcriber-app/feature-catalog/`, `transcriber-app/manual-testing-playbook/` | Modify | Stale sentences and line anchors |
| `references/history-and-open-items.md` | Modify | One timeline row |
| `transcriber-app/native/sources/native-app/zoom.swift` | Create | The zoom model, the ladder and the clamped window sizes |
| `transcriber-app/native/sources/native-app/` (88 files beside the new one) | Modify | Sizes converted to `rem`, the View menu items, the exempt surfaces, the People UI patch |
| `transcriber-app/native/tests/transcriber-tests/` (6 new zoom test files) | Create | Ladder, persistence, menu, metrics, editor and process-wide state tests |
| `scripts/fork.sh`, `transcriber-app/scripts/run_ci_test_shard.sh` | Modify | The zoom suites join the gate and the CI core shard |
| `transcriber-app/feature-catalog/app-shell/zoom.md`, `transcriber-app/manual-testing-playbook/app-shell/zoom.md` | Create | The zoom entry and its scenario |

`scratch/032.files` holds the exact list, 209 files.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every design-pass code file in the main tree equals the design clone at `6da9dc3` with `switches.patch` applied, checked with `cmp` |
| REQ-002 | The main-cache gate runs the filtered suites with no failure other than a rerun-confirmed flaky test, and `names.sh` prints 0 of 1547 missing |
| REQ-003 | `bash scripts/fork.sh build` ends with its `ok` line |
| REQ-004 | No file outside the scope boundary changes, and `git apply -R --check scratch/032.patch` exits 0 |
| REQ-008 | At 100 percent every main page renders pixel-identical to the pre-zoom tree, whose People surfaces carry the approved People UI patch |
| REQ-009 | A zoom change keeps view state: drafts, scroll offsets, an open sheet, the Agent terminal shell and its output, and a recording in progress |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | `fork-delta.txt` keeps all 90 earlier lines and gains the 13 design-pass lines, each of which `logic_diff.py` also reports |
| REQ-006 | The catalog and playbook checkers report no violation this phase caused |
| REQ-007 | `convention_check.py` prints violations=0, and `bash -n` and shellcheck pass on `scripts/fork.sh` |
| REQ-010 | The main pages render at 67, 100, 150 and 200 percent with the window at its zoomed minimum |
| REQ-011 | One Opus and one DeepSeek review of the zoom diff are triaged, each verdict recorded |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The `cmp` loop over the design clone's changed files prints `same` for every Swift file.
- **SC-002**: The final gate log ends with a passing test run, or with only the known flaky test failing and passing on rerun.
- **SC-003**: `compare-renders.py` prints 0 problems for the 100 percent renders of the pre-zoom and the zoomed tree.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Two convergence loops build Swift in their own clones | Timing tests fail under load | Read the load average with every gate result and rerun a failing suite once |
| Risk | A patch lands on a file an earlier phase also changed | Med | Check each source file against the clone's base before applying, and compare every result with the clone afterwards |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A. The phase moves already-gated view code and adds no work on a hot path.

### Security
- **NFR-S01**: No meeting content, settings file or app data folder is read or changed.

### Reliability
- **NFR-R01**: The whole change reverses with one `git apply -R` of `scratch/032.patch`.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a patch with nothing left to apply fails `git apply --check`, which stops the merge before any write.
- Maximum input: the 111 delta lines `logic_diff.py` reports beyond the file come from earlier phases and stay out of this change.
- Failure path: a gate failure outside the known flaky test blocks closure until it is explained or fixed.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 15/25 | About 24 code and doc files, about 1100 lines of view code, one module |
| Risk | 8/25 | View code only, already gated in clones, reversible by one patch |
| Research | 4/20 | The merge recipe was checked before this phase started |
| **Total** | **27/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocks this phase. The decisions this brief did not cover are in `scratch/state.md` as "taken as recommended".
<!-- /ANCHOR:questions -->

---
