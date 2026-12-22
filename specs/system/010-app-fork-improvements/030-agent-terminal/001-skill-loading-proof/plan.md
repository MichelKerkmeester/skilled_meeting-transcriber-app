---
title: "Implementation Plan: Phase 1: skill-loading-proof"
description: "One idempotent shell recipe prepares a folder outside the repository, three Terminal.app launchers start each CLI there with a typescript, and the logs say whether the Skilled Transcriber skill was listed."
trigger_phrases:
  - "skill loading proof plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 1: skill-loading-proof

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | zsh and bash. Terminal.app, `open`, `script(1)` |
| **Framework** | None. The three agent CLIs are the subjects, not dependencies |
| **Storage** | None. A folder of links and two text files |
| **Testing** | Command evidence: `test -L`, `rg -ac` over the typescripts, `git status --short` |

### Overview
Change nothing in the repository. Prepare one folder with the skill linked three times, start each CLI in it with a typescript, and read the logs for the skill name. The recipe becomes the spec of the Swift preparer in phase 002.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `sed -n 2p SKILL.md` prints `name: sk-cli-skilled-transcriber`
- [x] `ls ~/.local/bin | grep -E '^(claude|opencode|pi)$'` prints all three names
- [x] The operator is at the Mac for trust and sign-in prompts

### Definition of Done
- [x] All acceptance criteria met
- [x] `cat scratch/result.txt` prints three lines, each `listed` or `not-listed`
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Prepared folder with links.

### Key Components
- **The prepared folder `F`**: holds `AGENTS.md`, `CLAUDE.md` with `@AGENTS.md` and three project skill folders. It is not under the repository, so no CLI loads the repository's own agent framework.
- **Three skill links**: `F/.claude/skills/sk-cli-skilled-transcriber`, `F/.opencode/skills/sk-cli-skilled-transcriber` and `F/.pi/skills/sk-cli-skilled-transcriber`, each a link to the skill root. A link keeps `scripts/` working, because they find files from their own path.
- **Three launchers**: each a `.command` file that runs `cd "$F" && script -q <log> zsh -l -i -c '<cli> "<prompt>"'`, opened with `open`, so Terminal.app owns the session as the app's sign-in launcher does (`claude-code-sign-in-launcher.swift:24-37`).

### Fallback per CLI
- **claude**: the documented plugin or add-dir option, from `cli-help.txt`.
- **pi**: its `--skill <path>` option, which the design read found in `--help`.
- **opencode**: its `debug config` listing of config sources, to see which skill path it reads.
A fallback is tried only after the plain launch printed no skill name, and its outcome goes in `result.txt`.

### Data Flow
The operator opens a launcher. The CLI starts in `F`, reads `CLAUDE.md` or `AGENTS.md` and its skill folder, and answers the one prompt. `script` writes the whole screen to a log. `rg` reads the log for the skill name.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state. Setup reads each CLI's help and writes the recipe. Implementation prepares the folder and launches the three CLIs. Verification reads the logs, writes `result.txt` and checks that no meeting content moved and the repository is unchanged.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | The recipe run twice on a scratch folder | `bash`, `test -L`, `diff` |
| Integration | Each CLI started in `F` lists the skill | Terminal.app, `script(1)`, `rg -ac` |
| Manual | The operator answers trust and sign-in prompts and reads the screen | Terminal.app |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| `claude` | External | Green: found in `~/.local/bin` | The claude line of `result.txt` says `not-listed` with the reason |
| `opencode` | External | Green: found in `~/.local/bin` | Same for opencode |
| `pi` | External | Green: found in `~/.local/bin` | Same for pi |
| Terminal.app and the operator | Internal | Green | Nothing runs without the operator at the Mac |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The proof is done, or a session read something it should not have.
- **Procedure**: Remove each of the three skill links with `rm`, then remove the folder with `rm -rf "$F"`, which does not follow links. Check that `ls SKILL.md` in the repository still prints the file. The repository needs no revert, because the phase changes none of its files.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | the three CLIs on `PATH` | Implementation |
| Implementation | the recipe and the three launchers | Verification |
| Verification | the three typescripts | phase 002 of the parent |
<!-- /ANCHOR:phase-deps -->

---
