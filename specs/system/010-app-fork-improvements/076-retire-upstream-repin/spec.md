---
title: "Feature Specification: Phase 76: retire-upstream-repin"
description: "Retire the upstream repin and merge tooling, its tests and its documentation now that upstream is an ideas reference only. The pin, the merge engine, the repin-only conversion tools and commands go, the validators, the fork marker check and every licence, notice and attribution stay, a light upstream-ideas reference replaces the merge procedure. Landed as 943ee16 in the fresh public history 6ebeae95, closed on 2026-12-18 in the recC lane."
trigger_phrases:
  - "retire upstream repin"
  - "phase 76 retire repin"
  - "remove upstream merge tooling"
  - "upstream ideas only"
  - "delete UPSTREAM.json"
  - "fork repin retirement"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 76: retire-upstream-repin

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator's decision of 2026-12-14 that upstream is an ideas reference only |
| **Status** | Done: closed on 2026-12-18 in the recC lane |
| **Created** | 2026-12-14 |
| **Branch** | main, planned on no branch and landed as `943ee16` in the fresh public history `6ebeae95` |
| **Parent Spec** | ../spec.md |
| **Phase** | 76 of 76 |
| **Predecessor** | 075-sk-code-alignment |
| **Successor** | None |
| **Sibling** | 074-flatten-app-layout, which this packet should precede; 072-app-docs-to-skill-references and 073-prerelease-version-renumber touch shared docs |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q5, every inventory row has a delete, keep or rewrite verdict with `file:line`, and the phased plan names every file and check. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: everything that exists for repinning or merging the upstream project, and the documents that describe that flow. It covers `transcriber-app/fork/UPSTREAM.json`, the repin-only tools and tests under `transcriber-app/fork/conversion/`, the `repin` and upstream-base parts of `scripts/fork.sh`, the fork docs, the skill references, the catalog and playbook entries that mention the fork build or the upstream base, and the set of legal notices that must stay. It adds one light `references/upstream-ideas.md` note for reviewing upstream changes for ideas.

It does **not** change app behavior, Swift source code, tests of the app, the database, models, settings, the installed app or any meeting. It does not rewrite completed spec packets or timeline rows. It does not change the validators that stay: `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, their tests, `fork/markers.json`, `fork/features.tsv` or `fork/settings.json`. It does not duplicate the version work of 073 or the docs deletion work of 072.

**Dependencies**:

- The operator decision of 2026-12-14, quoted below.
- `074-flatten-app-layout`, which moves `transcriber-app/native/*` to `transcriber-app/*`; this packet should land before it so the flatten does not rewrite paths in files about to be deleted.
- `072-app-docs-to-skill-references`, which moves 8 and deletes 48 items under `transcriber-app/docs/`; this packet touches no file in that folder.
- `073-prerelease-version-renumber`, which owns the app changelog scheme and any bundle version move; this packet only removes repin wording from `transcriber-app/changelog/README.md` after 073 settles it.
- `075-sk-code-alignment`, whose Track B fixes upstream-derived code as our own code; this packet retires the merge tools that created the old exclusion question.
- `transcriber-app/LICENSE`, `transcriber-app/NOTICE`, `transcriber-app/DCO` and the other legal notices, which stay byte-identical; after 074 and 078 the same files live under `app/`.
- `078-fork-rebrand-and-sponsor-removal`, which names the app Skilled Transcriber and renames `transcriber-app/` to `app/` with 074; this packet lands before both under its recommended order and its rewrites are path-updated by 074.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### New Operator Decision (verbatim, 2026-12-14)

> "I do not expext to ever repin from source and only take ideas / logic from upstream if they improve a feature we use or add something new we want too"

### New Operator Decisions (verbatim, 2026-12-14)

> "Skilled Transcriber will be the name of our app."

> "when we renamed we should also rename transcriber-app folder to /app"

> "And ofcourse update all path references"

The product is Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`; the bundle ID, the `transcriber-cli` binary, the skill name and the repository names stay open (078 Q2 to Q5). The app folder becomes `app/` with every path reference updated in 074 and 078. This packet is recommended to land before 074 and 078, so the inventory paths below are today's `transcriber-app/` paths; after the coordinated rename the same items live under `app/` and the docs rewritten here are updated by 074.

### Problem Statement

The fork still carries the machinery of a source it no longer merges. `transcriber-app/fork/UPSTREAM.json` pins upstream `v0.8.6`, `scripts/fork.sh` carries `repin`, `status` reports the upstream base and newest tag, and `transcriber-app/fork/conversion/` holds a merge engine, a rename map, a fork delta, three one-time conversion tools and their tests. The docs explain a merge procedure, a `remove` list and a merge-conflict protocol for a flow the operator does not expect to use again.

That machinery is dead weight. It keeps a constraint on every future layout or naming change, keeps a `repin` command that would have to be maintained, and carries docs and CI weight for tests that protect a retired flow. Upstream stays useful as a reference for ideas and logic, so the retirement keeps the licences, notices, attribution, the fork feature list, the marker check and a short note on how to review upstream changes for ideas.

### Purpose

Retire the repin and merge tooling cleanly: delete the pin and the repin-only tools, tests and data; remove the repin command, helpers and status lines from `scripts/fork.sh`; rewrite the docs to say upstream is an ideas reference only; keep every legal notice and every validator the fork still runs; add one light upstream-ideas reference; and prove the result with the build, the gate, the doc checkers and a clean `git status`.

<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14 from the working tree, planning only, no file moved or deleted:

```text
$ ls transcriber-app/fork
code-conventions.md  conversion  features.tsv  markers.json  README.md  settings.json  UPSTREAM.json

$ ls transcriber-app/fork/conversion | wc -l
21

$ wc -l transcriber-app/fork/UPSTREAM.json transcriber-app/fork/conversion/renames.json \
    transcriber-app/fork/conversion/fork-delta.txt transcriber-app/fork/conversion/testdata/swift-files.txt
34 transcriber-app/fork/UPSTREAM.json
859 transcriber-app/fork/conversion/renames.json
225 transcriber-app/fork/conversion/fork-delta.txt
715 transcriber-app/fork/conversion/testdata/swift-files.txt

$ grep -n "repin" scripts/fork.sh | wc -l
23
```

The repin code in `scripts/fork.sh` is about 240 lines of the 816-line file. The fork marker map has 31 lines, 27 entries, and the build check in `fork.sh` proves each marker is in the staged binary.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Delete `transcriber-app/fork/UPSTREAM.json` and the repin-only files under `transcriber-app/fork/conversion/`.
- Simplify `scripts/fork.sh` to `status`, `build` and `install`; keep build, test gate, install, `verify_app`, `verify_markers` and `verify_shortcuts`.
- Rewrite the docs that describe the repin, the pin, the merge and the `remove` list.
- Keep the three validation tools and their tests: `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`.
- Keep `transcriber-app/fork/markers.json`, `features.tsv`, `settings.json`, the marker check and the code-convention documents as the fork's own records.
- Keep every legal notice byte-identical: `LICENSE`, `NOTICE`, `DCO`, package licences, model attribution and upstream credit sentences.
- Add `references/upstream-ideas.md`, a light note on how to review upstream changes for ideas without merging.
- Add one dated row to `references/history-and-open-items.md`, update the CI workflow wording if needed, and update the catalog and playbook entries that name the fork build or upstream base.
- Verification: build, gate twice, conversion tool tests, catalog, playbook and convention checkers, link checker, render check, changelog shape check and packet validation.

### Out of Scope

- App source, app tests, app behavior, the installed app, database, settings, models or meeting data.
- The version scheme and bundle version decisions of 073, except removing repin wording from `transcriber-app/changelog/README.md` once 073 lands.
- The docs moves and deletes of 072.
- The layout move of 074.
- Rewriting completed spec packets or old timeline rows; they record what happened.
- Any push, commit or install before the operator's go-ahead.

### Inventory (file:line)

#### A. Delete: pin, repin-only tools, data and tests

| Path | Lines | Why it goes |
|------|-------|-------------|
| `transcriber-app/fork/UPSTREAM.json` | 1-34 | The upstream pin: repository, tag `v0.8.6`, commit, dates, `remove` list; nothing reads it after `repin` is gone |
| `transcriber-app/fork/conversion/upstream_merge.py` | 1-868 | The merge engine; its entry points at 850-867 serve `repin` only |
| `transcriber-app/fork/conversion/test_upstream_merge.py` | 1-1251 | Tests of the merge engine on synthetic upstream repositories |
| `transcriber-app/fork/conversion/renames.json` | 1-859 | Upstream-to-tree path map; 857 entries for the merge and path rewrite |
| `transcriber-app/fork/conversion/fork-delta.txt` | 1-225 | Delta list against the upstream base used by `repin` fidelity |
| `transcriber-app/fork/conversion/apply_mechanical.py` | 1-1473 | One-time conversion pass; `repin` calls it at `scripts/fork.sh:610-612` |
| `transcriber-app/fork/conversion/test_apply_mechanical.py` | 1-1435 | Tests of the mechanical pass |
| `transcriber-app/fork/conversion/plan_slices.py` | 1-547 | Slice lister for the conversion pass; `repin` flow includes it, no gate calls it |
| `transcriber-app/fork/conversion/test_plan_slices.py` | 1-511 | Tests of the slice lister |
| `transcriber-app/fork/conversion/kebab_names.py` | 1-782 | Rename-map builder and rewriter; `repin` calls it at `scripts/fork.sh:632-633` |
| `transcriber-app/fork/conversion/test_kebab_names.py` | 1-819 | Tests of the rename tool and `testdata/swift-files.txt` |
| `transcriber-app/fork/conversion/logic_diff.py` | 1-1122 | Logic diff against the upstream base; `repin` calls it at `scripts/fork.sh:638-640`; Q3 decides whether it stays as a separate guard |
| `transcriber-app/fork/conversion/test_logic_diff.py` | 1-777 | Tests of `logic_diff.py` |
| `transcriber-app/fork/conversion/testdata/swift-files.txt` | 1-715 | Swift path list read by `test_kebab_names.py` at `:207` and `:661` |
| `transcriber-app/fork/conversion/testdata/samples/` | 3 files | Shell samples read by `test_logic_diff.py:300-301` |

#### B. Simplify: `scripts/fork.sh`

| Location | What it is | Verdict |
|----------|------------|---------|
| `scripts/fork.sh:6-17`, `:23`, `:31` | Header and usage describe upstream base, `repin`, `TRANSCRIBER_FORK_CACHE` repin rehearsals and exit 2 for repin refusals | Rewrite to `status`, `build`, `install` and the remaining cache text |
| `scripts/fork.sh:44`, `:75-76` | `PIN_FILE` and `pin_get()` | Delete |
| `scripts/fork.sh:47`, `:366-397`, `:441` | `MARKERS_FILE`, `verify_markers()` and its call in `verify_app` | Keep; proves each fork feature is in the staged binary after a build |
| `scripts/fork.sh:79-85` | `latest_release_tag()` | Delete |
| `scripts/fork.sh:87-95` | `remove_paths()` over `UPSTREAM.json` | Delete |
| `scripts/fork.sh:103-115` | `swap_tree()` used only by `repin` at `:686` | Delete after confirming no build or install caller |
| `scripts/fork.sh:450-476` | `cmd_status` prints the upstream base, newest tag and marker/remove counts | Remove the base and upstream lines; keep installed and staged lines; Q2 covers markers wording |
| `scripts/fork.sh:478-714` | `cmd_repin` and its helpers: pin reads, clone, merge, mechanical pass, renames, fidelity check, pin update, swap | Delete |
| `scripts/fork.sh:717-759` | `cmd_build` and its `verify_app` call | Keep; only remove repin wording if any |
| `scripts/fork.sh:761-800` | `cmd_install` and its undo line | Keep |
| `scripts/fork.sh:805` | `[[ -f "${PIN_FILE}" ]]` preflight | Delete |
| `scripts/fork.sh:809`, `:812` | Dispatch case `repin) cmd_repin` and usage string | Remove the case and update usage |

#### C. Keep: validators, fork records and the legal notices

| Path | Lines | Verdict |
|------|-------|---------|
| `transcriber-app/fork/conversion/convention_check.py` | 1-862 | Keep; gate checker; reads `exclusions.txt` at `:780` |
| `transcriber-app/fork/conversion/check_catalog_anchors.py` | 1-437 | Keep; catalog checker |
| `transcriber-app/fork/conversion/check_playbook_scenarios.py` | 1-469 | Keep; playbook checker |
| `transcriber-app/fork/conversion/test_convention_check.py`, `test_check_catalog_anchors.py`, `test_check_playbook_scenarios.py` | 831, 549, 542 lines | Keep; tests of the surviving validators |
| `transcriber-app/fork/conversion/exclusions.txt` | 1-7 | Keep; read by `convention_check.py`; Q3/075 decide its entries |
| `transcriber-app/fork/features.tsv` | 1-39 | Keep; fork feature list and provenance names |
| `transcriber-app/fork/markers.json` | 1-31 | Keep with the marker check; Q2 decides if the check stays |
| `transcriber-app/fork/settings.json` | 1-4 | Keep; checked by `verify_app` in `scripts/fork.sh:439` |
| `transcriber-app/fork/code-conventions.md` | 1-381 | Keep as the repo rule document; rewrite the repin-only lines at `:79`, `:276`, `:300` with 075's pointer |
| `LICENSE` | 1-21 | Keep; root MIT terms |
| `transcriber-app/LICENSE` | 1-21 | Keep; upstream MIT terms, Copyright (c) 2026 Pranav Hari |
| `transcriber-app/NOTICE` | 1-58 | Keep; FluidAudio Apache-2.0, AI Elements Swift, SwiftTerm and model attributions |
| `transcriber-app/DCO` | 1-31 | Keep; Developer Certificate of Origin |
| `transcriber-app/AGENTS.md:202` | one line | Keep; "Preserve upstream credits/licenses" |
| `transcriber-app/README.md:249-250`, `:265-267` | attribution and license lines | Keep |
| `transcriber-app/fork/README.md:27`, `:298-299`, `:311-313` | upstream licence, notice and attribution statements | Keep the legal sentences and links through the rewrite |
| `transcriber-app/native/ai-elements-swift/` | `LICENSE`, `NOTICE`, `licenses/*`, `sources/.../resources/NOTICE`, `licenses/*` | Keep byte-identical |
| `transcriber-app/native/sources/transcriber-core/qwen3-asr/LICENSE-Apache-2.0` | Apache-2.0 notice | Keep byte-identical |
| Other tracked licences | `transcriber-app/native/**/LICENSE*`, `NOTICE*`, `resources/licenses/*` | Keep byte-identical |

#### D. Rewrite: docs, catalog and playbook entries

| File and line | What it says today | Verdict |
|---------------|--------------------|---------|
| `scripts/README.md:26`, `:50` | `fork.sh` shows the upstream base; `repin` refuses; exit 2 is every repin | Rewrite to `status`, `build`, `install` and exit codes without `repin` |
| `USER-GUIDE.md:75` | A new Skilled Transcriber release is taken with `fork.sh repin latest` | Replace with an "upstream is an ideas reference" sentence; no merge command |
| `references/system-map.md:41` | Build paragraph names `UPSTREAM.json`, `remove` list and `fork.sh repin` | Rewrite: tree is the source, upstream is an ideas reference, base `v0.8.6` noted once |
| `references/history-and-open-items.md:81-83`, `:123-126`, `:136`, `:146-151`, `:161-163` | History rows about repin and the pin | Keep the rows; append one dated row for this retirement and any settled open item |
| `transcriber-app/fork/README.md:1-313` | Whole file describes upstream base, `repin`, `markers`, conversion tools, merge procedure, conflicts, upkeep | Rewrite: fork source tree, `features.tsv`, `markers.json`, `settings.json`, commands `status`/`build`/`install`, validators, legal notices, one link to the upstream-ideas note; keep the phase-history rows as history |
| `transcriber-app/fork/conversion/README.md:1-224` | Describes eight tools incl. merge engine, rename map and repin | Rewrite to the three surviving validators and `exclusions.txt`; drop trigger phrases about upstream merge |
| `transcriber-app/fork/code-conventions.md:79`, `:276`, `:300` | Names `renames.json`, mechanical tool, slice lister, rename tool | Point to 075's Swift surface and the surviving checker; remove repin-only tool names |
| `transcriber-app/ARCHITECTURE.md:190`, `:200`, `:226`, `:228` | Conversion tools list; ADR-001 says `repin` refuses; README summary names upstream base | Update for the three surviving checkers and the retired repin |
| `transcriber-app/changelog/README.md:27`, `:31`, `:33`, `:35`, `:66` | No version of its own; repin resets fork counter; related link names upstream base | Remove repin wording and reflect 073's scheme; keep upstream base once if 073 chooses option (a) |
| `transcriber-app/feature-catalog/feature-catalog.md:23` | Origin line names `fork/features.tsv` | Keep; `features.tsv` stays |
| `transcriber-app/feature-catalog/app-shell/app-intents.md:27` | Names the xcodebuild build with Shortcuts metadata | Check wording only; no repin mention |
| `transcriber-app/manual-testing-playbook/app-shell/app-intents.md:22` | Build precondition and `TRANSCRIBER_USE_XCODE_BUILD=0` | Check wording only; no repin mention |
| `transcriber-app/feature-catalog/app-shell/updates.md:24`, `:58` | Sparkle feed and local-build setting | Keep; no repin mention |
| `transcriber-app/manual-testing-playbook/app-shell/updates.md:23-24`, `:69` | Local build has no update feed | Keep; no repin mention |
| `transcriber-app/README.md:285` | Link to fork changelog beside upstream's release history | Keep or reword to "fork release history" only |
| `.github/workflows/README.md:16-18`, `.github/workflows/conversion-tools.yml:3-9` | Says the workflow runs conversion tool tests | Update wording after repin tools leave; keep the workflow running the surviving tests |
| `.github/PULL_REQUEST_TEMPLATE.md:13` | Requires `logic_changes=0` from `logic_diff.py` | Update or remove with Q3 |

#### E. Create: upstream ideas note

`references/upstream-ideas.md`: short, no merge steps. It names the upstream repository and base `v0.8.6` once, says to read upstream release notes, issues and diffs occasionally for ideas or logic worth adapting, says to port an idea by hand into the fork's own code and tests, to keep the fork's conventions and legal notices, and to leave a trace in the feature catalog, playbook and changelog when an idea lands. It links `references/system-map.md` and `transcriber-app/fork/README.md`. Q5 decides its exact path and index row.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every item in the inventory has one verdict: Delete, Simplify, Keep or Rewrite, with its `file:line` recorded |
| REQ-002 | `transcriber-app/fork/UPSTREAM.json`, the repin-only tools, their tests and `testdata/` are deleted, and no tracked file still imports or calls them |
| REQ-003 | `scripts/fork.sh` has no `repin` command, no pin helpers, no `UPSTREAM.json` reads and no upstream base line in `status`; `status`, `build` and `install` work and `verify_app`, `verify_markers` and `verify_shortcuts` still run |
| REQ-004 | `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, their tests, `exclusions.txt`, `features.tsv`, `markers.json` and `settings.json` remain |
| REQ-005 | Every legal notice is byte-identical: root and app `LICENSE`, `NOTICE`, `DCO`, package licences and notices, model attribution and upstream credit sentences |
| REQ-006 | The docs in inventory sections D and E are rewritten: no current doc or script describes a repin, pin, `remove` list or merge procedure; the upstream base `v0.8.6` is noted once in the ideas note or fork README and in history only |
| REQ-007 | `references/upstream-ideas.md` exists, is short and carries the light review-for-ideas procedure; it is indexed in `references/README.md` and routed by the skill if it creates a new route |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | The build prints its `ok` line, the gate passes twice with the baseline suite names, and the three conversion checkers hold their baseline counts |
| REQ-009 | `check-markdown-links.cjs`, `validate_document.py` on edited docs, `check_changelog_shape.py`, `package_skill.py --check` on the named copy and `validate.sh --strict` pass |
| REQ-010 | No tracked file outside the inventory changes, completed spec packets and history rows stay as written, and one dated history row records the retirement |
| REQ-011 | The catalog and playbook entries touched by the fork build or upstream base are checked and updated or recorded as no change |
| REQ-012 | No commit, stage, push or install runs before the operator's go-ahead, and no meeting content or private file is read |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `ls transcriber-app/fork` shows no `UPSTREAM.json`; `transcriber-app/fork/conversion/` holds the three validators, their tests, `exclusions.txt` and no repin-only tool, map, delta or test data.
- **SC-002**: `rg -n "repin|UPSTREAM\\.json" scripts/fork.sh` returns nothing, and `bash scripts/fork.sh status`, `build` and `install` still behave as documented.
- **SC-003**: Every legal notice file has an empty diff against HEAD, and the licence, notice and attribution sentences in the docs are unchanged.
- **SC-004**: `references/upstream-ideas.md` exists and is listed in `references/README.md`; no other doc describes a merge procedure.
- **SC-005**: The build prints `ok`, the gate prints the baseline test and suite counts twice, and the catalog, playbook and convention checkers print their baselines.
- **SC-006**: The link checker is clean, edited docs clear `validate_document.py`, the changelog shape check prints `fail=0`, `package_skill.py --check` holds its baseline on the named copy, and this packet prints `RESULT: PASSED`.
- **SC-007**: `git status --porcelain` names only intended files, and no commit, push or install ran before the operator's go-ahead.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A surviving doc or script still names a deleted tool or `UPSTREAM.json` | A command fails or a reader follows a dead path | Inventory section D is the checklist; final `rg` over tracked files outside `specs/` and history rows; link checker |
| Risk | Deleting a legal notice or rewriting an attribution line | Legal or licence breach | Keep every notice path byte-identical; check `git diff -- <notice paths>` is empty before closure |
| Risk | Deleting a validator with the repin tools | The gate or catalog/playbook check loses its checker | Keep `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py` and their tests explicitly |
| Risk | `scripts/fork.sh` loses a helper `build` or `install` still needs | The build or install breaks | Simplify only after `rg` shows each helper's callers; run the build and status after the edit |
| Risk | 076 runs after 074 and rewrites paths in files 074 just flattened | Double work and conflicts | Recommended order is 076 then 074; if the operator reverses it, rebase the inventory paths first |
| Risk | 073 and 076 edit `transcriber-app/changelog/README.md` at once | Conflicting version scheme and repin wording | 076 touches only the repin wording after 073's scheme decision, or leaves the file to 073 with a follow-up |
| Risk | 072 and 076 touch overlapping docs | Merge conflicts | 072 owns `transcriber-app/docs`; 076 owns `transcriber-app/fork` docs; land 072 before or after without interleaving |
| Risk | A fork marker check is removed with the merge rationale | Build verification loses proof that fork features are in the binary | Q2 decides; default keeps `verify_markers`, `markers.json` and `features.tsv` |
| Dependency | Operator answers Q1 to Q5 | Deletion, marker and ideas-note scope | Answer before phase 2 |
| Dependency | `074-flatten-app-layout` | Ordering and paths | Recommended after this packet |
| Dependency | Baseline from the current tree | No regression can be claimed without it | Capture build, gate twice, checkers, tool tests and doc checkers in phase 1 |

> Risk IDs in this table are local labels, not tracked artifacts.
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:ordering -->
## 7. ORDERING WITH 074

**Recommendation: land 076 before 074.** Retirement removes the files that make the flatten expensive: `renames.json` (859 lines with 851 `native/` tree-side values), `fork-delta.txt`, the repin-only tools and tests, and the `repin` block in `scripts/fork.sh`. If 074 lands first, it must rewrite `native/` paths in the repin map, exclusions, tests and module docs that 076 then deletes, and the 074 tasks grow a phase that is pure waste. With 076 first, 074 keeps only the surviving `convention_check.py`, `exclusions.txt`, `test_convention_check.py`, `fork.sh` build paths and fork docs. 076 also has no dependency on the flattened layout: its work is deletion and docs, and its build/gate run on today's tree.

If the operator prefers 074 first, 076 must re-read the inventory's file paths after the flatten and skip the `renames.json` rewrite entirely by deleting the file instead. The cost is one extra pass over files that are deleted anyway.
<!-- /ANCHOR:ordering -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Delete `transcriber-app/fork/UPSTREAM.json` fully, or keep a tiny provenance file with the upstream repository and base `v0.8.6`? | The base is useful history and the legal notices already name upstream | Delete it; note upstream `v0.8.6` once in `references/upstream-ideas.md` and `transcriber-app/fork/README.md`, and keep the history rows |
| Q2 | Does the fork marker check (`verify_markers`, `markers.json`, `features.tsv`) stay? | It no longer protects against a merge, but it still proves each fork feature is in the staged binary after a build | Keep it and rewrite the README rationale from "after an upstream merge" to "after every build"; drop only the merge wording |
| Q3 | Do the one-time conversion tools (`logic_diff.py`, `apply_mechanical.py`, `plan_slices.py`, `kebab_names.py`) and their tests all go, or does `logic_diff.py` stay as a comment-only change guard? | `logic_diff.py` is cited in `.github/PULL_REQUEST_TEMPLATE.md:13` and in `075-sk-code-alignment` rollback, while the other three serve the finished conversion and repin only | Retire all four with `upstream_merge.py`, their tests and `testdata/`; update the PR template and the 075 rollback wording. If the operator wants a comment-only guard, keep only `logic_diff.py` and its test, simplify its folder mode, and remove `UPSTREAM.json` coupling |
| Q4 | Do `features.tsv` and `settings.json` stay? | `features.tsv` is the fork feature list used by markers and catalog origin; `settings.json` is checked by the build | Keep both; they are not repin data |
| Q5 | Where does the light upstream-ideas note live and how is it routed? | `ROUTER.md` only routes paths under `references/` or `assets/` | Create `references/upstream-ideas.md`, add one row in `references/README.md` and one sentence in `SKILL.md` section 2 if the operator wants it routed; do not add a second intent if a row and a phrase suffice |

### Decisions

- **2026-12-16, operator decision: "Mixed".** The exclusions list keeps its five paths, and its two comment lines now say only that `convention_check.py` leaves them out. `done-check.sh` no longer requires `exclusions.txt` to be byte-identical to base and keeps the other six conversion files in that check. Its leftover search excludes `changelog/v1.1.4.0.md` and `transcriber-app/native/tests/transcriber-tests/fork-query-plan-tests.swift`, an old release note and test comments kept unchanged.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 9. CONTEXT

### Sources Read

| Source | What it establishes |
|--------|----------------------|
| `transcriber-app/fork/UPSTREAM.json` | The pin and the `remove` list, 34 lines |
| `scripts/fork.sh` | The `repin` command, pin helpers, status base line, marker check and build/install flow |
| `transcriber-app/fork/conversion/*` | Eight tools, eight tests, `exclusions.txt`, `renames.json`, `fork-delta.txt`, `testdata/` |
| `transcriber-app/fork/README.md`, `transcriber-app/fork/code-conventions.md`, `transcriber-app/fork/conversion/README.md` | The fork docs and merge procedure |
| `transcriber-app/ARCHITECTURE.md`, `transcriber-app/AGENTS.md` and `transcriber-app/README.md` | App-side docs naming the conversion tools, upstream base and credits |
| `USER-GUIDE.md:75`, `references/system-map.md:41`, `scripts/README.md:26,50`, `references/history-and-open-items.md` | Skill and operator docs describing a repin |
| `transcriber-app/feature-catalog/`, `transcriber-app/manual-testing-playbook/` | Entries checked for repin wording |
| `LICENSE`, `transcriber-app/LICENSE`, `transcriber-app/NOTICE`, `transcriber-app/DCO`, native licence files | Legal notices that must stay |
| `.github/workflows/conversion-tools.yml`, `.github/workflows/README.md`, `.github/PULL_REQUEST_TEMPLATE.md` | CI and review references to the tools |
| Operator decision, 2026-12-14 | Upstream is an ideas reference only |

### Measured Baseline (2026-12-14)

| Check | Baseline |
|-------|----------|
| `transcriber-app/fork/UPSTREAM.json` | 34 lines, pin `v0.8.6` |
| `transcriber-app/fork/conversion/` | 21 entries: 8 tools, 8 tests, README, `exclusions.txt`, `renames.json`, `fork-delta.txt`, `testdata/` |
| Repin-only files to delete | 10 tools and tests (5 tools, 5 tests), `UPSTREAM.json`, `renames.json`, `fork-delta.txt` and 4 `testdata` files, with Q3 covering `logic_diff.py` |
| `scripts/fork.sh` | 816 lines, `repin` command lines 478-714 |
| Fork markers | `markers.json` 31 lines, 27 entries; caller `scripts/fork.sh:441` |
| History rows naming repin | `references/history-and-open-items.md:81-83`, `:123-126`, `:136`, `:146-151`, `:161-163` |
| Legal notices | Root and app `LICENSE`, `NOTICE`, `DCO`, native licence and notice files; all stay |

No screenshot or meeting sample sits in this packet. Every fact above comes from a path, a line or a command in this repository. The packet reads nothing under `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`.
<!-- /ANCHOR:context -->
