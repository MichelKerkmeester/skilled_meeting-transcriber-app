---
title: "Implementation Plan: Move the Muesli fork source into this repo with a one-command repin to the latest upstream release"
description: "Move the Muesli 0.8.6 source into the public Muesli system repo as `muesli-app/`, keep the one fork change as a patch in `fork/`, and drive status, repin, build and install from `scripts/fork.sh`. A repin resolves the newest upstream release tag, rehearses every patch against it in a cache, and replaces the tree and the pin only after each patch lands, so the repo either moves forward whole or stays as it was."
trigger_phrases:
  - "fork in repo and repin plan"
  - "move the muesli fork source into this repo"
  - "one command repin to the latest muesli release"
  - "muesli-app vendor pin and patch"
  - "fork.sh status repin build install"
importance_tier: "normal"
contextType: "general"
status: "In Progress"
created: "2026-12-04"
level: 2
branch: "main (Muesli system repo)"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Move the Muesli fork source into this repo with a one-command repin to the latest upstream release

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift app source, `bash` for `scripts/fork.sh`, Git for the pin and the patch apply |
| **Framework** | Upstream Muesli 0.8.6 with its own build scripts and the LocalVQE speech runtime |
| **Storage** | `muesli-app/` vendored tree, `fork/UPSTREAM.json` pin, `fork/patches/`, and Muesli's config |
| **Testing** | `bash -n` and `shellcheck` on `scripts/fork.sh`, repin rehearsals in a throwaway repo, `AppConfigTests`, `fork.sh status` read-back |

### Overview
The fork change from packet 006 lives in a separate clone at `~/Developer/muesli`, so a fresh machine has no source and no way to reach a new upstream release without repeating the manual work. This plan puts the upstream source at the pinned tag in `muesli-app/`, keeps the fork change as one patch in `fork/patches/`, and puts status, repin, build and install behind `scripts/fork.sh`. Proof is a byte comparison against the packet 006 clone, a clean repin rehearsal, a conflict rehearsal that leaves the repo untouched, and a dirty-tree refusal.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `bash scripts/fork.sh status` exits 0 with the pin at the newest upstream tag and the installed app reported as a fork build
- [ ] `bash scripts/fork.sh build` stages an app that passes the deep signature, bundle ID, empty `SUFeedURL`, LocalVQE runtime and fork settings checks
- [ ] The public repo commit is pushed, and `~/Developer/muesli` is retired after the operator's yes
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Pinned vendor with a patch overlay.

### Key Components
- **`muesli-app/`**: the upstream source at the pinned tag, extracted with `git archive` so no upstream history comes along, with every patch applied. Without it the repo holds no source and a build has nothing to compile.
- **`fork/UPSTREAM.json`**: the pin, with `repository`, `tag` `v0.8.6`, `commit` `ecc2af265409168ea52c1eb10cc46403cd7212f6` and `pinned_on`. Without it a repin cannot tell which upstream bytes the patches were written against.
- **`fork/patches/0001-auto-record-detected-meetings.patch`**: the packet 006 change to `Models.swift`, `MuesliController.swift` and `ModelsTests.swift`, written with `git diff --full-index` so a three-way apply can merge around upstream changes. Without it the fork change would sit inside the vendored tree and would be overwritten on each repin.
- **`fork/settings.json`**: the settings the fork needs in Muesli's config, today `{"auto_record_detected_meeting_platforms": ["slack"]}`. Without it the built app has the code and the setting stays off.
- **`scripts/fork.sh`**: one entry point for `status`, `repin`, `build` and `install`, with exit 0 for done or already pinned, 1 for a failed step and 2 for a refusal. Without it each step is manual clone, patch, sign and copy work.
- **`~/Library/Caches/muesli-fork/`**: the rehearsal folder per tag, the build source copy, the stage, and the app and config backups under `~/Library/Application Support/muesli-fork/backups/`. Without the cache a repin would write into the repo before it proved the patches apply.

### Data Flow
`fork.sh repin latest` resolves the newest `vX.Y.Z` tag and rehearses in the cache: a shallow clone of the target tag, a fetch of the old tag, `git apply --3way` and a commit per patch, then a refresh of each patch against the new tag. Only when every patch lands does it replace `muesli-app/`, copy the refreshed patches, update the pin and run `AppConfigTests`. `build` copies the tree to the cache, builds and signs, stages the app and verifies it. `install` refuses while Muesli runs, backs up the app and config, replaces `/Applications/Muesli.app`, adds missing settings and relaunches. The public repo is this system folder, `github.com/MichelKerkmeester/meeting-transcription-agent-cli-skill`, which the parent AI Systems repo ignores at `.gitignore:117`, so the AI Systems repo's gates never see it.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

The change moves where the fork source lives and adds one script that writes the vendored tree, the pin and the installed app, so each surface is listed with its action.

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `muesli-app/` (vendored tree) | Holds the upstream bytes at the pinned tag plus every patch | update: replaced whole on each repin, never edited by hand | byte comparison against the packet 006 fork clone matched all 1,021 files; a success rehearsal rebuilt the tree byte for byte |
| `fork/UPSTREAM.json` (pin) | Owns `repository`, `tag`, `commit` and `pinned_on` | update: rewritten only after every patch applies | `fork.sh status` read the pin as `v0.8.6`; the rehearsed repin wrote `v0.8.6`'s real commit |
| `fork/patches/0001-auto-record-detected-meetings.patch` (local change) | Owns the fork behavior and keeps it apart from upstream bytes | update: refreshed on each repin, replaced when a conflict is resolved | the refreshed patch kept the same hunks in the success rehearsal; the conflict rehearsal named `MuesliController.swift` and left the repo tree hash unchanged |
| `scripts/fork.sh` (operator entry point) | Owns status, repin, build, install and the three exit codes | new | `bash -n` and `shellcheck` exit 0; `fork.sh status` exits 0 on the real repo |
| `/Applications/Muesli.app` and Muesli's config | The installed app and its settings, outside the repo | not a consumer of the repo layout: `install` copies a built app over the bundle and backs both up first | `install` is not exercised yet; the installed app is 0.8.6, fork build, team PYJLSWYJ2N |
| Public repo commit and its hooks | Owns what leaves the machine; the global hooks in `~/.config/git/hooks` include a comment-hygiene scan | pending: the commit waits for the operator's workspace choice and push go-ahead, and a flagged upstream comment needs his exemption call | the hook run at commit time, with `muesli-app/` in the diff |
| `~/Developer/muesli` clone | Holds the only other copy of the patch | retire after the commit, with the operator's yes | `fork/patches/` holds the patch; the clone is removed last |

Required inventories:
- Same-class producers: `rg -n 'UPSTREAM|pinned_on|upstream' fork scripts`.
- Consumers of changed symbols: `rg -n 'muesli-app|fork/UPSTREAM.json|fork/patches|fork/settings.json' scripts --glob '*.sh' --glob '*.md'`.
- Matrix axes: a repin at the pinned tag, a newer release, an older release, a preprod or alpha tag, a clean tree, a dirty `muesli-app/`, a dirty patch, a patch that applies cleanly, a patch that conflicts, and `--no-test`.
- Algorithm invariant: a repin either lands every patch and replaces the tree, the patches and the pin as one step, or changes nothing in the repo and exits 1, and a dirty `muesli-app/` or pin is refused before any change with exit 2. Adversarial cases are upstream editing a file a patch touches, a three-way merge that needs a saved resolution, a refresh that leaves a patch empty, and a target equal to the pin.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the phase checkboxes and task state. The work runs in seven phases: 1 analysis of the Skilled and Product Owner repin systems, done; 2 tree, pin, patch and `fork.sh`, done; 3 repin rehearsals, done; 4 real build from the repo, running; 5 docs; 6 commit to the public repo, which waits for the operator's workspace choice and push go-ahead; 7 retire `~/Developer/muesli`, which waits for the operator's yes.

Phase 1 read Skilled's `/doctor:overlay` engine at `.skilled/commands/doctor/scripts/overlay-engine.cjs` and Product Owner's `scripts/update-vendored.sh` and `vendor-sync.py`, and concluded that neither fits as-is: Skilled's vendor root and layout rules are fixed in code, and a vendored copy in Product Owner's system carries no local edits by rule. Phase 2 extracted upstream `v0.8.6` with `git archive` into `muesli-app/`, wrote `fork/UPSTREAM.json`, `fork/patches/0001-auto-record-detected-meetings.patch` and `fork/settings.json`, and wrote `scripts/fork.sh`. Phase 3 rehearsed repin success, a conflict, the resolve flow and a dirty tree in a throwaway copy of the repo with a scratch cache and `--no-test`. Phase 4 runs `fork.sh build` from this repo; the result is UNKNOWN at the time of writing. Phase 5 updates the Muesli docs, the build row in `references/system-map.md`, the history timeline, `scripts/README.md` and a `fork/README.md`. Phase 6 removes the temporary `.skilled` and `.opencode` links, then commits `muesli-app/`, `fork/`, `scripts/fork.sh`, the docs and this packet to the public repo. Phase 7 retires `~/Developer/muesli`, `~/Developer/muesli-build` and `~/Developer/LocalVQE`; the upstream app backup in `~/Developer/backups/` stays until the fork has run for a while.
A scope amendment on 2026-12-04 added one more step on the operator's asks. The fork layer moved into `muesli-app/fork/`, upstream's `CLAUDE.md` and `skills/` left the tree through a `remove` list in the pin, and the two upstream skills were folded into this skill's CLI reference and the fork README. Tasks T034 to T039 hold it.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The static gate is `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh`, which both exit 0. The rehearsal gate sets the pin to `v0.8.5` in a throwaway copy, then runs `repin v0.8.6`: the patch must apply, the rebuilt `muesli-app/` must match the fork byte for byte, the refreshed patch must keep the same hunks, and the pin must get `v0.8.6`'s real commit. The conflict gate is `repin v0.8.4`, which must name `MuesliController.swift`, leave the repo tree hash unchanged and exit 1. The refusal gate is an edit inside `muesli-app/`, which must exit 2. The build gate is `fork.sh build` from the real repo, which must stage an app that passes the signature, bundle ID, `SUFeedURL`, LocalVQE runtime and fork settings checks.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | `AppConfigTests` after a repin, skipped by `--no-test` | `scripts/fork.sh repin` |
| Integration | Patch apply, patch refresh, tree replacement and pin update in a throwaway copy, plus a byte comparison against the packet 006 fork | `bash scripts/fork.sh repin`, `git` |
| Manual | One real forward repin when upstream ships a release, then quit Muesli, `fork.sh build`, `fork.sh install` and a `status` read-back | `scripts/fork.sh`, Muesli |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Upstream release tags | External | Green | `repin latest` cannot resolve a target, and no forward repin can run |
| `git` with `git archive` and `git apply --3way` | External | Green | No tree extraction and no patch apply |
| Upstream Muesli build toolchain for tag `v0.8.6` | External | Green | `build` cannot produce a staged app |
| Mac "Apple Development" signing identity, or `MUESLI_SIGN_IDENTITY` | External | Green | No signed app, so no installable build |
| `shellcheck` | External | Green | The static check is skipped |
| the operator's workspace choice and push go-ahead | Internal | Yellow | The commit waits, and the clone cannot be retired |
| the operator closing Muesli for an install | Internal | Yellow | `install` refuses while Muesli runs |
| Upstream issue #801 | External | Yellow | If upstream ships the auto-record setting, the patch is dropped and the signed upstream app returns |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a repin swaps in a tree that fails `AppConfigTests` or does not build, a refreshed patch loses hunks, or an install leaves Muesli unusable.
- **Procedure**: `git revert` the commit in the public repo. The installed app is unaffected by the repo layout, because the repo only feeds `build` and the app in `/Applications` stays as it is. A bad install comes back from `~/Library/Application Support/muesli-fork/backups/Muesli-<stamp>.app` and `config-backup-<stamp>.json`, using the one-line undo that `install` prints. A rehearsal changes nothing in the repo, so a failed repin needs no revert.
<!-- /ANCHOR:rollback -->

---



---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```text
1 Analysis ──► 2 Tree, pin, patch and fork.sh ──► 3 Rehearsals ──► 4 Real build ──► 5 Docs ──► 6 Commit ──► 7 Retire the clone
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| 1 Analysis of Skilled and Product Owner repin systems | Nothing; two read-only DeepSeek dispatches | Phase 2 |
| 2 Tree, pin, patch and `fork.sh` | Phase 1 findings; upstream `v0.8.6` at commit `ecc2af26` | Phase 3 |
| 3 Repin rehearsals | Phase 2 files; a throwaway copy of the repo | Phase 4 |
| 4 Real build from the repo | Phase 3 rehearsals; the signing identity | Phase 6 |
| 5 Docs | Phase 2 layout and Phase 3 results | Phase 6 |
| 6 Commit to the public repo | Phases 2 to 5; the operator's workspace choice and push go-ahead; removal of the temporary `.skilled` and `.opencode` links | Phase 7 |
| 7 Retire `~/Developer/muesli` | Phase 6 commit; the operator's yes | Packet close |
<!-- /ANCHOR:phase-deps -->

---
