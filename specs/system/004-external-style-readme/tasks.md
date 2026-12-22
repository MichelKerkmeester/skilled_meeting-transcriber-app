---
title: "Tasks: Skilled Transcriber external-style README"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "Skilled Transcriber external-style readme tasks"
importance_tier: "normal"
contextType: "documentation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Skilled Transcriber external-style README

<!-- SPECKIT_LEVEL: 1 -->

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
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the three public READMEs for their section order and register (`Product Owner/README.md`, `Prompt Improver/README.md`, `Media Editor/README.md`). Verify: `grep -nE '^#{1,3} '` lists numbered emoji H2s from Overview or Summary to Related Documents.
- [x] T002 Keep the old README (`scratch/README-before.md`). Verify: `ls scratch` printed `README-before.md`. The copy now sits in `context/spec-scratch/` (git-ignored).
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Write the front page (`README.md`). Verify: badges name `meeting-transcription-agent-cli-skill` and sections run 1 to 11.
- [x] T008 Remove the home folder path (`AGENTS.md`). Verify: `grep -c /Users/ AGENTS.md` prints `0`.
- [x] T009 Move the scratch copies of old references out of the packets (`context/spec-scratch/`). Verify: `find specs -path '*/scratch/*' -type f ! -name .gitkeep` prints nothing and `git check-ignore` matches the new path.
- [x] T010 Rewrite meeting details in the spec docs (`specs/system/`). Verify: a scan of `specs/` for every meeting title and participant name in the live library prints nothing, and every packet validates `RESULT: PASSED`.
- [x] T011 Split the specs (`.gitignore`, track READMEs, `.gitkeep` files). Verify: `git status --porcelain --untracked-files=all specs` lists only the six track files.
- [x] T012 Follow the folder rename (AI Systems `.gitignore`, `USER-GUIDE.md`). Verify: `git check-ignore -v` in AI Systems names the new line, and `git status` there lists nothing under the folder.
- [x] T013 Point the hook and export at the renamed folder (`config.json`), with Skilled Transcriber closed and a dated backup. Verify: `status.sh` prints `ok` for hook and export.
- [x] T014 Link the Skilled Transcriber repository and add an install step taken from it (`README.md`). Verify: `validate_document.py` prints `Total issues: 0` and every link answers 200.
- [x] T015 Voice pass by a fresh writer (`README.md`, `USER-GUIDE.md`, `specs/personal/README.md`, `changelog/v1.1.2.0.md`). Verify: `hvr_scan.py` shows no hard finding, every validator prints `Total issues: 0` (the guide keeps its file-type fallback warning), and every link and anchor resolves.
- [x] T016 Remove private names from the changelogs (`changelog/v1.1.2.0.md`, `changelog/v1.0.0.0.md`). Verify: a scan against every library title and participant name finds nothing, and each changelog validates with `Total issues: 0`.
- [x] T004 Add the release bullet (`changelog/v1.1.2.0.md`). Verify: `grep -c 'front page' changelog/v1.1.2.0.md` prints `1`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T005 Validate the README (`README.md`). Verify: `validate_document.py` prints `Total issues: 0`, exit 0.
- [x] T006 Scan it for private names (`README.md`). Verify: matching every custom word, folder name and participant name from the live library finds only the generic words `Daily`, `Data`, `com` and `Skilled Transcriber`.
- [x] T007 Check every command and link (`README.md`). Verify: each script's `--help` runs, every relative link resolves except `LICENSE`, which comes with publishing.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed: the privacy scan is clean
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
