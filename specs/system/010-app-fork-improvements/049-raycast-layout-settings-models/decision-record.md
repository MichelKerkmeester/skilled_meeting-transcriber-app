---
title: "Decision Record: Phase 49: raycast-layout-settings-models"
description: "Records the supersession of this packet by 093-settings-modal, 056-raycast-models-list and 054-raycast-shared-search, which replaced its main layout on purpose."
trigger_phrases:
  - "049-raycast-layout-settings-models operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/049-raycast-layout-settings-models"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Recorded the supersession by 093, 056 and 054"
    next_safe_action: "The operator may reverse ADR-001"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recb-lane-049"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 49: raycast-layout-settings-models

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: This packet closes as superseded by 093, 056 and 054

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, the operator may reverse it |
| **Date** | 2026-12-18 |
| **Deciders** | The recB lane session, closing the packet records and recording the replacements made by the later packets |

---

### Context

All six criteria of this packet were Met in the clone at 4391285 on 2026-12-12 (the gate passed twice at 2089 tests in 194 suites and the build printed its `ok` line), and the work landed through later packets. Those packets replaced the main layout on purpose: 093-settings-modal replaced the 190 point section list and its section menu with a separate Settings window of eight toolbar tabs and one toolbar search, 056-raycast-models-list (restated by 071) replaced the category-at-a-time model groups with one searchable Models list and a detail pane, and 054-raycast-shared-search replaced the per-screen search recipe with `TranscriberSearchBar` and `TranscriberSearchField`. 074 moved `transcriber-app/` to `app/` and 078 renamed the product. The open question about Command-comma is answered by 093: Settings is its own window.

### Decision

**We chose**: close this packet as superseded, keeping every criterion row Met with its observed evidence, and record the later packets and the code that replaced the area here instead of marking the rows Superseded.

**Why not mark the rows Superseded**: the rows record what was observed in the clone on 2026-12-12. Marking them Superseded would erase the evidence that the work was built, gated twice and reviewed, which the later packets built on.

**Still-live items implemented by the recB lane on 2026-12-18** (the audit named them as open at HEAD): the dead section-list API is removed (`SettingsSearchPage`, `SettingsSearchIndex.pages`, `SettingsPageSearch.compactPlaceholder` and `compactScope`, the unused `SettingsPageLayout` properties, `SettingsFormMetrics.resultChevronSize`, `SettingsDestination.symbol`, their call sites in `settings-view.swift` and `models-view.swift`, the stale comments there and the dead assertions in `settings-section-list-tests.swift`), and the 23 playbook files plus the catalog entry that still described the retired section list are reworded to the Settings window toolbar tabs. The untested result scroll (`settings-view.swift:506-516`) is recorded as an operator manual check, because no honest logic test can drive a `ScrollViewProxy` scroll.

### Consequences

**What improves**:
- The records name the later packets and the code that replaced this packet's main layout
- No dead API and no stale playbook wording remains from the retired list

**What it costs**:
- The patch artifact `scratch/049.patch` is gitignored and absent, so the hand-back check cannot re-run. The code is verified at HEAD instead

**Risks**: none known.

### Implementation

**What changes**: spec.md Status and the Command-comma open question, the acceptance-criteria.md metadata and closure statement, implementation-summary.md, and this record.

**How to roll back**: set the Status rows back and remove this record.
<!-- /ANCHOR:adr-001 -->
