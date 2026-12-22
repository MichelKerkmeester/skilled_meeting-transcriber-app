---
title: "Feature Specification: Phase 80: public-history-privacy-scan"
description: "A read-only scan of the whole git history of this already public repository, all branches and tags, for secrets, email addresses, person names and meeting titles. The blocklist is built at run time from transcriber-cli into temporary files outside the repository and never written to a tracked file. Findings are triaged as private or harmless. Closed on 2026-12-18 after the repository restart gave the public repo fresh history, with the fresh-tree scan recorded in fresh-tree-scan.md."
trigger_phrases:
  - "public history privacy scan"
  - "phase 80 privacy scan"
  - "git history secret scan"
  - "gitleaks trufflehog scan"
  - "history rewrite decision"
  - "fresh public repository"
  - "meeting name scan"
  - "email address scan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 80: public-history-privacy-scan

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0, HIGH urgency: the repository is already PUBLIC and earlier commits contain private content that was later redacted |
| **Status** | Done: closed on 2026-12-18 in the recD lane, the option (b) history rewrite not needed because the repository restart created a fresh public history, the fresh-tree scan recorded and the done-check adapted |
| **Created** | 2026-12-14 |
| **Branch** | none; this packet writes its own seven documents and runs no scan, install, rewrite, push or repository change |
| **Closure** | 2026-12-18, recD lane, operator decision Q004: close, the rewrite not needed. The repository restart deleted the old public repository and published a fresh public repository under the new name with fresh history (`specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license/spec.md:47`, parent goal D12 at `specs/system/010-app-fork-improvements/goal.md:55`), so the option (b) rewrite of the old history is moot and its go-aheads are closed as moot (ADR-004). What still matters is proven on the fresh history: the pre-restart commits `aa87809` and `fad49d6` are unreachable from every ref, the history root is `7a448893` with the publish commit `6ebeae95` on top of it, and one fresh private-term scan of the 4041 tracked files at the closure head `4e1192f5` is recorded in `fresh-tree-scan.md` with counts, file paths and triage classes only: 29 blocklist terms, 0 multi-word title or name matches, 19 address matches in 5 files, 17 home-path matches in 11 files, 1 secret-shaped fixture in 1 file and 0 gitleaks findings. The seven colleague first names from `aa87809` match 0 files for four of them and 40 files for the other three (18 text and 22 binary), and two tracked docs still carry the strategy person's first name as operator review (ADR-006). The done-check no longer looks up a Spec trailer on origin/main and recomputes that scan over the checked tree under subset semantics (ADR-005). Operator items remain in `implementation-summary.md` |
| **Parent Spec** | ../spec.md |
| **Phase** | 80 of 80 |
| **Predecessor** | 079-public-release-and-licensing, by packet numbering |
| **Successor** | None |
| **Owner** | DeepSeek for the scan, blocklist handling, triage and report; the operator decides the option and any history rewrite, archive or new repository |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q9 and chooses option (a), (b) or (c), and a later build can run the read-only scan with the recorded commands, counts and commit ids only. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: a read-only scan of the whole git history of this nested repository, all branches and tags plus the current tracked tree, for secrets, email addresses, person names, meeting titles and private local paths; the triage of each finding class; the decision options; and the rollback, verification and ordering plan. The scan report carries counts, commit ids, categories and role placeholders only. Real names, emails, meeting titles, secret values and blocklist contents never enter a tracked file.

It does **not** run the scan now, install a tool, rewrite history, force push, delete or archive a branch, tag or repository, change visibility, create a repository, publish a release, or rewrite the AI Systems mirror. It is engineering planning, not legal advice.

**Dependencies**:

- The operator facts of 2026-12-14: the GitHub repository is already PUBLIC, and older commits contain private content that was later redacted, for example two real meeting titles in `references/history-and-open-items.md`.
- `078-fork-rebrand-and-sponsor-removal`, which owns the app name Skilled Transcriber, the `app/` folder rename with 074, and the open repository-name question Q5.
- `079-public-release-and-licensing`, whose phase 4 names the privacy history scan and whose phase 6 release waits for this decision. This packet is the detailed plan for that scan.
- `specs/system/privacy-scan.md`, the earlier current-tree scan of 755 files under `specs/system/` only. It gives the blocklist method and the report shape, but it did not read git history.
- The live CLI at `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli` for building the blocklist at run time from `transcriber-cli speakers people` and `transcriber-cli meetings list`.
- `gitleaks` or `trufflehog` for the secret scan, both read-only, with the install choice in Q1. Neither was on `PATH` on 2026-12-14.
- `git filter-repo` for option (b), present on the machine on 2026-12-14; BFG as the alternative.
- The AI Systems mirror `AI Systems/Skilled Transcriber Meeting Transcriptions`, a separate repository with its own history and policy. Its history also carries these files. This packet records that risk and plans no AI Systems rewrite without its own decision.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Operator Facts and Decisions (verbatim, 2026-12-14)

> "The GitHub repo is ALREADY PUBLIC (gh repo view: name meeting-transcription_agent-skill, visibility PUBLIC). Older commits contain private content that was later redacted, for example two real meeting titles in references/history-and-open-items.md."

> "Skilled Transcriber will be the name of our app."

> "when we renamed we should also rename transcriber-app folder to /app"

> "And ofcourse update all path references"

The repository became public on 2026-12-02. The earlier privacy scan in `specs/system/privacy-scan.md` covered only the 755 tracked files under `specs/system/` in the current tree. It did not read older commits, other branches, deleted files, commit messages, binary screenshots or audio. Since the history is already public, this scan is HIGH urgency rather than a pre-public step.

### Problem Statement

The current tree was scrubbed in places, including two real meeting titles in `references/history-and-open-items.md` and colleague names replaced in commit `aa87809`. Those edits created newer commits; they did not remove the earlier blobs from git history. Commit `fad49d6` imported upstream `.github/` files, 152 screenshots and sample audio files that were later removed from the tree. A commit-level and blob-level scan has never run over all branches and tags.

A hit report must not become a second leak. The blocklist is built at run time from the live library through `transcriber-cli` and kept in temporary files outside the repository. Tracked output carries counts and commit ids only, never a real person, meeting, email, secret or local path.

### Purpose

Make the risk measurable before any rename or release: run one read-only scan over the whole history and the current tree, triage every finding as private or harmless, and put three clear options to the operator with a recommendation, rollback and verification. Keep both the working tree and the AI Systems mirror untouched until the operator decides.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-14, planning only; no tool installed and no scan run.

```text
$ gh repo view --json name,visibility
{"name":"meeting-transcription_agent-skill","visibility":"PUBLIC"}

$ git rev-list --count HEAD
154

$ git branch -a
* main
+ worktrees/001-speaker-identification
  remotes/origin/HEAD -> origin/main
  remotes/origin/main
  remotes/origin/worktrees/001-speaker-identification
  remotes/origin/wt001

$ git tag -l | wc -l
0

$ command -v gitleaks; command -v trufflehog; command -v git-filter-repo
(no gitleaks)
(no trufflehog)
git-filter-repo present

$ sed -n '/## 4. RESULT/,/## 5/p' specs/system/privacy-scan.md
755 files under specs/system/ checked, 0 hits in the current tree only
(history and other branches not covered)
```

The history holds 154 commits on `HEAD`, with a speaker-identification worktree and two worktree refs, and no tags. Tools for the secret scan are not on `PATH`; `git-filter-repo` is present. Known history items to inspect: commit `aa87809` replaced colleague names in tracked files, so earlier commits may hold them; commit `fad49d6` imported upstream `.github/` files, 152 screenshots and sample audio later removed; and an earlier `references/history-and-open-items.md` held two real meeting titles. The prior scan is the current-tree method to reuse, not proof that history is clean.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- A read-only scan of every commit, branch, tag, remote ref and file version in the nested repository's git history, plus the current tracked tree, including diffs, commit messages, deleted paths, binary screenshots and audio.
- Secret scan with `gitleaks` or `trufflehog`, both read-only, with all output written outside the repository.
- Email address scan across file contents, diffs and commit author and committer headers.
- Person name, meeting title and company domain scan with a blocklist built at run time from `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli` output into temporary files outside the repository.
- Triage of each finding class: private, harmless, or operator review.
- Three decision options: (a) accept, (b) rewrite history with `git filter-repo` or BFG, (c) archive this repository and start a fresh public repository from a clean tree under the new name Skilled Transcriber.
- Rollback, verification, and ordering relative to `078-fork-rebrand-and-sponsor-removal` and `079-public-release-and-licensing`.
- Sanitized report with counts, commit ids, categories and role placeholders only.

### Out of Scope

- Running the scan or installing gitleaks, trufflehog, BFG or any package in this planning packet.
- Writing any real person name, meeting title, email address, secret value, local path, blocklist entry or raw hit into any tracked file.
- Reading `meeting-notes/`, `local-settings.json`, `config.json` under the skill, or anything under `~/Library/Application Support/Skilled Transcriber`. The blocklist comes only from the documented `transcriber-cli` output.
- Rewriting git history, force pushing, deleting or archiving branches, tags or the repository, changing visibility, or creating a repository in this packet.
- Any AI Systems mirror rewrite or rewrite plan. The AI Systems mirror is a separate repository with its own policy and needs its own decision.
- Licensing layout and notices, which belong to `079-public-release-and-licensing`; the rebrand and `app/` rename, which belong to `078` and `074`.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `spec.md` | Create | This document: facts, scan plan, triage, options, recommendation, order, rollback and questions |
| `plan.md` | Create | The phased scan and decision plan with owner DeepSeek and operator gate |
| `tasks.md` | Create | Concrete tasks for the scan, blocklist, triage, report and decision, with verification |
| `checklist.md` | Create | One line per thing that must be true before the scan report or decision is called done |
| `acceptance-criteria.md` | Create | The closure gate for this packet |
| `description.json` | Create | Packet metadata |
| `graph-metadata.json` | Create | Packet graph metadata, repaired by the spec tooling |

Added after the draft: `goal.md`, `decision-record.md`, `implementation-summary.md` and `scripts/done-check.sh` record the scan and the closure, and `fresh-tree-scan.md` records the fresh-tree scan of 2026-12-18. The seven rows above were the planning writes only.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:scan-plan -->
## 4. READ-ONLY SCAN PLAN

### Hard Rules

1. Scanning is read-only on the repository. No branch, tag, ref, index, worktree or config is changed. Record `git status --porcelain` and `git rev-parse HEAD` before and after.
2. Every tool output, raw hit list and blocklist lives in a temporary folder outside the repository, for example under `${TMPDIR}`. Nothing is copied into a tracked file.
3. The tracked report holds counts, commit ids, dates, rule ids, file path categories and role placeholders only. It never holds a raw match, a person name, a meeting title, an email address, a secret value, a password, a token, a key or a private local path.
4. The blocklist is built at run time from the installed CLI at `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli`, using `transcriber-cli speakers people` and `transcriber-cli meetings list` (and only what Q3 approves). The output is parsed straight into temporary files outside the repository; the temp files are deleted after the report is accepted, or kept outside the repository only if Q3 says so.
5. A live secret is never copied into the report. The report names the rule id, commit id and file path category; the operator rotates the credential through its provider before any rewrite.

### Scan Steps

| Step | What runs | Read-only proof |
|------|-----------|-----------------|
| 1. Baseline | `git rev-list --all --count`, `git branch -a`, `git tag -l`, `git status --porcelain`, `git rev-parse HEAD` | Values recorded before and after; they match |
| 2. Refs and objects | `git rev-list --all`, `git log --all --format=...`, and `git cat-file` over every commit and blob; note unreachable objects per Q2 | Writes only to stdout or temp files outside the repository |
| 3. Secret scan | `gitleaks git --all` or `trufflehog git file://<repo> --json`, output redirected to a temp file outside the repository | Exit status and summary count recorded; no repo write |
| 4. Email scan | Pattern search over `git log -p --all`, commit author and committer headers, tracked file contents and binary metadata | Matches written only to temp files; report keeps counts and commit ids |
| 5. Person and meeting scan | Blocklist built from `transcriber-cli speakers people` and `transcriber-cli meetings list` into temp files outside the repository; scan every version with `git grep` over each commit tree or a `git rev-list --all` loop | No blocklist word enters the report; counts and commit ids only |
| 6. Working tree check | Same blocklist and email pattern over tracked files and current assets, excluding the forbidden paths | No file read under `meeting-notes/`, `local-settings.json`, `config.json` or the app support folder |
| 7. Triage and report | Classify every hit by category, record counts and commit ids, propose option and wait for operator | Only the sanitized report is considered for the packet |

### Report Shape

The sanitized report reuses the shape of `specs/system/privacy-scan.md` sections 1 to 6 and adds history columns: source class (secret, email, person, meeting, path, asset), total hits, commits touched (ids only), file path categories, triage class (private, harmless, operator review), option impact and resolution. Role placeholders such as "a colleague", "a meeting title", "a participant" are allowed; raw values are not.

### Known History Leads

- Commit `aa87809` replaced colleague names in tracked files, so earlier commits can still hold them.
- Commit `fad49d6` imported upstream `.github/` files, 152 screenshots and sample audio files that were later removed from the tree; the imported blobs remain reachable through history.
- Older versions of `references/history-and-open-items.md` contained two real meeting titles that were later redacted.
- Current-tree privacy scan `specs/system/privacy-scan.md` reports zero hits for 755 files under `specs/system/` only; it does not cover history or other branches.
<!-- /ANCHOR:scan-plan -->

---

<!-- ANCHOR:triage -->
## 5. FINDINGS TRIAGE

Every hit gets one class. The operator reviews borderline rows in Q5.

### Private or Sensitive

- A live secret, credential, API key, token, password, private key or session value in any commit, blob, message or file.
- A personal email address that is not a public GitHub noreply address and not an `example.com` fixture, including in commit author or committer headers.
- A real person's name that is not a public GitHub handle, a public upstream author or copyright holder in a license or attribution, or an invented fixture name.
- A real meeting title, transcript, summary, participant list, note, audio sample or screenshot with real content.
- A private local path with a user home name, machine name, temporary recovery folder or private library path.
- An internal company domain, folder name or role that the blocklist marks private.

### Harmless or Accepted

- Public GitHub handles and public GitHub noreply addresses in commit metadata, pull request text or public repository URLs.
- `example.com`, `example.org` or `person@example.com` fixtures and invented fixture names.
- Public upstream authors, copyright holders and license notices, for example those in `LICENSE`, `NOTICE`, `DCO`, package licenses and attribution lines.
- Public repository names, public commit ids, dates, rule ids and tool version strings.
- Synthetic fixture data in tests and fixtures-only screenshots where the fixture is invented and documented.

### Borderline

The operator answers Q5 for personal email addresses in commit headers, public GitHub handles that look like real names, historical screenshots without visible people, and public company names or domains. The default in Q5 classifies them as described above until the operator says otherwise.
<!-- /ANCHOR:triage -->

---

<!-- ANCHOR:options -->
## 6. DECISION OPTIONS

### Option (a): Accept the History as It Is

Run the scan, publish the sanitized report with counts and commit ids, rotate any live secret, and keep the history unchanged. Lowest immediate disruption. The private content that was already public stays public in earlier commits; the report makes the exposure known and documents why it is accepted. Useful only if triage finds no live secrets and no private content the operator cares about, or if the operator accepts the exposure.

### Option (b): Rewrite History with `git filter-repo` or BFG

Rewrite every branch and tag to remove the private paths, blobs or strings, then force push all refs. This changes every rewritten commit id. It invalidates existing clones and forks and breaks links to old commits. It needs:

- a dated full backup mirror or `git clone --mirror` bundle outside the repository before any rewrite, and a tested restore path;
- a force push over every affected branch and tag, which requires the operator's explicit go-ahead;
- a GitHub support request to purge cached views, because force pushing does not clear GitHub's cached commit views or existing forks;
- coordination with the AI Systems mirror `AI Systems/Skilled Transcriber Meeting Transcriptions`: its own history also carries these files under its separate repository and policy. This packet notes it and plans no AI Systems rewrite without a separate AI Systems decision;
- rotation of any live credential first, because rewriting history does not retract a secret that was already public.

### Option (c): Archive This Repository and Start a Fresh Public Repository

Start a fresh public repository from the clean current tree under the new name Skilled Transcriber once `078` answers the repository name (Q5) and the rename lands. The new history begins with the clean tree and no old blobs, old screenshots, old `.github` files, old redactions or old commit metadata. Existing clones and old links point at the old repository; the new repository needs its own URL, badges, README clone line, remote, Sparkle feed and release links. The old repository must be made private or deleted after the new one is verified if the old history is to stop being public: archiving alone leaves the repository read-only and still public. The AI Systems mirror remains a separate repository with its own policy and its own decision.

### Comparison and Recommendation

| Option | Removes private content from public view | Cost and risk | AI Systems mirror |
|--------|------------------------------------------|---------------|---------------|
| (a) Accept | No | Low; exposure stays and is documented | Untouched |
| (b) Rewrite | Partly: caches, forks and clones can keep copies; needs support request | High: force push, every clone and fork invalid, every commit id changes, backup and restore proof | Separate decision, not covered by this rewrite |
| (c) Fresh repository | Yes for the new repository once the old one is made private or deleted | Medium: new remote, links, feed and release URL; history starts clean; old repository handled by operator | Untouched; separate decision |

**Recommendation: option (c), a fresh public repository from the clean tree under the new name, with the old repository made private or deleted after the new one is verified, and a separate AI Systems decision raised for the mirror.** Reasons:

1. The repository is young in git history (154 commits, created 2026-12-02) and has no tags, so a fresh history costs little and loses no release record.
2. A history rewrite still leaves cached views, forks and clones on GitHub, and it requires a force push, a backup restore proof and a GitHub support request; a fresh repository gives a clean history by construction.
3. The fresh repository aligns with the new name Skilled Transcriber and the `app/` folder rename, so links and remotes change once with the rename rather than twice.
4. The AI Systems mirror stays out of the rewrite path; its history and policy are handled separately.

The operator may still choose (a) if triage finds only harmless items and no live secret, or (b) if the operator wants to keep the current stars, links and repository identity and accepts force push and cache caveats. The decision is Q6.
<!-- /ANCHOR:options -->

---

<!-- ANCHOR:rollback-order -->
## 7. ROLLBACK, VERIFICATION AND ORDER

### Rollback

- The read-only scan writes nothing to the repository; rollback is deleting the temporary output files outside it and the new packet files if the report is abandoned.
- Option (a) changes nothing in git; rollback is removing the report and any rotation note.
- Option (b) needs a dated mirror or bundle backup outside the repository before rewriting, a restore command tested on a scratch clone, and the old remote refs recorded. Rollback after a force push is a restore and force push from the backup, which changes commit ids again; the operator's go-ahead is required.
- Option (c) leaves the old repository untouched until the fresh repository is verified. Rollback is deleting the fresh repository or making it private while keeping the old one as it was; the old repository is made private or deleted only after the operator confirms the fresh one passes verification.

### Verification

| Check | Passing result |
|-------|----------------|
| Scan was read-only | Before and after `git status --porcelain`, `git rev-parse HEAD`, `git branch -a`, `git tag -l` and remote refs match |
| Secret scan completed | Tool exit status and summary count recorded in temp output; every secret hit reviewed and rotated if live |
| Email and name scans completed | Counts, commit ids and file path categories recorded; zero raw names, emails or titles in the tracked report |
| Blocklist handling | Temp blocklist paths are outside the repository; `git status --porcelain` shows no blocklist file, and the report contains no blocklist word |
| Triage complete | Every hit has one class (private, harmless, operator review) and borderline rows name Q5's answer |
| Decision recorded | Q6 has a dated option (a), (b) or (c), the operator's go-ahead for any rewrite, archive or fresh repository, and the AI Systems note is separate |
| If option (b) or (c) | Post-change scan over the rewritten history or fresh repository reports zero private hits, tags and branches are as intended, and backups exist and restore on a scratch clone |
| Packet closure | `validate.sh <folder> --strict` prints `RESULT: PASSED` and every row of `acceptance-criteria.md` is `Met`, `Waived` or `Superseded` |

### Order Relative to 078 and 079

1. This scan and its decision run immediately after 075's CHK-093 in the Wednesday queue, before the ready patches, 076, 074, 078, 072, 073 and 079. The repository is already public, so the scan does not wait for a rename.
2. The decision informs `078` Q5 (repository rename) and `079` Q8 (fresh repository or this repository for release). `079` phase 6 waits for the chosen option to finish; its license layout and `THIRD-PARTY-NOTICES` work does not rewrite history.
3. If the operator chooses option (b), run the rewrite once after the scan and before `078`'s landing commits or once after all `078` commits; never rewrite twice. If the operator chooses option (c), do the rename in the current tree first, verify the tree, then create the fresh repository from that clean tree under the new name.
4. The AI Systems mirror is not rewritten here. Its own decision is separate and is recorded as an open item in the report.
<!-- /ANCHOR:rollback-order -->

---

<!-- ANCHOR:requirements -->
## 8. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The packet records that the repository is already PUBLIC since 2026-12-02 and that earlier commits contain private content later redacted, including two real meeting titles in `references/history-and-open-items.md`, with no real titles or names in this packet |
| REQ-002 | The scan plan is read-only over the whole history, all branches and tags plus the current tracked tree, with before and after repository state proof and all raw output outside the repository |
| REQ-003 | Secret scanning uses gitleaks or trufflehog, both read-only, with the install choice in Q1 and no installation in this packet |
| REQ-004 | Email address, person name, meeting title and company domain scanning uses a blocklist built at run time from `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli` into temporary files outside the repository; no blocklist entry is written to a tracked file |
| REQ-005 | Triage classifies every finding as private or harmless, including public GitHub handles and `example.com` fixtures as harmless, with borderline rows decided by Q5 |
| REQ-006 | The three options (a) accept, (b) rewrite history with `git filter-repo` or BFG, and (c) archive and start a fresh public repository under the new name Skilled Transcriber are each described with their costs, force push, clone and fork impact, GitHub cached-view support request, rollback and verification |
| REQ-007 | The AI Systems mirror history is noted as a separate repository with its own policy; no AI Systems rewrite is planned without its own decision |
| REQ-008 | The packet recommends one option with reasons, names DeepSeek as scanning owner and the operator as decision owner, and records order relative to 078 and 079 |
| REQ-009 | The tracked report shape holds counts and commit ids only, never a person, meeting, email, secret or local path; a live secret is rotated first and never copied |
| REQ-010 | The open questions cover the tool install choice, scan scope, blocklist sources and retention, report location, triage borderline cases, the decision option, timing, the AI Systems mirror and secret rotation |
| REQ-011 | This packet changes no file outside its own seven documents, runs no scan or install, touches no git state and reads no forbidden path |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 9. SUCCESS CRITERIA

- **SC-001**: A reader sees the already-public fact, the creation date and the known redacted-history examples with no real names or titles, and sees the HIGH urgency.
- **SC-002**: The scan plan names every step from baseline reflog to working tree check, proves it is read-only, and keeps all raw output and the blocklist outside the repository.
- **SC-003**: The blocklist source is the runtime `transcriber-cli` output path, and no real name, meeting title, email or secret appears in any packet file.
- **SC-004**: The triage table separates private from harmless classes, naming public GitHub handles and `example.com` fixtures explicitly.
- **SC-005**: Each option (a), (b) and (c) carries its impact, rollback, verification and AI Systems note; the recommendation is option (c) with reasons.
- **SC-006**: The order relative to 078 and 079 is stated, and DeepSeek is scanning owner while the operator decides.
- **SC-007**: Q1 to Q9 cover tool install, scope, blocklist, report, triage, option, timing, AI Systems and rotation, each with a proposed default.
- **SC-008**: `validate.sh <folder> --strict` prints `RESULT: PASSED` and only the seven packet documents were added.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 10. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A raw hit report becomes a second leak | Names, emails, titles or secrets enter a tracked file or a commit | Counts and commit ids only; role placeholders; raw hits and blocklist in temp files outside the repo; delete temp files after sign-off |
| Risk | The blocklist is written into the repository | Meeting data and person names become tracked | Build at run time outside the repository; `git status` before and after; never write the blocklist to a tracked file |
| Risk | Secret scanner install modifies the machine or repository | Unexpected package install or config file in the repo | Q1 decides the tool and install method; install outside the repository; read-only scan flags only |
| Risk | History rewrite breaks clones, forks and links | Every rewritten commit id changes; old clones still hold private blobs | Backup mirror or bundle and tested restore; operator go-ahead; GitHub support request for cached views; state clone and fork impact in the report |
| Risk | AI Systems mirror rewrite is attempted as part of this repository | A separate repository with its own policy is changed without a decision | Record the mirror risk only; separate AI Systems decision required; do not touch its history here |
| Risk | A live secret found in history | A credential already public remains usable | Rotate first through its provider; never copy the value into the report; then decide rewrite or fresh repository |
| Risk | Archiving the old repository still leaves history public | Option (c) alone does not hide the old commits | Make the old repository private or delete it after the fresh repository is verified, on the operator's go-ahead |
| Dependency | Operator facts of 2026-12-14 | Repository already public and history has redacted private content | Treat as HIGH urgency and run scan early |
| Dependency | `078-fork-rebrand-and-sponsor-removal` | New name Skilled Transcriber and repository name Q5 affect option (c) | Decision informs 078 Q5; fresh repository waits for rename answer |
| Dependency | `079-public-release-and-licensing` | Release phase 6 waits for this decision | 079 phase 4 links here; release after chosen option completes |
| Dependency | `transcriber-cli` live path | Blocklist built at run time | Use `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli`; never read the database or meeting-notes directly |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 11. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Which secret scanner is installed for the read-only scan: `gitleaks`, `trufflehog`, or both as a cross-check? | Neither is on PATH on 2026-12-14; install method and tool choice must be approved and kept outside the repo | Install `gitleaks` through the operator's package manager and use it as the primary read-only history scan; add `trufflehog` only if the operator approves a second tool |
| Q2 | Does the scan include unreachable or dangling objects and GitHub pull request refs in addition to all local and remote branches and tags? | Deleted branches and unreachable blobs can hold earlier private content; PR refs can add more commits | Scan all branches, tags and remote refs plus the current tree; check PR refs and unreachable objects in a separate pass and record counts |
| Q3 | Which `transcriber-cli` outputs feed the blocklist, and is the temporary blocklist deleted after sign-off or kept outside the repository? | Blocklist size and retention decide exposure risk | Use `transcriber-cli speakers people` and `transcriber-cli meetings list` only, plus any company domain the operator names; keep temp files outside the repo and delete after sign-off |
| Q4 | Where does the sanitized report live: a tracked file in this packet or a local-only report with only a summary tracked? | Counts and commit ids are required; raw hits must never be tracked | Track a sanitized report in this packet with counts, commit ids, categories and role placeholders; keep the raw hit list local-only outside the repo |
| Q5 | How are borderline findings classed: personal emails in commit headers, public handles that look like names, historical screenshots, public company names or domains? | Private versus harmless changes the option and the report count | Personal emails outside public GitHub noreply are private; public GitHub handles are harmless; historical screenshots without visible people are harmless unless the operator says otherwise; public company names and domains are harmless unless blocklisted |
| Q6 | Which option does the operator choose: (a) accept, (b) rewrite history with `git filter-repo` or BFG, or (c) archive this repository and start a fresh public repository under the new name? | It decides whether history changes, clones and links break, and which repository is public | Option (c): fresh public repository from the clean tree under Skilled Transcriber, old repository made private or deleted after verification; AI Systems mirror decided separately |
| Q7 | When does the chosen option land relative to 078 (rename) and 079 (release)? | Rewriting before or after 078 commits changes SHA history and links; 079 release waits on the decision | Scan and decide first; option (c) creates the fresh repo after 078 rename; option (b) rewrites once, before 078 commits or after all of them; 079 phase 6 after either completes |
| Q8 | How does the AI Systems mirror `AI Systems/Skilled Transcriber Meeting Transcriptions` handle its own history? | Its history also carries these files under a separate repository and policy; a rewrite there is outside this repo's decision | Note the risk here and open a separate AI Systems-policy decision; do not rewrite or touch the AI Systems mirror in this packet |
| Q9 | If a live secret is found, who rotates it and before which step? | Rotation is the only step that stops a leaked credential; a rewrite does not retract it | Operator or credential owner rotates through the provider first, before any rewrite, archive or fresh repository; report records only that rotation completed |

### Answers

- Q1 answered 2026-12-16: the operator chose "Install gitleaks (Recommended)". gitleaks 8.30.1 was installed with Homebrew outside the repository.
- Q2 recorded 2026-12-16 as the packet default under goal D8: all branches, remote refs and the tracked tree, plus a separate pass over 67 locally unreachable commits, of which GitHub still serves 52 by id. The remote has 0 pull request refs.
- Q3 recorded 2026-12-16 as the packet default under goal D8, with one change in ADR-003: the temp blocklist stays outside the repository until the option (b) post-change scan.
- Q4 recorded 2026-12-16 as the packet default under goal D8: the sanitized report and work files live in the ignored `scratch/` folder, and raw hits stay in a temp folder outside the repository.
- Q5 answered 2026-12-16 with the packet default under goal D8: personal emails outside GitHub noreply are private, public GitHub handles and the owner's public identity are harmless, and internal meeting titles, library first names used as fixtures and the owner's local home folder go to operator review.
- Q6 answered 2026-12-16: option (b), rewrite history with git filter-repo or BFG. The operator chose it over the recommended fresh repository. The backup, rewrite, force push and GitHub support request each wait for the operator's explicit go-ahead. Closed as moot on 2026-12-18 by operator decision Q004: the repository restart gave the public repo fresh history, so the rewrite is not needed and its go-aheads are closed (ADR-004 in `decision-record.md`).
- Q7 answered 2026-12-16 by the operator: option (b) runs once, after all 078 commits have landed, so one rewrite and one commit id remap cover the rename. 079 phase 6 follows the rewrite. Each one-way step still waits for its own go-ahead. Moot since 2026-12-18 because the rewrite is closed (ADR-004).
- Q8 recorded 2026-12-16 as the packet default under goal D8: the AI Systems mirror gets its own decision and is not touched here.
- Q9 recorded 2026-12-16: no live secret was found, so no rotation is needed.

<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 12. CONTEXT

- The draft planned seven files. The scan stage added `goal.md`, `decision-record.md`, `implementation-summary.md` and `scripts/done-check.sh`, and the closure added `fresh-tree-scan.md` with the fresh-tree scan of 2026-12-18. The 2026-12-16 scan work products stayed in the git-ignored `scratch/` folder and are not part of the fresh history.
- The earlier scan `specs/system/privacy-scan.md` covered 755 files under `specs/system/` in the current tree and reported zero hits; it is the method and report shape to reuse, not evidence that history is clean.
- The live repository facts on 2026-12-14: `gh repo view` reports name `meeting-transcription_agent-skill` and visibility PUBLIC; `git rev-list --count HEAD` is 154; branches include `main`, the speaker-identification worktree and remote worktree refs; `git tag -l` is empty; gitleaks and trufflehog are not on PATH; `git-filter-repo` is present.
- Known history leads: commit `aa87809` replaced colleague names, commit `fad49d6` imported upstream `.github/`, 152 screenshots and sample audio later removed, and older `references/history-and-open-items.md` held two real meeting titles later redacted. No real names or titles are copied here.
- Nothing under `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber` was read; the blocklist is built at run time through `transcriber-cli` during the later scan.
- The task numbering follows sibling 071: `L` is logic and docs (DeepSeek), `W` is the later builder's work folder.
<!-- /ANCHOR:context -->
