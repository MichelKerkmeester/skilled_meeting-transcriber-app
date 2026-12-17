---
title: "Implementation Plan: Phase 74: flatten-app-layout"
description: "How the four packages move to the app root: freeze the queued patches, one git mv commit, the script and cache paths, the surviving checker paths, the docs and the checkers, then the build, the gate twice and the install check. Repin tooling is retired in 076 and not a constraint."
trigger_phrases:
  - "flatten app layout plan"
  - "native packages move plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 74: flatten-app-layout

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Bash, Python 3, SwiftPM and xcodegen, Markdown; no Swift source logic changes, and the landing's only Swift edits are relative path climbs in four test files and one stale path comment |
| **Files** | 4 moved folders, 2 scripts at the skill root, 19 app scripts, the surviving fork checker files, 271 catalog files, 9 doc files, 2 screenshot indexes, 2 design-system files, 6 package READMEs, 3 skill references, 2 gate scripts |
| **Testing** | `scripts/fork.sh build`, the 059 gate twice, the catalog, playbook and convention checkers, `check_set.py`, `fork.sh install` and `scripts/status.sh` |
| **Owner** | DeepSeek |

### Overview

The move is mechanical and the risk is in the addresses. Two facts make it tractable:

1. The four packages keep their sibling relationships, so every relative path inside them
   (`Package.swift`, `project.yml`, target `path:`) survives untouched.
2. Every other reference is an address **from the app root** (`muesli-app/native/...` today) or from
   the cache copy of it (`${CACHE}/src/native/...`). The folder is renamed from `muesli-app/` to
   `app/` in the same window with 078, so one path rule rewrites every address: the root is `app/`
   and the `native/` segment is dropped, and for upstream's side keep it.

The plan is a freeze, one move commit that renames the folder and flattens the packages, then two
passes (scripts and surviving checkers, docs), then the full verification. The repin map, merge
tools and merge tests are retired by 076 and are not edited here. The product name Skilled
Transcriber is 078's tier 1; this packet moves the folder and updates paths only.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] The token tiers patch and the Command-T next-meeting patch are committed on `main`. Evidence: `scratch/worker-report.md` T001 row records commits `5056175` and `c79200f` as ancestors of the base.
- [x] The gate's test and suite counts, the three checker baselines and the render count are captured. Evidence: `scratch/baseline.txt`, `scratch/gate-before.log`, `scratch/checkers-before.txt` and `scratch/render-before.log`.
- [x] Q1 to Q6 are answered, and the design-system home is recorded in `spec.md` section 3. Evidence: `spec.md` section 9 records Q5 verbatim and Q1 to Q4, Q6 as recommended defaults taken under the overnight directive, 2026-12-16.
- [x] `xcodegen` and full Xcode are on the build Mac. Evidence: `scratch/tools.txt` has `Version: 2.49.1`, `Xcode 27.3` and `Build version 27C47`.
- [x] The speaker-identification worktree is merged or parked by decision (Q5). Evidence: the Q5 operator answer of 2026-12-16 is `"Move now, park branch (Recommended)"`; `scratch/review.md` check 8 records the branch and worktree parked and untouched.

### Definition of Done
- [x] `muesli-app/` is renamed to `app/`, `app/native/` does not exist and the four packages are at the `app/` root. Evidence: `scratch/review.md` check 1 records `muesli-app/` and `app/native/` absent; `scratch/worker-report.md` verification evidence lists the four packages at the app root.
- [x] `git diff --cached --summary` shows every moved file as a rename with 100 percent similarity. Evidence: `scratch/review.md` check 1 reports 1959 files changed, 0 insertions, 0 deletions and 1959 `R100` entries for move commit `67502b8`.
- [x] `bash scripts/fork.sh build` prints its `ok` line. Evidence: `scratch/build.log` at `head=34ae7a7...` prints one `ok` line ending `Shortcuts metadata` and `build exit=0`.
- [x] The gate passes twice with the baseline counts and no missing suite name. Evidence: `scratch/gate1.log` and `scratch/gate2.log` both print `Test run with 2320 tests in 213 suites passed`, `gate exit=0`, matching `scratch/baseline.txt`.
- [x] The catalog, playbook and convention checkers equal the baseline. Evidence: `scratch/checkers-before.txt` and `scratch/checkers-after.txt` are equal: `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`.
- [x] `scripts/status.sh` prints no `FAIL` line after the install check, or the packet states that no install was taken. Evidence: the hidden install is recorded in `scratch/install.log` (`install exit=0`, backups stamped `2026-12-17-0036`); `scratch/status-after.log` has no `FAIL` line.
- [x] Every row of `acceptance-criteria.md` is `Met`. Evidence: `acceptance-criteria.md` every row is `Met` with the landing evidence; the catalog's recorded current baseline is one finding, the `agent-terminal` feature not yet named in `features.tsv`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. APPROACH

### The move rule

| Upstream or tree side | Rule | Example |
|-----------------------|------|---------|
| App folder | rename the folder and update every reference | `muesli-app/` becomes `app/` |
| Tree path, from the app root | drop the `native/` segment | `muesli-app/native/muesli-native` becomes `app/muesli-native` |
| Tree path, from the cache copy | drop the same segment | `${CACHE}/src/native/muesli-native` becomes `${CACHE}/src/muesli-native` |
| A relative path inside a package | keep it | `../ai-elements-swift` stays |

### The one code rule that is not a path rewrite

`convention_check.py:691` and `:693` hard-code `native` in the exclusion key roots. After the move
the app roots are the four package folders plus `scripts`, so the list becomes
`("muesli-native", "ai-elements-swift", "cotypist-input-method", "muesli-xcode", "scripts")`.
`plan_slices.py`, `apply_mechanical.py` and `upstream_merge.py` carried the same kind of list but
are retired by 076, so they stay untouched.

### The design system

One docs home at `app/design-system/` and one code home at
`app/muesli-native/sources/muesli-native-app/design-system/`. `DESIGN.md` and `mapping.md` stay in
`app/design-system/styles/`, the queued move into the code folder is superseded, and the
operator's uncommitted two-line edit rides along untouched. The only edit under `design-system/` is
six `@font-face` URLs in the HTML, from `../native/muesli-native/resources/...` to
`../muesli-native/resources/...`.

### Why two commits and not one

Commit one only renames, so `git log --follow` and `git blame` read cleanly. Commit two updates
every reference. The tree does not build between them, which is the same shape phase 028 used and
the history row will say so.

### The four-commit landing

The landing kept the move commit rename-only (`67502b8`) and the reference pass separate
(`81c61c3`), then added two fix commits: `47c3169` corrected relative path climbs in four Swift
test files and two README links, and `34ae7a7` fixed one stale path comment. No Swift source logic,
test name or app behavior changed.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Freeze and baseline (logic owner, DeepSeek)

Land the two queued patches first, because every file they touch sits under `native/`:

- the token tiers patch, which moves `muesli-theme.swift` into
  `sources/muesli-native-app/design-system/tokens/`, adds `muesli-palette.swift` and
  `muesli-page-layout.swift`, adds `design-system-baseline.tsv` and edits 15 files in all;
- the Command-T next-meeting patch.

Then capture the baseline: `fork.sh build` (the `ok` line and the test count), the 059 gate twice,
the three checkers, and `check_set.py`. Records: `W/baseline.txt`, `W/gate-before.log`.

### Phase 1: The move (logic owner, DeepSeek)

One folder rename and four `git mv` moves in one commit, no content edit:

```bash
git mv muesli-app app
cd app
git mv native/muesli-native .
git mv native/ai-elements-swift .
git mv native/cotypist-input-method .
git mv native/muesli-xcode .
```

Records: `W/move-summary.txt`, holding `git diff --cached --summary` and a count of `rename` lines.

### Phase 2: Build and script paths (logic owner, DeepSeek)

`scripts/fork.sh` four live paths and one comment, `app/scripts/` 36 lines in 19 files,
`app/.gitignore` five rules, the surviving `fork/conversion` checker files (the exclusion
roots, `exclusions.txt` and `test_convention_check.py`), every remaining `muesli-app/` path
reference in scripts and docs updated to `app/`, then `xcodegen generate` from the new
`app/muesli-xcode/`. Records: `W/build.log`, `W/generate.log`.

### Phase 3: Docs and link checkers (logic owner, DeepSeek)

`feature-catalog/` 1,921 paths, `ARCHITECTURE.md` 52 and its topology tree, `AGENTS.md`,
`CONTRIBUTING.md`, `database-schema.md`, `docs/` by Q3, the two screenshot indexes, the
design-system HTML, the six package READMEs, the three skill references and the two 059 gate
scripts. Records: `W/catalog.log`, `W/playbook.log`, `W/convention.log`.

### Phase 4: Full verification (logic owner, DeepSeek)

`fork.sh build` for the `ok` line, the gate twice, the three checkers, `check_set.py`, then
`fork.sh install` and `scripts/status.sh` if Q6 says an install is taken. No repin dry run runs:
the tooling is retired in 076. Records: `W/build-after.log`, `W/gate1.log`, `W/gate2.log`,
`W/checkers-after.txt`, `W/status-after.log`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- **The move itself**: `git diff --cached --summary` lists renames with similarity 100 for every
  file, and `git log --follow` on one moved source reaches its old path.
- **The build**: `fork.sh build` prints one `ok` line whose last check is the Shortcuts metadata.
  A build that compiles but fails `verify_app` is a failure, not a partial pass.
- **The tests**: the gate twice, one run to catch flakes and one to confirm, with the suite names
  compared to the baseline list, not only the total.
- **The checkers**: the catalog checker's `entries=` and `anchors=` equal the baseline, the playbook
  checker prints `scenarios=N entries=N violations=0`, and the convention checker prints
  `violations=0` for the whole app.
- **The links**: `check_set.py` for the screenshot set, and one `rg` for any surviving
  `muesli-app/`, `muesli-app/native/` or `src/native/` outside the spec packets.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `076-retire-upstream-repin`, recommended before phase 1 so the repin-only files and tests are gone before the move.
- `078-fork-rebrand-and-sponsor-removal`, whose name decision is Skilled Transcriber and whose folder rename this packet executes in the same release window; 078 tier 1 follows.
- The queued token tiers and Command-T patches, landed before phase 1.
- `xcodegen` and full Xcode on the build Mac, because `fork.sh build` always takes the xcodebuild path.
- The `~/Library/Caches/muesli-fork` cache, which is rebuilt on the first run after the move.
- The `059-ui-ux-improvement-loop` scripts, which read `TEST_FILTERS` out of `scripts/fork.sh`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing irreversible happens: no app file is deleted, no database is touched and no meeting data is
involved.

- **Before the commit**: `git checkout -- .` and `git clean -fd app muesli-app` restore the tree;
  the folder rename and four `git mv` moves are index-only until commit.
- **After the move commit, before the reference pass**: `git revert` the move commit, which moves
  the folder and the four packages back.
- **After the reference pass**: revert commit two, then commit one, in that order.
- **The build cache**: `rm -rf ~/Library/Caches/muesli-fork/src ~/Library/Caches/muesli-fork/spm`
  removes every stale path; the next build downloads and compiles again.
- **The installed app**: untouched unless phase 5 takes the install, and `fork.sh install` prints
  its own undo line with the two dated backups.
<!-- /ANCHOR:rollback -->
