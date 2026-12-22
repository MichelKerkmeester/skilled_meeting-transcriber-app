---
title: "Checklist: public-history-privacy-scan"
description: "The working checklist for the read-only whole-history privacy scan: what must be true before the scan report or the operator's decision is called done, and how each line is proven."
trigger_phrases:
  - "public history privacy scan checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: public-history-privacy-scan

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The scan of 2026-12-16 closed every line below. Closed on 2026-12-18 in the recD lane on the fresh public history: the fresh-tree scan in `fresh-tree-scan.md` proves the tracked tree, the history root, the unreachable pre-restart commits and the public commit header forms, and the adapted `scripts/done-check.sh` recomputes it (`decision-record.md` ADR-004 to ADR-006). The 2026-12-16 work products stayed in the git-ignored `scratch/` folder and are not in the fresh history.

## Facts and urgency

- [x] The repository is recorded as already PUBLIC since 2026-12-02 with the `gh repo view` evidence.
- [x] Known redacted-history examples are recorded as commit ids and roles only: commit `aa87809`, commit `fad49d6` and the older history file with two real meeting titles, with no actual names or titles.
- [x] The packet states HIGH urgency and that the earlier scan covered only 755 current files under `specs/system/`.

## Read-only scan

- [x] Before and after git state match: `git status --porcelain`, HEAD, branches, tags and remote refs.
- [x] All branches, tags, remote refs and the current tracked tree are scanned, with unreachable objects and pull request refs handled per Q2.
- [x] Secret scanning uses gitleaks or trufflehog read-only, with the install choice answered in Q1 and no install inside the repository.
- [x] Email scanning covers history, commit author and committer headers and tracked files.
- [x] Person, meeting title and company domain scanning uses the run-time blocklist from `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli` stored only in temp files outside the repository.
- [x] The temp blocklist is deleted or kept outside the repository per Q3, and no blocklist file exists under the repository.

## Triage and report

- [x] Every finding has one class: private, harmless or operator review.
- [x] Public GitHub handles and `example.com` fixtures are classed harmless; live secrets and personal data are classed private.
- [x] The sanitized report follows the `specs/system/privacy-scan.md` shape with history columns and holds only counts, commit ids, categories and role placeholders.
- [x] The leak check over the report and packet files returns zero raw names, titles, emails, secrets or local paths.
- [x] Any live secret hit is marked for rotation first and its value is not copied anywhere.

## Decision and order

- [x] Option (a) accept, option (b) rewrite with `git filter-repo` or BFG, and option (c) archive and start a fresh public repository are all described with impact, rollback and verification.
- [x] The AI Systems mirror `AI Systems/Skilled Transcriber Meeting Transcriptions` is noted as a separate repository with its own policy and a separate decision, with no AI Systems rewrite planned here.
- [x] The recommendation names option (c) with reasons and the operator's dated choice is recorded.
- [x] Order relative to `078` and `079` is stated: scan and decide first, 078 Q5 repository name informed, 079 release waits for the option.
- [x] DeepSeek is named scanning owner and the operator is named decision owner.
- [x] `validate.sh <folder> --strict` prints `RESULT: PASSED` for this packet.
- [x] No em dash appears in any file of this packet.

## Closure on the fresh history (2026-12-18)

- [x] Option (b) is closed as moot after the repository restart gave the public repo fresh history, and nothing is rewritten or pushed (ADR-004).
- [x] One fresh private-term scan of the 4041 tracked files at the closure head `4e1192f5` is recorded in `fresh-tree-scan.md` with counts, paths and triage classes only and no raw matched value (ADR-006).
- [x] The seven colleague first names from `aa87809` were re-derived privately and matched over the tracked tree: four names match 0 files, three names match 40 files (18 text and 22 binary), with the two tracked docs marked operator review.
- [x] The pre-restart commits `aa87809` and `fad49d6` are unreachable from every ref, the root is `7a448893`, the publish commit is `6ebeae95` and `HISTORY_EMAIL_NONFIXTURE` is 0.
- [x] `scripts/done-check.sh` is adapted to the fresh history with no `origin/main` Spec-trailer lookup and prints `RESULT: PASS` on the closure commit (ADR-005).
- [x] `validate.sh <folder> --strict` prints `RESULT: PASSED` on 2026-12-18.
