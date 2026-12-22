---
title: "Feature Specification: Phase 28: native-folder-names"
description: "36 folders under transcriber-app/native carry a capital letter. This phase renames each to kebab-case by the operator's decision of 2026-12-07, sets the folder of every SwiftPM target with path: and updates every reference to a native path."
trigger_phrases:
  - "native folder names"
  - "phase 28 native folder names"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 28: native-folder-names

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete. Committed as `61fbac7` and `8d62359` and pushed on 2026-12-07 |
| **Created** | 2026-12-07 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 28 of 28 by number. It runs after phase 020 and before phase 021 |
| **Predecessor** | 020-test-sources |
| **Successor** | 021-readmes-architecture |
| **Handoff Criteria** | Two commits are on `main`: one that only moves 815 files with identical content and one that updates the references. No folder under `transcriber-app/native` holds a capital letter, `renames.json` holds 857 entries, the whole filter list passes with the same test names, `bash scripts/fork.sh build` ends with its `ok` line and `delta_check` prints `delta=same files=69` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 28** of the Skilled Transcriber app fork improvements specification. It applies the kebab-case rule to the folders under `transcriber-app/native`. Phase 015 renamed the Swift files and left the folders alone. On 2026-12-07 the operator decided that no folder under `native/` may hold a capital letter. The phase has the number 28 because it was added last. It runs right after phase 020 and before phase 021, so the READMEs, the catalog and the upstream tool of the later phases are written for final paths.

**Scope Boundary**: The names of 36 folders under `transcriber-app/native`, the 815 tracked files that move with them, and every place that names one of those folders as a path: two package manifests, the xcodegen project file, six test files, three app sources that look up a bundled folder, build scripts, documents, the rename map, the delta file, `scripts/fork.sh` and one reference file of this system. No Swift module, target, product, package or type is renamed. No file is renamed. No file content changes besides those paths.

**Dependencies**:
- Phase 013 for `kebab_names.py`, `logic_diff.py` with `--renames` and `convention_check.py`
- Phase 014 for the source-tree model and `fork-delta.txt`
- Phase 015 for `renames.json` with its 712 entries and for the two-commit pattern
- Phase 020 committed as `8bb16c7`, so the tree holds no open work

**Deliverables**:
- Commit 1 on `main`: 815 moves, every one with identical content
- Commit 2 on `main`: the reference updates in 63 files, the ten notice lines among them, `renames.json` with 857 entries, `fork-delta.txt` with 69 lines, two small changes to `kebab_names.py` with their tests, the folder rule in `transcriber-app/fork/code-conventions.md`, a row in the change table of `transcriber-app/fork/README.md` and a dated timeline line
- `scratch/proof.txt` with the output lines of every check, and `scratch/commit.txt` with both commit ids, the second on the last line
- A short fan-out review of two lineages, as a new part under `specs/system/013-phase-reviews/review/`, run in a scratch clone before the commits
- No new test suite and no change to `TEST_FILTERS`

**Swarm**: 6 workers at most: 2 on `go`, 2 on `vibe`, 2 on `devin` and 0 on `codex`. Work units: no edit slice. Three read-only hunts for references a search cannot see, each done by two routes. The moves and the rewrite are made by script, run by the orchestrator. The cap is 20 workers in all across the three DeepSeek routes, with no smaller cap on `go`, by the operator's word of 2026-12-07.

**Upstream overlap**: Every file under `native/` that upstream changes later sits in another folder here. Upstream still spells the folders with capitals.

**Upstream update cost**: Higher than after phase 015, accepted by the operator's decision. The rename map finds each file. A line upstream changes in a manifest, a script or a document that names a native path conflicts with the rewritten line here. The number of such conflicts is not measured. The drill of phase 026 measures it.

**User-visible check after install**: None. The app behaves as before.

**Worth doing**: The operator's call of 2026-12-07, `Rename all, new phase`. The plan carries it out in full.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The fork declares kebab-case for its Swift file names. The folders that hold those files still carry the names upstream gave them: `TranscriberNative`, `Sources`, `TranscriberCore`, `Resources`. A path such as `native/TranscriberNative/Sources/TranscriberCore/custom-word-matcher.swift` mixes two conventions. SwiftPM finds a target by its folder name, the build scripts and the gate command name the package folder, and 197 lines of scripts, tests and documents name a native path.

### Purpose
No folder under `transcriber-app/native` holds a capital letter, every reference follows, the history of each file stays readable through one pure rename commit and the rename map lets an upstream update find each file and each folder.

### Rules Applied
- The operator's decision of 2026-12-07: folders under `transcriber-app/native` must not have capital letters. The answer `Rename all, new phase` covers every capitalized folder, sets `path:` in `Package.swift` and `project.yml` and keeps the Swift module and target names.
- The operator's answer `028, run before 021` fixes the folder name of this phase and its place in the order.
- Naming: "Each surface and language has a convention. Follow the convention the repository or its surface declares, and do not invent your own." (`.skilled/skills/sk-code/sk-code-quality/references/code-style-guide.md` section 2). The fork declares kebab-case, and this phase adds the folder rule to `transcriber-app/fork/code-conventions.md`.
- The folder rule is the kebab rule of `kebab_names.py`, applied to each folder name that holds a capital. A folder name without a capital stays. The exact results are the 36 rows of `scratch/folder-map.tsv`.
- Vendored folders are renamed too, since the answer says all. The content of vendored files stays untouched, by the answer to question Q8 of `../spec.md`.
- License text stays byte for byte, by goal decision D6 of `../goal.md`. Ten license and notice lines name a renamed folder. By the operator's answer of 2026-12-07 to question 1, `Change path words only`, the folder path in those lines changes and no other word does. No file under a `licenses/` folder and no `LICENSE` file changes.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ LC_ALL=C find transcriber-app/native -type d -name '*[A-Z]*' | wc -l   # 2026-12-07 at commit 8bb16c7
36
$ find transcriber-app/native -type d | wc -l
46   # the same find without LC_ALL=C also prints 46, because this locale lets [A-Z] match lowercase letters
$ git ls-files transcriber-app/native | wc -l
815
$ git status --short --ignored -- transcriber-app/native | wc -l
0   # no untracked and no ignored file, so an emptied folder can be deleted
$ python3 -I scratch/native_folders.py "$PWD" scratch
folders=36 files=815 case-only-paths=0 collisions=0
$ grep -c 'path:' transcriber-app/native/*/Package.swift transcriber-app/native/*/project.yml
AIElementsSwift/Package.swift:0  TranscriberXcode/project.yml:2  TranscriberNative/Package.swift:12
$ python3 -I scratch/find_refs.py "$PWD" scratch/folder-map.tsv | wc -l
1816 lines in 72 files: 1663 hold a native path or a chain of two folder names, 153 hold one folder name next to a slash

Rehearsal in a throwaway copy of the tracked tree, moves committed first:
$ python3 -I transcriber-app/fork/conversion/kebab_names.py apply scratch/file-moves.json transcriber-app
applied=815   # git shows 815 lines R100 and 0 others. 26 empty old folders are deleted afterwards
$ git grep -I -l -e '' -- . <the exclusions of plan.md> | wc -l
1007
$ python3 -I scratch/rewrite_refs.py rewrite scratch/folder-map.tsv scratch/hand-edits.tsv . <that list>
rewritten=59 replacements=197 hand=42
$ python3 -I scratch/rewrite_refs.py verify scratch/folder-map.tsv scratch/hand-edits.tsv . HEAD scratch/rewrite-files.txt
path_only=ok files=59   # with one hand row removed it prints path_only=failed
$ python3 -I scratch/update_rename_map.py transcriber-app/fork/conversion/renames.json scratch/file-moves.json scratch/folder-map.tsv
entries=857 changed=706 files-added=109 folders-added=36
$ logic_diff.py --repo . --base <before the moves> --head <the moves> --renames scratch/repo-moves.json
logic_changes=0 files_checked=815   # without the map: logic_changes=1630 files_checked=1630
$ logic_diff.py --repo . --base <the moves> --worktree --renames transcriber-app/fork/conversion/renames.json
logic_changes=26 files_checked=61   # 24 files under the byte rule, kebab_names.py and the UI package manifest
$ convention_check.py transcriber-app
violations=0
$ python3 -I -m unittest discover -s transcriber-app/fork/conversion -p "test_*.py"
Ran 244 tests, OK
$ kebab_names.py dangling transcriber-app
dangling=107   # the same count as on the tree today
$ logic_diff.py --old-dir <upstream base> --new-dir transcriber-app --renames renames.json --write <file>
69 lines after about 12 minutes: the 38 upstream lines and the 15 only-old lines of today,
one new line native/AIElementsSwift/Package.swift, and the 15 only-new lines with their new folders
$ swift test in the copied UI package under its new folder names
Executed 15 tests, with 0 failures

Measured again on 2026-12-07 for the answer to question 1, in a throwaway copy with the moves committed:
$ python3 -I scratch/rewrite_refs.py rewrite scratch/folder-map.tsv scratch/hand-edits.tsv . <that list and the three NOTICE files>
rewritten=63 replacements=201 hand=50   # four more files: three NOTICE files and ai-icon.swift
$ which xcodegen
xcodegen not found
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Build the folder map and the file moves with `scratch/native_folders.py` and check them for collisions
- Move the 815 tracked files into the new folders and delete the emptied old folders
- Commit those moves alone, with no content change, so git records each as a pure rename
- Rewrite every native path with `scratch/rewrite_refs.py`, by rule for a path and by the hand list for a single folder name
- Set the folder of every SwiftPM target with `path:`, name the UI package by its new folder in the one product line and update `project.yml`
- Carry the moves into `renames.json`, write `fork-delta.txt` again and make `kebab_names.py` read the two SwiftPM folder names without case
- Add the folder rule to the conventions file, the row to the fork README and the dated timeline line
- Change the folder path, and nothing else, in the ten license and notice lines that name a renamed folder, and in the two lines of `generate_icons.py` that write the header of `ai-icon.swift`
- Run a short fan-out review of two lineages with three iterations each in a scratch clone, and judge every finding against the repository
- Write into the plan and the tasks of phase 025 that the merge applies the path rule and the folder map of this phase to upstream's lines before it merges. Docs only

### Out of Scope
- Swift module, target, product and package names - a renamed module is an API change, and the operator's answer keeps them
- File names - no file is renamed. `Package.swift`, `project.yml`, `main.m` and every resource file keep their names
- Folders outside `transcriber-app/native` - the decision names `native/`
- The names of the resource bundles and of the built binaries - SwiftPM derives them from the package and target names, which stay
- `Contents/Resources` and other paths inside the built app bundle - they are the layout macOS expects
- The `remove` list of `transcriber-app/fork/UPSTREAM.json` - it names upstream paths
- The timeline lines of `references/history-and-open-items.md` and the row for phase 015 in the fork README - a dated record is not rewritten
- The text of every license file. The files under the two `licenses/` folders and every `LICENSE` file move unchanged and are never rewritten
- `xcodegen` itself. It is not installed on this Mac, and this phase installs nothing
- Any cut of the cost of `logic_diff.py`. The delta check takes about 12 minutes with the map. A faster tool is not what the rename needs

### Files to Change

Source paths are relative to the system folder. New paths are given. Counts were measured on 2026-12-07 at commit `8bb16c7`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| 815 tracked files under `transcriber-app/native` | Move | Into the kebab-case folders of `scratch/folder-map.tsv`, content identical. Commit 1 |
| `transcriber-app/native/Package.swift` | Modify | 11 `path:` lines, the package dependency path, 8 `.copy("resources/...")` entries and `package: "ai-elements-swift"` in the product line |
| `transcriber-app/native/ai-elements-swift/Package.swift` | Modify | Two new `path:` arguments and `.copy("resources")` |
| `transcriber-app/native/xcode/project.yml` | Modify | The two `path:` lines |
| 3 app sources: `med-asr-license.swift`, `history-skill.swift`, `app-fonts.swift` | Modify | Four string literals that name a bundled folder: `med-asr` twice, `skills/` and `fonts` |
| `browser-meeting-activity-collector.swift` and 2 benchmark scripts in Swift | Modify | One comment each that names a source path |
| 6 test files: `computer-use-settings-tests`, `feedback-capture-transcript-tests`, `fork-query-plan-tests`, `meeting-recording-writer-tests`, `update-failure-guidance-tests`, `icon-geometry-tests` | Modify | String literals that build a path to a source folder |
| 14 shell scripts and 4 Python scripts under `transcriber-app/scripts` and `transcriber-app/native/ai-elements-swift/scripts` | Modify | Native paths in commands and comments |
| 17 documents under `transcriber-app/` and `transcriber-app/.gitignore` | Modify | Native paths in prose, tables and ignore lines |
| `transcriber-app/fork/README.md`, `transcriber-app/fork/code-conventions.md`, `transcriber-app/fork/conversion/exclusions.txt` | Modify | The gate command, the five excluded paths, the folder rule and the row for this phase |
| `transcriber-app/fork/conversion/test_apply_mechanical.py`, `test_convention_check.py`, `test_plan_slices.py` | Modify | Sample paths in tool tests |
| `transcriber-app/fork/conversion/renames.json` | Modify | 857 entries: 706 values changed, 109 files added, 36 folder pairs added |
| `transcriber-app/fork/conversion/fork-delta.txt` | Modify | 69 lines: one new line for the UI package manifest and new folders in the 15 `only-new` lines |
| `transcriber-app/fork/conversion/kebab_names.py`, `test_kebab_names.py`, `README.md` | Modify | Folder names compared without case, `refs` and `rewrite` limited to renamed Swift files, tests and one paragraph |
| `scripts/fork.sh` | Modify | The rsync filter, `--package-path`, `libdir` and one comment |
| `references/data-model.md` | Modify | One source path |
| `references/history-and-open-items.md` | Modify | One new dated line. Old lines stay |
| `transcriber-app/NOTICE`, `transcriber-app/native/ai-elements-swift/NOTICE`, its copy under `sources/ai-elements-swift/resources/`, `ai-icon.swift` | Modify | The folder path in the notice lines: 4, 1, 1 and 2 lines. Two more of the ten lines are the license links in the README of the UI package, which the rewrite holds already. `generate_icons.py` writes the two header lines of `ai-icon.swift`, so its two string lines follow |
| `../025-upstream-update/plan.md`, `../025-upstream-update/tasks.md` | Modify | The merge rewrites native paths in upstream's lines by script. Packet docs, git-ignored |

The planned list by file with its counts is `scratch/rehearsal-rewrite.txt`, 59 files. The answer to question 1 adds four files, so the rewrite changes 63. The hand list is `scratch/hand-edits.tsv` with 29 rows: the 21 planned rows, kept as `scratch/hand-edits-planned.tsv`, and 8 rows for the notice lines.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Commit 1 holds only renames with identical content: `git show -M100% --name-status --format=` lists 815 lines, each starting with `R100`. |
| REQ-002 | No folder under `transcriber-app/native` holds a capital letter, on disk and in the index. There is no exception. |
| REQ-003 | The moved files are unchanged: `logic_diff.py` over commit 1 with the move map prints `logic_changes=0 files_checked=815`. |
| REQ-004 | Commit 2 changes paths only, outside the files named here. `rewrite_refs.py verify` prints `path_only=ok` for the 63 rewritten files. `logic_diff.py` with the new rename map lists three code files and no other: `kebab_names.py`, `test_kebab_names.py` and the UI package manifest with its two new `path:` arguments. |
| REQ-005 | The whole filter list passes from the tree with 906 tests in 43 suites and the same passed test names as before the phase, `bash scripts/fork.sh build` ends with its `ok` line and `delta_check` prints `delta=same files=69`. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | `renames.json` holds 857 entries, every value exists in the tree and every one of the 815 tracked files under `native/` is a value. |
| REQ-007 | `convention_check.py` prints `violations=0` for the whole app, the tool tests end with `OK` and `kebab_names.py dangling` prints the count it printed before the phase. |
| REQ-008 | Every line `find_refs.py` still prints sits in a file that holds old paths by design or is one of the 75 lines of `scratch/refs-left-by-design.txt`. |
| REQ-009 | No Swift module, target, product or package name changed, and no file name changed: the base names of the 815 moved files are the same before and after. |
| REQ-010 | In the license and notice lines only the folder path changes. The three `NOTICE` files and `ai-icon.swift` pass the path-only proof, and no file under a `licenses/` folder and no `LICENSE` file differs from `HEAD`. |
| REQ-011 | A short fan-out review of two lineages with three iterations each ran in a scratch clone before the commits, every finding has a verdict against the repository, and the four tooling links of this repository are unchanged. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `LC_ALL=C find transcriber-app/native -type d -name '*[A-Z]*' | wc -l` prints 0.
- **SC-002**: `git log --follow --oneline -- transcriber-app/native/sources/native-app/controller.swift | wc -l` prints more than 3, so the history of the largest file reads through both renames.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A path is missed, so a script, a test or a manifest names a folder that is gone | High | The rule rewrites every path that starts at `native/` and every chain of two folder names. The hand list holds the single names. Six read-only hunters look for paths built from parts. The guard suites that read source files are in the gate. `find_refs.py` lists what is left |
| Risk | A bundled folder is looked up by its old name at run time | High | `MedASR` does not resolve under its old name, and no test covers the lookup of `Skills` or `Fonts` on this disk, which ignores case. The four literals are in the hand list and a search for quoted folder names found no other |
| Risk | SwiftPM derives the identity of the UI package from its folder, so the product line no longer resolves | High | Measured in a scratch package pair. The product line names `package: "ai-elements-swift"`. The gate compiles it |
| Risk | Commit 1 does not build on its own, because the manifests still name the old folders | Medium | Both commits are made in one task and pushed together. The fork README row says that commit 1 is a rename-only commit, for anyone who bisects |
| Risk | The build copy and the SwiftPM caches under `~/Library/Caches/transcriber-fork` hold the old paths | Medium | The built LocalVQE runtime is moved to its new folder first, so nothing rebuilds it. If the gate names a missing old path, the build products of `$C/spm/test` and `$C/spm/release` are deleted once. That costs one full rebuild |
| Risk | The xcodegen build path reads `native/xcode/project.yml`, and `fork.sh build` does not use it | Low | The two `path:` lines are rewritten by rule and each named folder exists. The operator answered question 4 with `Yes, in a throwaway copy`. `xcodegen` is not installed on this Mac and the phase installs nothing, so the run is recorded as not confirmed |
| Risk | With folder pairs in the map, `logic_diff.py` no longer sees a string that changes from a folder name to its kebab form | Medium | For this phase `rewrite_refs.py verify` proves each change. Later phases add no such string by plan. The limit is written into the tool README |
| Risk | Every later upstream change under `native/` arrives in a folder the tree no longer has | High | Accepted by the operator. The map holds every file and every folder, and phase 025 builds the merge on it |
| Risk | A file outside the index sits in an old folder, so the folder is not empty and stays | Low | Measured: no untracked and no ignored file under `native/`. The emptied folders are deleted with `find -empty`, and the count of capitalized folders is checked right after |

---
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The moves of 815 files finish in under 2 minutes. The delta check takes about 12 minutes and runs in the background with its output in a file.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names source paths of the app and the folder map only.

### Reliability
- **NFR-R01**: `native_folders.py` exits 1 on a collision or on a path that changes case only, before any file moves. `rewrite_refs.py` stops when a hand row does not match its count.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: ten folders hold no capital and keep their names: `native`, three `include` folders, `local-vqe/models` and the five skill folders. They still move with their parent.
- Maximum input: the folder `sources/native-app` alone receives 363 Swift files and its resources.
- Failure path: a path that would change case only makes `native_folders.py` print `case-only <path>` and exit 1. Planning measured none, because each of the four top folders gains a hyphen.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 21/25 | 815 moves, 36 folders and reference edits in 59 files |
| Risk | 20/25 | A missed path breaks a build path, and the phase raises the cost of every upstream update |
| Research | 8/20 | The moves, the rewrite, the map, the delta file and the UI package were rehearsed in planning |
| **Total** | **49/70** | **Level 2** |

The level helper printed Level 1 with score 44 for `--loc 300 --files 880`. With `--architectural` it printed Level 2 with score 64 and a phase score of 30. Level 2 was used, because the phase changes the package layout and the closure gate `acceptance-criteria.md` starts at Level 2.
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-07: `Rename all, new phase`. Every capitalized folder under `native/` goes to kebab-case, `path:` is set in `Package.swift` and `project.yml`, and the Swift module and target names stay.
- Answered on 2026-12-07: `028, run before 021`. The phase is folder `028-native-folder-names` and runs right after phase 020 and before phase 021.
- Answered on 2026-12-07, question 1, notice lines: `Change path words only`. In the ten license and notice lines that name a renamed folder only the folder path changes: 4 in `transcriber-app/NOTICE`, 1 in the `NOTICE` of the UI package, 1 in its copy under `resources/`, 2 license links in the README of that package and the 2 generated header lines of `ai-icon.swift`. The two lines of `generate_icons.py` that write that header follow, so a new run of the generator writes the same header. License text stays byte for byte. The lines are part of the path-only proof.
- Answered on 2026-12-07, question 2, bundled resource folders: `Rename them too`. As planned.
- Answered on 2026-12-07, question 3, the package identity: `package: "ai-elements-swift"` in the product line. As planned.
- Answered on 2026-12-07, question 4, the xcodegen path: `Yes, in a throwaway copy`. The build session runs `xcodegen generate` once on a copy of the renamed tree outside the repository and records its output. When `xcodegen` is not installed, that is recorded as not confirmed, and nothing is installed. `which xcodegen` printed `xcodegen not found` on 2026-12-07.
- Answered on 2026-12-07, question 5, upstream lines that name a native path: `Rewrite by script`. The plan and the tasks of phase 025 now say that the merge applies the path rule and the folder map of this phase to upstream's lines before it merges. Docs only. No tool is written in this phase.
- Answered on 2026-12-07, question 6, the review: `Run a short review`. Two lineages with three iterations each, `go` and `vibe`, in a scratch clone with the tooling links inside the clone only, as a new part under `specs/system/013-phase-reviews/review/`. Its focus: a path rewritten that should not be, a path missed, a changed license word and a logic change. Every finding is judged against the repository before anything changes.
- Answered on 2026-12-07, question 7, the parent goal: the main session amended `../goal.md` on the operator's answer `Amend and trim`. It holds binding rows 027 and 028, says 29 folders, and D6 names phases 013 to 028 with folder names and paths. This phase does not edit it.
- Answered on 2026-12-07, question 8, the plan of phase 025: the two edits stay.
<!-- /ANCHOR:questions -->

---
