---
title: "Decision Record: Phase 80: public-history-privacy-scan"
description: "Operator decisions and their verbatim answers for the public history privacy scan, the closure decision of 2026-12-18 on the fresh history, and the packet decisions that supersede or reshape a criterion."
trigger_phrases:
  - "080-public-history-privacy-scan operator decisions"
  - "history rewrite option chosen"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/080-public-history-privacy-scan"
    last_updated_at: "2026-12-18T21:00:00Z"
    last_updated_by: "recd-lane"
    recent_action: "Recorded the closure on the fresh history, the adapted done-check and the fresh-tree scan"
    next_safe_action: "None in this packet"
    blockers: []
    key_files:
      - "fresh-tree-scan.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recd-lane-2026-12-18"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Q6 answered 2026-12-16: option (b), rewrite history"
      - "Q004 decided 2026-12-18: close on the fresh history, the rewrite not needed"
---
# Decision Record: Phase 80: public-history-privacy-scan

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Install gitleaks with Homebrew for the read-only scan (spec Q1). | Not stated. | None | spec.md section 11 Q1 |
| Q002 | Choose the history option after the sanitized report exists. | Not stated. | None | spec.md section 11 Q6 |
| Q003 | Option (b): rewrite history with git filter-repo or BFG. The rewrite itself waits for its own go-ahead. | Not stated. The packet recommended option (c). | The recommendation of option (c) | spec.md section 11 Q6 |
| Q004 | Close the packet on 2026-12-18. The option (b) rewrite is not needed because the repository restart gave the public repo fresh history. Accept the fresh-tree scan as the record of what still matters on that history. | The old public repository was deleted and replaced with a fresh-history repository (108, parent goal D12), so rewriting the old history is moot. The fresh-tree scan proves the tracked tree at the closure head carries no untriaged private term. | The option (b) go-ahead asked of Q003 and the open option (b) state | fresh-tree-scan.md, implementation-summary.md closure section |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:packet-decisions -->
## Packet Decisions

| ID | Decision | Why |
|----|----------|-----|
| ADR-001 | AC-011 is superseded. The packet now adds `decision-record.md` and `implementation-summary.md` beside its seven planning files. | AC-011 was written for the planning stage. The scan stage needs the decision record that a Superseded row names and the summary the loop's landing check mirrors. No scan, install inside the repository, rewrite, archive or repository change ran. |
| ADR-002 | The main session ran the scans with count-only scripts instead of DeepSeek workers. | A worker that runs the scan reads raw hits through its own provider. The count-only scripts kept every raw name, title, address and secret in temp files outside the repository, so no model, including this one, read a raw secret value. D4 names DeepSeek as owner, so this is a recorded deviation. |
| ADR-003 | The run-time blocklist stays in its temp folder outside the repository until the option (b) post-change scan, then it is deleted. | Q3 deletes it after sign-off. Option (b) needs the same blocklist to prove the rewritten history has zero private hits. |
| ADR-004 | The option (b) rewrite and its go-aheads are closed as moot. Nothing is rewritten, backed up, force pushed, archived or made private on the old history. | The repository restart deleted the old public repository and published a fresh-history public repository under the new name (`specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license/spec.md:47`, parent goal D12 at `specs/system/010-app-fork-improvements/goal.md:55`). The old history is gone from every ref, the root is `7a448893` and the publish commit `6ebeae95` is its child, so the rewrite has nothing left to clean. |
| ADR-005 | `scripts/done-check.sh` is adapted to the fresh history. It never reads `origin/main` and no longer looks up this packet's Spec trailer, because the packet arrived inside 108's import. It proves on the checked ref that the packet documents exist, the pre-restart commits `aa87809` and `fad49d6` are unreachable from every ref, the history root is the recorded root, commit header addresses stay public forms, the recorded fresh-tree scan findings do not grow under subset semantics, this packet's own files carry no finding, no blocklist or raw hit file lives in the repository, every acceptance row is closed, and the working tree agrees with the checked ref. The blocklist is rebuilt at run time from the installed CLI into temp files outside the repository. | A check tied to the deleted history and to a landing trailer that the fresh history cannot carry fails for reasons outside the packet. The fresh-history properties are what still matter. |
| ADR-006 | The fresh-tree scan of the tracked files at the closure head `4e1192f5` is recorded in `fresh-tree-scan.md` with counts, file paths, commit ids and triage classes only. It also re-derives the seven colleague first names from the lines the unreachable commit `aa87809` removed and records their whole-word matches: four names match 0 files, three match 40 files (18 text and 22 binary), and only the two tracked docs `SKILL.md` line 8 and `feature-catalog/filing/filing-rules.md` line 8 are operator review while the fixtures, mockups and binary byte coincidences are harmless. The 2026-12-16 scan work products stayed in the git-ignored `scratch/` folder and are not part of the fresh history. | The old report is absent from the fresh history, so the tracked proof is one fresh scan with no raw matched value. Operator-review rows it finds (the two docs with the colleague first name, fixture addresses at live-mail domains and home-folder paths in files outside this lane's write authority) stay listed as operator items in `implementation-summary.md`. |
<!-- /ANCHOR:packet-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision.

### Q001

Question:
```text
May I install gitleaks with Homebrew
```

Answer:
```text
Install gitleaks (Recommended)
```

### Q002

Question:
```text
Which history option should 080 take
```

Answer:
```text
Decide after the report (Recommended)
```

### Q003

Question:
```text
I ran the q080 scan over the public fork's whole history. It found no live secret and no personal email. It did find three private groups: 7 colleague first names in older fork docs, an internal meeting title that exists only in history, and that same title in an orphan commit. GitHub still serves 52 of 67 old orphan commits by id, so rewriting the branches alone cannot remove them. Which option should 080 record?
```

Options:
```text
(c) Fresh repo (Recommended)
(a) Accept history
(b) Rewrite history
```

Answer:
```text
(b) Rewrite history
```

### Q004

The closure decision reached this lane as the recD dispatch of 2026-12-18, quoted here as received:

```text
080: close, the rewrite is not needed, because packet 108 restarted the public repo with fresh history. Adapt 080's done-check so it proves what still matters on the fresh history, with no Spec-trailer lookup on origin/main. Run one fresh private-term scan of the tracked files at HEAD with the patterns the packet used (emails, colleague names, home paths, secrets), write the sanitized result into the packet (counts and file paths only, never the matched private values), and record it. Close all three packets' records.
```

Answer:
```text
Closed on 2026-12-18. The rewrite is not needed and nothing is rewritten.
```

<!-- /ANCHOR:operator-answers-verbatim -->
