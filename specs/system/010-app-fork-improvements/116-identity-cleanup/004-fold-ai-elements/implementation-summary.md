---
title: "Implementation Summary"
description: "The ai-elements-swift package folded into the design system: 47 declared types mapped, 33 importers replaced, the markdown renderer, icon set, shimmer, disclosure, activity row and response rebuilt on our tokens, the convention token fix ad90355a, eighteen renders re-taken, and the child closed in the identity lane on 2026-12-21 with the build and both gates green at head c3fe1b92."
trigger_phrases:
  - "fold ai-elements-swift implementation summary"
  - "phase 004 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/004-fold-ai-elements"
    last_updated_at: "2026-12-21T12:30:00Z"
    last_updated_by: "worker"
    recent_action: "Closed child 004 at head c3fe1b92"
    next_safe_action: "Commit the closing records, then start child 005-move-input-method"
    blockers:
      - "Manual checks in the running app deferred to the operator"
      - "Previews and the unfiltered full test run not exercised in this lane"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/done-check.log"
      - "scratch/manual.md"
      - "scratch/ai-callsite-map.tsv"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-004-closing-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Live counts at 4c5ab0d3: 33 Swift importers and 47 declared types, not the 22 and 44 planned at fb963158 (2026-12-21)"
      - "Convention gate after the fold: 12 issues in 6 tests, fixed in code in ad90355a instead of raising the baseline (2026-12-21)"
      - "Render re-take set: 18 renders chosen with a profile-aware pixel comparison because each PNG embeds its display ICC profile (2026-12-21)"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 004-fold-ai-elements |
| **Completed** | 2026-12-21, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `c3fe1b92`, build and both gates green, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Child

- Head: `4c5ab0d3`, the parent phase-map commit that recorded child 003 closed, right after child 003's records commit `035d9469`. The packet was planned at `fb963158`, see Key Decisions.
- Live inventory at `4c5ab0d3`: the ai-elements-swift package held 24 Swift files with 47 declared types, and 33 Swift files imported it (25 sources, 8 tests), against the 22 importers (16 sources, 6 tests) and 44 types measured at planning head fb963158, because work landed between planning and the lane.
- Checker baselines at the child start head, inherited from child 003's closing records: convention `files=1256 skipped=12 violations=0`, catalog `entries=264 anchors=1138 violations=0`, playbook `scenarios=264 entries=264 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` with `RESULT: PASS`, and 119 checker tests passing.
- Gate floor for this lane: both gate runs print zero failures, equal counts and at least 3125 tests. Child 003 saw 3883 tests in 334 suites.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The fold in `9e60891a` deleted the ai-elements-swift package, its Package.swift dependency, product and test target, and rebuilt the kept views as design-system components on our tokens: the Phosphor icon set and shimmer as atoms, disclosure and activity row as molecules, and the markdown renderer and response as organisms, with the call sites in all 33 importing files moved to the new names and AIElementsTheme dropped. `aa698627` inlined the composer field into chat-popover-chrome.swift and deleted the prompt input component. `5cc1d9dd` registered the twelve folded chat components in the design system with component folders, relative symlinks, gallery renders, components.json entries and doc entries. `7f45b459` re-derived the catalog anchors and prose against the folded sources. `5c7cc281` re-took the six About renders after the fold changed the About copy. `ad90355a` brought the folded components onto the convention tokens after the convention gate failed twelve issues, moving raw layout literals onto theme metrics, inks onto semantic roles, the task mark onto the Phosphor check and the failed glyph onto the destructive coral, and refreshing the baseline header. `c3fe1b92` re-took the eighteen renders whose captured pixels changed and re-pointed both index Heads.

### The commits

| Commit | Subject | Change |
|--------|---------|--------|
| `9e60891a` | `refactor(app): fold ai-elements-swift into the design system` | 0000761, 687 files, package deleted, kept views rebuilt, tests ported, notices moved |
| `7d4a6c7f` | `docs(screens): re-point the screenshot index Head at the fold head` | 0000762, 2 files |
| `aa698627` | `refactor(app): inline the composer field and delete the prompt input component` | 0000763, 2 files |
| `5cc1d9dd` | `feat(app): register the folded chat components in the design system` | 0000764, 63 files, twelve components registered |
| `7f45b459` | `docs(app): re-derive catalog anchors and prose after the fold` | 0000765, 42 files |
| `5c7cc281` | `docs(app): re-take the six About screen renders after the fold` | 0000766, 8 files |
| `ad90355a` | `fix(app): bring the folded chat components onto the convention tokens` | 0000767, 13 files, convention gate green |
| `c3fe1b92` | `docs(app): re-take the eighteen renders the convention token fix changed` | 0000768, 20 files, 18 PNGs and both index Heads |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

A dispatched worker ran the identity lane non-interactively on 2026-12-21 with the gates pre-resolved in the brief. The worker built the reviewed callsite map at the child start head, applied the fold, inlined the composer field, registered the twelve components, re-derived the anchors and re-took the About renders. The convention gate then failed twelve issues in six tests over the folded files, and the worker fixed the code in `ad90355a` instead of raising the baseline, re-ran the filtered convention gate green with the ratchet back at zero raw literals, rendered the full 348-shot catalog to a temp root, and classified every pixel difference with a profile-aware comparison before re-taking the eighteen renders that really changed, viewing every changed region old against new. The closing build and both gates ran green at `c3fe1b92` with no heavy work beside them. Nothing was pushed and nothing was installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Deviations From the Plan

1. Live counts replace planning counts. The plan measured 22 importers (16 sources, 6 tests) and 44 declared types at `fb963158`. The live tree at `4c5ab0d3` holds 33 Swift importers (25 sources, 8 tests) and 47 declared types, because work landed between planning and the lane. The map records 47 type rows (37 rebuilt, 4 kept, 6 deleted), 33 importer rows and the deleted showcase file row, and its importer rows match the live tree exactly.
2. Code compliance over baseline grandfathering. The convention gate failed twelve issues in six tests after the fold: raw layout literals in the folded files, an SF Symbols checkmark, two `.secondary` inks and one `.red` ink. The fix went into the code in `ad90355a` because the 2026-12-20 baseline header records the merged design wave bringing font, radius, padding, spacing and color raw literals to zero, and the packet requires the rebuilt components on our tokens. `HierarchicalShapeStyle.secondary` appears in only one file tree-wide, so it is not a settled pattern to hide behind, and DESIGN.md holds text in the textPrimary, textSecondary and textTertiary roles.
3. The composer field insets stay unscaled. They moved into ChatPopoverMetrics as unscaled properties (14 and 4) with a reason comment, deliberately preserving the exact rendering `aa698627` documented and following the file's own unscaled line fragment padding precedent. Rem-scaling them would change the 200 percent zoom screen.
4. The baseline header totals were recomputed from the rows, which corrected two stale numbers: the old header said shorthandColor 17 and plain 67 while the rows summed 15 and 66. The refreshed header names shorthandColor 15 and plain 70, the row sums after the four new rows.
5. Four chromeless hit areas joined the plain allowlist with durable reasons and baseline rows: attachment, attachment-preview, disclosure and source-passage.
6. Eighteen renders were re-taken. The convention fix changed captured pixels (muted inks on quotes, list marks, bullets and secondary headings, the destructive coral on failed glyphs, the Phosphor task check), and eleven of the fifteen screens also carried old app and CLI names (Paste into Orca, oldname-cli) that the rename children had left in the rendered fixture text. The operator rule holds that a render showing an old name is a defect to fix, not to list.
7. The re-take set was chosen with a profile-aware pixel comparison. Each PNG embeds its display's ICC profile, and raw pixel values differ between render sessions on different displays even when the code is unchanged: the amber and blue shifts across many screens were display-profile artifacts, not code changes. Converting both pictures through their embedded profiles to sRGB first leaves only the real changes.
8. Clock drift is render-time noise. The chat fixtures stamp sessions with the wall clock, so 19d, 19e and 19j changed only their timestamps and were not re-taken.
9. Previews and the unfiltered full test run were not exercised. The dispatched brief defines the child gate as the build plus two filtered gate runs, and the done-check encodes the same.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Callsite map | `scratch/ai-callsite-map.tsv`: 47 type rows (37 rebuilt, 4 kept, 6 deleted), 33 importer rows matching the live tree exactly, 1 deleted showcase file row |
| Import scan | `rg -l '^import AIElementsSwift' app --glob '*.swift'` prints 0 |
| Theme scan | `rg -l 'AIElementsTheme' app --glob '*.swift'` prints 0 |
| Dead symbol scan | prints 0 over the 6 deleted types, the showcase and the prompt input |
| Package deletion | `test ! -d app/ai-elements-swift` exits 0 and Package.swift names no ai-elements line |
| Ported tests | 22 kept tests (13 markdown, 5 icon geometry, 4 reasoning) pass inside both gate runs, 4 slider tests absent |
| Convention checker | `files=1262 skipped=13 violations=0` |
| Filtered convention gate | 24 tests in 2 suites passed, gate exit=0 seconds=70, ratchet font=0 radius=0 padding=0 spacing=0 color=0 |
| Catalog checker | `entries=264 anchors=1138 violations=0` |
| Playbook checker | `scenarios=264 entries=264 violations=0` |
| README images checker | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| check_set.py | components `pngs=124 linked=124` RESULT: PASS, screens `pngs=224 linked=224` RESULT: PASS |
| Checker unit tests | `Ran 119 tests` and `OK` from `scripts/checks` |
| Licence check | `bash scripts/check_licenses.sh` prints `notices=complete` and `missing=0` |
| Symlinks | `find app/design-system -type l` shows 200 symlinks with 0 broken |
| Build | `scratch/build.log` at head `c3fe1b92`: the ok line naming com.oldname.app and `build exit=0` |
| Gate run 1 | `scratch/gate1.log`: `Test run with 3883 tests in 334 suites passed after 85.529 seconds.` and `gate exit=0 seconds=108` |
| Gate run 2 | `scratch/gate2.log`: `Test run with 3883 tests in 334 suites passed after 80.492 seconds.` and `gate exit=0 seconds=91`, equal counts with run 1 |
| First convention gate | `scratch/gate1-attempt1-failed.log` at `5c7cc281`: gate exit=1 seconds=97, 12 issues in 6 tests, preserved as evidence |
| Render re-take | 18 PNGs re-taken at `c3fe1b92`, every changed region viewed old against new, manifest rows byte-identical, both index Heads name `ad90355a` |
| Done-check | `scratch/done-check.log`: all seven legs OK and `RESULT: PASS` |
| Strict validation | exactly one `RESULT: PASSED` with 0 errors and 0 warnings at the final closure run |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Manual rows stay with the operator.** Rows M1 to M4 and A1 to A3 in `scratch/manual.md` are unticked with reasons. The lane never launches or drives the installed app.
2. **Previews and the unfiltered full test run were not exercised.** The dispatched brief defines the child gate as the build plus two filtered gate runs. The operator may run `bash scripts/app.sh previews` (row M3).
3. **The installed app predates the fold.** The chat surfaces change only after child 007 rebuilds and the operator reinstalls, which row A1 covers.
4. **Clock-stamped chat fixtures.** The harness does not pin the chat clock, so 19d, 19e and 19j keep older timestamps than the re-taken screens. This is render-time noise, not a code difference.
5. **Raw pixel diffs across render sessions are meaningless without profile-aware conversion.** Each PNG embeds its display's ICC profile. Future re-take sets should compare through the embedded profiles to sRGB first.
6. **The baseline header correction is recorded in `ad90355a`'s commit body**, which names the two stale numbers and their true row sums.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files-changed -->
## Files Changed

| Path | Action | Purpose |
|------|--------|---------|
| `app/ai-elements-swift` | Delete | The package, its Package.swift dependency, product and test target |
| `app/native/sources/native-app/design-system` | Create/Modify | The rebuilt atoms, molecules and organisms on our tokens |
| `app/native/sources/native-app/chat-popover-chrome.swift` and `chat-popover-metrics.swift` | Modify | Composer field inlined in `aa698627`, field insets as unscaled metrics in `ad90355a` |
| `app/native/tests/transcriber-tests` | Create/Modify | Ported tests, convention tests and the refreshed baseline |
| `app/design-system` | Create/Modify | Component folders, symlinks, generator, artwork, components.json, README, HTML, DESIGN.md |
| `app/assets/screenshots` | Modify | Twelve new galleries in `5cc1d9dd`, six About renders in `5c7cc281`, eighteen re-takes in `c3fe1b92`, both index Heads |
| `app/feature-catalog` and active docs | Modify | Anchor and prose re-derivation in `7f45b459` |
| `THIRD-PARTY-NOTICES`, `app/NOTICE`, `resources/licenses` | Modify | Vercel and Phosphor notices moved verbatim |
| This packet folder | Modify | Records, this summary, helper scripts, scratch evidence (gitignored) |
<!-- /ANCHOR:files-changed -->

---

<!-- ANCHOR:manual -->
## Manual Rows

The operator manual and installed-app rows stay unticked for the operator in `scratch/manual.md` (rows M1 to M4 and A1 to A3). The lane never launches or drives the installed app, and nothing was installed.
<!-- /ANCHOR:manual -->
