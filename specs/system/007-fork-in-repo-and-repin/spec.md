---
title: "Feature Specification: Move the Muesli fork source into this repo with a one-command repin to the latest upstream release"
description: "The Muesli fork source lives only in a separate clone at ~/Developer/muesli, so the public repo that ships this system holds no buildable copy and a repin means hand work in a clone. This packet moves the upstream v0.8.6 source and the auto-record patch into muesli-app/ and fork/, and adds scripts/fork.sh. One command, repin latest, then moves the source and its patch to the newest upstream release, and it refuses before any change when a patch conflicts."
trigger_phrases:
  - "fork in repo and repin"
  - "move the muesli fork source into this repo"
  - "repin the muesli fork to the latest release"
  - "muesli-app and fork patches layout"
  - "fork.sh status repin build install"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Move the Muesli fork source into this repo with a one-command repin to the latest upstream release

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | UNKNOWN: the fact sheet names no priority |
| **Status** | In Progress |
| **Created** | 2026-12-04 |
| **Branch** | `main` (Muesli system repo) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The fork source for Muesli exists only in a separate clone at `~/Developer/muesli`, branch `auto-record-detected`, cut from upstream tag `v0.8.6`. The public repo that ships this system, `github.com/MichelKerkmeester/meeting-transcription-agent-cli-skill`, holds no copy of that source, and no record of the pin or of the local change sits beside the system that depends on it. A repin therefore means hand work in a clone that lives outside the repo and outside its history.

### Purpose

The public repo holds the full fork source at a stated pin, and one command, `bash scripts/fork.sh repin latest`, moves that source and its patch to the newest upstream release.

### Measured Behavior
```text
$ bash scripts/fork.sh status        (2026-12-04, this repo)
exit 0
pin            v0.8.6, ecc2af265409168ea52c1eb10cc46403cd7212f6
upstream       v0.8.6, up to date
installed      0.8.6, fork build, team PYJLSWYJ2N

Recorded beside that run, before this packet:
muesli-app/ against the packet 006 clone at ~/Developer/muesli: 1,021 files, all identical
upstream v0.8.6 source: 1,021 files, about 34 MB, MIT license plus an Apache-2.0 NOTICE
public repo: 73 tracked files, about 150 KB

Repin rehearsals in a throwaway copy of the repo, with --no-test:
pin v0.8.5, then repin v0.8.6: every patch applied, muesli-app/ rebuilt identical, pin at the v0.8.6 commit
repin v0.8.4: MuesliController.swift conflicted, repo tree hash unchanged, exit 1
the printed resolve commands, then repin again: pin at v0.8.4, commit 1404efa8591f
an edit inside muesli-app/, then repin: refused, exit 2
```
The pin and the bytes agree today, and the source that produced them sits in the clone. The repo alone cannot rebuild the app, and a repin has no recorded steps inside it.

<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add `muesli-app/` with the upstream v0.8.6 source and every patch applied, extracted with `git archive` so no upstream history enters the repo.
- Add `fork/` with the pin in `UPSTREAM.json`, the change as `patches/0001-auto-record-detected-meetings.patch`, the settings in `settings.json`, and a README that explains the layout.
- Add `scripts/fork.sh` with `status`, `repin`, `build` and `install`, and make it refuse before any change on a conflict or on a dirty source tree.
- Update the Muesli docs that name the fork: the system map Build row, a history timeline line, `scripts/README.md` and `fork/README.md`.
- Commit the source, the pin, the script and the docs to the public repo, then retire the clone at `~/Developer/muesli`.
- Scope amendment, 2026-12-04, on the operator's asks: "This .../fork should be part of .../muesli-app", "also .../muesli-app/CLAUDE.md can be deleted, agents is enough", "and .../muesli-app/skills those skills should have it logic integrated in our skill, we dont need their native sills" and "update documentation". The fork layer moves from `fork/` to `muesli-app/fork/`, upstream's `CLAUDE.md` and `skills/` leave the tree and stay out on every repin, and what the two upstream skills knew that this skill lacked goes into `references/cli-capabilities.md` and the fork README.

### Out of Scope
- The auto-record feature itself: packet 006 owns the feature and its pending live test, and this packet only carries its patch.
- A change to Skilled's overlay engine: it is read-only reference here, and its vendor root and layout rules are fixed in code, so it cannot vendor a Swift app without a code change.
- A change to Product Owner's `scripts/update-vendored.sh` and `vendor-sync.py`: by rule that vendored copy carries no local edits, so it cannot hold a source patch.
- A GitHub fork of Muesli: the source enters this repo through `git archive` of the tag, and no other remote is made.
- CI for the fork: no workflow is planned, and the checks are the `fork.sh` runs recorded in this packet.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/` | Create | Upstream v0.8.6 source at the pin, 1,021 files with every patch applied |
| `fork/UPSTREAM.json` | Create | The pin: `repository`, `tag`, `commit`, `pinned_on` |
| `fork/patches/0001-auto-record-detected-meetings.patch` | Create | The packet 006 change in `Models.swift`, `MuesliController.swift` and `ModelsTests.swift`, as a `git diff --full-index` patch |
| `fork/settings.json` | Create | Fork config keys, today `auto_record_detected_meeting_platforms` with `slack` |
| `fork/README.md` | Create | Layout, pin, patch refresh and the conflict flow |
| `scripts/fork.sh` | Create | `status`, `repin`, `build`, `install`, and the three exit codes |
| `scripts/README.md` | Modify | Lists `fork.sh` beside the other scripts |
| `references/system-map.md` | Modify | Build row points at `muesli-app/` and `scripts/fork.sh`, plus a history timeline line |
| `references/history-and-open-items.md` | Modify | A timeline line for the in-repo fork and the repin route |
| `~/Developer/muesli`, `~/Developer/muesli-build`, `~/Developer/LocalVQE` | Delete | The separate clone and its build trees, after the commit lands |
| `muesli-app/fork/` | Move | Scope amendment: the fork layer, moved from `fork/` and carried into each new tree on a repin |
| `muesli-app/fork/UPSTREAM.json` | Modify | Scope amendment: a `remove` list, today `CLAUDE.md` and `skills`, dropped on every repin |
| `muesli-app/CLAUDE.md`, `muesli-app/skills/` | Delete | Scope amendment: upstream agent files this system does not use |
| `references/cli-capabilities.md` | Modify | Scope amendment: the CLI facts from upstream's `muesli-agent` skill that this skill lacked |
| `AGENTS.md` | Modify | Scope amendment: `scripts/fork.sh` and `muesli-app/fork/` in the DAG |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `muesli-app/` holds the 1,021 upstream v0.8.6 files with every patch applied, and a byte comparison against the packet 006 clone prints no difference |
| REQ-002 | `fork/UPSTREAM.json` names the repository, tag `v0.8.6`, commit `ecc2af265409168ea52c1eb10cc46403cd7212f6` and `pinned_on`, and `fork/patches/` holds the packet 006 change as one `git diff --full-index` patch |
| REQ-003 | `bash scripts/fork.sh repin latest` resolves the newest `vX.Y.Z` release and skips preprod and alpha tags, rehearses in `~/Library/Caches/muesli-fork/repin-<tag>/` with a shallow clone of the target tag and a fetch of the old one, applies each patch with `git apply --3way`, refreshes each patch, and only then replaces `muesli-app/`, copies the refreshed patches and updates the pin, then runs `AppConfigTests` unless `--no-test` is given |
| REQ-004 | A repin that conflicts names the conflicting files, prints the commands that save a resolved patch, changes nothing in the repo and exits 1, and a repin with uncommitted changes in `muesli-app/` or `fork/UPSTREAM.json` exits 2, while a dirty patch file is allowed |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | `bash scripts/fork.sh status` prints the pin, the newest upstream release tag, the installed app version, the build kind (fork or upstream) and the team, and exits 0 |
| REQ-006 | `bash scripts/fork.sh build` builds from a copy at `~/Library/Caches/muesli-fork/src`, builds the LocalVQE runtime there when it is missing, signs with the first Apple Development identity or `MUESLI_SIGN_IDENTITY`, stages to `~/Library/Caches/muesli-fork/stage/`, and checks deep signature, bundle ID `com.muesli.app`, empty `SUFeedURL`, a complete LocalVQE runtime and every fork setting known to the binary |
| REQ-007 | `bash scripts/fork.sh install` refuses while Muesli runs, backs up the app and the config with a timestamp, replaces `/Applications/Muesli.app`, adds a fork setting only where the config does not set it yet, relaunches, and prints the one line undo |
| REQ-008 | `bash -n` and `shellcheck` pass on `scripts/fork.sh`, every JSON file under `fork/` parses, and no personal signing identity is hardcoded, because the repo is public |
| REQ-009 | The commit to the public repo carries `muesli-app/`, `fork/`, `scripts/fork.sh` and the tracked docs (packet docs stay local: `specs/personal/*` is gitignored), and the clone at `~/Developer/muesli` is retired only after that commit lands |
| REQ-010 | Scope amendment: the fork layer lives in `muesli-app/fork/`, and a repin carries it into the new tree, drops every path in the pin's `remove` list and stops when upstream ships a `fork/` of its own. The facts upstream's two skills held that this skill lacked sit in `references/cli-capabilities.md` or `muesli-app/fork/README.md` |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `bash scripts/fork.sh status` exits 0 and reports the pin at v0.8.6, upstream v0.8.6 up to date, the installed 0.8.6 fork build, and team PYJLSWYJ2N.
- **SC-002**: A rehearsal that pins v0.8.5 and runs `repin v0.8.6` applies every patch, rebuilds `muesli-app/` identical to the fork, keeps the refreshed patch hunks and lands the pin on the real v0.8.6 commit.
- **SC-003**: A rehearsal `repin v0.8.4` names `MuesliController.swift`, leaves the repo tree hash unchanged and exits 1, and the printed commands then move the pin to v0.8.4 at commit `1404efa8591f`.
- **SC-004**: An edit inside `muesli-app/` makes `repin` exit 2, so a run either completes or leaves the repo untouched.
- **SC-005**: The commit lands on `main` in the public repo with `muesli-app/`, `fork/` and `scripts/fork.sh`, the temporary `.skilled` and `.opencode` links are gone before it, and `~/Developer/muesli` is retired after it.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Upstream Muesli release tags on GitHub | A repin or a rehearsal cannot start without the tag | The source already sits in `muesli-app/` at the pin, so the repo still builds when no repin runs |
| Dependency | An Apple Development signing identity on the Mac | `build` stops when there is no signature to verify | `MUESLI_SIGN_IDENTITY` names one, and no identity is hardcoded in a public repo |
| Risk | A later upstream release moves the code the patch touches | Med | `repin` refuses with the files named and changes nothing, the operator saves a resolved patch and reruns |
| Risk | The pre-commit comment-hygiene scan flags comments inside the 1,021 upstream files | Med | The exemption for the vendored tree is the operator's call before the commit |
| Risk | `install` replaces the signed upstream app | Med | It refuses while Muesli runs, backs up app and config, and prints the one line undo |
| Risk | `muesli-app/` sits in a cloud-synced folder, and upstream scripts write into their own tree | Med | `build` copies the tree to `~/Library/Caches/muesli-fork/src` and builds there |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A: no service runs and the fact sheet sets no timing target. The heaviest step is a shallow clone of one tag inside the cache folder.
- **NFR-P02**: N/A: same reason. A repin replaces 1,021 files once per upstream release, in a rehearsal folder first.

### Security
- **NFR-S01**: No signing identity is hardcoded, because the repo is public. `build` takes the first Apple Development identity or `MUESLI_SIGN_IDENTITY`, and `install` sees only a staged app that passed its checks.
- **NFR-S02**: `install` writes only after a backup of the app at `~/Library/Application Support/muesli-fork/backups/Muesli-<stamp>.app` and of the config at `config-backup-<stamp>.json`, and it prints the one line undo.

### Reliability
- **NFR-R01**: Every command ends on one of three codes: 0 for done or already pinned, 1 for a step that failed, 2 for a refusal before any change.
- **NFR-R02**: A failed check stops `build` before the staged bundle is reported ready, so `install` never replaces the app with an unverified copy.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a bare `repin` with no tag is UNKNOWN, because the fact sheet records `repin [latest|<tag>]` but not which value a missing argument takes. A pin already at the newest release reports up to date and exits 0.
- Maximum input: `repin latest` at a release far from the patch base, the case the v0.8.4 rehearsal covers, stops on the first conflicted file and leaves the repo as it was.
- Failure path: a conflict exits 1 with the files listed and the resolve commands printed, uncommitted changes in `muesli-app/` or `fork/UPSTREAM.json` exit 2, and a failed `build` or `install` step exits 1.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 9/25 | 1,021 vendored files, one pin, one patch, one script with four commands, four docs |
| Risk | 11/25 | A patch conflict on each release, an install that replaces the signed app, a public repo with a comment-hygiene hook |
| Research | 6/20 | The overlay engine and the two vendor scripts were read and do not fit as they stand |
| **Total** | **26/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Which workspace carries the commit to the public repo: a worktree or the current branch. Decision: the operator's choice, with push go-ahead, before the commit.
- Whether the comment-hygiene hook flags upstream comments in `muesli-app/`, and whether the vendored tree gets an exemption. Decision: the operator's call when the hook prints a hit.
- Whether a bare `repin` takes `latest` or needs the tag spelled out. Decision: UNKNOWN, so every run names `latest` or the tag.
- How long the upstream app backup in `~/Developer/backups/` stays. Decision: until the fork has run for a while, a point the operator sets.
<!-- /ANCHOR:questions -->

---
