---
title: "Decision Record: Phase 32: design-pass"
description: "The operator decisions of 2026-12-09 that shaped the design pass, and how the fork delta list was updated without rewriting lines of earlier phases."
trigger_phrases:
  - "design pass decision record"
  - "032-design-pass operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/032-design-pass"
    last_updated_at: "2026-12-10T05:00:00Z"
    last_updated_by: "implementer"
    recent_action: "Recorded the operator decisions and the delta list decision"
    next_safe_action: "The orchestrating session runs the zoom review leg"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "impl-032-design-pass"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 32: design-pass

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

ADR-001 and ADR-003 are decisions taken as recommended, because no brief covered them. ADR-002 records the zoom mechanism the operator's "Full rem" answer asked for. The operator's answers are in the Operator Decisions table below.

---

<!-- ANCHOR:adr-001 -->
## ADR-001: The delta list gains the design-pass lines by hand

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, taken as recommended |
| **Date** | 2026-12-10 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-001-context -->
### Context

The brief asked to regenerate or check `transcriber-app/fork/conversion/fork-delta.txt` with the fork's own delta tool. That tool is `logic_diff.py --old-dir <upstream> --new-dir transcriber-app --write`, the same call `fork.sh repin` makes. Run against the cached upstream tree it lists 111 lines that the file does not hold. Those lines name the speaker and chat files of earlier phases, so the file was already behind before this phase.

### Constraints

- Every line of earlier phases must stay as it is
- Only this phase's changes may land
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: add the 13 design-pass lines in sorted position and check them against the tool's output instead of writing the tool's output over the file.

**How it works**: the file keeps all 90 earlier lines. Each of the 13 added lines is in the tool's output, and every line of the file is in the tool's output.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Hand edit, checked against the tool** | Changes only this phase's lines | The file stays behind for earlier phases | 8/10 |
| Write the tool's output over the file | The file equals the tool | Adds 111 lines that belong to other phases, outside this scope | 4/10 |

**Why this one**: the scope lock allows only the design-pass lines.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- The design-pass files are listed, so a later `repin` compares them

**What it costs**:
- The 111 missing lines stay missing. Mitigation: they are reported to the operator as an open item for the phase that owns them

| Risk | Impact | Mitigation |
|------|--------|------------|
| A later repin misses an upstream change in an unlisted file | M | The report names the gap |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The 13 files differ from upstream now |
| 2 | **Beyond Local Maxima?** | PASS | Two options compared above |
| 3 | **Sufficient?** | PASS | The tool reports every added line |
| 4 | **Fits Goal?** | PASS | The scope lock |
| 5 | **Open Horizons?** | PASS | A full regeneration stays possible later |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `transcriber-app/fork/conversion/fork-delta.txt` gains 13 lines

**How to roll back**: `git apply -R scratch/032.patch`
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Zoom through one observable factor read by rem-based tokens

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-10 |
| **Deciders** | The operator chose "Full rem"; an Opus high design worker wrote the mechanism |

---

<!-- ANCHOR:adr-002-context -->
### Context

The operator asked for browser-style zoom of the whole main window with Command =, Command - and Command 0, and chose "Full rem": every size becomes a base value times one root factor. Three constraints bind: 100 percent must look exactly as before, a zoom change must not lose view state, and the embedded AppKit views must scale too.

### Constraints

- Rebuilding the root view with a new identity is ruled out, because it resets drafts, scroll offsets and the terminal
- The menu bar popover, the notch pill and the floating indicators stay at 100 percent
<!-- /ANCHOR:adr-002-context -->

---

<!-- ANCHOR:adr-002-decision -->
### Decision

**We chose**: one observable `TranscriberZoom` model (`TranscriberTheme.zoom`) whose factor every theme token and every `rem(_:)` call multiplies, with a host-scoped exemption key for the surfaces that stay at 100 percent.

**How it works**: SwiftUI re-renders the views that read the factor, so no view is rebuilt and its state stays. The factor is `rawValue / 100`, which is exactly 1.0 at 100 percent, so every size is bit for bit what it was. AppKit embeds (the terminal, the notes editor, text fields) listen for `TranscriberZoomDidChange` and rescale in place. The level is stored in UserDefaults under `dashboard.zoom.v1`. The design is recovered at `~/transcriber-recovery/032z/rem-design.md`.
<!-- /ANCHOR:adr-002-decision -->

---

<!-- ANCHOR:adr-002-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Observable factor read by rem tokens** | State stays, 100 percent is exact, embeds scale | Large diff and more upstream merge conflicts, accepted by the operator | 8/10 |
| A scale transform on the root view | Small diff | Blurry text, wrong hit areas, no reflow | 3/10 |
| Rebuild the root with a new identity per level | Simple | Loses drafts, scroll offsets and the terminal | 1/10 |

**Why this one**: it is the only option that meets all three binding constraints.
<!-- /ANCHOR:adr-002-alternatives -->

---

<!-- ANCHOR:adr-002-consequences -->
### Consequences

**What improves**:
- The whole main window scales sharp, and the layout reflows

**What it costs**:
- Four weaker forms, accepted: native AppKit controls step through control sizes, the window minimum is capped at 90 percent of the screen, a zoom change clears an Agent terminal text selection, and scroll offsets stay in points while the top row shifts

| Risk | Impact | Mitigation |
|------|--------|------------|
| A size missed by the conversion stays fixed | L | The renders at 67, 150 and 200 percent and the reviews look for it |
<!-- /ANCHOR:adr-002-consequences -->

---

<!-- ANCHOR:adr-002-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for zoom |
| 2 | **Beyond Local Maxima?** | PASS | Three options compared above |
| 3 | **Sufficient?** | PASS | 100 percent renders 34 of 34 byte-identical, the process-wide state suite passes |
| 4 | **Fits Goal?** | PASS | The operator chose "Full rem" |
| 5 | **Open Horizons?** | PASS | Native controls can be replaced by drawn ones later |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-002-five-checks -->

---

<!-- ANCHOR:adr-002-impl -->
### Implementation

**What changes**:
- `zoom.swift` is new, `theme.swift` reads the factor, 88 more source files change, most of them to `rem` sizes, and `app-delegate.swift` adds the View menu items

**How to roll back**: `git apply -R scratch/032.patch`, which also removes the design pass
<!-- /ANCHOR:adr-002-impl -->
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: One patch for the whole phase against a rebuilt pre-032 snapshot

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, taken as recommended |
| **Date** | 2026-12-10 |
| **Deciders** | The recovery worker after the reboot |

---

<!-- ANCHOR:adr-003-context -->
### Context

A reboot at about 12:07 CET wiped `/private/tmp`, with the pre-032 snapshot and the zoom work folder in it. The zoom brief asks for one patch of the whole 032 change against the tree as it was before 032 began.

### Constraints

- The snapshot must be rebuilt from durable records only
- The rebuild must be proved, not assumed
<!-- /ANCHOR:adr-003-context -->

---

<!-- ANCHOR:adr-003-decision -->
### Decision

**We chose**: rebuild the snapshot as `02883c7` plus `phase2.patch`, `redesign.patch` with its `agent-terminal` marker, `p4.patch`, `p31.patch` and the two timeline rows the main tree held before 032, and take `scratch/032.patch` as the diff from it to the main tree.

**How it works**: the pre-image blob id of each of the 72 existing files the old `032.patch` changed matches the rebuilt snapshot, and the new patch applied to the snapshot leaves 0 differing files against the main tree.
<!-- /ANCHOR:adr-003-decision -->

---

<!-- ANCHOR:adr-003-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Rebuilt snapshot, one patch for the phase** | One reversible record, proved | The patch also carries the timeline row of the install, which no phase file owns | 8/10 |
| Keep the old design-pass patch and add a zoom patch | Smaller files | Two patches with an order, and the old one no longer reverses on the main tree | 4/10 |

**Why this one**: it is what the zoom brief asks for, and it reverses with one command.
<!-- /ANCHOR:adr-003-alternatives -->

---

<!-- ANCHOR:adr-003-consequences -->
### Consequences

**What improves**:
- `git apply -R --check scratch/032.patch` exits 0 on the main tree again

**What it costs**:
- AC-004, which named the 73 files of the first patch, is superseded by AC-013

| Risk | Impact | Mitigation |
|------|--------|------------|
| The snapshot differs from the lost one in a file 032 never touched | L | The pre-images of all 72 touched files match, and the files outside 032 equal the main tree |
<!-- /ANCHOR:adr-003-consequences -->

---

<!-- ANCHOR:adr-003-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The old snapshot is gone |
| 2 | **Beyond Local Maxima?** | PASS | Two options compared above |
| 3 | **Sufficient?** | PASS | 207 files, 0 differing |
| 4 | **Fits Goal?** | PASS | The zoom brief's patch rule |
| 5 | **Open Horizons?** | PASS | The rebuild recipe is in `scratch/state.md` |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-003-five-checks -->

---

<!-- ANCHOR:adr-003-impl -->
### Implementation

**What changes**:
- `scratch/032.patch` and `scratch/032.files` cover 207 files

**How to roll back**: the old files are kept at `~/transcriber-recovery/032z/old-032/`
<!-- /ANCHOR:adr-003-impl -->
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Document the work as phase 032 under `010-app-fork-improvements` | The operator's answer on 2026-12-09 | None | spec.md |
| Q002 | Keep white in light mode | The operator's answer on 2026-12-09 | None | REQ-001 |
| Q003 | Convert all 11 stock segmented pickers | The operator's answer on 2026-12-09 | None | REQ-001, REQ-005 |
| Q004 | Keep the dictionary keys | The operator's answer on 2026-12-09 | None | REQ-001 |
| Q005 | Fold the zoom work into phase 032 | The operator's answer on 2026-12-10 | None | spec.md |
| Q006 | Zoom the whole window, like a browser | The operator's answer on 2026-12-10 | None | REQ-008, REQ-010 |
| Q007 | Full rem conversion | The operator's answer on 2026-12-10 | None | ADR-002 |
| Q008 | Remember the level | The operator's answer on 2026-12-10 | None | ADR-002 |
| Q009 | Build now on the main tree | The operator's answer on 2026-12-10 | None | spec.md |
| Q010 | Apply the People UI design patch | The operator's approval on 2026-12-10, relayed by the orchestrating session | None | spec.md §3 |
| Q011 | The people UI patch joins the design pass, and the speaker picker also gets an Add "<name>" row that creates a person. | Not stated. | Q010 | tasks.md |
| Q012 | All six open P2 findings of the zoom review are fixed now, as one defect class, before the commits. | They share one defect class, zoom not reaching a surface, and the standing rule is to fix a defect class whole. | None | scratch/review-032.md |
| Q013 | The timing test in the speaker sources refresh suite is fixed before the commits, so the gate can be trusted. | It fails more often than it passes in full runs on a loaded machine. | None | scratch/state.md |
| Q014 | The 200 percent sidebar that drops its middle rows is rechecked against the tree before zoom and fixed only if zoom causes it. | Not stated. | None | scratch/review-032.md |
| Q015 | The stopped Add-person worker was resumed with its saved context instead of a fresh worker. | Not stated. | None | tasks.md |
| Q016 | Unsaved answers from other sessions are left out of the decision records. | Not stated. | None | decision-record.md |
| Q017 | The first OpenScale drops were blamed on the operator moving the Mac between networks, so OpenScale stayed the route. | The operator had disconnected the Mac from the internet a few times. | None | scratch/review-032.md |
| Q018 | The follow-up workers keep retrying OpenScale with at most two workers at a time. | Not stated. | None | scratch/review-032.md |
| Q019 | The Add-person row patch goes into the main tree as part of the design pass. | Not stated. | None | tasks.md |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each item uses the same id as its operator decision. The answers are quoted as the brief of 2026-12-10 gave them, from AskUserQuestion turns on 2026-12-09.

- Q001, 2026-12-09: "C) 010 new phase 032 (Recommended)"
- Q002, 2026-12-09: "Keep white in light mode"
- Q003, 2026-12-09: "Convert all 11 (Recommended)" <!-- source: claude:4f3cb37d-6792-43db-9db8-c4088f251047:toolu_01MSDWYFiQJPrKMs8W8fg6tn:2 -->
- Q004, 2026-12-09: "Keep them (Recommended)" <!-- source: claude:4f3cb37d-6792-43db-9db8-c4088f251047:toolu_01MSDWYFiQJPrKMs8W8fg6tn:3 -->
- Q005, 2026-12-10: "C) Fold into 032 design pass"
- Q006, 2026-12-10: "Whole window, like a browser (Recommended)"
- Q007, 2026-12-10: "Full rem"
- Q008, 2026-12-10: "Remember it (Recommended)"
- Q009, 2026-12-10: "Build now on the main tree (Recommended)"
- Q010, 2026-12-10: approved, as relayed by the TRANSCRIBER (8) session; no verbatim answer was relayed

The brief also records that every install needs the operator's go-ahead, and this phase installed nothing.

### Q011
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01SSUwurpXXEz7WW8xo7cWdH:0 -->

Question:
```text
Should the people UI patch go into the 032 design pass? I just sent you the renders. The speaker picker now grows to 8 rows and then scrolls, so the last row no longer gets clipped. It also works from the keyboard (Up, Down, Return, Escape) and marks the current person with a checkmark. Speaker labels show a menu chevron, and voice detail gets a "Voice samples" heading. Tests: 4 new tests pass. The full gate's only failure is the known cross-process flake, which passes when run alone. The People overview itself is unchanged.
```

Options:
```text
Approve (Recommended)
Approve, plus Add-person row
Hold
```

Answer:
```text
Approve, plus Add-person row
```

### Q012
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01EA5tWQQjTNzxNTZkSMYnP9:0 -->

Question:
```text
The 032 zoom review left six small P2 findings open: (1) thumbnail decode budgets are fixed pixels, so thumbnails blur at high zoom (fixing it touches memory budgets in several places); (2) chat message bubble padding in the separate ai-elements-swift package ignores zoom; (3) the Feedback window opens at its 100% size at high zoom; (4) a sheet's minimum size can exceed its presenting window at high zoom (inferred, not seen); (5) the Granola import guide bitmap doesn't scale; (6) the Time Turner focus panel doesn't relayout if zoom changes while it's open (inferred). What should happen with them?
```

Options:
```text
Fix all six now (Recommended)
Fix 2 to 6, defer thumbnails
Defer all six
```

Answer:
```text
Fix all six now (Recommended)
```

### Q013
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01EA5tWQQjTNzxNTZkSMYnP9:1 -->

Question:
```text
The test at speaker-sources-refresh-tests.swift:158 waits 10 seconds for a renamed speaker to show in an open sources list. On a loaded machine it fails in full gate runs (2 of 3 on the merged tree today, and also on older trees without today's work), but it passes alone. What should happen with it before the commits?
```

Options:
```text
Fix the test now (Recommended)
Leave it, note it
```

Answer:
```text
Fix the test now (Recommended)
```

### Q014
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01EA5tWQQjTNzxNTZkSMYnP9:3 -->

Question:
```text
In the 200% zoom renders at a 1225x800 window, the sidebar drops its middle rows. An earlier worker judged this to predate zoom, but nobody has rechecked that. What should happen?
```

Options:
```text
Recheck, fix if zoom-caused (Recommended)
Fix it either way
Leave it
```

Answer:
```text
Recheck, fix if zoom-caused (Recommended)
```

### Q015
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01LrzoQb3aqBNz2a3nKBt74v:0 -->

Question:
```text
The Add-person row worker stopped when the session restarted. It finished the code, the 19 new tests (red with 49 issues, then green) and 26 mutants, all kept in ~/transcriber-recovery/addperson. It had not yet run the full gate, the renders, the build or the patch. How should it continue?
```

Options:
```text
Resume the same worker (Recommended)
Fresh worker on the clone
I finish it myself
```

Answer:
```text
Resume the same worker (Recommended)
```

### Q016
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01LrzoQb3aqBNz2a3nKBt74v:2 -->

Question:
```text
Earlier sessions left answers that were never saved to a decision record: daa8b8f3 (19), 62a9e7bd (11), 4f3cb37d (10 left: earlier install answers and the meeting speaker names) and 886692ef (1). What should happen with them?
```

Options:
```text
Leave them (Recommended)
Adopt 4f3cb37d installs only
Review each session
```

Answer:
```text
Leave them (Recommended)
```

### Q017
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01SZa296FWXJPfewWHKpCXdU:0 -->

Question:
```text
OpenScale keeps closing connections mid-run: all three DeepSeek V4.1 Flash max workers (timing test, preview budgets, sidebar) were cut off with "other side closed" after their first two tool calls, and none changed a file. A one-line canary does get through, so the plan is reachable but long sessions drop within seconds. How should the follow-up workers run?
```

Options:
```text
Same model on opencode-go (Recommended)
Same model on vibe
Wait for OpenScale
```

Answer:
```text
i moved and disconnected mac from internet couple times, so not a openscale issue. connection will be stable now
```

### Q018
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01BgABVkdLUevPaNSQrR92zt:0 -->

Question:
```text
With the network stable (ping to 1.1.1.1: 0% loss, 7 to 33 ms), OpenScale still cuts streams mid-answer. I sent the same prompt ('count 1 to 200') to both routes at 18:12. OpenScale was cut off ('other side closed') after about 60 to 97 numbers on all four retries, while the same model on opencode-go finished cleanly. The three relaunched workers also died the same way between 18:10 and 18:11, and none changed a file. How should the follow-up workers run?
```

Options:
```text
opencode-go for now (Recommended)
vibe for now
Keep retrying OpenScale
```

Answer:
```text
keep retrying, but only 2 agents, no more
```

### Q019
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01HVw9JhftENUjz8KBiWVPKi:0 -->

Question:
```text
I just sent three renders of the new Add row in the speaker picker. (1) A new name shows Add "Quillan Voss" in place of the 'no one matches' line, at the same popover height. (2) A partial match lists the person first and Add "Mira" below it; the arrow key reached Add. (3) An exact existing name shows only that person and no Add row. Choosing Add creates the person and names the label in one write; a taken name shows 'Someone already has that name.' I checked it myself: the 18-file patch is byte-identical on a fresh clone, the full gate passed 1762 tests, the 100% renders are 34 of 34 identical and the build is ok. Should it go into the main tree?
```

Options:
```text
Apply it (Recommended)
Change the look first
Hold
```

Answer:
```text
Apply it (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
