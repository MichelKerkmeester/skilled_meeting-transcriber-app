---
title: "Implementation Plan: Phase 80: public-history-privacy-scan"
description: "How the read-only whole-history privacy scan is run: baseline and tool decision, secret, email, person and meeting scans with a run-time muesli-cli blocklist outside the repository, triage, sanitized report and the operator's choice among accept, rewrite or fresh repository."
trigger_phrases:
  - "public history privacy scan plan"
  - "phase 80 plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 80: public-history-privacy-scan

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Git history, shell, Python checkers, gitleaks or trufflehog, `muesli-cli`, Markdown |
| **Files** | This packet's seven documents; later scan reads every commit, branch, tag, remote ref and the current tracked tree; raw output lives outside the repository |
| **Testing** | Before and after git state equality, tool exit status and counts, temp blocklist path outside repo, sanitized report read, post-change scan if option (b) or (c) is chosen |
| **Owner** | DeepSeek for scanning, triage and report; the operator decides Q1 to Q9 and the option |
| **Mode** | Planning and scaffold only for this packet; the scan and any change run later under operator approval |

### Overview

The repository is already PUBLIC and its earlier commits hold private content that was later redacted. The scan is therefore not pre-release hygiene but incident triage: read the whole history without writing anything, keep every raw hit and the blocklist in temporary files outside the repository, report only counts, commit ids, categories and role placeholders, and put three explicit options to the operator with a recommendation for a fresh public repository under the new name Skilled Transcriber.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] This packet validates with `RESULT: PASSED`
- [ ] Operator answers Q1 to Q9, especially Q1 tool install choice and Q6 option
- [ ] Temp output folder outside the repository exists and is writable
- [ ] `muesli-cli` is present at `/Applications/Muesli.app/Contents/MacOS/muesli-cli` and answers `speakers people` and `meetings list` without reading forbidden paths
- [ ] Before-state recorded: `git status --porcelain`, `git rev-parse HEAD`, `git branch -a`, `git tag -l`, remote refs

### Definition of Done
- [ ] Secret, email, person, meeting and path scans ran read-only over all refs and the current tree, with counts and commit ids recorded in temp output
- [ ] The blocklist was built at run time from `muesli-cli` outside the repository and never appeared in a tracked file
- [ ] Every finding has a triage class (private, harmless, operator review)
- [ ] The sanitized report carries counts, commit ids, categories and role placeholders only
- [ ] The operator's option (a), (b) or (c) is recorded in `spec.md` with a date, and any required backup, support request or fresh repository step is named
- [ ] Before and after git state match for the read-only scan, and every row of `acceptance-criteria.md` is `Met`, `Waived` or `Superseded`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Read-Only Boundary

The scan reads the repository through git plumbing (`git rev-list --all`, `git cat-file`, `git log -p --all`, `git grep` over each tree) and writes only to stdout or a temporary folder outside the repository, for example `${TMPDIR}/privacy-scan-<date>/`. It writes nothing under the repository, changes no ref, index or config, and never reads `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Muesli`.

### Blocklist Pipeline

1. Run `/Applications/Muesli.app/Contents/MacOS/muesli-cli speakers people` and `muesli-cli meetings list` and parse the output with a small local script into temporary files outside the repository: one person-name list, one meeting-title list, plus email and company-domain patterns per Q3.
2. Normalize without printing: trim, drop single generic words, keep full names and titles, write the temp files with restrictive permissions.
3. Scan every commit tree and the current tracked tree against the temp files; record only hit counts and commit ids in the working hit log, never the matched text in the tracked report.
4. Delete the temp blocklist and raw hit log after the report is accepted, or keep outside the repository only if Q3 says so.

### Scan Layers

- **Secrets:** gitleaks or trufflehog over all commits and the working tree, read-only, output to temp JSON; rule ids, counts and commit ids go into the report; secret values never do.
- **Emails:** pattern over `git log -p --all`, commit author and committer headers, tracked file contents and binary metadata; classify public GitHub noreply and `example.com` fixtures as harmless, personal addresses as private.
- **Names and titles:** temp blocklist over every commit tree and the current tree, including binary asset paths and OCR-visible metadata only if the operator approves a later pass; screenshots and audio filenames are checked by path and commit id.
- **Paths and domains:** local home or recovery paths and any company domain from Q3, counted and triaged the same way.

### Triage and Decision

The report groups findings by category (secret, email, person, meeting, path, asset), gives totals, commit ids, file path categories and one triage class per group or row, and never a raw value. The operator reviews private and borderline rows in Q5 and chooses option (a), (b) or (c) in Q6. Option details, rollback and verification live in `spec.md` sections 6 and 7.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Baseline and tool choice (logic owner, DeepSeek; Q1 decided by operator)

Record the before-state of git: HEAD, branches, tags, remote refs and `git status --porcelain`. Confirm the temp output folder outside the repository. Answer Q1 to Q5 and record them. Install the approved secret scanner outside the repository only after the operator's yes. Records: `W/baseline.txt` and `W/decisions.md`.

### Phase 1: Read-only secret scan (logic owner, DeepSeek)

Run the chosen tool over all refs and the working tree with output redirected to the temp folder. Record exit status, summary counts, rule ids and commit ids. Never copy a secret value into the report. Records: temp JSON and `W/secrets-summary.txt` (counts and ids only).

### Phase 2: Email, name, title and path scan (logic owner, DeepSeek)

Build the blocklist at run time from `muesli-cli` into temp files outside the repository. Run the email pattern across history, commit metadata and tracked files. Run the blocklist across every commit tree and the current tracked tree. Record counts and commit ids only. Records: temp blocklist, `W/email-summary.txt`, `W/name-summary.txt`.

### Phase 3: Triage and sanitized report (logic owner, DeepSeek; borderline rows reviewed by operator)

Classify every finding group or row as private, harmless or operator review per `spec.md` section 5. Write the sanitized report in the shape of `specs/system/privacy-scan.md` sections 1 to 6 plus history columns; include counts, commit ids, categories and role placeholders only. Read the report back and check that no real name, title, email, secret or local path appears. Records: `W/sanitized-report.md`, `W/leak-check.txt`.

### Phase 4: Operator decision (operator; DeepSeek records)

Put Q6, Q7, Q8 and Q9 to the operator with the recommendation option (c), a fresh public repository from the clean tree under Skilled Transcriber, old repository made private or deleted after verification, and a separate AI Systems decision. Record the dated choice in `spec.md`; prepare the exact preconditions for the chosen option (backup mirror and restore test for b, new repository name from 078 Q5 and clean tree for c). No force push, archive, delete, visibility change or new repository runs without the operator's explicit go-ahead. Records: dated decision record, option checklist.

### Phase 5: Verification and handoff (logic owner, DeepSeek)

Re-run the before-state checks and compare: `git status --porcelain`, HEAD, branches, tags and remotes must match for the read-only scan. Delete or place temp files per Q3. Hand the report and decision to `078` (repository name and rename) and `079` (release ordering). If option (b) or (c) was chosen and later executed, verify with a post-change scan that private hits are zero and backups restore on a scratch clone. Records: `W/after-state.txt`, `W/post-change-scan.txt` when applicable, `validation.log`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- **Read-only proof:** before and after `git status --porcelain`, HEAD, branch list, tag list and remote refs match; tool and blocklist outputs are outside the repository.
- **Tool verification:** chosen secret scanner version and rule set recorded; exit status and counts captured; a synthetic fixture secret in a temp clone proves the command finds secrets before it is trusted.
- **Blocklist verification:** temp blocklist path is outside the repository; a synthetic fixture name or title inserted in a temp clone is found; no blocklist word appears in the tracked report.
- **Sanitized report verification:** search the report for every blocklist term, email pattern, secret pattern and local home path; expect zero matches; read it back.
- **Post-change verification:** if option (b) rewrites or option (c) starts a fresh repository, run the same secret, email and blocklist scans over the new history and expect zero private hits; test backup restore on a scratch clone.
- **No forbidden reads:** confirm no command opened `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Muesli`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Operator answers Q1 to Q9; Q1 tool install and Q6 option block phase 1 and any later change.
- `/Applications/Muesli.app/Contents/MacOS/muesli-cli` for the run-time blocklist.
- `gitleaks` or `trufflehog` installed outside the repository after Q1 approval.
- `git filter-repo` (present 2026-12-14) or BFG for option (b), plus a dated backup mirror or bundle and GitHub support request.
- `078-fork-rebrand-and-sponsor-removal`, for the new name Skilled Transcriber and repository name Q5; `079-public-release-and-licensing`, whose release phase 6 waits for this decision.
- `specs/system/privacy-scan.md`, for the report shape and blocklist method to reuse.
- The AI Systems mirror `AI Systems/Muesli Meeting Transcriptions` is noted only; a separate AI Systems decision is required before any change there.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The planning packet and the read-only scan change no tracked file outside this folder and no git state. Delete the new packet folder to roll back the planning scaffold; delete the temp scan folder outside the repository to discard raw output.

If the operator chooses option (a), nothing in git changes and rollback is removing the report and rotation note. If option (b) runs, restore from the dated mirror or bundle backup outside the repository and force push the old refs only on the operator's go-ahead; every rewrite changes commit ids and requires the old clone warning. If option (c) runs, keep the old repository untouched until the fresh one passes verification; rollback is deleting or hiding the fresh repository while the old one stays as it was. The old repository is made private or deleted only after operator confirmation, and the AI Systems mirror is never touched without its own decision.
<!-- /ANCHOR:rollback -->
