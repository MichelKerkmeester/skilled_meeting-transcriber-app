---
title: "Acceptance Criteria: Move the Skilled Transcriber fork source into this repo with a one-command repin to the latest upstream release"
description: "The criteria the fork source move and the one command repin must satisfy before the packet may close: the tree, the repin paths, the build, the pin status, the public repo, the docs and the retired clone."
trigger_phrases:
  - "fork in repo and repin acceptance criteria"
  - "Skilled Transcriber fork repin criteria"
  - "vendored Skilled Transcriber source closeout"
  - "retire the separate Skilled Transcriber clone"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/007-fork-in-repo-and-repin"
    last_updated_at: "2026-12-04T00:00:00Z"
    last_updated_by: "markdown"
    recent_action: "AC-011 and AC-012 met, scope amendment pushed"
    next_safe_action: "Repin when upstream ships a newer release"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-007-fork-in-repo-and-repin"
      parent_session_id: null
    completion_pct: 80
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Move the Skilled Transcriber fork source into this repo with a one-command repin to the latest upstream release

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** 007-fork-in-repo-and-repin
**Level:** 2
**Status:** In Progress
**Created:** 2026-12-04
**Branch:** `main (Skilled Transcriber system repo)`
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

`AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001, REQ-002 | Given the committed fork source, When `transcriber-app/` is compared with upstream tag `v0.8.6` plus every patch in `fork/patches/` applied, Then every file matches and the tree holds 1,021 files. | Recursive diff of `transcriber-app/` against upstream `v0.8.6` with `fork/patches/` applied. The comparison with the packet 006 fork clone found all 1,021 files identical. Staging from upstream matched 1,019 files at first, because upstream tracks `CLAUDE.md` and `scripts/dev-test.sh` while its own `.gitignore` lists them. Both were force-added, and a NUL-safe set comparison then matched upstream's file list exactly. GitHub shows 1,021 files under `transcriber-app/` on the pushed head. | Met | - |
| AC-002 | REQ-003 | Given `transcriber-app/` pinned at an older tag, When `bash scripts/fork.sh repin v0.8.6` runs, Then each patch applies cleanly, the refreshed patch keeps its hunks, `transcriber-app/` matches the fork byte for byte, the pin records `v0.8.6` and its commit, and the command exits 0. | Rehearsal in a throwaway copy of the repo, scratch cache, `--no-test`. Pin set to `v0.8.5`, then `repin v0.8.6`: clean apply, byte for byte match, same hunks, real `v0.8.6` commit. A real forward repin has not run, because upstream `v0.8.6` is the newest release. The rehearsal is what this row owns. | Met | - |
| AC-003 | REQ-004 | Given a target tag whose upstream change touches a patched file, When `bash scripts/fork.sh repin v0.8.4` runs, Then the conflicting file is named, the repo tree hash is unchanged, and the command exits 1. | Rehearsal: `TranscriberController.swift` conflicted and was named, the repo tree hash was unchanged, exit 1. Following the printed resolve commands and rerunning moved the pin to `v0.8.4` (commit `1404efa8591f`). | Met | - |
| AC-004 | REQ-004 | Given an uncommitted edit inside `transcriber-app/` or `fork/UPSTREAM.json`, When a repin runs, Then the command exits 2 before any change. | Rehearsal: an edit inside `transcriber-app/` was refused with exit 2. A dirty patch file stays allowed, because a resolve saves a new patch. | Met | - |
| AC-005 | REQ-006 | Given a checkout of this repo, When `bash scripts/fork.sh build` runs, Then the app stages to `~/Library/Caches/transcriber-fork/stage/` and verify passes: deep signature, bundle ID `com.skilled.transcriber`, empty `SUFeedURL`, complete LocalVQE runtime, fork settings known to the binary. | `bash scripts/fork.sh build` run from the real repo. The first run packaged and signed the app, then `verify_app` failed with "binary does not know setting auto_record_detected_meeting_platforms". Root cause: `grep -q` under `set -o pipefail` stopped `strings` with SIGPIPE and the pipeline returned 141, while the binary held one copy of the string. The check now uses `grep -qaF -- key binary` with no pipeline. The full rerun exited 0 and printed `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings`. | Met | - |
| AC-006 | REQ-005 | Given a pinned repo, When `bash scripts/fork.sh status` runs, Then it prints the pin, the newest upstream release tag, the installed app version, the build kind and the team, and exits 0. | Run on the real repo: pin `v0.8.6`, upstream `v0.8.6` up to date, installed `0.8.6` fork build, team `PYJLSWYJ2N`, exit 0. A rerun after the clone cleanup printed the pin, upstream up to date, the installed fork build and a staged app present. | Met | - |
| AC-007 | REQ-008 | Given the public repo at `github.com/MichelKerkmeester/meeting-transcription-agent-cli-skill`, When `scripts/fork.sh` is read, Then signing takes the first "Apple Development" identity or `TRANSCRIBER_SIGN_IDENTITY`, and no personal identity or account name is hardcoded. | Grep the committed tree for a literal signing identity and for the team id, then read the sign step in `scripts/fork.sh` for the identity lookup and the override. Result: `git grep` for the certificate ID, the team ID, the account email and its user name over the whole of commit `cf4590c` found nothing; `fork.sh` reads the identity from `security find-identity` or `TRANSCRIBER_SIGN_IDENTITY`. | Met | - |
| AC-008 | REQ-009 | Given the Skilled Transcriber docs, When they are read, Then `references/system-map.md` points its Build row at `transcriber-app/` and `scripts/fork.sh`, a history timeline line exists, `scripts/README.md` lists `fork.sh`, and `fork/README.md` explains the layout and the conflict flow. | Commit `cf4590c` carries the fork lines in four docs. `validate_document.py` reports 0 issues on `fork/README.md`, `scripts/README.md`, `references/system-map.md` and `references/history-and-open-items.md`, and the HVR scan scores `fork/README.md` 100/100 after six Oxford commas and one soft word were fixed. | Met | - |
| AC-009 | REQ-009 | Given `transcriber-app/`, `fork/`, `scripts/fork.sh`, and the docs (packet 007 stays local: `specs/personal/*` is gitignored), When the operator picks the workspace and gives the push go-ahead, Then the commit lands on the public repo, the temporary `.skilled` and `.opencode` links are gone, and any upstream comment-hygiene exemption is recorded. | Commit `cf4590c` landed on `origin/main` and the push of `ae1c78f..cf4590c` exited 0. Read back: the remote head equals local `cf4590c`, `fork/UPSTREAM.json` on GitHub holds tag `v0.8.6`, and the GitHub tree holds 1,021 files under `transcriber-app/`. The comment-hygiene scan ran clean over all 769 upstream code files, so no exemption was needed. | Met | - |
| AC-010 | REQ-009 | Given the patch now lives in `fork/patches/`, When the operator agrees, Then `~/Developer/Skilled Transcriber`, `~/Developer/transcriber-build` and `~/Developer/LocalVQE` are removed, and the upstream app backup in `~/Developer/backups/` stays until the fork has run for a while. | `~/Developer/Skilled Transcriber`, `~/Developer/transcriber-build`, `~/Developer/LocalVQE` and the SPM cache in `~/Library/Caches/transcriber-spm/fork` were retired after checks: no commits past the tag, no stash, no untracked files, and the working diff byte-identical to the committed patch. `~/Developer/backups/Skilled Transcriber-0.8.6-upstream-2026-12-04.app` was kept. | Met | - |
| AC-011 | REQ-010 | Given the fork layer in `transcriber-app/fork/` with a `remove` list of `CLAUDE.md` and `skills`, When `repin v0.8.6 --no-test` runs from a pin at `v0.8.5`, Then the new tree carries `fork/`, holds neither removed path and matches the committed tree, and the dirty-tree guards still refuse with exit 2. | Run on 2026-12-04 in a copy of the restructured repo: exit 0, `diff -rq` against the real `transcriber-app/` exit 0, patch `cmp` exit 0, neither removed path present, and the force-add hint named only `transcriber-app/scripts/dev-test.sh`. A dirty pin and a dirty tree file each exited 2. `fork.sh status` on the real repo printed `1 patch(es), 2 removed path(s)`, exit 0. | Met | - |
| AC-012 | REQ-009, REQ-010 | Given the scope amendment's changes, When the operator gives the push go-ahead, Then one commit with a `Spec:` trailer lands on `origin/main` and the remote head equals the local one. | Commit `6cdfb18` with the `Spec:` trailer, pushed as `cf4590c..6cdfb18`. `git ls-remote` returned `6cdfb18` for `main`. GitHub shows `transcriber-app/fork/UPSTREAM.json` with the `remove` list and no `fork/`, `transcriber-app/CLAUDE.md` or `transcriber-app/skills/`. | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Pending` | Work remains. Moves to `Met` once the Verification cell names an observed result. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write a short reason when the row is
`Pending`, naming the evidence that is still missing. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

Every criterion is met. The packet stays open on one task outside the table: no real forward repin has run, because upstream `v0.8.6` is the newest release. The upkeep path for the next upstream release is `repin latest`, then `build`, then quit Skilled Transcriber and `install`, then commit.
<!-- /ANCHOR:closure -->
