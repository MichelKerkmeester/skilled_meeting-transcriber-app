---
title: "Acceptance Criteria: App performance"
description: "The criteria that decide whether the performance packet may close."
trigger_phrases:
  - "app performance acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: App performance

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded` row names an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/130-app-performance`
**Level:** 2
**Status:** Open, the budget has not run in its present version
**Date:** 2026-12-22
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given the gate, When a count passes its stored value or instructions pass it by 20 percent, Then the suite fails, and at 10 percent it warns | The first version, run without PF-01 on `w130`, failed on the count and on instructions. The warning was not seen. The present version has not run | Unmet | - | - |
| AC-002 | REQ-002 | Given a paused recording, When it is sampled 20 times, Then nothing is announced, and seek, end and rewind work | `MeetingPlaybackModelTests`, passed on `w130`. The change is in this tree, where they have not run | Unmet | - | - |
| AC-003 | REQ-003 | Given the budget run, When it measures, Then its home is a temporary folder and nothing is heard | The home check in the test and the silent fixture. The zoom and view of the budget stay in the memory of its process. The present version has not run | Unmet | - | - |
| AC-004 | REQ-004 | Given a busy machine, When the budget runs five times, Then all five pass | Not run in the present version. Of the first version three runs passed | Unmet | - | - |
| AC-005 | REQ-005 | Given the later slices, When each item lands, Then it lowers the values it names or is closed with a reason | Budget values at each landing | Unmet | - | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

The tree with slices 0 to 4 and 6 has not been built or measured. PF-05 and PF-11 second half are open.
<!-- /ANCHOR:closure -->
