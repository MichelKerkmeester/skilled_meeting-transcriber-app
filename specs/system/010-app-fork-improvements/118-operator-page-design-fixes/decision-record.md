---
title: "Decision Record: Operator page design fixes"
description: "The decisions behind the header action bar placement, the surfaces that keep a footer bar, the Manual source badge for a hand-set email, the Last met fix and the Templates proportions."
trigger_phrases:
  - "operator page design fixes decision record"
  - "manual email source badge decision"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/118-operator-page-design-fixes"
    last_updated_at: "2026-12-20T16:00:00Z"
    last_updated_by: "n118-session"
    recent_action: "Recorded the lane decisions"
    next_safe_action: "Operator reviews the decisions in the running app"
    blockers: []
    key_files:
      - "app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift"
      - "app/muesli-native/sources/muesli-core/speaker-identity-store.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "n118-2026-12-20"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
# Decision Record: Operator page design fixes

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: The action bar joins the page header through one placement value

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-20 |
| **Deciders** | Operator (chose "Header on every page (Recommended)"), lane session |

### Context

The operator asked for the bar at the top of every page that uses it, as one header row under or merged with the page header, never two stacked bars, changed once in the shared component and host.

### Decision

**We chose**: a `MuesliActionBarPlacement` with `header`, `headerWithRule` and `footer`. `header` paints the page surface with no rule, so the bar and the search row or pane header beneath read as one block whose rule is the one already under that row. `headerWithRule` is for a page with no header row of its own, Templates and the Models pane, where the bar is the header and draws the rule itself. The Actions panel takes the same value and drops from the top-trailing corner.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **One placement value** | One change in the component, pages name a value, panel follows | Pages that host their own bar still move one block |
| A separate header component | Free shape | Two components for one bar, keys and panel wiring duplicated |
| Merge the bar into each page's search row | One row | Search rows differ per page and the bar would be rebuilt per page |

### Consequences

The list pages gain one consistent header block and the panel opens next to its trigger. The title shrinks because it now uses `calloutSemibold`, which also removes the double zoom scaling.
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Global search, the meeting page and the chat history column keep a footer bar

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-20 |
| **Deciders** | Lane session, under the brief |

### Context

The brief keeps the search modal's bar in place with a smaller title. The meeting page and notes editor follow approved boards that draw the bar at their foot, and the chat history column belongs to a surface a parallel lane is changing.

### Decision

**We chose**: `footer` placement for those three surfaces. They gain the smaller title from the shared component and keep their raised fill and top rule.

### Consequences

A document page and floating surfaces keep their approved anatomy. If the operator wants the meeting page bar on top too, it is one placement value per bar in `meeting-detail-view.swift`.
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: A hand-set email is the person's own identifier and its badge reads Manual

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-20 |
| **Deciders** | Lane session, the brief asked for the decision to be recorded |

### Context

The email must persist, show on the row, survive calendar re-sync, never be overwritten by calendar and be clearable. The store keeps person emails in `meeting_person_emails` with a source identifier, and calendar sync never deletes those rows.

### Decision

**We chose**: store the address under the identifier `manual-email:<person id>` through `setManualEmail`, read it first in `meetingPersonFacts`, exclude that prefix from the calendar name update, and show the source badge as "Manual" beside it. The sort order of sources is Contacts, Calendar, Manual, Local.

**Why the badge reads Manual**: the badge sits beside the email and tells where that address came from. A typed address that still read "Calendar" would claim a source it does not have and hide that sync will leave it alone.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Identifier row plus Manual badge** | Uses the existing tables, no schema change, survives sync by construction | One more source value in the sort |
| A new column on the person | Simple read | Schema change and a migration for one field |
| Keep the old badge | No new label | Misstates the source |

### Consequences

Clearing deletes the hand-set rows and the next email from Contacts or the calendar shows again. `manualEmailSurvivesCalendarSync` proves persistence across a reopen and a calendar reconcile.
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: Last met reads every meeting route, and Templates takes a quarter-width list

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-20 |
| **Deciders** | Lane session |

### Context

Last met read 20 Oct while the folded list showed 18 Dec. The count and folded list read participants, applied assignments and voiceprints, while Last met read voiceprints only. This was a real defect, not stale data. Templates read tight and left-heavy at 1440 by 900.

### Decision

**We chose**: `lastMeetingStartByPerson` takes the newest start over the same route union the count uses, and the row shows the later of that and the last voice sample. Templates sizes its list at 24 percent of the page, clamped between 270 and 320 points, caps the editor at `editorColumnMaxWidth` and centres it beside the list, with `spacing24` page margins and a `spacing16` top inset.

### Consequences

Last met never lags the folded list. Templates puts even margins on both sides of the editor at wide widths and keeps one capped, centred column in a narrow window.
<!-- /ANCHOR:adr-004 -->
