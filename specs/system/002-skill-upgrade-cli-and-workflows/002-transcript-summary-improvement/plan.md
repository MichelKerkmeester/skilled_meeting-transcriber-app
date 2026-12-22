---
title: "Implementation Plan: Phase 2: transcript-summary-improvement"
description: "Write one on-demand reference with the improvement workflows for one meeting, proven on a real clip, and route improvement requests to it."
trigger_phrases:
  - "transcript summary improvement plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 2: transcript-summary-improvement

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown skill reference, shell and Python one-liners |
| **Framework** | sk-doc skill format, `transcriber-cli` 0.8.6 |
| **Storage** | Reads `transcriber.db` read-only; writes notes through `update-notes` only |
| **Testing** | The documented reading-copy command on a clip of one meeting, the router |

### Overview
Create `references/improving-meetings.md` with five workflows: check, reading copy, model comparison, speaker names and summary review. Route an `IMPROVE` intent to it. Prove the reading copy on a real clip and the routing with the router's own selection logic.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The clip run prints the right name with the dictionary and the misheard form without it
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
On-demand skill reference

### Key Components
- **`references/improving-meetings.md`**: the workflows. Without it the 2026-12-01 speaker procedure lives only in one conversation.
- **`ROUTER.md` `IMPROVE` intent**: without it "improve the transcript" scores on no intent and loads nothing.

### Data Flow
The agent reads the meeting through `meetings get`, checks it, optionally transcribes the saved recording to `$TMPDIR` with the exported dictionary, compares, then writes a corrected summary through `update-notes` after saving the original, and reads it back.
<!-- /ANCHOR:architecture -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup copies `ROUTER.md` and `SKILL.md` to `scratch/`. Implementation writes `references/improving-meetings.md` and edits the router and skill. Verification runs the reading-copy command on a clip and the router on an improvement request. The ordered work is in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Run the documented reading-copy command on a 70 s clip of one meeting with and without the exported dictionary: the right name with, the misheard form without. Run the router's selection function on "improve the transcript and summary of my last meeting": it selects the new reference.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

Phase 1's reference, phase 3's `scripts/vocabulary.py export` for the dictionary file, `afconvert` and `python3` from macOS for the clip. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a workflow step proves unsafe or the validator fails. Delete `references/improving-meetings.md` and restore `ROUTER.md` and `SKILL.md` from the copies kept outside the repository in `context/spec-scratch/` (git-ignored).
<!-- /ANCHOR:rollback -->

---
