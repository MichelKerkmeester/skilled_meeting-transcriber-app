---
title: "Feature Specification: Phase 21: readmes-architecture"
description: "22 of the 25 code folders of the forked app have no README and the app has no architecture document. This phase writes 19 folder READMEs and one ARCHITECTURE.md in the tree, as one commit."
trigger_phrases:
  - "readmes architecture"
  - "phase 21 readmes architecture"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 21: readmes-architecture

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete. Committed as `6ac175b` and pushed on 2026-12-08 |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 21 of 26 |
| **Predecessor** | 020-test-sources |
| **Successor** | 022-feature-catalog |
| **Handoff Criteria** | The phase's commit is on `main`, each of the 19 folders has a README that passes the sk-doc validator, `transcriber-app/ARCHITECTURE.md` has its eight sections, the whole filter list passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 21** of the Skilled Transcriber app fork improvements specification. It adds the code-folder READMEs and the architecture document that sk-doc asks for. It adds new files and a few `exclude` entries in two package manifests, and lands as one commit.

**Scope Boundary**: 19 new `README.md` files, one new `transcriber-app/ARCHITECTURE.md` and the `exclude` lists of `native/Package.swift` and `native/ai-elements-swift/Package.swift`. No source file changes. The three READMEs upstream ships stay as they are.

**Dependencies**:
- Phase 015 for the final file names, which the READMEs name
- Phases 016 to 020 for commit order
- Phase 013 for the conventions file

**Deliverables**:
- One commit on `main` with 19 READMEs, `transcriber-app/ARCHITECTURE.md` and the `exclude` entries
- `fork-delta.txt` with the two manifests added
- A line in the change table of `transcriber-app/fork/README.md`
- No new test suite, so `TEST_FILTERS` stays unchanged

**Swarm**: 20 workers at most: 7 on `go`, 6 on `vibe`, 6 on `devin` and 1 on `codex`. Work units: 20 documents, one wave after the first README. One README per worker on the DeepSeek routes. `vibe` writes the architecture document and `codex` reads it against the two manifests, read-only. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: Low. Upstream has no README in these 19 folders and no `ARCHITECTURE.md` at the root on 2026-12-06. Upstream does change `Package.swift`, where this phase adds `exclude` entries.

**Upstream update cost**: Low for the new files, which upstream does not have. Medium for the two manifests, where an upstream change to a target's argument list can sit next to an `exclude` entry. The documents go stale when upstream adds, removes or renames files, so an upstream update ends with a refresh of the READMEs whose folders changed.

**User-visible check after install**: None. The app behaves as before. A README inside a SwiftPM target is excluded from the target, so it never reaches the app bundle.

**Worth doing**: Yes. The operator asked for a README in every code folder and for an architecture document on 2026-12-06.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
A reader who opens `sources/native-app` finds 363 Swift files and no orientation. 25 folders of the forked app hold code, and 3 of them have a README. The app has no architecture document: `docs/meeting-chat-architecture.md` covers one feature.

### Purpose
Every code folder of the forked app has a README in the sk-doc code-folder shape, and `transcriber-app/ARCHITECTURE.md` explains the targets, the dependency direction and the main flows.

### Rules Applied
- "Create a code-folder README when a developer needs local orientation before editing the directory." (`.skilled/skills/sk-doc/sk-create-readme/SKILL.md` section 6). Its section model is Overview, Architecture Diagram, Package Topology, Directory Tree, Key Files, Boundaries, Data or Control Flow, Entrypoints, Validation and Related.
- "When that count is zero, a complete `CONTENTS`, `FILES`, `KEY FILES`, `WHAT IS IN THE PACKAGE` or `STRUCTURE` inventory naming every direct file other than the README satisfies the navigation requirement." (same section). `tests/transcriber-tests` has no subfolder, so its README names all of its files.
- "Document current behavior only" and "Do not invent commands, files, APIs, metrics, features or capabilities" (same file, sections 6 and 4).
- `verify_alignment_drift.py --check-folders` flags "code folders that lack a README" (`.skilled/skills/sk-code/sk-code-skilled/references/shared/code-organization/directory-and-test-conventions.md` section 3).
- Architecture: "The eight sections are fixed and numbered in this order" (`.skilled/skills/sk-doc/sk-create-readme/assets/architecture-template.md` section 2): Overview, Package Topology, Canonical Flows, Runtime Subsystems, Hook and Plugin Integration, Enforcement and Verification, Decision Records and Related. The template is written for a skill package. It is used here for the app root, which is the adapted form.
- Voice: no em dash, no semicolon and no Oxford comma (`SKILL.md` section 8).
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 -I scratchpad/measure.py   # counts on 2026-12-06 at commit dce2325
folders that hold code files: 25
of those with a README: 3 (native/AIElementsSwift, Sources/GemmaAudioEvaluation, Sources/TranscriberLLM)
include folders with one header each, covered by the folder above: 3
folders that get a README in this phase: 19
largest folders: Sources/TranscriberApp 363 Swift files, Tests/TranscriberTests 238
targets in native/TranscriberNative/Package.swift that already exclude README.md: 2
ARCHITECTURE.md at the app root: none. docs/meeting-chat-architecture.md covers one feature
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Write a README for each of the 19 code folders that lack one, from the files the folder holds
- Write `transcriber-app/ARCHITECTURE.md` with the eight fixed sections
- Add `README.md` to the `exclude` list of each SwiftPM target that gains one, as upstream does for two targets today
- Validate every document with the sk-doc validator and check every local link
- Land the result in the tree, write the delta file again and add the line to the fork README

### Out of Scope
- The three READMEs upstream ships in `native/ai-elements-swift`, `sources/gemma-audio-evaluation` and `sources/transcriber-llm` - they are upstream's and two hold license provenance
- A README in a `resources/` folder - SwiftPM copies those folders into the app bundle, and a README there would ship
- A README in the three `include/` folders - each holds one header, and the README of the folder above covers it
- Folders with no code, such as `docs/`, `assets/` and `design-system/`
- Any source file - the phase adds documents

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/<folder>/README.md` for the 19 folders listed in `plan.md` | Create | Code-folder README in the sk-doc shape |
| `transcriber-app/ARCHITECTURE.md` | Create | The eight fixed sections for the whole app |
| `transcriber-app/native/Package.swift` | Modify | `exclude` entries for the new READMEs of nine targets |
| `transcriber-app/native/ai-elements-swift/Package.swift` | Modify | `exclude` entries for two targets |
| `transcriber-app/fork/conversion/fork-delta.txt` | Modify | The two manifests join the list, if they are not in it |
| `transcriber-app/fork/README.md` | Modify | One line in the change table |
| `references/system-map.md` | Modify | One line that points to `transcriber-app/ARCHITECTURE.md` |
| `references/history-and-open-items.md` | Modify | One dated timeline line |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Each of the 19 folders holds a `README.md` that passes `validate_document.py` with no blocking error and has numbered ALL-CAPS H2 sections. |
| REQ-002 | `transcriber-app/ARCHITECTURE.md` holds the eight fixed sections in order and passes `validate_document.py`. |
| REQ-003 | Every file, type and command a document names exists: a README names only files of its own folder that are on disk, and every local link resolves. |
| REQ-004 | The commit changes no source logic: outside the new `.md` files and the fork layer it changes only `exclude` entries in the two `Package.swift` files, and SwiftPM names no new README as unhandled: the count of `unhandled` lines equals the baseline count before the phase, 2. |
| REQ-005 | The whole filter list passes from the tree with the baseline counts and `bash scripts/fork.sh build` ends with its `ok` line. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | No README sits in a folder that SwiftPM copies into the app bundle, and the staged app holds no `README.md` that this phase added. |
| REQ-007 | The documents follow the voice rules: no em dash, no semicolon outside code and no Oxford comma. |
| REQ-008 | The short deep review ran with two lineages of three iterations, and each P0 or P1 finding is fixed or answered. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `for d in $(cat specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/folders.txt); do test -f "transcriber-app/$d/README.md" || echo "$d"; done | wc -l` prints 0.
- **SC-002**: `grep -c '^## [1-8]\. ' transcriber-app/ARCHITECTURE.md` prints 8.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A worker describes a file, a flow or a command that does not exist | High | The brief allows only names that are on disk. A check lists every backticked file name of a README against its folder, and the review reads every document |
| Risk | A README inside a target makes SwiftPM warn or ships in the app bundle | Medium | Each target that gains one gets an `exclude` entry, the form upstream uses for two targets. The gate log is searched for `unhandled`, and the staged app is searched for the new files |
| Risk | The `exclude` lines conflict when upstream edits `Package.swift` | Medium | The lines are single entries per target. An upstream update resolves them in the three-way merge or adds them again from the folder list |
| Risk | The documents go stale at the next upstream update | Medium | Phase 025 puts the refresh into the update procedure |
| Risk | The xcodegen project lists `sources/native-app-shell` as a source folder, so a README there would join an Xcode build | Low | The fork builds with `TRANSCRIBER_USE_XCODE_BUILD=0`. The architecture document says so |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: A wave of 19 workers finishes its READMEs in under 30 minutes.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: A README that fails its check twice is written by the orchestrator from the folder listing, in the short form: overview and key files.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a folder with one code file gets a short README with an overview and a key files table.
- Maximum input: `tests/transcriber-tests` holds 238 files and no subfolder, so its inventory names all of them. The table is built from the folder listing and a worker adds one role per group.
- Failure path: a README that names a missing file fails the name check, which prints the path and the name.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 16/25 | 20 new documents and two manifests |
| Risk | 10/25 | Documents can be wrong, and a manifest edit touches the build |
| Research | 12/20 | Each folder must be read before its README is written |
| **Total** | **38/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Open, not blocking: should the three `include/` folders get a README of their own? The plan lets the folder above cover each, as sk-doc allows when a parent README gives enough orientation.
- Open, not blocking: should `sources/transcriber-core/qwen3-asr`, which is vendored, get a README? The plan says yes, because a README is a new file and changes no vendored line.
<!-- /ANCHOR:questions -->

---
