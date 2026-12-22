---
title: "Tasks: Start tracking changelogs for the sk-cli-skilled-transcriber skill and the Skilled Transcriber fork app"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "changelog tracking tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Start tracking changelogs for the sk-cli-skilled-transcriber skill and the Skilled Transcriber fork app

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

`C` is `.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py`, run from the AI Systems root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the repository at `85782c0` (`~/transcriber-recovery/060`). Verify: `git log --oneline -1` prints `85782c0`.
- [x] T002 Read the log since v1.1.3.0 (`git log 572a07d..85782c0`). Verify: `wc -l` prints 118.
- [x] T003 Read the app version carriers (`transcriber-app/scripts/build_native_app.sh`, `transcriber-app/fork/UPSTREAM.json`). Verify: `DEFAULT_APP_VERSION="0.8.6"` and tag `v0.8.6`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Write the skill entry (`changelog/v1.1.4.0.md`). Verify: `C` prints `PASS`.
- [x] T005 Set the skill version (`SKILL.md`). Verify: `grep -n '^version' SKILL.md` prints `version: 1.1.4.0`.
- [x] T006 Add the row (`changelog/README.md`). Verify: `grep -c v1.1.4.0 changelog/README.md` prints 1.
- [x] T007 Write the app README and first entry (`transcriber-app/changelog/`). Verify: `C` prints `PASS` for both.
- [x] T008 Link the app changelog (`transcriber-app/README.md`, `README.md`). Verify: `grep -n 'transcriber-app/changelog\|(changelog/)' README.md transcriber-app/README.md` prints the new lines.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the shape checker over both folders. Verify: `SUMMARY files=9 pass=9 fail=0`.
- [x] T010 Run the voice scan on each new file (`hvr_scan.py`). Verify: `hard blockers: 0` each.
- [x] T011 Check the patch on a clean clone (`~/transcriber-recovery/scratch/060.patch`). Verify: `git apply --check` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
