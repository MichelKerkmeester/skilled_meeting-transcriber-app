---
title: "Tasks: Phase 96: xcode-swiftui-previews"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "xcode swiftui previews tasks"
  - "phase 96 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 96: xcode-swiftui-previews

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native`. Every task is blocked until 087 to 095 have landed. The phase is parked until then.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline

- [ ] T001 [B] Confirm 087 to 095 are on main and record the start commit (`scratch/baseline.txt`). Verify: `git log --oneline` names each packet's landing commit.
- [ ] T002 [B] Capture the gate test count, screenshot count and `convention_check.py` counts at the start commit (`scratch/baseline.txt`). Verify: the file names each count and `git rev-parse HEAD`.
- [ ] T003 [B] Render the full screenshot reference at the start commit into `scratch/renders-before/` with `MUESLI_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME`. Verify: the PNG count equals the screenshot count in T002.
- [ ] T004 [B] Name the Chat and Settings window view files after 091 and 093, and check every page to preview for `homeDirectoryForCurrentUser`, Contacts and microphone reads (`scratch/surfaces.md`). Verify: one row per surface with its file and its reads.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Shared library

- [ ] T005 [B] Move the invented content, fixed base date and controller builder from `Fixture` into `A/sources/muesli-native-app/sample-library.swift` behind `#if DEBUG`, with the SPDX header and an in-memory vault. Verify: `grep -c 'SPDX-License-Identifier' sample-library.swift` prints `1`.
- [ ] T006 [B] Rebase `Fixture` in `A/tests/muesli-tests/screenshot-reference-render-tests.swift` on the shared builder, keeping only shot state, `reset` and single-shot helpers. Verify: no invented title, person or template string remains in the test file outside a reference to the shared type.
- [ ] T007 [B] Render the reference again into `scratch/renders-after/` and compare with `scratch/renders-before/` pixel by pixel. Verify: the comparison prints zero differing PNGs.
- [ ] T008 [B] Land the move alone with `--signoff` and the Spec trailer. Verify: `git show --stat HEAD` lists only the two files.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Previews

- [ ] T009 [B][P] Add a `// MARK: - XCODE PREVIEW` block at the end of `sidebar-view.swift`. Verify: the gate's Debug `swift test` build succeeds.
- [ ] T010 [B][P] Add a preview for Meetings with the folder browser at the end of `meetings-view.swift`. Verify: same.
- [ ] T011 [B][P] Add a preview for Dictionary at the end of `dictionary-view.swift`. Verify: same.
- [ ] T012 [B][P] Add a preview for People at the end of `people-view.swift`. Verify: same.
- [ ] T013 [B][P] Add a preview for Templates at the end of `meeting-templates-view.swift`. Verify: same.
- [ ] T014 [B][P] Add a preview for Chat at the end of the file named in T004. Verify: same.
- [ ] T015 [B][P] Add a preview for the Settings window at the end of the file named in T004, on a section that reads no home folder. Verify: same.
- [ ] T016 [B] Check every preview builds its own controller and no previewed page reads the home folder. Verify: `grep -n 'homeDirectoryForCurrentUser'` over the previewed views' call paths matches the T004 record with no new reader reached.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Gate leg, ignore rule and guide

- [ ] T017 [B] Add a `previews` command to `scripts/fork.sh` running the Debug `xcodebuild` from `spec.md` section 4.3 into the per-tree cache. Verify: `bash scripts/fork.sh previews` prints `** BUILD SUCCEEDED **`, exit 0.
- [ ] T018 [B] Call it once from the 059 `gate.sh` and log `previews exit=<n> seconds=<n>`. Verify: the gate log carries the line.
- [ ] T019 [B] Break one preview on purpose in a scratch clone and run the gate. Verify: the gate exits non-zero on the preview leg. Revert the break.
- [ ] T020 [B] Measure the warm preview leg over two runs. Verify: seconds recorded in `scratch/baseline.txt`, and over 60 s goes to the operator.
- [ ] T021 [B][P] Add `app/muesli-native/.swiftpm/` to `.gitignore`. Verify: `git check-ignore app/muesli-native/.swiftpm/x` exits 0.
- [ ] T022 [B][P] Add the six-step Xcode setup from `spec.md` section 4.4 to `references/user-guide.md`. Verify: the section names the scheme, the three trust prompts and the module dependency message.
- [ ] T023 [B][P] Add one line to the pending `changelog/` entry. Verify: the line names Xcode previews.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Verification and landing

- [ ] T024 [B] `bash scripts/fork.sh build`. Verify: prints `ok`.
- [ ] T025 [B] Two full gate runs from the final tree. Verify: both end `gate exit=0` with the preview leg logged.
- [ ] T026 [B] `convention_check.py` counts equal the baseline. Verify: the counts match T002.
- [ ] T027 [B] `validate.sh --strict` on this packet. Verify: prints `RESULT: PASSED`.
- [ ] T028 [B] Land with `--signoff` and the Spec trailer, push to the public repo on the operator's go-ahead. Verify: `git log -1 --format=%B` shows both trailers.
- [ ] T029 [B] Hand the operator the canvas check from `checklist.md`. Verify: the row in `acceptance-criteria.md` reads Deferred to the operator until the operator records the result.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

T001 to T028 checked with their evidence, and T029 either checked from the operator's recorded result or left Deferred to the operator.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- `spec.md`, `plan.md`, `checklist.md`, `acceptance-criteria.md`, `goal.md`
- `research/analysis.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md`. Evidence: sections 2 to 8, 2026-12-17.
- [x] CHK-002 [P0] Technical approach defined in `plan.md`. Evidence: sections 3 and 4.
- [ ] CHK-003 [P0] 087 to 095 landed before any build task starts.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] Every new block sits in `#if DEBUG` and `fork.sh build` prints `ok`.
- [ ] CHK-011 [P0] `convention_check.py` counts equal the baseline, the new file carries its SPDX header.
- [ ] CHK-012 [P1] No packet id, task id or em dash in a code comment.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Reference renders pixel-identical across the library move.
- [ ] CHK-021 [P0] Two gate runs pass with the preview leg logged.
- [ ] CHK-022 [P0] A broken preview fails the gate.
- [ ] CHK-023 [P1] The operator canvas check is recorded or Deferred to the operator.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] Invented content only, no real name, meeting, address or email in a tracked file.
- [ ] CHK-031 [P0] No preview reaches the Keychain, calendars, Contacts, the real library or a home folder reader.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] `references/user-guide.md` carries the six setup steps.
- [ ] CHK-041 [P1] One changelog line names Xcode previews.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] `.swiftpm/` ignored, no `xcuserdata` or `ws.json` committed.
- [ ] CHK-051 [P1] Scratch output stays under `scratch/`.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 2 |
| P1 Items | 6 | 0 |

**Verification Date**: not started, the phase is parked
<!-- /ANCHOR:summary -->
