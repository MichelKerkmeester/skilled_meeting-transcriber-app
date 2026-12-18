---
title: "Implementation Summary"
description: "The read-only privacy scan of the public fork repository's whole history ran on 2026-12-16, and the option (b) rewrite was closed as moot on 2026-12-18 after the repository restart gave the public repo fresh history. One fresh private-term scan of the 4041 tracked files at the closure head is recorded in fresh-tree-scan.md with counts, paths and triage classes only, and the done-check proves it on the fresh history."
trigger_phrases:
  - "public history privacy scan implementation summary"
  - "history scan option b recorded"
  - "fresh tree privacy scan"
importance_tier: "important"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/080-public-history-privacy-scan"
    last_updated_at: "2026-12-18T21:00:00Z"
    last_updated_by: "recd-lane"
    recent_action: "Closed the packet on the fresh history with the fresh-tree scan recorded"
    next_safe_action: "Operator items listed in the closure section"
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/080-public-history-privacy-scan/spec.md"
      - "specs/system/010-app-fork-improvements/080-public-history-privacy-scan/decision-record.md"
      - "specs/system/010-app-fork-improvements/080-public-history-privacy-scan/fresh-tree-scan.md"
      - "specs/system/010-app-fork-improvements/080-public-history-privacy-scan/scripts/done-check.sh"
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Q6 answered 2026-12-16: option (b), rewrite history"
      - "Q004 decided 2026-12-18: close on the fresh history, the rewrite not needed"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 080-public-history-privacy-scan |
| **Completed** | 2026-12-16 scan run. Closed on 2026-12-18 in the recD lane on the fresh history |
| **Status** | Done: closed on 2026-12-18 in the recD lane, the option (b) rewrite moot after the repository restart created a fresh public history, the fresh-tree scan recorded and the done-check adapted |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:closure -->
## Closure in the recD lane (2026-12-18)

Closed by operator decision Q004 in `decision-record.md`: the option (b) rewrite is not needed. The repository restart deleted the old public repository and published a fresh-history public repository under the new name (`specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license/spec.md:47`, parent goal D12 at `specs/system/010-app-fork-improvements/goal.md:55`). The old history is gone from every ref: the root is `7a448893` (`Initial commit`), the publish commit `6ebeae95` is its child and the `origin/main` tip, and the pre-restart commits `aa87809` and `fad49d6` still exist as objects but no ref reaches them. The option (b) rewrite and its backup, force-push and support-request go-aheads are closed as moot (ADR-004). Nothing was rewritten, pushed, archived or restored.

One fresh private-term scan of the tracked files at closure head `4e1192f5` (tree `affdb197`, 4041 files) is recorded in `fresh-tree-scan.md` with counts, file paths, commit ids and triage classes only (ADR-006). The blocklist was rebuilt at run time from the installed CLI (`speakers people` and `meetings list`) into temp files outside the repository, 29 terms (21 single word and 8 multi word), and gitleaks 8.30.1 ran over the same archive copy. Findings: 0 multi-word title or name matches, 21 single-word terms matching 132 files in four triaged groups, 19 address matches in 5 files, 17 home-path matches in 11 files and 1 secret-shaped fixture in the test data of the private-term scanner itself. gitleaks reported 0. All 272 commit header addresses at the scan head are public forms, 0 outside them, and the closure commit adds only the same public GitHub noreply form. The seven colleague first names the 2026-12-16 scan took from the lines `aa87809` removed were re-derived privately from that unreachable commit object and matched as whole words over the same files: four names match 0 files, three names match 40 files (18 text and 22 binary). Two of the text files, `SKILL.md` line 8 and `feature-catalog/filing/filing-rules.md` line 8, still carry the strategy person's first name as a discovery keyword and a trigger phrase (operator review), and the rest are invented fixtures, generated mockups or binary byte coincidences (harmless). No raw matched value is written in the packet.

`scripts/done-check.sh` is adapted to the fresh history (ADR-005). It never reads `origin/main` and no longer looks up this packet's Spec trailer on it, since the packet arrived inside 108's import. On the checked ref it proves the packet documents exist, the pre-restart commits stay unreachable from every ref, the history root matches the recorded root, commit header addresses stay public forms, the recorded scan findings do not grow under subset semantics, this packet's own files carry no finding, no blocklist or raw hit file lives in the repository, every acceptance row is closed and the working tree agrees with the checked ref. The 2026-12-16 scan work products stayed in the git-ignored `scratch/` folder and are not part of the fresh history, so the tracked proof is `fresh-tree-scan.md`.

### Operator items left

1. Review the fresh-tree scan operator-review rows for colleague first names: the strategy person's first name survives in a discovery keyword at `SKILL.md` line 8 and a trigger phrase at `feature-catalog/filing/filing-rules.md` line 8 after `aa87809` replaced it elsewhere. The repository rule says tracked files carry no colleague names. Both files are outside this lane's write authority and left as-is.
2. Review the fresh-tree scan operator-review rows for addresses and decide whether to confirm or clean them: fixture addresses at a live-mail domain in `app/muesli-native/tests/muesli-tests/google-calendar-tests.swift`, `app/muesli-native/sources/muesli-native-app/calendar-monitor.swift` and `app/muesli-native/tests/muesli-tests/dictation-store-tests.swift`. Whether those mailboxes exist and whose they are is UNKNOWN. They are inherited fixtures, not operator or colleague data.
3. Decide whether to clean the operator home-folder paths still in 7 tracked files outside this lane's write authority: `specs/system/010-app-fork-improvements/074-flatten-app-layout/` acceptance-criteria, checklist, implementation-summary and tasks, `specs/system/010-app-fork-improvements/075-sk-code-alignment/scripts/done-check.sh`, `specs/system/010-app-fork-improvements/077-sk-code-muesli-local-mode/scripts/done-check.sh` and `specs/system/010-app-fork-improvements/scripts/loop-done.sh`.
4. The separate AI Systems mirror history decision (Q8) remains the operator's.
5. Delete any retained run-time blocklist temp folder outside the repository if one still exists. The option (b) post-change scan it was kept for (ADR-003) will not run (ADR-004).
6. The old option (b) backup, rewrite, force-push and GitHub support request steps are moot. Do not run them.
7. No manual check in the running app applies to this packet because it changes no app code or test.
<!-- /ANCHOR:closure -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### The 2026-12-16 scan (historical record)

**The scan.** gitleaks 8.30.1 read every branch, remote ref and the local stash, then an archive copy of the tracked tree, after it found a synthetic fake secret in a temporary clone. Count-only scripts then checked every added and removed line, commit message, committed path and author header against an address pattern, a home-folder pattern and a blocklist. The blocklist was built at run time from `muesli-cli speakers people` and `muesli-cli meetings list`, plus 7 colleague first names taken from the lines commit `aa87809` removed. A separate pass covered the 67 locally unreachable commits, and GitHub still serves 52 of them by id.

**What it found.** No live secret: the 8 history hits and 4 current-tree hits are short OpenRouter-style placeholders in upstream tests from `fad49d6`. No personal email: the 2 header addresses are GitHub noreply forms, and every content address is a fixture or upstream domain. Three groups are private. The colleague first names sit in fork docs before `aa87809`. One internal meeting title exists only in older `references/history-and-open-items.md`. The same title sits in an orphan commit GitHub still serves. Five groups go to operator review, among them 11 internal meeting titles the current tree still uses as filing keys and the owner's home folder in older docs and 3 done-check scripts.

**The decision.** The operator chose option (b), a history rewrite, over the recommended fresh repository. The backup, rewrite, force push and GitHub support request have not run. Each one waits for its own go-ahead. Closed as moot on 2026-12-18: the repository restart gave the public repo fresh history, so the rewrite is not needed (decision-record.md ADR-004).

Work files sit in the ignored `scratch/` folder: `sanitized-report.md`, `triage.tsv`, the summaries, `decision-brief.md`, `option-checklist.md` and `handoff.txt`. Raw hits and the blocklist stay in a temp folder outside the repository. Those work files are not part of the fresh public history, so the tracked proof at closure is `fresh-tree-scan.md`.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Run as item `q080-history-scan` of the parent's Wednesday graph loop. The packet named DeepSeek workers as the scan owner. The main session ran the scans itself with count-only scripts instead, so no raw name, title, address or secret value passed through a worker's provider (ADR-002). The operator answered Q1 and Q6, and the other questions took the packet defaults under goal D8.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Count-only scripts in the main session, not DeepSeek workers | Raw hits would otherwise pass through another provider |
| A 7-name supplement to the blocklist | The library's people rows did not hold the colleagues that `aa87809` removed, so the blocklist alone missed them |
| Scan the HEAD tree from a git archive copy | The working folder holds `meeting-notes/` and `local-settings.json`, which the scan must never read |
| Keep the blocklist until the option (b) post-change scan | The rewrite must be proven clean with the same terms (ADR-003). Moot since the rewrite was closed on 2026-12-18 (ADR-004) |
| Close the option (b) rewrite as moot | The repository restart deleted the old public repository and gave the public repo fresh history (108, parent goal D12), so the rewrite has nothing left to clean (ADR-004) |
| Record one fresh-tree scan in the packet | The 2026-12-16 work files are not in the fresh history, so the tracked proof is the sanitized record of the fresh scan with counts, paths and classes only (ADR-006) |
| Adapt the done-check to the fresh history | The old check failed for reasons outside the packet because it looked up a Spec trailer on `origin/main` and old commits no ref reaches (ADR-005) |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Fresh-tree scan at the closure head `4e1192f5` | `fresh-tree-scan.md` records 4041 tracked files, 29 blocklist terms (21 single and 8 multi), `MULTIWORD_TOTAL 0`, `GITLEAKS_TOTAL 0`, 132 files matched by single-word terms in four triaged groups, 19 address matches in 5 files, 17 home-path matches in 11 files, 1 secret-shaped fixture in 1 file, `HISTORY_EMAIL_TOTAL 272` and `HISTORY_EMAIL_NONFIXTURE 0` |
| History proof | Root `7a448893`, publish commit `6ebeae95` its child and `origin/main` tip, pre-restart commits `aa87809` and `fad49d6` exist as objects and no ref reaches them |
| Done-check on the closure commit | `scripts/done-check.sh` prints `RESULT: PASS` with every leg OK and 0 FAIL. It recomputes the recorded findings on the checked ref under subset semantics |
| Packet validation | `validate.sh --strict` printed `RESULT: PASSED` on 2026-12-18 |
| 2026-12-16 scanner proof (historical) | The synthetic fake secret in a temporary clone was found: exit 1, rule github-pat |
| 2026-12-16 read-only state (historical) | `scratch/baseline.txt` and `scratch/after-state.txt` matched on status, HEAD, branches, tags and remote refs. Both files stayed in the git-ignored scratch folder and are absent from the fresh history |
| 2026-12-16 leak check (historical) | 0 matches for 89 private-class blocklist terms, private addresses, secret patterns and home paths across the packet and its work files |
| 2026-12-16 packet validation (historical) | `validate.sh --strict` printed `RESULT: PASSED` |
| 2026-12-16 closing alignment (historical) | Report-only run `20261216T162306Z` on `bd1b2ea` against origin/main, copied to `scratch/alignment-report.md`. 0 findings. The battery fired S14 and S15 and passed 2 rows, and 20 were not applicable in this checkout. It ran battery-only because the lane prompts need a review persona file this repository does not ship. The strict validation row above covers the packet itself |
| App build, gates and install | Not applicable. This packet changes no app code or test |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. Image and audio contents were not read. Asset paths were checked by name only, and an OCR pass needs its own operator approval. The fresh-tree scan reads binaries as bytes and finds the guide image metadata from its embedded certificate text.
2. Option (b) cannot remove the 52 orphan commits by itself. GitHub support has to purge them. Moot since the repository restart replaced the public repo with fresh history.
3. The AI Systems mirror carries the same files in its own history, and only a separate AI Systems decision can change that.
4. The 2026-12-16 scan work products live only in the git-ignored `scratch/` folder and are absent from the fresh history. The tracked proof at closure is `fresh-tree-scan.md`.
5. The blocklist matching is substring based and case sensitive, so a new term inside an already triaged file passes while its count does not grow. The done-check closes that gap for the recorded findings only within subset semantics.
6. The colleague-name leg of the fresh-tree scan re-derives its seven names from the unreachable commit `aa87809` and matches whole words case-insensitively. A fresh clone that lacks that object skips the leg, and binary assets are read as bytes so short names produce byte coincidences.
<!-- /ANCHOR:limitations -->
