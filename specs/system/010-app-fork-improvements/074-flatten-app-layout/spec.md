---
title: "Feature Specification: Phase 74: flatten-app-layout"
description: "The four packages under muesli-app/native/ move to the app/ root and the app folder is renamed from muesli-app/ to app/, with every path reference updated, so the app folder reads as packages plus docs, and the design system sits beside them. The packet names the target tree, counts every reference to a native/ path, and plans the move, the script paths, the docs and the full verification. Upstream is an ideas reference only, so repin mapping and merge checks are dropped and retired in 076."
trigger_phrases:
  - "flatten app layout"
  - "phase 74 app layout"
  - "move native packages to app root"
  - "why does native folder exist"
  - "design system location"
  - "flatten muesli-app"
  - "rename muesli-app to app"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 74: flatten-app-layout

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator asked on 2026-12-14 and chose the flatten himself |
| **Status** | Done, landed as 67502b8, 81c61c3, 47c3169 and 34ae7a7 |
| **Created** | 2026-12-14 |
| **Branch** | main; landed as 67502b8, 81c61c3, 47c3169 and 34ae7a7 |
| **Parent Spec** | ../spec.md |
| **Phase** | 74 of 76 |
| **Predecessor** | 073-prerelease-version-renumber |
| **Successor** | 075-sk-code-alignment, whose Track B waits for this packet |
| **Sibling** | 076-retire-upstream-repin, which retires the repin tooling; recommended to land before this packet |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q6, and the build plan names every file, script, mapping entry and checker it will touch. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the layout of `muesli-app/` and its rename to `app/`. It moves the four packages that live under `muesli-app/native/` to the `app/` root with `git mv`, renames `muesli-app/` to `app/`, then follows every reference to `muesli-app/`, `native/` and the old package paths in the build scripts, the gate scripts, the surviving convention checker and its fixtures, the docs, the catalog and the screenshot commands. It settles where the design system lives and folds in the queued move of `DESIGN.md` and `mapping.md`. Repin mapping and merge tooling are not a constraint and are retired separately in `076-retire-upstream-repin`.

It does **not** change Swift source logic, a package name, a target name, a product name, a test name or the app's behavior. The landing's only Swift edits are relative path climbs in four test files (`47c3169`) and one stale path comment (`34ae7a7`); no test name or behavior changed. It does not change the database, the settings or any meeting. It does not rewrite completed spec packets, because those record the tree as it was.

**Dependencies**:

- The queued token tiers patch, which creates `muesli-native/sources/muesli-native-app/design-system/tokens/` and is the first code to use that folder. It must land before the move, because it moves `muesli-theme.swift` inside the package.
- The queued Command-T next-meeting patch, which edits the meetings list and the controllers, all under `native/`.
- `scripts/fork.sh`, whose build and test gate address the packages through `${BUILD_SRC}/native/...`. Its repin commands are retired in `076-retire-upstream-repin`.
- `076-retire-upstream-repin`, recommended to land before this packet: it removes the repin tooling and merge tests that would otherwise be rewritten for nothing.
- `072-app-docs-to-skill-references`, which plans to move eight and delete forty-eight items under
  `app/docs/`, the same tree the docs row of section 4 counts. The two packets must not
  interleave: whichever lands second rewrites the paths the other leaves.
- `078-fork-rebrand-and-sponsor-removal`, whose name decision names the app Skilled Transcriber and whose folder rename this packet executes with it. Both moves land in the same release window; 078 tier 1 follows this packet.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

> Operator decision, 2026-12-14: "when we renamed we should also rename muesli-app folder to /app". The `muesli-app/` folder becomes `app/` as part of the rename, so the folder name no longer carries the old product name. The flatten and the rebrand coordinate: the flatten moves the packages up into the app folder, and the rename makes that folder `app/`. Do both moves in the same release window, so paths change once.
>
> Operator, 2026-12-14: "And ofcourse update all path references". Every reference to `muesli-app/`, `native/` and the old package paths is updated in the same change: scripts, Package.swift, the Xcode project, .gitignore, the build cache layout, the screenshot harness commands, the docs, catalog and playbook, the skill references, AGENTS.md, the READMEs, the spec docs and the loop scripts. Done means `rg -n "muesli-app/|/native/"` over the tracked tree returns only intended history lines, the doc link checkers pass, and the build, both gates and the install pass on the new paths.
>
> Name decision, 2026-12-14 (verbatim): "Skilled Transcriber will be the name of our app". The product is Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`; the bundle ID, the `muesli-cli` binary, the skill name and the repository names stay open (078 Q2 to Q5). This packet changes folder paths only; the visible product rename belongs to 078 tier 1. Future-state paths in this packet are written under `app/`; the measured block and the Before column keep the `muesli-app/` paths read on 2026-12-14.

### User Request (verbatim, 2026-12-14)

> "why lives design system in root of app and does native folder exist why not have all
> in root or move design system into native"

Told that the layout mirrors upstream Muesli's tree and that `native/` holds four packages
(`muesli-native`, the SwiftPM app; `ai-elements-swift`; `cotypist-input-method`; `muesli-xcode`),
the operator answered:

> "Flatten native/ too"

### Why the tree looks like this today

`muesli-app/` is upstream Muesli v0.8.6 with the fork's changes layered on it, not a folder the
fork designed. Upstream ships its packages under `native/`, and the fork kept that shape while
`fork/conversion/renames.json` mapped an upstream path to a tree path for merges. The operator
decision of 2026-12-14 ends that reason: upstream is an ideas reference only, and
`076-retire-upstream-repin` retires the pin, the map and the merge tooling. `design-system/` sits
beside the packages, with the fork's own files under `styles/` and `assets/`.

That answers the "why". It does not answer the operator's other half: the app folder now reads as
one code folder plus eight folders that are documents, build scripts or assets, and the design
system is the one folder next to `native/` that a person would expect to sit with the code.

### Problem Statement

`muesli-app/native/` is a single grouping folder with four children and no file of its own. It
exists for upstream's convenience, and every script and document in the fork spells it out: the
build script, the test gate, the screenshot command, the catalog anchors and the architecture
diagram. After flattening, those paths lose one segment and about 2,173 lines of reference have
to follow, with the repin map and merge tests excluded because 076 retires them.

### Purpose

Put the four packages at the `app/` root and keep the design system beside them, so the app
folder is packages and documents, flat and predictable. Rename the folder to `app/` in the same
release window with 078 and update every path reference. Fold in the queued design-system decision
so there is one answer to where the docs live, and prove the move with the build, the gate twice
and the three checkers.

### Operator Decisions (2026-12-14)

| Decision | Consequence |
|----------|-------------|
| Flatten `native/` | The four packages move to `app/`, and `muesli-app/native/` disappears |
| Rename the app folder | `muesli-app/` becomes `app/` with every path reference updated in the same release window, coordinated with 078 |
| The design system stays with the app | `app/design-system/` sits beside the four packages after the move (Q1) |
| One commit for the move | `git mv` only, so git records renames and a reader can follow the move |

### New Operator Decision (verbatim, 2026-12-14)

> "I do not expext to ever repin from source and only take ideas / logic from upstream if they improve a feature we use or add something new we want too"

Upstream Muesli is no longer tracked as a source to repin or merge; it is a reference for ideas only. Constraints that existed only to keep repins and merges working are gone. This packet drops the repin-mapping phase and the merge-risk sections. `muesli-app/fork/UPSTREAM.json`, the repin-only conversion tools and merge tests, and the `scripts/fork.sh repin` commands are not a constraint and are retired in `076-retire-upstream-repin`.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Measured on 2026-12-14 from the working tree, planning only, no build and no app run:

```text
$ ls muesli-app/native/
ai-elements-swift  cotypist-input-method  muesli-native  muesli-xcode

$ python3 -c "...renames.json..."
entries: 857
keys starting native/: 851
values starting native/: 851

$ rg -c "native/" muesli-app/feature-catalog/ | wc -l
271
$ rg "native/" muesli-app/feature-catalog/ | wc -l
1921

$ rg -c "native/" muesli-app/ARCHITECTURE.md
52

$ rg -l "native/" muesli-app/scripts/ | wc -l
19
$ rg "native/" muesli-app/scripts/ | wc -l
36

$ rg -n '\.\./ai-elements-swift' muesli-app/native/muesli-native/Package.swift
23:        .package(path: "../ai-elements-swift"),

$ rg -n '\.\./muesli-native' muesli-app/native/muesli-xcode/project.yml
23:    path: ../muesli-native
31:      - path: ../muesli-native/sources/muesli-native-app-shell

$ rg -c "native/" muesli-app/.gitignore
7
```

Two readings shape the plan. The relative paths between the four packages survive the move
unchanged, so `Package.swift`, `project.yml` and every target `path:` need no edit. Second, the
repin map (`renames.json`, 857 entries, 851 under `native/`) is no longer maintained: the decision
of 2026-12-14 retires it in 076, so the flatten does not rewrite it.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:target-tree -->
## 3. TARGET TREE

### Before and after, every top-level item of `muesli-app/` becoming `app/`

| Item | Before | After | Change |
|------|--------|-------|--------|
| `AGENTS.md` | `muesli-app/AGENTS.md` | `app/AGENTS.md` | renamed with the folder, 7 path references rewritten |
| `ARCHITECTURE.md` | `muesli-app/ARCHITECTURE.md` | `app/ARCHITECTURE.md` | renamed with the folder, 52 references rewritten, topology redrawn |
| `CONTRIBUTING.md` | `muesli-app/CONTRIBUTING.md` | `app/CONTRIBUTING.md` | renamed with the folder, 5 references rewritten |
| `DCO` | `muesli-app/DCO` | `app/DCO` | renamed with the folder |
| `LICENSE` | `muesli-app/LICENSE` | `app/LICENSE` | renamed with the folder |
| `NOTICE` | `muesli-app/NOTICE` | `app/NOTICE` | renamed with the folder |
| `README.md` | `muesli-app/README.md` | `app/README.md` | renamed with the folder, 0 path references |
| `REVIEW.md` | `muesli-app/REVIEW.md` | `app/REVIEW.md` | renamed with the folder |
| `database-schema.md` | `muesli-app/database-schema.md` | `app/database-schema.md` | renamed with the folder, 3 references rewritten |
| `vercel.json` | `muesli-app/vercel.json` | `app/vercel.json` | renamed with the folder |
| `.gitignore` | `muesli-app/.gitignore` | `app/.gitignore` | renamed with the folder, 7 native rules, 5 of which follow the packages |
| `assets/` | `muesli-app/assets/` | `app/assets/` | renamed with the folder, 31 references in 2 screenshot index files |
| `changelog/` | `muesli-app/changelog/` | `app/changelog/` | renamed with the folder, 0 references |
| `design-system/` | `muesli-app/design-system/` | `app/design-system/` | renamed with the folder, 9 references in 2 files (Q1) |
| `docs/` | `muesli-app/docs/` | `app/docs/` | renamed with the folder, 39 references in 9 files |
| `feature-catalog/` | `muesli-app/feature-catalog/` | `app/feature-catalog/` | renamed with the folder, 1,921 references in 271 files |
| `fork/` | `muesli-app/fork/` | `app/fork/` | renamed with the folder; only the surviving convention checker, exclusions, tests and the two fork docs follow; repin-only files are retired in 076 |
| `manual-testing-playbook/` | `muesli-app/manual-testing-playbook/` | `app/manual-testing-playbook/` | renamed with the folder, 0 references; its checker must still print `violations=0` |
| `scripts/` | `muesli-app/scripts/` | `app/scripts/` | renamed with the folder, 36 references in 19 files |
| `native/ai-elements-swift/` | `muesli-app/native/ai-elements-swift/` | `app/ai-elements-swift/` | **moved** |
| `native/cotypist-input-method/` | `muesli-app/native/cotypist-input-method/` | `app/cotypist-input-method/` | **moved** |
| `native/muesli-native/` | `muesli-app/native/muesli-native/` | `app/muesli-native/` | **moved** |
| `native/muesli-xcode/` | `muesli-app/native/muesli-xcode/` | `app/muesli-xcode/` | **moved** |
| `native/` | `muesli-app/native/` | gone | deleted once empty |

### The tree after the move

```text
app/
├── AGENTS.md
├── ARCHITECTURE.md
├── CONTRIBUTING.md
├── DCO
├── LICENSE
├── NOTICE
├── README.md
├── REVIEW.md
├── database-schema.md
├── vercel.json
├── ai-elements-swift/          # was native/ai-elements-swift
├── assets/
├── changelog/
├── cotypist-input-method/      # was native/cotypist-input-method
├── design-system/              # stays beside the packages (Q1)
├── docs/
├── feature-catalog/
├── fork/
├── manual-testing-playbook/
├── muesli-native/              # was native/muesli-native
├── muesli-xcode/               # was native/muesli-xcode
└── scripts/
```

### What survives without an edit

The four packages address each other by relative path, and every relative path keeps its meaning
because both ends move one level together:

- `muesli-native/Package.swift:23`, `.package(path: "../ai-elements-swift")`, still resolves.
- `muesli-xcode/project.yml:23`, `path: ../muesli-native`, and `:31`,
  `- path: ../muesli-native/sources/muesli-native-app-shell`, still resolve.
- Every SwiftPM `path:` in both manifests is package-relative and does not move.

So the manifests, the Xcode spec and the target folders need no edit at all. The breakage is
entirely in the things that address the packages **from the app root**.

### Design system home (Q1)

**Recommended: `app/design-system/` stays where it is, beside the four packages, and the
code-side folders live inside the app package.**

| Layer | Home after the move | Contents |
|-------|--------------------|----------|
| Code | `app/muesli-native/sources/muesli-native-app/design-system/` | `tokens/` (created by the queued token tiers patch), later `components/` |
| Docs and reference | `app/design-system/` | `README.md`, `muesli-design-system.html`, `assets/brand/`, `styles/mapping.md`, `styles/raycast/DESIGN.md` and `source.md`, later `components/*.md` |

Four reasons:

1. The app target folder is `sources/muesli-native-app`, and SwiftPM treats a non-Swift file in a
   target as unhandled unless it is excluded or copied as a resource. A docs tree inside it needs
   one `exclude` entry per file, or ships 130 KB of HTML and Markdown in the app bundle.
2. `061-component-library` already plans its component pages under
   `app/design-system/components/` (`spec.md:84` and `:103`), so the docs home is decided.
3. The queued token tiers patch edits `app/design-system/README.md` and
   `styles/mapping.md` beside its code change, which is only natural if the docs stay there.
4. The HTML's six `@font-face` URLs climb one level (`../native/...` today) instead of two.

**Consequence for the queued move.** The earlier plan to move `DESIGN.md` and `mapping.md` into
`muesli-native/sources/muesli-native-app/design-system` is superseded. Both files stay under
`app/design-system/styles/`, and the operator's uncommitted two-line edit in
`styles/raycast/DESIGN.md` stays uncommitted at that path and is touched by no commit of this
packet. Q1 records the alternative and what it costs.
<!-- /ANCHOR:target-tree -->

---

<!-- ANCHOR:blast-radius -->
## 4. BLAST RADIUS INVENTORY

Counted on 2026-12-14 with `rg -c "native/"` per file, summed per area. A line that names two
paths counts once. `native/` means the path segment, not the adjective "native macOS". Area names
in this table are today's measured paths under `muesli-app/`; the edit targets after the coordinated
rename are the same items under `app/`.

| Area | Files | Lines | What changes |
|------|-------|-------|--------------|
| `scripts/fork.sh` | 1 | 4 path references | rsync filter, two test package paths, the LocalVQE lib dir; repin commands are 076's retirement |
| `scripts/status.sh` | 1 | 0 | nothing; it checks the installed app, not the source tree |
| `muesli-app/scripts/*` | 19 | 36 | build, release, CI shard, benchmark and test scripts |
| `muesli-app/.gitignore` | 1 | 7 | build output, the generated Xcode project, one legacy file |
| `muesli-app/fork/conversion/` surviving files | 3 | 28 | `exclusions.txt`, `convention_check.py`, `test_convention_check.py`; the repin-only map, delta, tools and tests are not touched and 076 retires them |
| `muesli-app/fork/` docs | 2 | 14 | `README.md`, `code-conventions.md` |
| `muesli-app/feature-catalog/` | 271 | 1,921 | every entry's implementation and test table, and its anchors |
| `muesli-app/manual-testing-playbook/` | 0 | 0 | no path; its checker must hold `violations=0` |
| `muesli-app/docs/` | 9 | 39 | 31 in two 2026-03 files, historical; 8 in seven live files |
| `muesli-app/assets/screenshots/` | 2 | 31 | `screens/index.md` (3), `components/index.md` (28) |
| `muesli-app/design-system/` | 2 | 9 | `README.md` (3), the HTML font URLs (6) |
| `muesli-app/AGENTS.md` | 1 | 7 | build, test, LocalVQE and the package rule |
| `muesli-app/ARCHITECTURE.md` | 1 | 52 | the topology tree, the flows, the build, 17 native links in a 26 entry list |
| `muesli-app/CONTRIBUTING.md` | 1 | 5 | the build and test commands |
| `muesli-app/database-schema.md` | 1 | 3 | three source links |
| READMEs inside the packages | 6 | 7 | 2 real path references, 4 link labels |
| Skill references | 3 | 4 | `system-map.md`, `data-model.md`, `history-and-open-items.md` |
| `059-ui-ux-improvement-loop/scripts/` | 2 | 6 | `gate.sh` (2), `node-check.sh` (4) |
| `.github/workflows/` | 2 | 0 | nothing; it triggers on `muesli-app/fork/**` |
| **Sum of the rows above** | | **2,173** | |

Not counted, and not changed: completed spec packets hold 474 `native/muesli-native` references in
139 documents. They record the tree as it was, and rewriting them would falsify the record.

### S1. `scripts/fork.sh`

| Line | Today | After |
|------|-------|-------|
| 50 | comment naming `dist-native/` and `local-vqe/lib/` | comment reworded |
| 100 | `--filter='P native/muesli-native/local-vqe/lib/'` | `P muesli-native/local-vqe/lib/` |
| 354 | `swift test --package-path "${BUILD_SRC}/native/muesli-native"` | `${BUILD_SRC}/muesli-native` |
| 358 | `swift test --package-path "${BUILD_SRC}/native/ai-elements-swift"` | `${BUILD_SRC}/ai-elements-swift` |
| 721 | `libdir="${BUILD_SRC}/native/muesli-native/local-vqe/lib"` | `${BUILD_SRC}/muesli-native/local-vqe/lib` |
| 754 | `"${BUILD_SRC}/scripts/build_native_app.sh"` | unchanged, the file name is not a path |

`BUILD_SRC` is `${CACHE}/src`, so the build cache layout changes with it: `~/Library/Caches/muesli-fork/src/native/muesli-native` becomes `~/Library/Caches/muesli-fork/src/muesli-native`. The sync is `rsync -a --delete`, so the first run after the edit removes the old `src/native/` whole.

Two parts of `fork.sh` that the request names hold no native segment and stay as they are:
`TEST_FILTERS` at line 133 holds suite type names, and `STAGE_DIR` at line 52 is
`${CACHE}/stage` with `${STAGED_APP}` below it. `run_tests` at line 348 is the only reader of the
package paths.

### S2. `scripts/status.sh`

Zero references. It checks `/Applications/Muesli.app`, the bundled `muesli-cli` and the library
under `~/Library/Application Support/Muesli/`. It is the post-install check of phase 5 and needs no
edit.

### S3. `app/scripts/*`

36 reference lines in 19 files:

| File | Lines | File | Lines |
|------|-------|------|-------|
| `build_native_app.sh` | 6 | `release.sh` | 2 |
| `README.md` | 4 | `release-preprod.sh` | 2 |
| `test_ci_metallib_scratch_path.sh` | 3 | `release-alpha.sh` | 2 |
| `test_meeting_video_encoding.py` | 2 | `RELEASE_CHECKLIST.md` | 2 |
| `test_application_termination.sh` | 2 | `verify_update_flow.sh` | 1 |
| `run_ci_test_shard.sh` | 2 | `test_packaged_cli.sh` | 1 |
| | | `test_ci_test_shards.sh` | 1 |
| | | `sign_cleanup_model_catalog.sh` | 1 |
| | | `diagnose_core_crash.py` | 1 |
| | | `build_localvqe.sh` | 1 |
| | | `benchmark-dictation-startup.swift` | 1 |
| | | `benchmark-dictation-recovery.swift` | 1 |
| | | `benchmark_dictation_pipeline.sh` | 1 |

The load-bearing ones:

- `build_native_app.sh:11`, `PACKAGE_DIR="$ROOT/native/muesli-native"`.
- `build_native_app.sh:52`, `XCODE_PROJECT_DIR="$ROOT/native/muesli-xcode"`.
- `build_native_app.sh:268`, `:337`, the LocalVQE lib and model paths.
- `build_native_app.sh:463`, the two `cotypist-input-method` sources.
- `build_localvqe.sh:11`, `build_native_app.sh:268`, `test_packaged_cli.sh:23`,
  `run_ci_test_shard.sh:334`, `:360`, `release*.sh:33`, `diagnose_core_crash.py:46`.
- `test_ci_test_shards.sh:8`, `test_root="$repo_root/native/muesli-native/tests/muesli-tests"`.

`ARCHITECTURE.md` calls the convention checker `n.py`, but the file on disk is
`convention_check.py`; the rename is older than this packet and is not its business.

### S4. `Package.swift` and the Xcode project

| Item | Line | Today | After |
|------|------|-------|-------|
| `muesli-native/Package.swift` | 23 | `.package(path: "../ai-elements-swift")` | unchanged, both ends move together |
| `muesli-xcode/project.yml` | 23 | `path: ../muesli-native` | unchanged |
| `muesli-xcode/project.yml` | 31 | `path: ../muesli-native/sources/muesli-native-app-shell` | unchanged |
| `muesli-xcode/*.xcodeproj/` | - | generated, gitignored at `native/muesli-xcode/*.xcodeproj/` | regenerated at `muesli-xcode/*.xcodeproj/` |

`xcodegen generate` must run once from `app/muesli-xcode/` after the move, because the
generated project under the old path is stale and gitignored. `build_native_app.sh:52` points at
the folder, so the move breaks the build until that line follows.

### S5. `app/fork/`

The repin mapping and merge tooling are no longer a constraint. `UPSTREAM.json`,
`renames.json`, `fork-delta.txt`, `upstream_merge.py`, `apply_mechanical.py`,
`plan_slices.py`, `kebab_names.py`, `logic_diff.py`, their tests and `testdata/` are not edited
by this packet; `076-retire-upstream-repin` retires them. Only the files the gate still uses
follow the move:

| File | Native lines | What changes |
|------|--------------|--------------|
| `conversion/exclusions.txt` | 5 | every entry loses `native/` |
| `conversion/convention_check.py` | 2 | the exclusion key roots at `:691` and `:693` name the four packages and `scripts` |
| `conversion/test_convention_check.py` | 21 | the fixture paths and the exclusion root follow the flattened tree |
| `README.md` | 7 | the live references; the phase-history rows stay |
| `code-conventions.md` | 7 | the folder rule and the example paths |

The conversion README and the repin docs are rewritten by 076 after retirement, not here.
`upstream_merge.py` and its folder-map assumptions are dropped with the repin flow, so no
merge has to be kept working against the flattened tree.

### S6. `.gitignore`

Seven lines in `app/.gitignore` (today `muesli-app/.gitignore`), all of them rule paths:

| Line | Rule |
|------|------|
| 66 | `dist-native/` (kept, it is the dist folder's name) |
| 67 | `native/muesli-native/.build/` |
| 68 | `native/muesli-native/.build-direct/` |
| 69 | `native/muesli-native/.xcodebuild/` |
| 70 | `native/muesli-native/local-vqe/lib/` |
| 73 | `native/muesli-xcode/*.xcodeproj/` |
| 104 | `native/system_audio.swift` (a legacy local file, never tracked) |

The root `.gitignore` has no `native` rule.

### S7. Build cache

`~/Library/Caches/muesli-fork/` holds `src/` (a copy of `app/`), `stage/Muesli.app`,
`xcodebuild/release/` and `spm/{test,ai-elements-test,release}`. A `repin-<tag>/` folder belonged to the retired repin. The source copy is
the only layout-sensitive part. The LocalVQE protect filter moves with the packages, so the old
`src/native/muesli-native/local-vqe/lib/` is deleted by the next `--delete` sync and rebuilt by
`build_localvqe.sh` from `~/Library/Caches/muesli-fork/localvqe`.

### S8. Screenshot harness and the indexes

- `assets/screenshots/screens/index.md:25` names the suite path,
  `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`;
  `:31` carries the rsync filter; `:33` carries `--package-path "$C/src/native/muesli-native"`.
- `assets/screenshots/components/index.md` carries 28 source paths, one per component.
- `scripts/fork.sh` is the source of the filter those commands copy, so the two must agree after
  the move.

### S9. Docs

| File | Lines | Character |
|------|-------|-----------|
| `ARCHITECTURE.md` | 52 | live: the tree at 57 to 58, 17 native links in the 26 entry list at 217 to 242, the build at 184 |
| `feature-catalog/` | 1,921 in 271 files | live: every entry's file table and anchors, checked by the checker |
| `docs/` | 39 in 9 files | 21 in a 2026-03 execplan and 10 in its report, historical; 8 more elsewhere |
| `AGENTS.md` | 7 | live: the build commands and the LocalVQE rule |
| `CONTRIBUTING.md` | 5 | live: the build and test commands |
| `database-schema.md` | 3 | live links |
| package READMEs | 7 in 6 files | 2 real paths, 4 link labels |
| skill `references/` | 4 in 3 files | `system-map.md:42`, `data-model.md:27`, `history-and-open-items.md:156` and `:157` |

The catalog anchor checker, `fork/conversion/check_catalog_anchors.py`, takes `--root` as an
argument and resolves every listed path under it, so the move needs no change in the checker,
only in the 1,921 paths it reads. The playbook checker walks links and sections and holds no
source path, but it must still print `violations=0` after the catalog moves. The convention checker
carries the same root list in its exclusion keys, listed in S5.

### S10. The UI/UX loop gate

`059-ui-ux-improvement-loop/scripts/`, two scripts, six references:

| File | Line | Today |
|------|------|-------|
| `gate.sh` | 35 | `tests="${root}/muesli-app/native/muesli-native/Tests"` (after: `app/muesli-native/tests`) |
| `gate.sh` | 106 | `local pkg="${cache}/src/native/muesli-native"` (after: `${cache}/src/muesli-native`) |
| `node-check.sh` | 131 | `grep -q '^muesli-app/native/'` on the patch scope (after: `^app/`) |
| `node-check.sh` | 159 | `convention_check.py native/muesli-native/Sources` (after: `app/muesli-native/sources`) |
| `node-check.sh` | 162 | `convention_check.py native/muesli-native/Tests` (after: `app/muesli-native/tests`) |
| `node-check.sh` | 209 | `grep -q '^muesli-app/native/.*/Sources/'` (after: `^app/.*/sources/`) |

Lines 35, 159, 162 and 209 spell `Tests` and `Sources` with a capital, which resolves only on a
case-insensitive disk. The move is the moment to spell them as they are on disk.

### S11. CI

`.github/workflows/conversion-tools.yml` triggers on `muesli-app/fork/**` today and runs in `muesli-app/fork/conversion` (after the rename: `app/fork/**` and `app/fork/conversion`). It names no `native/` path, so it keeps working as long as `fork/` stays where it is. `.github/workflows/README.md` says upstream's workflows are not kept.
<!-- /ANCHOR:blast-radius -->

---

<!-- ANCHOR:scope -->
## 5. SCOPE

### In Scope
- The four `git mv` moves, the `muesli-app/` to `app/` folder rename, and the removal of the empty `muesli-app/native/`.
- Every reference to `muesli-app/`, `native/` or an old package path in the areas of section 4, except completed spec packets.
- `conversion/exclusions.txt`, the exclusion roots of `convention_check.py` and its test fixtures.
- The `ARCHITECTURE.md` topology tree, the six font URLs in the design-system HTML, and the two
  screenshot index files.
- One `xcodegen generate` from the new folder, as the build path requires.
- Repin retirement is out of scope and belongs to `076-retire-upstream-repin`.
- The seven packet documents and the parent phase row on acceptance.

### Out of Scope
- Any Swift source logic, test, manifest, target, product or package name; the landing made only relative path climbs in four Swift test files and one stale path comment.
- The app's behavior, its settings, its database or the installed app.
- `fork/` moving, the CI workflow, and upstream's own docs.
- The 474 `native/` references inside completed spec packets.
- Any change to `~/muesli-recovery` or to the open worktree's branch.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/` to `app/` and `{ai-elements-swift,cotypist-input-method,muesli-native,muesli-xcode}/` | Move | Folder rename plus four `git mv` moves, one commit |
| `scripts/fork.sh` | Modify | Four paths, one comment |
| `app/scripts/*` | Modify | 19 files, 36 lines |
| `app/.gitignore` | Modify | Five rules, two kept (`dist-native/`, the legacy local file) |
| `app/fork/conversion/{exclusions.txt,convention_check.py,test_convention_check.py}` | Modify | Exclusion list, exclusion roots and their test fixtures |
| `app/fork/{README.md,code-conventions.md}` | Modify | Five live sections |
| `app/feature-catalog/**` | Modify | 271 files, 1,921 paths |
| `app/{AGENTS.md,ARCHITECTURE.md,CONTRIBUTING.md,database-schema.md}` | Modify | 67 paths and one tree |
| `app/docs/*` | Modify | 39 paths, historical files marked or updated |
| `app/assets/screenshots/{screens,components}/index.md` | Modify | 31 paths and one command |
| `app/design-system/{README.md,muesli-design-system.html}` | Modify | 3 paths, 6 font URLs |
| `app/**/README.md` (inside the packages) | Modify | 2 paths, 4 labels |
| `references/{system-map,data-model,history-and-open-items}.md` | Modify | 4 references and one timeline row |
| `specs/.../059-ui-ux-improvement-loop/scripts/{gate,node-check}.sh` | Modify | 6 paths, 3 case fixes |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 6. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The four packages live at the `app/` root, `muesli-app/` is renamed to `app/`, no file content changes in the move commit, and `muesli-app/native/` no longer exists |
| REQ-002 | `bash scripts/fork.sh build` prints its `ok` line from the moved tree, and `xcodegen generate` ran from `app/muesli-xcode/` |
| REQ-003 | The test gate passes twice from the final tree with the same suite names as before the move |
| REQ-004 | The surviving convention checker follows the move: `convention_check.py` exclusion roots, `exclusions.txt` and `test_convention_check.py` match the flattened paths, and the repin-only map and merge tools are left for 076 |
| REQ-005 | The catalog anchor checker, the playbook checker and the convention checker each hold their baseline after the move |
| REQ-006 | No tracked file and no live document names a `muesli-app/` or `muesli-app/native/` path, apart from completed spec packets and the historical rows named in section 4 |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | The design system keeps one docs home under `app/design-system/`, and `DESIGN.md` and `mapping.md` stay there, superseding the queued move (Q1) |
| REQ-008 | The two screenshot index files carry the new paths and the render command, and `check_set.py` prints its pass line |
| REQ-009 | No repin tooling file is edited (`UPSTREAM.json`, `renames.json`, `fork-delta.txt`, `upstream_merge.py` and the repin-only tools and tests are unchanged), and retirement is left to 076 |
| REQ-010 | `scripts/fork.sh install` followed by `scripts/status.sh` shows the installed app healthy, or the packet states that no install was taken |
| REQ-011 | The history file gains a dated row, and this packet's seven documents agree on the counts |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 7. SUCCESS CRITERIA

- **SC-001**: `ls app/` shows the four packages beside `design-system/`, `ls muesli-app` fails, and `ls app/native` fails.
- **SC-002**: `git log --follow` on one moved file under `muesli-native/` reaches its old path, and
  the move commit lists renames with 100 percent similarity.
- **SC-003**: `bash scripts/fork.sh build` prints one line starting with `ok` and ending with the
  Shortcuts metadata check.
- **SC-004**: The gate passes twice with the same test and suite counts as the pre-move baseline.
- **SC-005**: `python3 -I app/fork/conversion/convention_check.py app` prints
  `violations=0`, the catalog checker prints its baseline, and the playbook checker prints
  `scenarios=N entries=N violations=0`. No repin tooling file changed.
- **SC-006**: `rg -n "muesli-app/|src/native/" --glob '!specs/**'` returns only the intended history lines (for example an intentional historical quote), and `check_set.py` prints `RESULT: PASS`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 8. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Repin-only files are edited here by mistake | Work is spent on files 076 is about to delete | Leave `UPSTREAM.json`, `renames.json`, `fork-delta.txt` and the repin-only tools and tests untouched; 076 retires them |
| Risk | A stale build cache keeps the old `src/native/` | A build mixes old and new paths, or LocalVQE is silently missing | The rsync filter moves in the same commit; the first run after it deletes `src/native/` and rebuilds LocalVQE |
| Risk | The move breaks signing and the staged bundle | A build that compiles but fails `verify_app` | Only source paths change; bundle layout, entitlements and the `stage/` path do not. The build's `EXCLUDED_SOURCE_FILE_NAMES` pattern matches by folder name and survives |
| Risk | The gate cannot find the tests | A green run over zero suites | `gate.sh:106` and `fork.sh:354` are updated with the move, and the run prints the same suite names as the baseline |
| Risk | 1,921 catalog anchors and every doc link go stale | The checkers fail and the docs lie | One scripted rewrite with a dry run and a per-file diff, then the three checkers |
| Risk | The open worktree at `.worktrees/001-speaker-identification` is on the old layout | A later rebase conflicts across every moved file | Land the move after that worktree closes or merges, or accept one conflict pass over the moved tree (Q5) |
| Risk | The recovery clones under `~/muesli-recovery/` hold scripts and proofs on the old paths | A replayed proof or patch fails, and a half-applied patch confuses a later session | Treat them as read-only history; the two queued patches are brought in before the move, and nothing under that folder is rewritten |
| Risk | The two queued patches touch `native/` and collide | A rebase across the move for every file they edit | Phase 0 lands both patches before the first `git mv` |
| Risk | 072 rewrites the same `docs/` tree | The two packets rewrite each other's paths and the 39 line count goes stale | Land one fully before the other, and recount the docs row in whichever starts second |
| Risk | A two-commit move does not build in between | `git bisect` lands on a broken commit | The move commit only renames, and the reference pass follows at once; the history says so, as phase 028 did |
| Risk | The folder rename to `app/` collides with 078's path and name changes | Paths rewritten twice or product strings changed in the wrong packet | 074 owns the folder move and path references; 078 tier 1 follows it; coordinate one release window as recorded in both packets |
| Dependency | `076-retire-upstream-repin` | Retires the repin tooling and tests | Recommended before this packet, so the move does not touch files about to be deleted |
| Dependency | `078-fork-rebrand-and-sponsor-removal` | Owns the Skilled Transcriber name and the `muesli-app/` to `app/` rename decision | Land the folder rename in this packet in the same release window; 078 tier 1 follows and consumes the settled paths |
| Dependency | The token tiers patch | It creates `sources/muesli-native-app/design-system/tokens/` and moves `muesli-theme.swift` | Land it first |
| Dependency | `xcodegen` on the build Mac | Without it, no App Intents metadata and no `ok` line | Confirm it is installed before phase 5; it was reported missing on 2026-12-07 |
| Dependency | The gate's test and suite counts captured in phase 0 | No before and after comparison | Capture them with the build `ok` line and the three checker lines, and compare after the move |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Does the whole design system stay at `app/design-system/`, or move into the app package? | It decides where `DESIGN.md` and `mapping.md` end up and whether the queued move stands | Stay at `app/design-system/`: the code folder holds tokens and components, the docs folder holds the reference. The queued move of the two files is superseded |
| Q2 | Does `muesli-xcode` stay a separate top-level folder? | It holds one file, `project.yml`, and exists only for App Intents metadata | Keep it separate at the root. Merging it into `muesli-native` would break `project.yml`'s `../muesli-native` paths and make the package carry a second build system |
| Q3 | Are the files under `app/docs/` rewritten, marked historical, or left to 072? | 31 of the 39 references sit in a 2026-03 execplan and its report, and 072 plans to move 8 and delete 48 items in the same tree | Mark the two 2026-03 files historical at the top, rewrite the 8 live references, and let 072 decide the rest |
| Q4 | Does the move commit also update `fork/README.md` and `code-conventions.md`, or does a second commit? | A one-commit move is easy to read, a mixed commit is not | Move in commit one, every reference in commit two, and say in both messages which is which |
| Q5 | Is the move allowed while the speaker-identification worktree is open? | A rebase there would conflict over every moved file | Wait for that branch to merge, then move. If the operator wants it now, plan the conflict pass and its cost |
| Q6 | Does the packet take an install, or stop at the build and the gate? | `fork.sh install` replaces `/Applications/Muesli.app` with dated backups | Stop at the build and the gate. The move changes no behavior, so the installed app still matches until the next feature lands |

### Recorded answers (2026-12-16)

| ID | Recorded answer | Kind | Date |
|----|-----------------|------|------|
| Q1 | Stay at `app/design-system/`: the code folder holds tokens and components, the docs folder holds the reference. The queued move of the two files is superseded | Named default (parent D8) | 2026-12-16 |
| Q2 | Keep `muesli-xcode` separate at the root. Merging it into `muesli-native` would break `project.yml`'s `../muesli-native` paths and make the package carry a second build system | Named default (parent D8) | 2026-12-16 |
| Q3 | Mark the two 2026-03 files historical at the top, rewrite the 8 live references, and let 072 decide the rest | Named default (parent D8) | 2026-12-16 |
| Q4 | Move in commit one, every reference in commit two, and say in both messages which is which | Named default (parent D8) | 2026-12-16 |
| Q5 | Operator answer, verbatim: "Move now, park branch (Recommended)". The speaker-identification worktree stays parked and its branch is not touched | Operator answer | 2026-12-16 |
| Q6 | Stop at the build and the gate. The move changes no behavior, so the installed app still matches until the next feature lands; no install is taken by this packet | Named default (parent D8) | 2026-12-16 |

Q1 to Q4 and Q6 are the recommended defaults, recorded as default taken under the overnight directive, 2026-12-16.

Landing note, 2026-12-17: the hidden install ran after the no-recording check at 00:36 local with backups stamped 2026-12-17-0036 (`scratch/install.log`); Q6's 2026-12-16 default was the worker's stop point at build and gate.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:evidence -->
## 10. EVIDENCE AND METHOD

The counts in section 4 come from one pass of `rg -c "native/"` per file on 2026-12-14, summed
per area, with `native/` read as the path segment and not as the adjective "native macOS". The
commands that back the two structural readings are in the measured-behavior block after section 2.
Three further readings set the plan's shape:

1. `renames.json` mapped only `native/` and `scripts/` for the old repin flow. That constraint is
   retired by the decision of 2026-12-14 and `076-retire-upstream-repin`, so only the tree side
   and the surviving checker matter here.
2. `.gitignore` holds seven native rules, of which five name a package path and two stay, and the
   root `.gitignore` holds none.
3. The token tiers branch, prepared outside the repository, moves `muesli-theme.swift` into
   `sources/muesli-native-app/design-system/tokens/` and edits `design-system/README.md` and
   `styles/mapping.md` beside it, which is why the docs home stays at the app root (Q1).
<!-- /ANCHOR:evidence -->
