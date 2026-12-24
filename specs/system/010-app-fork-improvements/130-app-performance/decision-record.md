---
title: "Decision Record: App performance"
description: "The budget measures in a process of its own. Its instruction values are those of the debug build and its counts stand at their goal."
trigger_phrases:
  - "app performance decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/130-app-performance"
    last_updated_at: "2026-12-22T21:00:00Z"
    last_updated_by: "performance-builder"
    recent_action: "Moved the budget to the counters of the merged tree"
    next_safe_action: "Build the merged tree and record every stored value"
    blockers:
      - "No build of the merged tree yet"
    key_files: []
    completion_pct: 20
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.4 -->
# Decision Record: App performance

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: The budget measures in a process of its own

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Builder, default pending operator |

### Context

The gate runs all its suites in one process, side by side. Instructions, counters, memory and the zoom belong to that whole process, so a figure taken there would hold the work of other suites.

### Decision

The gate's test starts the same test bundle once more, filtered to this suite, with `HOME` and `CFFIXED_USER_HOME` set to a temporary folder, and judges there.

### Consequences

- The figures repeat within a few percent on a loaded machine, and no other suite sees the zoom or the counters change.
- The gate runs about two and a half minutes longer on a loaded machine.
- A runner that cannot be started again fails the test with its log.
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Instructions as measured in the debug build, counts at their goal

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Plan, carried by the builder |

### Context

Most counts of the plan were goals when the budget was first written. The tree of packet 129 has since brought PF-02, PF-03 and PF-10.

### Decision

Instruction values are stored as measured. Counts stand at their goal, because PF-03 and PF-10 are in the tree: 0 connections and one refresh. A count without a counter in the tree has no limit, and the test names the item that brings it. Connections and searches are judged by their main thread part, where work delays a drawing. A step of only a few million instructions gets 5 million of room above its stored value. The memory limit is 20 MB of growth over 50 meetings, the plan's proposal, after growth of 2 to 8 MB was measured.

### Consequences

- Every stored instruction value is older than the tree and is recorded again on it. The scroll of the list has none and is printed, not judged.
- A later item lowers its stored value in the same change.
- Work from other packets that moves a value needs the value recorded again, with the reason.
<!-- /ANCHOR:adr-002 -->
