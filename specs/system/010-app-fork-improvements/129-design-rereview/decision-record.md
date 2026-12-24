---
title: "Decision Record: Design re-review and approved changes"
description: "The operator chose all twelve changes to older boards, three layout changes and Command-6 for Widgets. Further records cover the Widgets page, the narrow Meetings page, one owner per file and who builds what."
trigger_phrases:
  - "design rereview decisions"
  - "operator answers widgets page"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/129-design-rereview"
    last_updated_at: "2026-12-22T07:30:00Z"
    last_updated_by: "design-planner"
    recent_action: "Recorded the operator answers and the build decisions"
    next_safe_action: "Check the landed head, then build slice A0"
    blockers: []
    key_files: []
    completion_pct: 5
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.4 -->
# Decision Record: Design re-review and approved changes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Build all twelve changes to older boards

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Operator |

### Context

Twelve proposals changed an approved board or added a page. The operator was asked on 2026-12-22 in three questions with twelve options, each recommended by the planner.

### Decision

The operator chose every option. In the words of the answers:

1. Meetings screens and overlay: "Honest no-mic message, Move and Ask once, Remove the stats row, Show the capture mode"
2. Board and widgets: "New Widgets page, Shorter task rows, Square ticks everywhere, Named widget options"
3. Other pages: "One Dictations header, Amber Unsaved mark, Return edits email, Dim unused Cancel"

The answers replace the older boards only where they differ:

| Id | The operator chose | Item | Board rows replaced |
| --- | --- | --- | --- |
| O-01 | "New Widgets page" | A3-10, F-02 | Preview screen in the Widgets boards, sidebar rows |
| O-02 | "Honest no-mic message" | E-12 | `mock-veil/Meeting-Blocked`, one sentence |
| O-03 | "Move and Ask once" | A3-11, B-13 | bar of the wide `audit-browse` boards |
| O-04 | "Remove the stats row" | A3-12, B-14 | figures row of all `audit-browse` boards |
| O-05 | "Show the capture mode" | B-15 | `audit-browse/Today`, one label |
| O-06 | "Named widget options" | F-14 | `redesign-1221/Widgets-Gallery-NarrowSelected` |
| O-07 | "Shorter task rows" | F-15 | row height in `redesign-1221/Board-Loading-*` |
| O-08 | "Square ticks everywhere" | F-16 | circles in `mock-veil/Board-*` |
| O-09 | "One Dictations header" | J-11 | `audit-experimental/Dictation` |
| O-10 | "Amber Unsaved mark" | A2-08 | `redesign-1221/Templates-Clean-Edited` |
| O-11 | "Return edits email" | J-12 | `mock-header-edit/People-Selected` |
| O-12 | "Dim unused Cancel" | A2-09, I-06 | unchanged `redesign-1221/Templates-Clean-*` |

### Alternatives Considered

| Option | Why not |
|--------|---------|
| Keep the older boards | The operator chose the changes |
| Build only the small ones | The operator chose all twelve, the page included |

### Consequences

Nobody restores the board rows in the table. Everything else on those boards stays approved.
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Show the widget boards on a page of their own

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Operator |

### Context

The boards a person arranges are drawn only inside the editor in Settings. The operator chose "New Widgets page" and left its place and states to the plan.

### Decision

A Widgets row stands in the Library section directly under Board and takes Command-6. Dictations, Insights and Chat move to Command-7, 8 and 9. In the words of the answer: "Command-6 for Widgets". The recommendation was "No number shortcut". The page shows the stored board live, with Edit widgets always in sight. Below 640 points the tiles reflow in reading order. The page and the editor share one store, and stored data that cannot be read is kept until the person starts over.

### Alternatives Considered

| Option | Why not |
|--------|---------|
| A third segment beside Meetings and Board | Widgets are not a view of meetings, and the switch would no longer fit the narrow row |
| No number for Widgets | It was recommended so that no key moves. The operator chose Command-6 |
| A window or a desktop overlay | No review and no answer asks for one |
| Keep Preview screen in Settings | It shows the same board without working controls |

### Consequences

Three row numbers change, and the changelog and the Shortcuts page say so. A person can move the row, and its number follows. The reflow and "Start over…" are defaults to confirm.
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: Keep Move and Ask in the bar of the narrow Meetings page

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Design planner, default open to the operator |

### Context

"Move and Ask once" drops them from the bar. The narrow page has no action row, so both would be left only in a menu there.

### Decision

Wide pages show them in the action row only. The narrow page shows them in the bar only. Privacy and the date menu stay in the search row at every width.

### Alternatives Considered

| Option | Why not |
|--------|---------|
| Drop them from every bar | A common action would be hidden, against the standing rule |
| Add the action row to the narrow page | It costs a row where height is short |

### Consequences

Each action still appears once at every width. A test counts them.
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: Give each file one owner and split the builders by risk

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Design planner, default open to the operator |

### Context

Twelve slices run at the same time after the shared parts have landed.

### Decision

The foundations (A0) land alone. No file has two owners in one stage after that. Sonnet 5.6 medium builds, and Opus 5.6 medium takes the seams (A3), the notes editor (D) and the items on state, concurrency, stored data or consent: A2-06, B-04, C-01, C-06, F-02, F-06, F-07, G-09, I-05, J-05, L-02 and M-03. The final design review is Opus too.

### Alternatives Considered

| Option | Why not |
|--------|---------|
| One builder for everything | Too slow, and one context cannot hold it |
| Opus for every item | Most items are drawing and copy with a clear target |

### Consequences

Work in a file one does not own becomes a request in the handoff.
<!-- /ANCHOR:adr-004 -->

---

<!-- ANCHOR:adr-005 -->
## ADR-005: Merge the two whole-app reviews into the slices

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Design planner, default open to the operator |

### Context

The operator widened the task on 2026-12-22: "Also improve general ui layout balance and design system in general". Two reviews brought 12 layout items and 23 design system items.

### Decision

Shared causes go into a new first slice (A0), the rest into the slice that owns the file, and one page grid and one token table stand in `slices.md` section 2. Three proposals reversed an approved board and went to the operator first, see ADR-007.

### Alternatives Considered

| Option | Why not |
|--------|---------|
| A packet of its own for the design system | The same files would be edited twice, and the shared causes must land first |

### Consequences

A0 adds one landing before the others. If time is short, the visible focus and the zoom repairs come first.
<!-- /ANCHOR:adr-005 -->

---

<!-- ANCHOR:adr-006 -->
## ADR-006: Commit Veil code apart and keep the names it uses

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Design planner, default open to the operator |

### Context

Code ported from Veil may reach no remote before the written grant. The design system review wanted some renames and deletions in one commit.

### Decision

A commit that touches a Veil file holds nothing else and carries `Veil: held back`. Shared names that a Veil file uses stay as forwards until the hold is lifted, so Z-07 takes two commits. Files that need the padded label of packet 121 are listed in the handoff.

### Alternatives Considered

| Option | Why not |
|--------|---------|
| One commit per item | It would put public work behind the hold |
| Remove old names at once | Held-back files would no longer compile |

### Consequences

More, smaller commits. A last cleanup of the forwards waits for the grant.
<!-- /ANCHOR:adr-006 -->

---

<!-- ANCHOR:adr-007 -->
## ADR-007: Build the three layout changes to approved boards

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Operator |

### Context

The layout review proposed three changes that reverse an approved board. The operator was asked on 2026-12-22 in a second round, with all three recommended.

### Decision

The operator chose every option: "Same bar order everywhere, Align the meeting title, Templates list margin". The bar stands before the path on the meeting page, the title starts where its text starts, and the Templates list starts at 12 points like the Settings list.

| Id | The operator chose | Item | Board rows replaced |
| --- | --- | --- | --- |
| N-01 | "Same bar order everywhere" | C-20 | row order in `mock-meeting/Notes`, `Transcript`, `Recording`, `Processing` |
| N-02 | "Align the meeting title" | C-17 | 38 point step in `mock-meeting/Notes` and `mock-notes-editor/Editor` |
| N-03 | "Templates list margin" | I-07 | list inset in `redesign-1221/Templates-Clean-*` |
| Key | "Command-6 for Widgets" | A3-10, H-08 | numbers in any sidebar board that draws them |

### Alternatives Considered

| Option | Why not |
|--------|---------|
| Keep the boards as drawn | Ask and Back swap places when a meeting opens, and the title drifts from its text on wide windows |
| Only stop the title step from growing | It was the plan until the answer came, and C-17 now replaces it |

### Consequences

Nobody restores these rows. Everything else on those boards stays approved. All meeting page and Templates pictures are taken again.
<!-- /ANCHOR:adr-007 -->
