---
title: "Implementation Summary"
description: "The 447 live Oldname CamelCase identifiers, 11 module and product names, 19 test filter suites, 225 OLDNAME_ environment names and 21 lowercase identifiers moved to Transcriber names through one reviewed collision-checked map, and the child closed in the identity lane on 2026-12-21 with the build and both gates green at head dad46969."
trigger_phrases:
  - "rename code identifiers implementation summary"
  - "phase 003 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/003-rename-code-identifiers"
    last_updated_at: "2026-12-21T09:55:00Z"
    last_updated_by: "worker"
    recent_action: "Closed child 003 at head dad46969"
    next_safe_action: "Commit the closing records, then start child 004-fold-ai-elements"
    blockers:
      - "Manual checks in the running app deferred to the operator"
      - "Previews and the unfiltered full test run not exercised in this lane"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/done-check.log"
      - "scratch/manual.md"
      - "scratch/symbol-rename-map.tsv"
      - "scratch/protect-counts.tsv"
      - "scratch/protect-count-exceptions.tsv"
      - "scripts/done-check.sh"
      - "scripts/check_rename_leftovers.py"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-003-closing-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Live counts at 099cc6bc: 447 identifiers, 392 declared types in 147 files, 225 OLDNAME_ names, 21 lowercase names, 19 suites, not the 351, 299 in 114, 227, 23 and 17 planned at fb963158 (2026-12-21)"
      - "First gate pair: 22 issues in both runs at 2bdae3ec, 21 old-prefix patterns in three design-system suites fixed in dad46969 and one load-sensitive pseudo-terminal test that passed in isolation and in the quiet closing pair (2026-12-21)"
      - "Protect-count method: counts reproduce only with the maximal token-run regex and exact equality against the TSV token, encoded in scripts/check_rename_leftovers.py leg C (2026-12-21)"
      - "Render decision: no re-take owed, the only visible copy change sits behind the collapsed Acknowledgements row that no captured shot displays (operator rule 2026-12-21)"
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
| **Spec Folder** | 003-rename-code-identifiers |
| **Completed** | 2026-12-21, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `dad46969`, build and both gates green, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Child

- Head: `099cc6bc`, the parent phase-map commit that recorded child 002 closed, right after child 002's records commit `0130b07d`. The packet was planned at `fb963158`, see Key Decisions.
- Live inventory at `099cc6bc`, measured with the spec commands: 447 distinct CamelCase identifiers over 17031 uses in 862 files, 392 declared types in 147 files, 225 OLDNAME_ names, 21 lowercase oldname_ names, 19 Oldname suites in the gate filter and 678 files importing the old module names. Planning measured 351, 12083, 299 in 114, 227, 23, 17 and 681 at `fb963158`.
- Checker baselines at the child start head, inherited from child 002's closing records (the two commits since touched only specs/): convention `files=1256 skipped=12 violations=0`, catalog `entries=264 anchors=1138 violations=0`, playbook `scenarios=264 entries=264 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` with `RESULT: PASS`, and 119 checker tests passing. The dispatched brief recorded a catalog baseline of 1 violation, which the live checker does not reproduce.
- Gate floor for this lane: both gate runs print zero failures, equal counts and at least 3125 tests. Child 002 saw 3883 tests in 334 suites.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Every live code identifier off the inherited Oldname and oldname names moved to its Transcriber name through one reviewed map. `scratch/symbol-rename-map.tsv` holds 888 rows (416 type, 80 lower, 10 module, 25 string, 357 protect) generated from the live tree at `099cc6bc`. The 531 rename rows produce 531 distinct new names with 0 exact-match collisions, and no row drops the token to a bare name: every rename row maps the Oldname or oldname token to Transcriber or transcriber, as a prefix or mid-token. The 357 protect rows name the literals that stay for later children, and `scratch/protect-counts.tsv` records the per-literal live counts for 409 protected tokens with three reviewed exceptions. Commit `b08970d4` renamed the 225 OLDNAME_ environment names and the lowercase identifiers across 91 files. Commit `2bd26124` applied the symbol map across 902 files: the module and product names in Package.swift and project.yml, every import, the 392 declared types and their member references, the 19 gate filter suites in scripts/gate-config.sh, and the app entry and intent types. Commit `a8f76519` fixed what the prefix-based first pass missed in 27 files: identifiers with the old name in the middle or at the end (isOldnameRunning, loadOldnameQwen3EmbeddingWeights and similar) and shell call sites inside lexed string regions. Commit `53067baa` renamed the identifiers in 302 active docs and repaired the 99 catalog anchor violations the symbol pass introduced. Commit `f029fe1f` re-pointed the screenshot index Head lines. Commit `2bdae3ec` fixed the lsregister unregister call site in scripts/app.sh that still named the old Xcode product and silently no-opped behind `|| true`. Commit `dad46969` fixed three gate test patterns in the design-system suites that still matched the old prefix.

### The commits

| Commit | Subject | Change |
|--------|---------|--------|
| `b08970d4` | `fix(scripts): rename OLDNAME_ environment names to TRANSCRIBER_` | 0000752, 91 files, environment and lowercase names |
| `2bd26124` | `refactor(app): rename Oldname code identifiers to Transcriber` | 0000753, 902 files, main symbol map apply |
| `a8f76519` | `fix(app): rename leftover code identifiers the first pass missed` | 0000754, 27 files, mid-token and string-region sites |
| `53067baa` | `docs(app): rename Oldname identifiers in active docs to Transcriber` | 0000755, 302 files, docs pass, catalog violations 99 to 0 |
| `f029fe1f` | `docs(screens): re-point the screenshot index Head at the identity head` | 0000756, 2 files, build guard satisfiable |
| `2bdae3ec` | `fix(build): unregister the renamed Xcode product after the build` | 0000757, 1 file, lsregister call site |
| `dad46969` | `fix(tests): match the renamed type prefix in three gate patterns` | 0000758, 3 files, caught by the first gate pair |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

A dispatched worker ran the identity lane non-interactively on 2026-12-21 with the gates pre-resolved in the brief. The worker re-measured the inventory at the child start head, generated the map from the live tree with a lexer that separates code from string regions, applied the environment names first, then the symbol map, then swept leftovers with a token-aware finder, then ran the docs pass. Protected tokens were never rewritten: every file was verified to keep its protected token multiset, and the per-literal census in `scratch/protect-counts.tsv` was re-verified against the live tree on all 409 rows at close. The first closing gate pair at `2bdae3ec` failed 22 issues in both runs: 21 deterministic old-prefix patterns in three design-system suites, shielded by the bare-token protect policy, plus one pseudo-terminal test that proved load-sensitive because heavy tree scans ran beside the gate. The patterns were fixed in `dad46969`, the pseudo-terminal test passed in isolation (21 tests in 1 suite) and in the quiet closing pair, and the closing build and both gates ran green at `dad46969` with no heavy work beside them. Nothing was pushed and nothing was installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Deviations From the Plan

1. Live counts replace planning counts. The plan measured 351 identifiers, 299 declared types in 114 files, 227 OLDNAME_ names, 23 lowercase names and 17 suites at `fb963158`. The live tree at `099cc6bc` holds 447, 392 in 147, 225, 21 and 19, because work landed between planning and the lane. The deviation is recorded in the spec's measured-behavior section and the task evidence names the live counts.
2. No prefix drop was taken. The plan allowed dropping the Oldname prefix where the bare name was collision-free. The reviewed map kept the token everywhere and mapped it to Transcriber. The collision check compared exact identifier strings: case-folding Swift identifiers reports 8 false collisions, because Swift identifiers are case-sensitive.
3. Mid-token and string-region sites needed a second pass. The prefix-based inventory missed identifiers with the old name in the middle or at the end and shell call sites inside lexed string regions. Commit `a8f76519` fixed them with the token-aware finder.
4. The bare-token protect policy shielded test patterns. Three design-system suites match identifier names with regex and assertion strings that the protect policy correctly refused to rewrite, so the first gate pair failed 21 issues there. Commit `dad46969` updated the patterns to the Transcriber prefix, and the protect-counts Oldname row moved from 1503 to 1498 with the exception record extended.
5. One gate issue was load, not code. The 22nd issue was a pseudo-terminal test that passed in isolation and in the quiet closing pair. The first pair ran beside CPU-heavy rg and python tree scans, which inflated test phases to 200 and 167 seconds against the normal 57 to 61. No heavy scan runs beside a gate.
6. The lsregister call site was a stale rename leftover. scripts/app.sh still unregistered the old Xcode product after the product rename and no-opped behind `|| true`. Fixed in `2bdae3ec`.
7. No render was re-taken. Per the operator rule of 2026-12-21, the identifier renames change no captured pixel. The only visible copy change is the about-acknowledgements summary string (OldnameQwen3 to TranscriberQwen3 prefix), which no captured shot displays: the About renders show the Acknowledgements row collapsed and no manifest shot expands the list. No design-system component source, manifest data file or render changed, and the only design-system edits were the three gate test pattern fixes in `dad46969`. The index Head lines were re-pointed in `f029fe1f`.
8. String-carried renames moved in lockstep. NSError domains and diagnostic keys that carry the old prefix were renamed with their types, and the Info.plist key TranscriberSupportDirectoryName is consistent at all four sites while its value stays Oldname for child 007.
9. Previews and the unfiltered full test run were not exercised. The dispatched brief defines the child gate as the build plus two filtered gate runs, and the done-check encodes the same.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Symbol map | `scratch/symbol-rename-map.tsv`: 888 rows (416 type, 80 lower, 10 module, 25 string, 357 protect) over the 447 live identifiers |
| Collision check | 531 rename rows, 531 distinct new names, 0 exact-match collisions |
| Declaration scan | `rg '(struct\|class\|enum\|protocol\|actor\|typealias)\s+Oldname[A-Z]' app --glob '*.swift'` prints 0 over the 392 live declared types |
| Import scan | `rg -l '^(@testable )?import Oldname' app --glob '*.swift'` prints 0, against 678 importing files at the child start head |
| Env scan | done-check leg 6 prints 0 old OLDNAME_ names outside compatibility and OLDNAME_MLX_METALLIB |
| Protected literals | `scripts/check_rename_leftovers.py` leg C matches the live tree on all 409 rows of `scratch/protect-counts.tsv` with the 3 reviewed exceptions, and legs A and B find no unshielded rename-row token and no unprotected CamelCase token |
| Convention checker | `files=1256 skipped=12 violations=0` |
| Catalog checker | `entries=264 anchors=1138 violations=0` after the docs pass repaired 99 |
| Playbook checker | `scenarios=264 entries=264 violations=0` |
| README images checker | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Checker unit tests | `Ran 119 tests` and `OK` from `scripts/checks`, plus 11 file-new-meeting tests OK |
| Design-system triage | `Test run with 16 tests in 3 suites passed` after the `dad46969` pattern fixes |
| Pseudo-terminal triage | `Test run with 21 tests in 1 suite passed` in isolation |
| Build | `scratch/build.log` at head `dad46969`: the ok line `ok ... signature, com.oldname.app, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata` and `build exit=0` |
| Gate run 1 | `scratch/gate1.log`: `Test run with 3883 tests in 334 suites passed after 61.216 seconds.` and `gate exit=0 seconds=73`, filter-count: 334, no failure line |
| Gate run 2 | `scratch/gate2.log`: `Test run with 3883 tests in 334 suites passed after 56.303 seconds.` and `gate exit=0 seconds=64`, equal counts with run 1, above the 3125 floor |
| First gate pair | `scratch/gate1-attempt1-failed.log` and `scratch/gate2-attempt1-failed.log` at `2bdae3ec`: 22 issues in both runs, preserved as evidence |
| Done-check | `scratch/done-check.log`: all seven legs OK and `RESULT: PASS` |
| Strict validation | exactly one `RESULT: PASSED` with 0 errors and 0 warnings at the final closure run |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Manual rows stay with the operator.** Rows M1 to M4 and A1 to A3 in `scratch/manual.md` are unticked with reasons. The lane never launches or drives the installed app.
2. **Previews and the unfiltered full test run were not exercised.** The dispatched brief defines the child gate as the build plus two filtered gate runs. The operator may run `bash scripts/app.sh previews`.
3. **Identity strings remain for later children.** Bare Oldname comment headers and cosmetic test display names stay per the settled bare-token policy for child 007. The CotypistController.m socket helpers (IsOldname, SendToOldname, AskOldname, TellOldname) go to children 005 and 007. Mirror test names and the assets.oldname.works URL go to child 009. The detectsOldnameCorrection vocabulary fixture tests wait for the vocabulary review. Stale docs-only type references are pre-existing and flagged for the docs owner. Local-skills examples go to child 006. The legacy pgrep pattern for the old app path in scripts/app.sh:105 stays for child 007. On-disk values (com.oldname.app, oldname.db, defaults keys, the TranscriberSupportDirectoryName value) stay for child 007, and the marker-checked OLDNAME_MLX_METALLIB literal stays for child 008.
4. **The installed app still answers to the old names.** The installed binary ships oldname-cli and the OLDNAME_ environment names until child 007 rebuilds it, while scripts/render_summary.py:61 and references/cli-capabilities.md now name transcriber-cli. Row M3 re-checks this after the rebuild.
5. **The render helper outside the repo still sets old env names.** `~/oldname-recovery/land/bd007-render-selective.sh` lines 15-16 set OLDNAME_SCREENSHOT_RENDER, OLDNAME_SCREENSHOT_ONLY and OLDNAME_SCREENSHOT_ROOT and must move to the TRANSCRIBER_ names before any render run (row M4).
6. **Deliberate docs exclusions.** The top-level manual-testing-playbook/ stayed out of the docs pass by decision, and app/maintenance/README.md stays as a historical record.
7. **Known stale entry flagged forward.** A stale MarkdownEditorZoomTests entry in app/scripts/run_ci_test_shard.sh:88 is flagged to child 010.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files-changed -->
## Files Changed

| Path | Action | Purpose |
|------|--------|---------|
| 902 app source and test files | Modify | Main symbol map apply in `2bd26124` |
| 91 script, source and doc files | Modify | Environment and lowercase names in `b08970d4` |
| 27 files | Modify | Mid-token and string-region leftovers in `a8f76519` |
| 302 active docs and catalog pages | Modify | Docs pass in `53067baa`, catalog violations 99 to 0 |
| `scripts/app.sh` | Modify | lsregister unregister path in `2bdae3ec` |
| 3 design-system gate test files | Modify | Old-prefix patterns in `dad46969` |
| Screenshot indexes | Modify | Head lines re-pointed in `f029fe1f` |
| This packet folder | Modify | Records, this summary, helper scripts, scratch evidence (gitignored) |
<!-- /ANCHOR:files-changed -->

---

<!-- ANCHOR:manual -->
## Manual Rows

The operator manual and installed-app rows stay unticked for the operator in `scratch/manual.md` (rows M1 to M4 and A1 to A3). The lane never launches or drives the installed app, and nothing was installed.
<!-- /ANCHOR:manual -->
