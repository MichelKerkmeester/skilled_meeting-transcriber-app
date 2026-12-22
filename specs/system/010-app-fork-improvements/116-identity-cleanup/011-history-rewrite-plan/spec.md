---
title: "Feature Specification: Phase 011: history rewrite plan"
description: "Produce a plan, not an execution, for rewriting the public repository full history after the loop final head with git filter-repo so no path, content or commit message keeps the inherited name, with replacement rules, a backup bundle and rollback tag, the remap of every pinned commit hash inside the tree and in the parent AI Systems repository, re-minting of Commit-Id trailers, the force-push as an operator step that waits for a fresh yes, and the AI Systems own-history question recorded separately."
trigger_phrases:
  - "history rewrite plan"
  - "git filter-repo plan"
  - "pinned commit hash remap"
  - "commit id re-minting"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 011: history rewrite plan

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendments A9 and A10 history rule |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280`. Running the rewrite and the force-push each need a fresh yes of the operator. |
| **Created** | 2026-12-20 |
| **Branch** | `identity-011` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 011 of 012, builds after 010-specs-and-docs-scrub and before final 012-retire-legacy-migration |
| **Predecessor** | 010-specs-and-docs-scrub |
| **Successor** | 012-retire-legacy-migration |
| **Handoff Criteria** | The plan exists in this folder and names `git filter-repo`, the replacement rules for paths, content and commit messages, the backup bundle and rollback tag, the remap of every pinned commit hash inside the tree and in the parent AI Systems repository landed as one new commit on top of the rewritten head with a pin-resolution check, the re-minting of `Commit-Id` trailers including the trailer-less initial commit rule, the force-push as an operator step that waits for a fresh yes, and the AI Systems own-history question as separate. No history is rewritten and nothing is pushed. This child folder carries no readable inherited name. Strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Children 001 to 010 remove the inherited name from the final tree, paths and current content included, child 012 later deletes the one-time migration code and encoded legacy table before the final head, but the public repository history still carries the name in every earlier commit path, blob and commit message. The public counterpart is `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` as named at `README.md:183` and at `app-identity.swift:12` after the 002 path move. Its history includes the inherited name in paths, file contents, licence text and commit messages, and other places pin commits of this repository by hash. The parent AI Systems repository keeps the Claude Project Sync Loop and a nested mirror that pin commits by hash. Most commits in this repository carry a seven digit `Commit-Id` trailer, for example `Commit-Id: 0000571` at head `d0eb685a`, but the initial commit `7a448893` has none: 280 of 281 commits carry a trailer at head `fbb95657`. Amendment A9 orders a history rewrite after the final head, with every pinned hash remapped, a backup bundle and rollback tag kept, and the force-push only on the operator's fresh yes, while whether the AI Systems repository's own history is rewritten is asked separately. This child is a plan, not an execution, so no history changes in the 116 build.

### Purpose

Write the complete, reviewable history rewrite plan for after the 116 closing head: the tool `git filter-repo` on a mirror clone, the replacement rules for paths, content, commit messages and metadata, the backup bundle and rollback tag, the old to new commit hash map and every pinned hash remap inside the tree and in the parent AI Systems repository, the `Commit-Id` trailer re-minting procedure, the post-rewrite verification and the operator force-push gate, with the AI Systems own-history rewrite recorded as a separate operator question. Execute nothing.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At head d0eb685a on 2026-12-20
$ git remote -v
origin	<lane-clone-path>/land/integ/src (fetch)
origin	<lane-clone-path>/land/integ/src (push)
$ git log -1 --format=%B
docs(specs): rename the root agent skill in the identity cleanup plan
...
Spec: system/010-app-fork-improvements/116-identity-cleanup
Commit-Id: 0000571
$ git grep -n 'skilled_meeting-transcriber-app' -- README.md app-identity.swift
README.md:183:... https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app/releases ...
app-identity.swift:12:    static let repositoryURLString = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
$ git log --format=%B -200 | grep -c '^Commit-Id:'
200
$ git rev-list --count HEAD
281
$ git log --format=%B | grep -c '^Commit-Id:'
280
$ git log --format='%H %s' $(git rev-list --max-parents=0 HEAD)
7a448893d27841ba3aca464c6b24b3cd0399525e Initial commit
$ git log -1 --format=%B 7a448893
Initial commit
$ git log --format=%B | grep '^Commit-Id:' | tail -3
Commit-Id: 0000001
Commit-Id: 0000002
Commit-Id: 0000003
$ git log --format=%B | grep '^Spec:' | wc -l
(large, every planned and built packet commit carries one Spec trailer)
$ ls "/Users/michelkerkmeester/MEGA/Development/AI Systems/AI Systems/z — Claude Project Sync Loop" | wc -l
43
$ ls "/Users/michelkerkmeester/MEGA/Development/AI Systems/AI Systems/Skilled - Meeting Transcriber" | wc -l
32
```
### Corrections measured on 2026-12-22 at `d08a30c3`

- The rollback tag has one name, `backup/pre-history-rewrite`. It stays in the mirror clone and the bundle and never goes to the public repository, because it holds the old history.
- The loop record folder `113-loop-finish-all-open-and` keeps the former name in the tree, because its owner is still writing it. The history rewrite covers that folder too. The rewritten tree therefore equals the tree before it except for that folder and for the one commit with the pinned hash updates. That commit changes only hashes and timestamps.
- The history holds 916 commits. 855 carry a `Commit-Id`, 61 carry none and 447 numbers are repeats from parallel lanes, so the re-mint numbers every commit and not only the initial one.
- 208 written forms of 184 commit hashes stand in 205 files of this tree. The parent repository holds 342 more in its copy of this repository and none in its Claude Project Sync Loop.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The history rewrite plan document set in this folder:
  - `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh`.
  - Plan sections covering preconditions, tool and version pin, working method, replacement rules, backup bundle and rollback tag, commit hash remap, pinned hash remap inside the tree, pinned hash remap in the parent AI Systems repository, `Commit-Id` trailer re-minting, post-rewrite verification, operator force-push gate and the separate AI Systems own-history question.
  - Scratch templates in `scratch/` for the command sequence, replacement rule table, commit map and remap table, and post-rewrite checklist. The concrete old token patterns live in `scratch/history-replacement-rules.tsv` generated at build time from the encoded legacy table, not in tracked docs, so this folder itself stays free of the inherited name and survives the 010 zero-hit rule.
- Preconditions for execution after the final 116 head: child 010 done-check passed both whole-tree zero-hit commands with only the named A10 blocked model source table exception, child 012 closed after the operator confirmed the migrated library and deleted the migration code, encoded legacy table and tests, the closing head SHA recorded, the public repo remote named, operator fresh yes not yet requested for the push.
- Tool choice: `git filter-repo` pinned by version and checksum, run on a fresh `git clone --mirror` of the public repo in a scratch directory, never on the lane working tree and never in the repository checkout.
- Replacement rules:
  - Path rules with `git filter-repo --path-rename` or a filename callback for the renamed spec folders and every historical path that carries the old name, including the three spec folder renames from child 010 and the package, asset, entitlement, script and skill paths from children 001 to 006.
  - Content rules with `--replace-text` or a blob callback generated from the encoded legacy table and the 001 to 010 name map: every case variant of the old name, the old reverse-DNS prefix, old CLI and package prefixes, old repository owner and repository names, old model manifest format, old file names, old licence text and old local folder names. Rules are ordered longest match first and collision-checked.
  - Commit message rules with `--replace-message` or `--msg-filter`: message text, subject lines and paths in message bodies use the same map.
  - Metadata rules for author, committer and encoding fields that carry the old name, preserving original authorship and dates where no old name is present.
  - Rule for leaving the rewritten tree content identical to the pre-rewrite final tree except the loop record folder of packet 113, then landing the pinned commit hash updates as one new commit on top of the rewritten head. The map is generated once from the pre-rewrite commits and is never fed back into another filter-repo pass, so the commit hashes the map records do not change again and the map closes.
- Backup bundle and rollback tag:
  - `git bundle create <backup-path> --all` from the mirror clone with tags and notes included, stored outside the repository and copied off the machine, with SHA-256 recorded in `scratch/history-rewrite-plan.md`.
  - Annotated rollback tag `backup/pre-history-rewrite` at the pre-rewrite final head, kept local and pushed only on the operator's fresh yes, with the pre-rewrite final head SHA and every pre-rewrite branch tip recorded in `scratch/history-rewrite-plan.md`.
  - Restore drill on a disposable clone proving the bundle restores every ref and tip before any rewrite runs.
  - Rollback procedure: restore refs from the bundle or tag, force-push the old tips back on the operator's fresh yes, verify both zero-hit commands fail only because the old history is restored and the working tree is intact.
- Pinned commit hash remap:
  - Inventory inside the tree of every pinned commit hash that refers to a commit in this repository. Distinguish short and full git commit hashes from SHA-256 content hashes in `graph-metadata.json` source fingerprints and file digests, which are not commit pins and are recomputed by `repair-derived.cjs`. Include the 116 planning heads `fb963158` and `d0eb685a` and historical commit citations in specs, changelogs and references.
  - Inventory in the parent AI Systems repository at `/Users/michelkerkmeester/MEGA/Development/AI Systems`: the Claude Project Sync Loop records and the nested `AI Systems/Skilled - Meeting Transcriber` mirror commit that pin commits of this repository by hash. Record the exact paths and hashes in the plan and the remap table.
  - Generate the old to new commit map from `git filter-repo` commit map output for the mirror clone, write `scratch/commit-hash-remap.tsv` with old full hash, new full hash and old and new short hashes.
  - Land pinned-hash updates inside the tree as one new commit on top of the rewritten head. Run filter-repo once to rewrite history and produce the old to new commit map. Apply that fixed map to every pinned hash in the tree and land the updates as one new commit whose parent is the rewritten head. Do not rerun filter-repo on the updated tree, because each pass would rewrite blobs and change the hashes the map records, and a pin that references the closing head cannot stabilize in that loop. Record the rewritten head, the one pinned-hash update commit and the final map. The pin-update commit itself is not inside the map because no pre-rewrite pin references it.
  - Hand the parent AI Systems repository remap to the operator or orchestrator as a separate table and patch list. This repository never edits the parent AI Systems repository in this plan.
- `Commit-Id` trailer re-minting:
  - Most commits carry one `Commit-Id: NNNNNNN` seven digit trailer in topological order, for example `0000571` at head `d0eb685a`. The initial commit `7a448893` carries none: at head `fbb95657` there are 281 commits and 280 trailers. The rewrite re-mints the trailer numbers through `git filter-repo --msg-filter` or a trailer callback in topological order from `0000001` upward, keeping `Spec:` trailers, bodies, signoffs and original authors intact. The rule for the trailer-less initial commit is explicit: it gains `Commit-Id: 0000001` and every following commit re-mints upward, so the rewritten history has 281 commits each with one trailer from `0000001` to `0000281`. The alternative of excluding the initial commit is recorded only if the operator chooses it, and either rule is re-verified against the commit and trailer counts at the freeze head because history may grow before the rewrite runs.
  - Record old to new `Commit-Id` map in `scratch/commit-id-remap.tsv`, prove every rewritten commit has exactly one seven digit `Commit-Id`, strictly increasing along topological order with no duplicates or gaps, and that the rewritten commit count equals the pre-rewrite commit count, including the initial commit rule chosen.
- Post-rewrite verification plan: on a fresh clone of the rewritten mirror plus the one pinned-hash update commit, run both whole-tree zero-hit commands with the old token built from fragments and only the named A10 blocked model source table exception allowed, verify every pinned hash in the tree resolves to a real commit in the rewritten history, run the full build, previews, checkers, `check_licenses.sh`, `check_set.py`, two full gates at the post-012 head without the removed migration suite, strict validation of the parent and twelve children, and confirm the tree matches the pre-rewrite final tree except pinned hash updates.
- Operator force-push gate: the force-push of the rewritten mirror (`git push --force --mirror` or per-ref `--force-with-lease`) to `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` is an outward, irreversible publish. It runs only after the 116 closing head and only on the operator's fresh yes for that push, recorded in `scratch/operator-push-yes.md`. The lane never pushes and never runs filter-repo in this child.
- Separate operator question note: rewriting the parent AI Systems repository's own history is a separate operator question, not part of this plan. The plan covers only the remap of its pinned hash references after this repository's rewrite.

### Out of Scope

- Executing `git filter-repo`, rewriting any ref, creating any tag or pushing anything in this child or anywhere in packet 116.
- Editing the parent AI Systems repository. The plan supplies remap tables and patch steps only.
- Rewriting the AI Systems repository's own history.
- Changing the 116 final tree content beyond what children 001 to 010 already did.
- Changing remote contracts, release files or the download mirror. Child 009 owns those.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/010-app-fork-improvements/116-identity-cleanup/011-history-rewrite-plan/spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json`, `scripts/done-check.sh` | Create | Level 2 planned packet with the complete history rewrite plan and a done-check that proves the plan exists and nothing executed |
| `specs/system/010-app-fork-improvements/116-identity-cleanup/011-history-rewrite-plan/scratch/` templates | Create at build | Command sequence, replacement rule table, commit hash remap, Commit-Id remap and operator push gate templates |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Write the history rewrite plan in this folder as a plan, not an execution, after the 116 closing head. The plan names the public counterpart `github.com/MichelKerkmeester/skilled_meeting-transcriber-app`, the pre-rewrite closing head SHA, the precondition that child 010 passed both whole-tree zero-hit commands, the tool `git filter-repo` pinned by version and checksum, and the method of running it on a fresh `git clone --mirror` in scratch, never in the lane working tree. No filter-repo command runs and no ref is rewritten in this child. | The plan files contain the repo name, the tool name, the version pin, the mirror clone method and the precondition, the lane head and remote refs are unchanged from the child predecessor, and no rewritten ref exists in the lane or remote after the done-check | P0 |
| R-002 | Define the replacement rules in the plan and the scratch template `scratch/history-replacement-rules.tsv`: path rules for the three renamed spec folders and every historical old-name path from children 001 to 006, content rules generated from the encoded legacy table and the 001 to 010 name map for all old name case variants, prefixes, owner and repo names, model manifest format, file names, licence text and local folder names, commit message rules for subjects and bodies, and metadata rules. Rules are ordered longest match first and collision-checked. The final tree content stays identical to the pre-rewrite final tree except pinned hash updates and the loop record folder of packet 113. The concrete old token table lives in scratch and not in tracked docs so this folder carries no readable old name. | The plan section and template list every rule class with path, content, message and metadata groups, ordering and collision checks, and a dry run plan compares the final tree before and after and expects only pinned hash changes | P0 |
| R-003 | Define the backup bundle and rollback tag in the plan: a full bundle from the mirror clone with all refs, tags and notes stored outside the repo and copied off machine with its SHA-256, an annotated rollback tag `backup/pre-history-rewrite` at the pre-rewrite final head, recorded branch tips and a restore drill on a disposable clone, plus the rollback procedure to restore refs and force-push old tips only on the operator's fresh yes. | The plan names the bundle command, the tag name, the SHA-256 recording, the restore drill and rollback steps, and `scratch/history-rewrite-plan.md` records the backup path and tag template | P0 |
| R-004 | Plan the remap of every pinned commit hash. Inventory pinned commit hashes inside the tree that refer to commits of this repository, distinguishing git commit hashes from SHA-256 content hashes in graph metadata, and inventory the pinned hash references in the parent AI Systems repository including the Claude Project Sync Loop and the nested `AI Systems/Skilled - Meeting Transcriber` mirror. Generate the old to new commit map once from the filter-repo commit map into `scratch/commit-hash-remap.tsv`, apply the pinned hash updates to the tree and land them as one new commit on top of the rewritten head instead of rerunning filter-repo, and supply the parent AI Systems remap table and patch steps for the operator or orchestrator. This repository never edits the parent repository. | The plan contains both inventories with paths and hash forms, the commit map and remap template columns, the one-new-commit pinned hash landing rule that closes the map, pin-resolution verification, the parent remap steps and the separate note that rewriting the AI Systems repository's own history is a separate operator question. `scratch/commit-hash-remap.tsv` template is present after the build | P0 |
| R-005 | Plan the re-minting of `Commit-Id` trailers. Most commits carry one seven digit `Commit-Id` in topological order, for example `0000571` at head `d0eb685a`, while the initial commit `7a448893` carries none and the count at head `fbb95657` is 280 trailers across 281 commits. The rewrite re-mints the counter from `0000001` upward through a message filter, assigns the trailer-less initial commit `0000001` or records its exclusion, keeping `Spec:` trailers, bodies, signoffs and authors intact, and records the old to new map in `scratch/commit-id-remap.tsv`. | The plan states the trailer format, the topological re-mint rule, the trailer-less initial commit rule, the preserved trailers, the old to new map file and the proof checks for one trailer per commit, strictly increasing unique numbers, no gaps and equal commit count to the pre-rewrite history re-verified at the freeze head | P0 |
| R-006 | Plan the post-rewrite verification and the operator force-push gate. Verification on a fresh clone of the rewritten mirror plus the one pinned-hash update commit repeats both whole-tree zero-hit commands with the old token built from fragments and only the named A10 exception allowed, verifies every pinned commit hash in the tree resolves to a real commit in the rewritten history, runs build, previews, four checkers, `check_licenses.sh`, `check_set.py`, two gates at the post-012 head without the removed migration suite, strict validation of the parent and twelve children and a final tree diff against the pre-rewrite head. The force-push to the public repo is an operator step that waits for a fresh yes recorded in `scratch/operator-push-yes.md`, after the 116 closing head, and never runs in the lane or in packet 116. | The plan lists every verification command and expected result including the pin-resolution check, names the force-push commands, the fresh yes record file and the post-push fresh clone check, and the done-check confirms no push or rewrite happened | P0 |
| R-007 | Build the folder as a Level 2 packet and a complete plan set: `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json`, `scripts/done-check.sh` and the scratch templates. The done-check verifies the plan sections exist, every required term is present (`git filter-repo`, backup bundle, rollback tag, remap, `Commit-Id`, force-push, operator fresh yes, AI Systems separate question), this folder carries no readable inherited name using a fragment-built pattern, and nothing executed. | `validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`, `PKT/scripts/done-check.sh` exits 0 with `RESULT: PASS`, the plan term checks pass, the old token scan of the 011 folder returns no line and the no-execution checks confirm the lane and remote refs unchanged | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The 011 folder is a complete Level 2 plan set that validates strictly and carries no readable inherited name.
- **SC-002**: The plan names `git filter-repo` with its version pin and mirror clone method, path, content, message and metadata replacement rule classes, and the fixed point tree rule.
- **SC-003**: The plan names the backup bundle, rollback tag `backup/pre-history-rewrite`, restore drill and rollback steps.
- **SC-004**: The plan inventories and remaps every pinned commit hash inside the tree and in the parent AI Systems repository, including the Claude Project Sync Loop and nested mirror, and records the AI Systems own-history rewrite as a separate operator question.
- **SC-005**: The plan re-mints `Commit-Id` trailers in topological order with preserved `Spec:` trailers, states the trailer-less initial commit rule (gains `0000001` or is excluded) and re-verifies counts at the freeze head, and records old to new map files in scratch.
- **SC-006**: The plan names post-rewrite verification with a pin-resolution check and the operator force-push gate that waits for a fresh yes after the 116 closing head. No history is rewritten and nothing is pushed in this child or in packet 116.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The rewrite destroys pinned commit hashes used elsewhere | High | Inventory pinned hashes inside the tree and in the parent AI Systems repository, generate the old to new map once, land tree pinned-hash updates as one new commit on top of the rewritten head with a pin-resolution check that every pin resolves to a real commit, and hand the parent remap to the operator |
| Risk | A filtered history still carries the old token in a message, path or blob | High | Rule table covers paths, content, messages and metadata, ordered longest first, and the rewrite is repeated until both zero-hit commands return nothing on a fresh clone |
| Risk | A rewrite runs without a rollback path | High | Full backup bundle copied off machine with SHA-256, annotated rollback tag at the pre-rewrite final head, restore drill and no execution in packet 116 |
| Risk | `Commit-Id` trailers collide or lose order after filtering, or the trailer-less initial commit breaks the count | Medium | Re-mint in topological order with a message filter, assign the initial commit `0000001` or record its exclusion, map old to new ids, and re-verify uniqueness, format, ordering and commit count at the freeze head |
| Risk | Someone treats this plan as approval to execute | High | Plan-only done-check confirms lane and remote refs unchanged, no filter-repo run and no push, and the force-push waits for a fresh operator yes after the 116 closing head |
| Risk | Parent AI Systems repository history is assumed covered | Medium | Record AI Systems own-history rewrite as a separate operator question, and limit this plan to remapping its pinned references |
| Dependency | Child 010 closes both whole-tree zero-hit commands with the named A10 exception and child 012 retires the migration code and encoded table | Green before 011 | Plan preconditions start from the final post-012 head while the plan is authored in 011 |
| Dependency | Public repo `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` and push access | Operator controlled | Plan only. The operator supplies the fresh yes and runs or authorizes the push |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Plan structure

The plan has ten sections in `plan.md` and matching scratch templates: preconditions and closing head, tool and working method, replacement rules, backup bundle and rollback tag, commit hash remap inside the tree, pinned hash remap in the parent AI Systems repository, `Commit-Id` trailer re-minting, post-rewrite verification, operator force-push gate and the separate AI Systems own-history question. Every concrete old token lives in the build-time scratch file `scratch/history-replacement-rules.tsv` generated from the encoded legacy table and the 001 to 010 name map, so this folder and every tracked file stay free of the inherited name. This aligns with the 010 zero-hit rule and with the 011 done-check that builds the old token from fragments.

### Tool and working method

Tool: `git filter-repo` pinned to a recorded version and checksum. Method: clone the public repo with `git clone --mirror <public-repo-url> scratch/filter-repo-work/mirror.git`, run filter-repo on a disposable copy, never on the lane clone and never on a developer working tree. The command sequence template records every command, rule file and output log path in `scratch/history-rewrite-command-sequence.md`. The execution runs only after the 116 closing head and after the operator gives a fresh yes for it.

### Replacement rules

Rule groups live in `scratch/history-replacement-rules.tsv` with columns kind, pattern, replacement and reason. Path rules map historical paths that carry the old name to their new names using `--path-rename` pairs or a filename callback, including the three spec folder renames from child 010. Content rules use `--replace-text` or a blob callback over the encoded legacy table and name map, longest match first, covering case variants, prefixes, owner and repository strings, the manifest format, file names, licence text and local folder names. Message rules use `--replace-message` or `--msg-filter` for subjects and bodies. Metadata rules cover author or committer fields with old names and preserve original dates and identities where no old name appears. Every rule row is collision-checked after Unicode normalization and case folding. A dry run checks that the final tree after rewrite equals the pre-rewrite final tree except for pinned commit hash updates.

### Backup bundle and rollback tag

Commands in the plan: `git -C scratch/filter-repo-work/mirror.git bundle create <backup-bundle> --all` with the bundle copied outside the repo and its SHA-256 recorded, `git tag -a backup/pre-history-rewrite -m "Pre-rewrite final head" <closing-head>` on the mirror clone, and a restore drill into a disposable clone proving every ref and branch tip returns. Branch tips and the closing head SHA are recorded in `scratch/history-rewrite-plan.md`. Rollback restores refs from the bundle or the rollback tag and force-pushes old tips only on the operator's fresh yes.

### Pinned commit hash remap

The tree inventory lists every pinned commit hash that refers to a commit of this repository, separating git commit hashes (short and full) from SHA-256 content hashes in `graph-metadata.json` and file digests that are not commit pins. The parent inventory lists the Claude Project Sync Loop records and the nested `AI Systems/Skilled - Meeting Transcriber` mirror references that pin this repo by hash, with exact paths and hash forms. `git filter-repo` writes a commit map once. The plan converts it to `scratch/commit-hash-remap.tsv` with old full, new full, old short and new short hashes. Tree pinned hashes update through a fixed map applied once and landed as one new commit on top of the rewritten head, never by rerunning filter-repo over the updated tree. The post-rewrite verification checks that every pinned hash resolves to a real commit with `git cat-file -e <hash>^{commit}` and that no old pinned hash remains. The parent AI Systems remap table and patch steps go to the operator or orchestrator. Rewriting the AI Systems repository's own history is recorded as a separate operator question and is not part of this plan.

### Commit-Id trailer re-minting

Most commits carry one seven digit `Commit-Id` trailer in topological order, with head `d0eb685a` at `Commit-Id: 0000571`, while the initial commit `7a448893` carries none (280 trailers across 281 commits at head `fbb95657`). A message filter re-mints the series from `0000001` upward in topological order, assigns the trailer-less initial commit `0000001` (or records the operator's choice to exclude it), keeping `Spec:` trailers, bodies, signoffs and authors. `scratch/commit-id-remap.tsv` records old id, new id and new commit hash. Proof checks require exactly one seven digit `Commit-Id` per rewritten commit, strictly increasing unique numbers with no gaps, and the same commit count as before the rewrite, re-verified at the freeze head.

### Post-rewrite verification and operator force-push gate

On a fresh clone of the rewritten mirror plus the one pinned-hash update commit the plan runs both whole-tree zero-hit commands with the old token built from fragments and only the named A10 model source table exception allowed, verifies every pinned hash resolves to a real commit in the rewritten history, runs build, previews, the four checkers, `check_licenses.sh`, `check_set.py`, two full gates at the post-012 head without the removed migration suite, strict validation of the parent and twelve children, and a tree diff against the pre-rewrite final head expecting only pinned hash changes. The force-push to `github.com/MichelKerkmeester/skilled_meeting-transcriber-app` waits for the operator's fresh yes recorded in `scratch/operator-push-yes.md` after the 116 closing head. Nothing is pushed from the lane or from packet 116. The scratch template `scratch/history-rewrite-plan.md` holds the preconditions, backup path, tag, maps, verification results and the operator yes record placeholders.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Tool version is pinned at execution time with a checksum recorded in scratch. `git filter-repo` is the only rewrite tool named.
2. Rollback tag name default is `backup/pre-history-rewrite`.
3. Pinned commit hash remap inside the tree applies the fixed old to new map once and lands the updates as one new commit on top of the rewritten head. Filter-repo does not rerun over the updated tree, and the post-rewrite verification checks every pin resolves to a real commit. The backup bundle is never rewritten.
4. Parent AI Systems remap is applied by the operator or orchestrator with the supplied table and patch steps. Rewriting the AI Systems repository's own history is a separate operator question.
5. `Commit-Id` numbers re-mint from `0000001` in topological order, preserving `Spec:` trailers, bodies, signoffs and authors. The trailer-less initial commit `7a448893` gains `Commit-Id: 0000001` under the default rule, or is explicitly excluded if the operator chooses, and the counts are re-verified at the freeze head.
6. The force-push waits for the operator's fresh yes after the 116 closing head and is recorded in `scratch/operator-push-yes.md`.
7. Concrete old token patterns stay in the build-time scratch rule table and are never written into tracked docs in this folder.

Open questions for the operator: the force-push yes and the separate AI Systems own-history question are decisions for after 116 closes. None blocks planning.
<!-- /ANCHOR:questions -->
