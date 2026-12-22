---
title: "Implementation Summary: skill-loading-proof"
description: "claude, opencode and pi each list the Skilled Transcriber skill from a prepared folder outside the repository, so the Agent terminal can start any of the three there."
trigger_phrases:
  - "skill loading proof implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof"
    last_updated_at: "2026-12-09T08:35:00Z"
    last_updated_by: "skill-loading-proof"
    recent_action: "All three CLIs listed sk-cli-skilled-transcriber from the prepared folder"
    next_safe_action: "Plan phase 002, the terminal screen"
    blockers: []
    key_files:
      - "scratch/prepare-folder.sh"
      - "scratch/result.txt"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "skill-loading-proof"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: skill-loading-proof

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 001-skill-loading-proof |
| **Completed** | 2026-12-09 |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

claude, opencode and pi each list `sk-cli-skilled-transcriber` when started in `~/transcriber-agent-folder`, a folder outside the repository. The Agent terminal can start any of the three there and expect the skill, with no Swift written yet.

### Phase 1: skill-loading-proof

The folder holds `AGENTS.md`, a `CLAUDE.md` that imports it, and the skill linked into `.claude/skills/`, `.opencode/skills/` and `.pi/skills/`. A link keeps the skill's scripts working, because they find their library from their own path. `AGENTS.md` tells an agent not to open `meeting-notes/`, `local-settings.json` or `config.json` through the link, and pi's reply quoted that rule back.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `scratch/cli-help.txt` | Created | The help excerpts of the three CLIs |
| `scratch/prepare-folder.sh` | Created | The idempotent recipe that prepares the folder |
| `scratch/folder-path.txt` | Created | The prepared folder's path |
| `scratch/launch-claude.command`, `launch-opencode.command`, `launch-pi.command`, `launch-pi-go.command` | Created | One launcher per CLI, each recording the screen with `script` |
| `scratch/proof-claude.log`, `proof-opencode.log`, `proof-pi.log`, `proof-pi-credit-limit.log` | Created | The screen logs |
| `scratch/result.txt` | Created | One result line per CLI |
| `~/transcriber-agent-folder/` | Created | The prepared folder, outside the repository |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The help came first, then the recipe, the folder and the launchers. The operator sat at the Mac while each CLI ran in Terminal.app, and a watcher read each log for the skill name. claude listed it in its reply, opencode in its reply, and pi in its startup resources and its reply.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Launch through Terminal's `do script` with a leading space, not `open` on the `.command` file | The login shell swallowed the first typed character, so `open` ran a path with no leading `/`. A leading space absorbs that character. The Swift screen must not type its command into a fresh login shell for the same reason |
| Run pi on `opencode-go/deepseek-v4.1-flash` | pi's default model route stopped with "Dev Plan credit limit reached" before it answered, which says nothing about skill loading |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `rg -ac 'sk-cli-skilled-transcriber'` per log | claude 1, opencode 1, pi 1 |
| `result.txt` | 3 lines, all `listed`, 0 fallback lines |
| `find "$F" \( -name meeting-notes -o -name local-settings.json \)` | Prints nothing |
| `rg -ac 'transcriber-cli\|status.sh'` per log | 0 in every log, the credit-limit log included |
| Second run of `prepare-folder.sh` | `kept AGENTS.md`, `kept CLAUDE.md`, exit 0 |
| `git status --short \| wc -l` | 1, the untracked competitor research folder that predates this phase |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The link exposes the whole repository.** The skill root is the repository root, so an agent in the folder can reach `meeting-notes/` and `local-settings.json` through the link. Only `AGENTS.md` asks it not to. Phase 003's visible notice has to say so.
2. **pi's default route is out of credit.** A pi session started without `--model` cannot answer until that plan renews. The terminal screen should let the operator pick the model, or default to a route that has quota.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:operator-items -->
## Operator Items Left

- Confirm whether the phase 001 proof logs and `result.txt` still exist in the git-ignored scratch folder of the original checkout if that record needs to stand. They are outside this clone, and `.gitignore` excludes `specs/system/**/scratch/`.
- Re-point or re-prepare `~/transcriber-agent-folder` if the operator wants to use it: its three skill symlinks point at a folder that is gone on this Mac, so the linked `SKILL.md` does not resolve today.
<!-- /ANCHOR:operator-items -->
