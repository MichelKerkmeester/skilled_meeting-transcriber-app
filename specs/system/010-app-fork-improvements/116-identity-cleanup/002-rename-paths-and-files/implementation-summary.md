---
title: "Implementation Summary"
description: "The package tree, module folders, Xcode spec, 230 file basenames, design-system and app assets and every path reference moved off the inherited oldname and fork names through one deterministic collision-checked map, and the child closed in the identity lane on 2026-12-21 with the build and both gates run at the closing head."
trigger_phrases:
  - "rename paths and files implementation summary"
  - "phase 002 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/002-rename-paths-and-files"
    last_updated_at: "2026-12-21T08:45:00Z"
    last_updated_by: "worker"
    recent_action: "Closed child 002 at head c6b56cbf"
    next_safe_action: "Commit the closing records, then start child 003-rename-code-identifiers"
    blockers:
      - "Manual checks in the running app deferred to the operator"
      - "Previews and the unfiltered full test run not exercised in this lane"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/manual.md"
      - "scratch/path-rename-map.tsv"
      - "scratch/path-rename-parity.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-002-closing-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Live counts: 1244 renamed paths and 230 basenames at e757bf2e, not the 1119 and 118 planned at fb963158, because work landed between planning and the lane (2026-12-21)"
      - "Veil provenance record: its registry and checked-by sections are live paths the gate enforces, so they were updated in c6b56cbf after the first gate pair caught the drift, while the licence basis and decisions sections stay byte-identical (2026-12-21)"
      - "tokens.json: regenerated through the token export suite with OLDNAME_WRITE_TOKENS=1, never hand-edited, diff was the description line only (2026-12-21)"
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
| **Spec Folder** | 002-rename-paths-and-files |
| **Completed** | 2026-12-21, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `c6b56cbf`, build and both gates green, manual checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Child

- Head: `569a8504`, the STEP 0 screenshot re-take at `e757bf2e`, right after child 001 closed. The packet was planned at `fb963158`, see Key Decisions.
- Tracked paths outside `specs/` carrying a `oldname` or `fork` token: 1244 at `e757bf2e`, over 3237 tracked paths, with 230 distinct basenames to rename. Planning had measured 1119 paths and 118 basenames at `fb963158`.
- Convention checker: `files=1256 skipped=12 violations=0` (the root argument is `app`).
- Catalog checker: `entries=264 anchors=1138 violations=0`.
- Playbook checker: `scenarios=264 entries=264 violations=0`.
- README images checker: `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`, after the STEP 0 render set was re-taken at `e757bf2e`.
- Checker unit tests: 119 passing from `scripts/checks`.
- Gate floor for this lane: both gate runs print zero failures, equal counts and at least 3125 tests. Child 001 saw 3883 tests in 334 suites.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Every tracked path outside `specs/` that carried an inherited `oldname` or `fork` token moved to its new name, and every path reference followed. The pure move commit `6b52a4ea` shows exactly 1244 rename entries at 100 percent similarity, generated from one deterministic map (`scratch/path-rename-map.tsv`) that `gen_map.py` built from the live tree with a collision check after Unicode NFC and case folding over all 3237 tracked paths: `collisions=0 dir_collisions=0`. Commit `70df9381` retargeted the 88 design-system symlinks whose links keep their name but point into a renamed directory, with zero broken links after. Commit `2dfa3a45` moved the build and package path references: Package.swift, project.yml, the build scripts, the checkers, CI and the ignore patterns. The reference passes then followed the map through the feature catalog (265 pages, commit `7f7db6a3`, catalog anchor checker from 2194 violations to 0 over 1138 anchors), 127 current documents (`7ceadef2`), the app sources (`570a01e9`: 13 noticePath values, the export-logo Bundle.module lookup, source-tree dev-fallback asset lookups), 44 test files with 200 locator strings (`b08ab831`), the design-system data files (`8c759f2e`), the ignore patterns and skill path markers (`4c78d3bf`), the screenshot indexes (`9830a40f`), the bare directory mentions the updater skips by design (`7ad1a84d`), the token export suite with its baseline and the regenerated tokens.json (`b5ac3d9e`), and the veil provenance registry (`c6b56cbf`). The screenshot index Head lines were re-pointed in `0763cbd4`, `171c9412` and `405ba841` so the build guard stayed satisfiable, without re-rendering because no commit changed captured pixels.

### The commits

| Commit | Subject | Change |
|--------|---------|--------|
| `6b52a4ea` | `refactor(app): rename paths and files off the inherited oldname and fork names` | P1 pure moves, 1244 renames at 100 percent similarity |
| `70df9381` | `refactor(app): retarget the 88 design-system symlinks at the renamed sources` | P2 symlink targets, zero broken links |
| `2dfa3a45` | `fix(build): point build and package path references at the renamed tree` | P3 Package.swift, project.yml, build scripts, checkers, CI, gitignore |
| `0763cbd4` | `docs(screens): advance the index Head lines past the rename commits` | Build guard satisfiable after P3 |
| `7f7db6a3` | `docs(catalog): point feature catalog anchors at the renamed sources` | 265 catalog pages, anchor checker 2194 violations to 0 |
| `7ceadef2` | `docs(guides): point readme, skill and reference path mentions at the renamed tree` | 127 current documents |
| `570a01e9` | `fix(app): follow renamed notice paths and source-tree asset lookups` | 13 noticePath values, Bundle.module lookup, dev-fallback assets |
| `b08ab831` | `test(paths): point test source locators at the renamed tree` | 44 test files, 200 locator strings |
| `171c9412` | `docs(screens): re-point index Head after the app-source fix commit` | Build guard after 0000740 |
| `8c759f2e` | `docs(design-system): point manifest data files at the renamed sources` | components.json, assets.json, design-system.html |
| `4c78d3bf` | `docs(skill): point ignore patterns and skill path markers at the renamed tree` | app/.gitignore, local-skills graph-metadata.json |
| `9830a40f` | `docs(screens): point the screenshot indexes at the renamed sources` | components and screens index path mentions |
| `7ad1a84d` | `docs(paths): hand-fix the bare directory mentions the updater skips` | Bare directory names in current docs |
| `b5ac3d9e` | `test(paths): follow the renamed tree in the token export suite and its baselines` | Export suite locators, baseline.tsv, regenerated tokens.json |
| `405ba841` | `docs(screens): re-point index Head after the bare directory doc fixes` | Build guard after 0000746 |
| `c6b56cbf` | `fix(docs): follow the renamed tree in the veil provenance registry` | Registry and checked-by sections, caught by the first gate pair |

Two further commits on the branch carry the parent trailer, not this child's: `e757bf2e` (0000732) recorded child 001 closed in the parent spec, and `569a8504` (0000733) re-took the 336-picture render set at `e757bf2e` as STEP 0.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

A dispatched worker ran the identity lane non-interactively on 2026-12-21 with the gates pre-resolved in the brief. The worker generated the rename map from the live tree, proved parity (both set differences empty in `scratch/path-rename-parity.md`), made the moves with `git mv` in one pure move commit, retargeted the symlinks, and then applied the map-driven updater `scratch/update_refs2.py` in tiers, from full repo-relative paths down to bare top directories. Tiers E to G never run inside URL spans or protected token spans (`com.oldname.*`, `OLDNAME_*`, the oldname-cli product name, CamelCase Oldname* names), and every file was verified to keep its protected token multiset or it was reverted and reported as a conflict. The final dry run lists zero conflicts. The updater's known gaps were swept by hand: directory names at the end of a string, and bare directory mentions in docs. `tokens.json` was regenerated through the token export suite, never hand-edited. The first closing gate pair failed one issue, the veil provenance registry still naming old paths, which was fixed in `c6b56cbf` before the closing build and both gates ran green at that head. Nothing was pushed and nothing was installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Deviations From the Plan

1. Live counts replace planning counts. The plan measured 1119 paths and 118 basenames at `fb963158`. The map was generated at `e757bf2e`, where the live tree holds 1244 paths and 230 basenames, because later work landed between planning and the lane. The deviation is recorded in the spec's measured-behavior section and the task evidence names the live counts.
2. STEP 0 render first. The 336-picture render set was re-taken at `e757bf2e` before any move, so the README images checker had a Head this clone knows. Later commits advanced the index Head lines without a re-render because no commit changed captured pixels, and each commit body says so.
3. The veil provenance record was wrongly excluded by the prior handoff. Its registry (section 4) and checked-by list (section 5) are live paths the gate enforces, so the first gate pair failed one issue on registry drift. Commit `c6b56cbf` updated those two sections through updater tier A with 52 replacements, all targets verified on disk, while sections 1 to 3 (licence basis and decisions) stay byte-identical. The filtered veil suite then passed 4 tests with registered=36 marked=36.
4. Bundle-internal names stay for children 003 and 007. `oldname.icns` and `oldname_app_icon.png` in `build_native_app.sh` and `runtime-paths.swift` are staged bundle destinations, not path references, so the updater was not applied to those files.
5. Identity strings stay for children 003, 006, 007 and 010 per the path-versus-name rule: the OldnameCore and OldnameNativeApp target names, the oldname-cli product name, `OLDNAME_*` environment names, log prefixes, data directory names, acknowledgement ids and skill trigger phrases.
6. tokens.json was regenerated with `OLDNAME_WRITE_TOKENS=1 swift test --package-path app/native --filter DesignTokenExportTests` after the export suite locators were fixed. The suite passed 5 tests and the diff was the description line only. The file was never hand-edited.
7. local-skills graph-metadata.json has no hash field and no repo checker, so the updater's protected-token verification stood in for advisor regeneration, recorded in the commit body. Its trigger phrases stay for child 006.
8. Eight reviewed files keep their original wording, listed by the final updater dry run: `THIRD-PARTY-NOTICES`, `app/NOTICE`, `app/changelog/v0.1.1.0.md`, `app/maintenance/README.md` (historical records), `runtime-paths.swift` and `app/scripts/build_native_app.sh` (bundle-internal names held for 003 and 007), `references/app/history-skills.md` and `references/history-and-open-items.md` (history and settled decisions).
9. Previews and the unfiltered full test run were not exercised. The dispatched brief defines the child gate as the build plus two filtered gate runs, and the done-check encodes the same.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Rename map | `gen_map.py` at `e757bf2e`: `tracked_outside_specs=3237 renamed_rows=1244 symlink_rows=88 collisions=0 dir_collisions=0` |
| Parity proof | `scratch/path-rename-parity.md`: both set differences empty, old minus new and new minus old |
| Pure move commit | `6b52a4ea` shows 1244 rename entries at 100 percent similarity, no content edits |
| Collision check | `collisions=0` after Unicode NFC and case folding over all 3237 tracked paths outside specs |
| Path scan at head | `git ls-files \| grep -v '^specs/' \| grep -ciE 'oldname\|fork'` prints 0 |
| Symlink scan | NUL-safe scan prints `broken=0`; 88 retargeted links resolve |
| Checker unit tests | `Ran 119 tests` and `OK` from `scripts/checks` |
| Convention checker | `files=1256 skipped=12 violations=0` (root argument `app`) |
| Catalog checker | `entries=264 anchors=1138 violations=0` |
| Playbook checker | `scenarios=264 entries=264 violations=0` |
| README images checker | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Screenshot sets | `check_set.py` passes both sets |
| Token export suite | `Test run with 5 tests in 1 suite passed` after the locator fixes; tokens.json diff is the description line only |
| Veil provenance suite | `Test run with 4 tests in 1 suite passed` after the registry fix, registered=36 marked=36 |
| Reference updater | Final dry run `scratch/p4-dryrun-final2.txt`: zero protected-token conflicts, only the 8 reviewed excluded files remain |
| Build | `scratch/build.log` at head `c6b56cbf`: the ok line `ok ... signature, com.oldname.app, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata` and `build exit=0`, finished 2026-12-21T08:22:38Z |
| Gate run 1 | `scratch/gate1.log`: `Test run with 3883 tests in 334 suites passed after 57.344 seconds.` and `gate exit=0 seconds=68`, no failure line |
| Gate run 2 | `scratch/gate2.log`: same counts and `gate exit=0 seconds=67`, equal counts with run 1, no failure line, above the 3125 floor |
| Done-check | `scratch/done-check.log`: all seven legs OK and `RESULT: PASS` |
| Strict validation | exactly one `RESULT: PASSED` with 0 errors and 0 warnings at the final closure run |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Manual rows stay with the operator.** The operator and installed-app rows in `scratch/manual.md` are unticked with reasons. The lane never launches or drives the installed app.
2. **Previews and the unfiltered full test run were not exercised.** The dispatched brief defines the child gate as the build plus two filtered gate runs. The operator may run `bash scripts/app.sh previews`.
3. **Identity strings remain for later children.** Target names, the oldname-cli product name, `OLDNAME_*` environment names, log prefixes, data directory names, acknowledgement ids and trigger phrases keep their inherited names. Children 003, 006, 007 and 010 own them, and `scratch/handoff.md` lists the locations.
4. **Bundle-internal names remain for children 003 and 007.** `oldname.icns` and `oldname_app_icon.png` in `build_native_app.sh` and `runtime-paths.swift`, and the matching logo keys in the app sources, change together when those children rename them.
5. **Known gaps flagged for later children.** A stale exempt prefix `oldname-segmented-switch.swift` in design-system-convention-tests.swift, a kebab-rule example at local-skills skilled-transcriber-swift.md:127, and a trigger phrase in app/native/README.md:5.
6. **No render was re-taken after STEP 0.** The index Head lines advanced past commits that changed no captured pixels, documented in each commit body. A future commit that changes visible text needs a fresh render before the build guard passes.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files-changed -->
## Files Changed

| Path | Action | Purpose |
|------|--------|---------|
| 1244 tracked paths outside `specs/` | Move | Pure renames off the inherited oldname and fork names, 100 percent similarity |
| 88 design-system symlinks | Retarget | Links keep their name, targets follow the renamed directories |
| `app/native/Package.swift`, `app/xcode/project.yml`, build scripts, CI, ignore patterns | Modify | Build and package path references |
| `app/feature-catalog/` (265 pages) | Modify | Catalog anchors at the renamed sources |
| 127 current documents (READMEs, skill references, operator references) | Modify | Path mentions at the renamed tree |
| App sources (noticePath values, asset lookups) and 44 test files | Modify | Runtime and test locators at the renamed tree |
| `app/design-system/` data files and `tokens/tokens.json` | Modify and regenerate | Manifest data at the renamed sources, tokens regenerated through the export suite |
| Screenshot indexes and veil provenance registry | Modify | Index path mentions and Head lines, registry and checked-by sections |
| This packet folder | Modify | Records, this summary, scratch evidence (gitignored) |
<!-- /ANCHOR:files-changed -->

---

<!-- ANCHOR:manual -->
## Manual Rows

The operator manual and installed-app rows stay unticked for the operator in `scratch/manual.md`. The lane never launches or drives the installed app, and nothing was installed.
<!-- /ANCHOR:manual -->
