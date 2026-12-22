---
title: "Tasks: Move the Skilled Transcriber fork source into this repo with a one-command repin to the latest upstream release"
description: "Task breakdown for moving the Skilled Transcriber source into the public repo at the pinned tag, keeping the fork change as one three-way patch, and repinning with one script. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
status: "In Progress"
created: "2026-12-04"
level: 2
branch: "main (Skilled Transcriber system repo)"
trigger_phrases:
  - "fork in repo and repin tasks"
  - "move the Skilled Transcriber fork source into this repo"
  - "scripts/fork.sh repin latest"
  - "fork patch three-way apply"
  - "retire the separate Skilled Transcriber clone"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Move the Skilled Transcriber fork source into this repo with a one-command repin to the latest upstream release

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

Two shell variables hold the long paths.

- `REPO` is `AI Systems/Skilled Transcriber Meeting Transcriptions`, the public repo that now holds the source, the pin, the patches and the repin script.
- `PACKET` is `$REPO/specs/system/007-fork-in-repo-and-repin`, this packet.

Commands run from the workspace root, where `REPO` and `PACKET` resolve. Cache paths under `~/Library/Caches/transcriber-fork/` stay outside the repo.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm the system folder is the public Skilled Transcriber repo and record its size before the move (`$REPO`). Verify: `git -C "$REPO" ls-files | wc -l` printed 73 and the folder held about 150 KB. The parent repo ignores this folder at `.gitignore` line 117, so the global hooks in `~/.config/git/hooks` own the gates.
- [x] T002 Read the three existing repin designs and record why none fits as-is (the overlay engine, the vendor sync and the manual runbook). Verify: the recorded analysis names the overlay engine's vendor root fixed in code, the vendor sync's ban on local edits and the runbook's YAML patch layers. Two read-only dispatches produced it, and it was not re-verified line by line.
- [x] T003 Record the upstream tree before it enters the repo: 1,021 files, about 34 MB without history, MIT for Pranav Hari, an Apache-2.0 NOTICE for vendored FluidAudio, no `.gitattributes`, no symlink (`$REPO/transcriber-app/`). Verify: both license files exist in `$REPO/transcriber-app/` and `find "$REPO/transcriber-app" -type l | wc -l` prints 0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Take the upstream tree at tag `v0.8.6` into `$REPO/transcriber-app/` with `git archive`, so no upstream history enters the repo. Verify: `find "$REPO/transcriber-app" -type f | wc -l` printed 1,021.
- [x] T005 Compare `$REPO/transcriber-app/` against the packet 006 clone before going further. Verify: all 1,021 files were identical and no file differed.
- [x] T006 Write the pin with its `repository`, `tag`, `commit` and `pinned_on` fields (`$REPO/fork/UPSTREAM.json`). Verify: `python3 -m json.tool "$REPO/fork/UPSTREAM.json"` exits 0 and prints `v0.8.6` and `ecc2af265409168ea52c1eb10cc46403cd7212f6`.
- [x] T007 Write the packet 006 change as one patch with `git diff --full-index`, so a three-way apply merges around upstream changes (`$REPO/fork/patches/0001-auto-record-detected-meetings.patch`). Verify: the patch names `Models.swift`, `TranscriberController.swift` and `ModelsTests.swift` and carries full index lines.
- [x] T008 Record the fork settings (`$REPO/fork/settings.json`). Verify: `python3 -m json.tool "$REPO/fork/settings.json"` exits 0 and prints `auto_record_detected_meeting_platforms` set to `["slack"]`.
- [x] T009 Add `status`: the pin, the newest upstream release tag, the installed app version, the build kind and the team (`$REPO/scripts/fork.sh`). Verify: `bash "$REPO/scripts/fork.sh" status` exited 0 with pin `v0.8.6`, upstream `v0.8.6` up to date, installed `0.8.6` fork build and team `PYJLSWYJ2N`.
- [x] T010 Add `repin [latest|<tag>] [--no-test]` with a rehearsal in `~/Library/Caches/transcriber-fork/repin-<tag>/`: a shallow clone of the target tag, a fetch of the old tag for the three-way merge, `git apply --3way` plus a commit for each patch, a refresh of each patch, and only then the `transcriber-app/` swap, the patch copy, the pin write and `AppConfigTests` unless `--no-test` (`$REPO/scripts/fork.sh`). Verify: `rg -n 'git apply --3way' "$REPO/scripts/fork.sh"` prints the apply loop and both rehearsals ran through it.
- [x] T011 Resolve `latest` to the newest `vX.Y.Z` release tag and let a named tag pass through, so the upkeep command needs no version (`$REPO/scripts/fork.sh`). Verify: the `status` run resolved `v0.8.6` as the newest release.
- [x] T012 Refuse before any change, with exit 2, when `transcriber-app/` or `fork/UPSTREAM.json` has uncommitted changes, and allow a dirty patch because a conflict is resolved by saving a new patch and rerunning (`$REPO/scripts/fork.sh`). Verify: an edit inside `transcriber-app/` was refused with exit 2.
- [x] T013 On a conflict, name the files, print the exact commands to save a resolved patch, change nothing in the repo and exit 1 (`$REPO/scripts/fork.sh`). Verify: `repin v0.8.4` named `TranscriberController.swift`, left the repo tree hash unchanged and exited 1.
- [x] T014 Add `build`: copy the tree to `~/Library/Caches/transcriber-fork/src` because upstream scripts write into their own tree and `transcriber-app/` sits in a cloud-synced folder, build the LocalVQE runtime there when missing, sign with the first "Apple Development" identity or `TRANSCRIBER_SIGN_IDENTITY`, stage to `~/Library/Caches/transcriber-fork/stage/`, then check the deep signature, bundle ID `com.skilled.transcriber`, an empty `SUFeedURL`, the LocalVQE runtime and the fork settings (`$REPO/scripts/fork.sh`). Verify: `bash -n` and `shellcheck` exited 0 and no personal identity is hardcoded.
- [x] T015 Add `install`: refuse while Skilled Transcriber runs, verify the staged app, back up the app to `~/Library/Application Support/transcriber-fork/backups/Skilled Transcriber-<stamp>.app` and the config to `config-backup-<stamp>.json`, replace `/Applications/Skilled Transcriber.app`, add missing fork settings, relaunch and print the one-line undo (`$REPO/scripts/fork.sh`). Verify: `rg -n 'backups/Skilled Transcriber-|config-backup' "$REPO/scripts/fork.sh"` prints both backup lines.
- [x] T016 Keep the exit code contract: 0 done or already pinned, 1 a step failed, 2 refused before any change (`$REPO/scripts/fork.sh`). Verify: `rg -n 'exit [012]' "$REPO/scripts/fork.sh"` prints each path.
- [x] T032 Replace the fork setting check that read `strings` through `grep -q` under `set -o pipefail` with `grep -qaF -- key binary` (`$REPO/scripts/fork.sh`). Verify: the old check returned 141 with pipefail and 0 without it while the string count in the binary was 1, and the rerun of `build` exited 0 with all five checks ok. `grep -q` exits at its first match, `strings` dies of SIGPIPE and the pipeline returns 141. The same pass closed two other silent failures: `status` with no network, and a failed copy during `install`.
- [x] T033 Print the files that staging would drop because upstream tracks them while its own `.gitignore` lists them, with a `git add -f` hint, and record that case in the fork README upkeep (`$REPO/scripts/fork.sh`, `$REPO/fork/README.md`). Verify: staging found 1,019 of 1,021 upstream files, `CLAUDE.md` and `scripts/dev-test.sh` were force-added, a NUL-safe set comparison then matched upstream's list exactly, and the throwaway repo run named exactly those two.
- [x] T034 Scope amendment: move the fork layer to `transcriber-app/fork/` and let `repin` carry it into the new tree, swap the whole tree at once and stop when upstream ships its own `fork/` (`$REPO/scripts/fork.sh`, `$REPO/transcriber-app/fork/`). Verify: in a copy of the restructured repo, pin `v0.8.5` then `repin v0.8.6 --no-test` exited 0, `diff -rq` against the real `transcriber-app/` exited 0 and the refreshed patch matched with `cmp` exit 0.
- [x] T035 Scope amendment: add a `remove` list to the pin, checked for absolute paths, `..` and `fork/`, and drop `transcriber-app/CLAUDE.md` and `transcriber-app/skills/` (`$REPO/transcriber-app/fork/UPSTREAM.json`). Verify: `bash "$REPO/scripts/fork.sh" status` printed `1 patch(es), 2 removed path(s)` with exit 0, the rehearsed tree held neither path and the force-add hint named only `transcriber-app/scripts/dev-test.sh`.
- [x] T036 Scope amendment: fold upstream's two skills into this skill. A DeepSeek pass marked each item ALREADY, ADD or REJECT, and each ADD was checked against the pinned source before it was written (`$REPO/references/cli-capabilities.md`, `$REPO/transcriber-app/fork/README.md`). Verify: exit codes 3, 4, 5 and 6 at `TranscriberCLI.swift:93-100`, the flag and variable order at `TranscriberCLI.swift:13-36`, `calendarEventID`, `micAudioPath` and `systemAudioPath` in the meeting detail payload, `source = audio_import` at `TranscribeCommand.swift:393`, the summary warning at `TranscribeCommand.swift:355-358` and the dev lanes at `transcriber-app/scripts/dev-test.sh`. Rejected: Vidshot captures, cloud entitlements and the PATH and Homebrew lookups, which this setup keeps off or does not use.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T017 Run the shell syntax check. Verify: `bash -n "$REPO/scripts/fork.sh"` exited 0.
- [x] T018 Run the shell linter. Verify: `shellcheck "$REPO/scripts/fork.sh"` exited 0.
- [x] T019 Parse the fork JSON. Verify: `python3 -m json.tool` exited 0 on `$REPO/fork/UPSTREAM.json` and `$REPO/fork/settings.json`.
- [x] T020 Rehearse the success path in a throwaway copy: set the pin to `v0.8.5`, then `repin v0.8.6 --no-test`. Verify: the patch applied cleanly, the rebuilt `transcriber-app/` matched the packet 006 fork byte for byte, the refreshed patch kept the same hunks and the pin held `v0.8.6`'s real commit.
- [x] T021 Rehearse the conflict path: `repin v0.8.4 --no-test`. Verify: `TranscriberController.swift` conflicted, the file was named, the repo tree hash stayed unchanged and the run exited 1.
- [x] T022 Follow the printed resolve commands, save the resolved patch and rerun. Verify: the pin moved to `v0.8.4` at commit `1404efa8591f`.
- [x] T023 Rehearse the dirty tree. Verify: an edit inside `transcriber-app/` was refused with exit 2.
- [x] T024 Run the build from the real repo (`$REPO/scripts/fork.sh`). Verify: the rerun of `bash "$REPO/scripts/fork.sh" build` exited 0 and printed ok for the deep signature, `com.skilled.transcriber`, the empty update feed, the LocalVQE runtime and the fork settings. The first run packaged and signed, then failed the fork setting check until the pipefail fault was fixed. The staged app sits in `~/Library/Caches/transcriber-fork/stage/`.
- [x] T025 Exercise `install` after quitting Skilled Transcriber (`$REPO/scripts/fork.sh`). Verify: install exits 0, `/Applications/Skilled Transcriber.app` reports `0.8.6` with team `PYJLSWYJ2N`, the config holds `auto_record_detected_meeting_platforms`, and the undo line names the backup. Not exercised in this packet: it needs Skilled Transcriber closed and the installed app is already this build, so it runs on the next repin. Done 2026-12-04 16:05: exit 0; backups `transcriber-fork/backups/Skilled Transcriber-2026-12-04-1605.app` and `config-backup-2026-12-04-1605.json`; installed binary byte-identical to the staged build; setting read back `["slack"]`; status unchanged (154 meetings, 3 unfiled, quick_check ok).
- [ ] T026 Run the first real forward repin when upstream ships its next release. Verify: `bash "$REPO/scripts/fork.sh" repin latest`, then `build`, then quit Skilled Transcriber and `install`, then commit, and `status` shows the new pin. `v0.8.6` is the newest release today, so no real forward repin has run.
- [x] T027 Update the Skilled Transcriber docs: the Build row in `$REPO/references/system-map.md` points at `transcriber-app/` and `scripts/fork.sh`, a history timeline line is added, `$REPO/scripts/README.md` lists `fork.sh`, and `$REPO/fork/README.md` explains the layout, the conflict flow and the upkeep steps. Verify: `rg -n 'repin|conflict' "$REPO/fork/README.md"` prints the flow, and `validate_document.py` reported 0 issues on the fork README, on the two reference files and on `scripts/README.md`, which it read as a readme.
- [x] T028 Remove the temporary `.skilled` and `.opencode` links from the system folder, which are not gitignored (`$REPO`). Verify: `git -C "$REPO" status --porcelain | rg '\.skilled|\.opencode'` prints nothing. UNKNOWN: the commit record names `transcriber-app/`, `fork/`, `scripts/fork.sh` and four docs, and never says whether the two links were removed. Done: removed before staging (`ls -a` count 0); `git ls-tree -r cf4590c` holds no `.skilled` or `.opencode` entry.
- [x] T029 Commit on the operator's workspace choice, a worktree or the current branch, and with his push go-ahead: `transcriber-app/`, `fork/`, `scripts/fork.sh`, the docs and this packet (`$REPO`). Verify: the operator chose the current branch `main`, two commits and a push to `main`, so `git -C "$REPO" log -1 --format=%h` prints `cf4590c` for the fork work after `652f23c` for the earlier packet 005 work, `git -C "$REPO" ls-files | wc -l` grew past 73, and the push printed `ae1c78f..cf4590c` to `origin/main` with exit 0. Read back: the remote head equals local `cf4590c`, `fork/UPSTREAM.json` on GitHub holds tag `v0.8.6`, and the GitHub tree lists 1,021 files under `transcriber-app/`. The fork commit carries a `Spec:` trailer naming this packet.
- [x] T030 Settle the comment-hygiene scan over the vendored tree (`$REPO`). Verify: the run reported clean over all 769 upstream code files and no vendored-tree exemption was needed. The 1,021 upstream files were never written for this repo's comment rules.
- [x] T031 Retire `~/Developer/Skilled Transcriber` after the commit, on the operator's yes, because its only unique content is the patch now under `$REPO/fork/patches/`, and retire `~/Developer/transcriber-build` and `~/Developer/LocalVQE` with it, keeping the upstream app backup in `~/Developer/backups/` until the fork has run for a while. Verify: `ls ~/Developer` lists none of the three and `ls ~/Developer/backups` lists `Skilled Transcriber-0.8.6-upstream-2026-12-04.app`. The checks before the delete found no commit past the tag, no stash, no untracked file and a working diff byte identical to the committed patch. The build cache `~/Library/Caches/transcriber-spm/fork`, about 12.5 GB, went with them.
- [x] T037 Scope amendment: recheck the repin guards on the new layout (`$REPO/scripts/fork.sh`). Verify: a dirty pin and a dirty tree file each exited 2, and a dirty patch left the guard's path list empty.
- [x] T038 Scope amendment: update the docs for the new layout (`$REPO/transcriber-app/fork/README.md`, `$REPO/scripts/README.md`, `$REPO/references/system-map.md`, `$REPO/references/history-and-open-items.md`, `$REPO/references/cli-capabilities.md`, `$REPO/AGENTS.md`). Verify: `validate_document.py` reported 0 issues on the five docs it checks, the HVR scan found 0 hard blockers on the fork README, and `quality-gate.cjs` reported `NO_BLOCKER_FOUND` on `scripts/fork.sh`.
- [x] T039 Scope amendment: commit and push this round to `origin/main` on the operator's go-ahead (`$REPO`). Verify: the push exits 0 and the remote head equals the local one. Done: the operator chose commit and push, and approved replacing the `AGENTS.md` §1 privacy paragraph in the same commit, with the settled decision and the privacy catalog entry. Commit `6cdfb18` carries the `Spec:` trailer. The push printed `cf4590c..6cdfb18 main -> main`, `git ls-remote` returned `6cdfb18` for `main`, and GitHub shows the pin with its `remove` list and no `fork/`, `transcriber-app/CLAUDE.md` or `transcriber-app/skills/`.
- [x] T040 Scope amendment: drop upstream's README link to the removed `skills/transcriber-agent/SKILL.md` through a second patch, because the tree is never edited by hand (`$REPO/transcriber-app/fork/patches/0002-drop-link-to-removed-agent-skill.patch`, `$REPO/transcriber-app/fork/README.md`). Verify: the patch reverses cleanly onto upstream's `README.md`, and a repin rehearsal from `v0.8.5` applied both patches, exited 0 and rebuilt a tree that `diff -rq` matched to the real one, with both patches unchanged. `fork.sh status` prints `2 patch(es), 2 removed path(s)`. Pushed on the operator's go-ahead as `6cdfb18..3b8dba5`, and `git ls-remote` returned `3b8dba5`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining: no task line carries `[B]`.
- [ ] Manual verification passed: `install` waits for Skilled Transcriber to close, the first real forward repin waits for a newer upstream release, and the live Slack huddle test belongs to packet 006.
- [x] `git -C "$REPO" log -1 --format=%h` prints `cf4590c`, and `bash "$REPO/scripts/fork.sh" status` printed pin `v0.8.6`, upstream up to date, the installed fork build and the staged app.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A task marked `[B]` names its blocker and the condition that clears it in the task line. A blocked task that needs the operator's answer stays open until he answers, so no completion claim leaves one open.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] The pin names tag `v0.8.6` and commit `ecc2af265409168ea52c1eb10cc46403cd7212f6`. Verify: `python3 -m json.tool "$REPO/fork/UPSTREAM.json"` exits 0 and prints both.
- [x] CHK-002 [P0] `transcriber-app/` matches the packet 006 fork byte for byte. Verify: the 1,021 file compare showed no difference.
- [x] CHK-003 [P1] The upstream license terms travel with the bytes: MIT for Pranav Hari plus the Apache-2.0 NOTICE for vendored FluidAudio. Verify: both files are present in `$REPO/transcriber-app/`.
- [x] CHK-004 [P1] The tree ships no `.gitattributes` and no symlink, so the repo needs no attribute or link handling. Verify: `find "$REPO/transcriber-app" -type l | wc -l` prints 0.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `bash -n "$REPO/scripts/fork.sh"` exits 0.
- [x] CHK-011 [P0] `shellcheck "$REPO/scripts/fork.sh"` exits 0.
- [x] CHK-012 [P1] The script discovers a signing identity at run time instead of naming one, because the repo is public. Verify: `rg -n 'Apple Development|TRANSCRIBER_SIGN_IDENTITY' "$REPO/scripts/fork.sh"` prints the discovery and the override only.
- [x] CHK-013 [P1] Script comments carry the why, with no task, check, requirement or spec path. Verify: `rg -n 'REQ-|CHK-|T0[0-9][0-9]|specs/' "$REPO/scripts/fork.sh"` prints nothing.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] `status` on the real repo exits 0 with pin `v0.8.6`, upstream `v0.8.6` up to date, installed `0.8.6` fork build and team `PYJLSWYJ2N`.
- [x] CHK-021 [P0] The `v0.8.6` rehearsal rebuilds `transcriber-app/` byte identical to the fork, keeps the same hunks and writes the real commit.
- [x] CHK-022 [P0] The `v0.8.4` rehearsal names `TranscriberController.swift`, leaves the tree hash unchanged and exits 1.
- [x] CHK-023 [P0] The build from the real repo completes and the staged app passes all five checks. Verify: the rerun exited 0 and printed ok for the signature, `com.skilled.transcriber`, the update feed, the LocalVQE runtime and the fork settings, and the staged app sits in `~/Library/Caches/transcriber-fork/stage/`.
- [x] CHK-024 [P1] The resolve flow moves the pin to `v0.8.4` at commit `1404efa8591f`.
- [x] CHK-025 [P1] A dirty `transcriber-app/` is refused with exit 2 before any change.
- [x] CHK-026 [P1] `install` is exercised after Skilled Transcriber quits and backs up the app and the config before the swap. Done 2026-12-04 16:05: exit 0; backups `transcriber-fork/backups/Skilled Transcriber-2026-12-04-1605.app` and `config-backup-2026-12-04-1605.json`; installed binary byte-identical to the staged build; setting read back `["slack"]`; status unchanged (154 meetings, 3 unfiled, quick_check ok).
- [ ] CHK-027 [P1] The first real forward repin runs on the next upstream release, then build, then install, then commit.
- [x] CHK-028 [P2] `latest` skips preprod and alpha tags. Verify: a throwaway run with those tags present picks the newest `vX.Y.Z` release. Done on the live upstream: `status` resolved `latest` to `v0.8.6` while upstream also holds `v0.8.6-preprod.1` to `.3`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [x] CHK-FIX-001 [P0] No reported finding drove this packet. Two classes apply: `cross-consumer`, for the pin that `status`, `repin` and the docs read, and `matrix/evidence`, for the four rehearsals.
- [x] CHK-FIX-002 [P0] No same-class producer exists. `transcriber-app/` is upstream bytes and every local change is one patch under `fork/patches/`. Verify: `rg -n 'auto_record_detected_meeting_platforms' "$REPO/transcriber-app"` prints the patched code only.
- [x] CHK-FIX-003 [P0] Consumer inventory covers `status`, `repin`, `build` and `install` in `scripts/fork.sh` and the packet docs. `install` is the only consumer not yet exercised. `fork/README.md` and the Skilled Transcriber docs are the two consumers still to write.
- [x] CHK-FIX-004 [P0] N/A, no security, path, parser or redaction code changed. The patch touches one config model, one controller and one test file.
- [x] CHK-FIX-005 [P1] Matrix axes are the pin tag and the outcome. Four rows: `v0.8.5` to `v0.8.6` success, `v0.8.6` to `v0.8.4` conflict, that conflict resolved, and a dirty tree refused.
- [x] CHK-FIX-006 [P1] The only process-wide input is `TRANSCRIBER_SIGN_IDENTITY`, and its unset path is the identity discovery. Verify: `rg -n 'TRANSCRIBER_SIGN_IDENTITY' "$REPO/scripts/fork.sh"` prints the override.
- [x] CHK-FIX-007 [P1] The evidence is pinned to tags and commits: `v0.8.6` at `ecc2af265409168ea52c1eb10cc46403cd7212f6` and `v0.8.4` at `1404efa8591f`, not to a moving branch range.
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The repo is public, so no secret and no personal signing identity sits in the script, the pin or the settings. Verify: `rg -n 'PRIVATE KEY|client_secret|api[_-]?key' "$REPO/scripts/fork.sh" "$REPO/fork"` prints nothing.
- [x] CHK-031 [P0] `repin` accepts only `latest` or a tag, and refuses on a dirty `transcriber-app/` or `fork/UPSTREAM.json`. Verify: the dirty-tree rehearsal exited 2.
- [x] CHK-032 [P1] `install` backs up the app and the config before it replaces `/Applications/Skilled Transcriber.app`, and prints the one-line undo. Verify: `rg -n 'backups/Skilled Transcriber-|config-backup|undo' "$REPO/scripts/fork.sh"` prints all three.
- [x] CHK-033 [P1] The build keeps `SUFeedURL` empty, so an upstream release cannot replace the fork build. Verify: the build checks an empty `SUFeedURL`.
- [x] CHK-034 [P1] `install` adds a fork setting only when the config does not set it, so an existing value survives. Verify: `rg -n 'auto_record_detected_meeting_platforms' "$REPO/scripts/fork.sh"` prints the add-missing step.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] The packet docs agree on the layout `transcriber-app/`, `fork/` and `scripts/fork.sh`. Verify: `rg -n 'transcriber-app/' "$PACKET/spec.md" "$PACKET/plan.md" "$PACKET/tasks.md"` prints a line in each. Done: the rg prints lines in spec.md, plan.md and tasks.md.
- [x] CHK-041 [P1] `$REPO/fork/README.md` explains the layout, the conflict flow and the upkeep steps. Verify: `rg -n 'repin|conflict' "$REPO/fork/README.md"` prints both, `validate_document.py` reported 0 issues, the voice scan scored it 100/100 with no hard blocker, and the upkeep section names the force-add case.
- [x] CHK-042 [P2] `$REPO/scripts/README.md` lists `fork.sh` and `$REPO/references/system-map.md` names the new build path. Verify: `validate_document.py` reported 0 issues on both files, and the checker treated `scripts/README.md` as a readme and `references/system-map.md` as a reference.
- [x] CHK-043 [P1] Scope amendment: every tracked doc names `transcriber-app/fork/`, and none names the old top-level `fork/`. Verify: `rg -n 'fork/' "$REPO" --glob '*.md' --glob '!specs/**' --glob '!transcriber-app/[!f]*'` prints only `transcriber-app/fork/` paths, cache paths, paths relative to the fork README and the earlier dated history line, which records the layout of that day and is followed by a line for the move.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Upstream bytes sit under `transcriber-app/` and local content under `fork/` and `scripts/`, with no fork file outside them. Verify: the 1,021 file compare showed no difference and the patch is the only local change.
- [x] CHK-051 [P1] Rehearsals run in a throwaway copy with the cache under `~/Library/Caches/transcriber-fork/`, never inside the repo. Verify: `git -C "$REPO" status --short` lists no `repin-` folder.
- [x] CHK-052 [P1] The temporary `.skilled` and `.opencode` links are gone before the commit. Verify: `git -C "$REPO" status --porcelain | rg '\.skilled|\.opencode'` prints nothing. UNKNOWN: the commit record names `transcriber-app/`, `fork/`, `scripts/fork.sh` and four docs, and never says whether the two links were removed. Done: count 0 before staging; no such entry in `cf4590c`.
- [x] CHK-053 [P1] Scope amendment: no top-level `fork/` folder remains, and `transcriber-app/` holds no `CLAUDE.md` and no `skills/`. Verify: `ls "$REPO"` lists no `fork`, and `git -C "$REPO" ls-files transcriber-app | wc -l` prints 1018, which is 1,014 upstream files plus the four fork files.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 14 | 14/14 |
| P1 Items | 21 | 20/21 |
| P2 Items | 2 | 2/2 |

**Verification Date**: 2026-12-04
<!-- /ANCHOR:summary -->

---
