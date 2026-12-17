---
title: "Implementation Summary"
description: "The app layout is flat: muesli-app/ is renamed app/ and the four packages sit at the app root beside design-system/. The landing is four commits, with every reference updated, the design system docs home kept beside the packages, all legal notices byte-identical, and the build, both gates, checkers, screenshot set and hidden install recorded at 2320 tests in 213 suites."
trigger_phrases:
  - "flatten app layout implementation summary"
  - "phase 74 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/074-flatten-app-layout"
    last_updated_at: "2026-12-17T00:40:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the 074 flatten-app-layout packet records from the landing evidence"
    next_safe_action: "Run validate.sh --strict and the landing check on this records commit"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/checkers-before.txt"
      - "scratch/checkers-after.txt"
      - "scratch/check-set.log"
      - "scratch/generate.log"
      - "scratch/leftovers.txt"
      - "scratch/install.log"
      - "scratch/review.md"
      - "scratch/alignment-report.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q074-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 074-flatten-app-layout |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The app layout is flat. `muesli-app/` is renamed to `app/`, the four packages `muesli-native`, `ai-elements-swift`, `cotypist-input-method` and `muesli-xcode` moved from `native/` to the `app/` root, and `muesli-app/native/` no longer exists. `design-system/` stays beside the four packages as the single docs home; `DESIGN.md` and `mapping.md` stay under `app/design-system/styles/` and the queued move into the code folder is superseded. The code-side design system folder lives at `app/muesli-native/sources/muesli-native-app/design-system/`.

Every path reference in `scripts/fork.sh`, the app scripts, `.gitignore`, the surviving conversion checker and its tests, the catalog, the playbook, the docs, the screenshot indexes, the skill references and the 059 gate scripts follows the flattened tree. `Package.swift` and `project.yml` keep their relative paths because both ends of each path moved together. Every legal notice stays byte-identical. The stale path comment in `app/muesli-native/sources/muesli-native-app/browser-meeting-activity-collector.swift` is corrected in the last commit.

### The four landed commits

| Commit | Subject | Change |
|--------|---------|--------|
| `67502b8` | `refactor(app): move packages to app root and rename muesli-app to app` | Move only: 1959 files changed, 0 insertions, 0 deletions, all `R100` renames including `muesli-app/design-system/styles/raycast/DESIGN.md` to `app/design-system/styles/raycast/DESIGN.md` |
| `81c61c3` | `refactor(app): update path references for the flattened layout` | Every path reference updated across the app scripts, catalog, playbook, docs, screenshot indexes, skill references, checker fixtures and 059 gate scripts |
| `47c3169` | `fix(app): correct relative path climbs after the layout flatten` | Relative path climbs only, in four Swift test files (`cleanup-model-update-tests.swift`, `meeting-exporter-tests.swift`, `muesli-mode-style-tests.swift`, `shutdown-deadline-tests.swift`) and two README links (`app/muesli-native/README.md`, `app/cotypist-input-method/README.md`); 6 files changed, 5 insertions, 7 deletions; no source logic changed |
| `34ae7a7` | `fix(app): point a stale path comment at the flattened layout` | One stale path comment in `app/muesli-native/sources/muesli-native-app/browser-meeting-activity-collector.swift`; 1 file changed, 1 insertion, 1 deletion |

### Decisions recorded

| Decision | Recorded answer |
|----------|-----------------|
| Q1 | Stay at `app/design-system/`: the code folder holds tokens and components, the docs folder holds the reference. The queued move of the two files is superseded |
| Q2 | Keep `muesli-xcode` separate at the root |
| Q3 | Mark the two 2026-03 files historical at the top, rewrite the 8 live references, and let 072 decide the rest |
| Q4 | Move in commit one, every reference in commit two, and say in both messages which is which |
| Q5 | Operator answer, verbatim: `"Move now, park branch (Recommended)"` (2026-12-16). The speaker-identification worktree stays parked and its branch is not touched |
| Q6 | Stop at the build and the gate; the hidden install is recorded in `scratch/install.log` on 2026-12-17 after the no-recording check |

Q1 to Q4 and Q6 are the recommended defaults, recorded as default taken under the overnight directive, 2026-12-16.

### Review and landing

The review in `scratch/review.md` returned verdict LAND with P0 none, P1 none and three P2 findings: the record text predated the landing commits (fixed in this records commit), a stale Swift path comment (fixed in `34ae7a7`), and the legal notice wording kept byte-identical (intentionally retained and recorded under Known Limitations).

The hidden install ran on 2026-12-17 at 00:36 local after the no-recording check (latest meeting completed, no audio file open, watchdog idle). `codesign` verify passed, the installed binary byte-matches the staged build, `muesli-cli info` answers, and backups are stamped `2026-12-17-0036` (`scratch/install.log`).

The closing alignment report is `specs/system/010-app-fork-improvements/074-flatten-app-layout/scratch/alignment-report.md`, a report-only battery run from base `d9b640a` to `34ae7a7`. It reports findings 2: P0 0, P1 0, P2 2. Both P2 findings are scratch-clone artifacts: S5-audit-readmes crashed following the `.skilled` symlink to a README outside the scratch clone, and S13-env-tokens found no `.env.example` in the clone.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| Freeze and baseline | Token tiers commit `5056175` and Command-T commit `c79200f` were already on the base. `scratch/baseline.txt` and `scratch/gate-before.log` hold the pre-move baseline at `head=2eefd82...`: 2320 tests in 213 suites, app code identical to base `d9b640a`. The 2321 count in older docs dropped to 2320 when packet 085 removed one test |
| Move | `67502b8` renamed `muesli-app/` to `app/` and moved the four packages to the `app/` root in one commit with all 1959 files at `R100` |
| References | `81c61c3` followed every path reference; `47c3169` corrected relative path climbs in four Swift test files and two README links; `34ae7a7` fixed the one stale Swift path comment |
| Verification | `xcodegen` regenerated the project at `app/muesli-xcode/MuesliXcode.xcodeproj`; the build printed its `ok` line; both gate runs passed; the three checkers equal the pre-move baseline; the screenshot set holds 191 pictures with `RESULT: PASS`; the leftover search leaves only intended history rows |
| Landing | Hidden install on 2026-12-17 at 00:36 local after the no-recording check, backups stamped `2026-12-17-0036`; the closing records update the packet documents, parent phase row and dated history row |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commits | `67502b8` move only, `81c61c3` references, `47c3169` relative path climbs in four Swift test files and two README links, `34ae7a7` stale path comment. All land on `main` with the packet Spec trailer; no push was performed by this records worker |
| Baseline before the move (`scratch/baseline.txt`, `scratch/gate-before.log`, `scratch/checkers-before.txt`) | `head=2eefd82...` (q076 records commit, app code identical to base `d9b640a`), `Test run with 2320 tests in 213 suites passed`; checkers `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`. Older docs show 2321 because packet 085 removed one test |
| `scripts/fork.sh build` (`scratch/build.log`) | At `head=34ae7a7...` one `ok` line: `ok    /Users/michelkerkmeester/Library/Caches/muesli-fork/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, `build exit=0`. The build and both gate runs at the landed commit are recorded on this evidence |
| Gate runs (`scratch/gate1.log`, `scratch/gate2.log`) | Both passed at `head=34ae7a7...` with `Test run with 2320 tests in 213 suites passed`, `gate exit=0` each. The build and both gate runs at the landed commit match the baseline 2320 tests in 213 suites |
| Checkers before and after (`scratch/checkers-before.txt`, `scratch/checkers-after.txt`) | Equal: `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`. The 1 catalog finding is the `agent-terminal` feature not yet named in `features.tsv`; not this packet's change, fixed in a follow-up after this landing |
| Screenshot set (`scratch/render-before.log`, `scratch/check-set.log`) | 191 pictures, `pngs=191 linked=191 missing_links=0 unlinked=0`, `contact_sheet_images=191 contact_sheet_missing=0`, `blank=0`, `RESULT: PASS`, `check_set exit=0` before and after. No re-render was needed: the move changes no pixel |
| Xcodegen and tools (`scratch/tools.txt`, `scratch/generate.log`) | `xcodegen` `Version: 2.49.1`; `Xcode 27.3`, `Build version 27C47`. `xcodegen generate` created `/Users/michelkerkmeester/muesli-recovery/q074-work/src/app/muesli-xcode/MuesliXcode.xcodeproj`, `xcodegen exit=0` at `head=34ae7a7...` |
| Leftover path search (`scratch/leftovers.txt`) | Every surviving `muesli-app/` hit is a dated history row in `references/history-and-open-items.md`, a historical phase row in `app/fork/README.md` or the old release note `changelog/v1.1.4.0.md`; no live path hit remains |
| Hidden install (`scratch/install.log`, `scratch/status-after.log`) | Installed on 2026-12-17 at 00:36 local after the no-recording check (latest meeting completed, no audio file open, watchdog idle). `install exit=0`, backups stamped `2026-12-17-0036`; `codesign` verify passed, the installed binary byte-matches the staged build, `muesli-cli info` answers; `scratch/status-after.log` carries only the commit binding line and no `FAIL` line |
| Move and path proof (`scratch/review.md`) | Verdict LAND, three P2 findings; check 1 reports 1959 files changed, 0 insertions, 0 deletions, all `R100`; check 3 records both manifests and `project.yml` unchanged `R100` and resolving; check 4 reports all 3097 relative Markdown links resolve with 0 broken; check 6 records `DESIGN.md` only as `R100` with 0 content lines changed; check 7 records no packet id, task id or em dash in added code comment lines |
| Closing alignment (`specs/system/010-app-fork-improvements/074-flatten-app-layout/scratch/alignment-report.md`) | Report-only battery on `HEAD`, base `d9b640a` to `34ae7a7`, 4 first-parent commits, findings 2 (P0 0, P1 0, P2 2). BAT-01 S5-audit-readmes failed following the `.skilled` symlink to a README outside the scratch clone; BAT-02 S13-env-tokens failed because `.env.example` does not exist in the clone. Both are scratch-clone artifacts; no P0 or P1 finding |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The catalog checker keeps the agent-terminal feature finding.** `scratch/checkers-before.txt` and `scratch/checkers-after.txt` are equal at `entries=276 anchors=991 violations=1`. The one finding is the `agent-terminal` feature not yet named in `features.tsv`. It is not this packet's change and is fixed in a follow-up after this landing.
2. **The legal notice wording is kept byte-identical.** `app/NOTICE` lines 6, 13, 16 and 17 keep the old package path wording (`native/muesli-native/...` and `native/ai-elements-swift`) because legal notices were deliberately left byte-identical per the parent decision and the surviving checker; `scratch/review.md` P2 finding 3 records it. If the notice wording should follow the new layout, decide it in 078 or legal review, not here.
3. **The speaker-identification worktree is parked.** The operator answered Q5 on 2026-12-16: `"Move now, park branch (Recommended)"`. The worktree and branch are untouched; `scratch/review.md` check 8 records only the `main` worktree and no speaker-identification branch or worktree refs. If that branch reopens, its rebase will need a conflict pass over the moved files.
4. **The closing alignment report has two scratch-clone P2 artifacts.** `scratch/alignment-report.md` has P0 0 and P1 0. Its two P2 findings are tool artifacts in the scratch clone: S5-audit-readmes crashed on the `.skilled` symlink to a README outside the clone, and S13-env-tokens found no `.env.example` in the clone.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/074-flatten-app-layout/tasks.md` | Modified | Ticked every task and verification checklist line with evidence, every waiver carrying its reason, and updated the verification summary to 9/9 P0, 11/11 P1, 1/1 P2 on 2026-12-17 |
| `specs/system/010-app-fork-improvements/074-flatten-app-layout/checklist.md` | Modified | Closed every checklist line with evidence; two lines waived with reason and the rest Met |
| `specs/system/010-app-fork-improvements/074-flatten-app-layout/acceptance-criteria.md` | Modified | Every AC row Met with evidence, metadata closed 2026-12-17 and closure statement `Closeable: Yes` |
| `specs/system/010-app-fork-improvements/074-flatten-app-layout/implementation-summary.md` | Created | Full closing summary with the four commits, verification table, known limitations and continuity metadata |
| `specs/system/010-app-fork-improvements/074-flatten-app-layout/spec.md` | Modified | Metadata status and branch, corrected the no Swift source content wording to record the relative path climbs in four test files and one stale path comment, recorded the overnight defaults and hidden install note |
| `specs/system/010-app-fork-improvements/074-flatten-app-layout/plan.md` | Modified | Corrected the no Swift source changes wording to record the path climbs and stale comment, ticked the quality gate boxes and recorded the four-commit landing |
| `references/history-and-open-items.md` | Modified | Updated the dated 2026-12-16 row to name the four landed commits, the relative path climbs only, the check results and the hidden install |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Updated the phase 074 row to name the four commits and closed status |
<!-- /ANCHOR:files -->
