---
title: "Acceptance Criteria: Phase 50: raycast-layout-chat"
description: "The criteria the Chat page change satisfies before it closes, each with evidence observed in the clone at 40385e5."
trigger_phrases:
  - "raycast layout chat acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 50: raycast-layout-chat

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/050-raycast-layout-chat
**Level:** 2
**Status:** Closed on 2026-12-18 in the recB lane as superseded by 070-chat-popover-redesign
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Chat page, When a person needs a chat control, Then it is still on the page | The 19b render shows @, context, presets, files, Skills, model and Send; 19d shows Stop with its `esc` cap; 19c shows the saved chats; history, New chat and the switch sit in the top bar; rename and delete stay in the history popover | Met | - |
| AC-002 | REQ-002 | Given the final tree, When the gate and build run, Then both pass | `W/r403/gate3.log` and `gate4.log`: `Test run with 2099 tests in 194 suites passed` (gates 1 and 2 hit only the known dictionary load flakes, green alone); `W/r403/build.log` prints the `ok` line | Met | - |
| AC-003 | REQ-003 | Given the page, When it is drawn, Then it uses the established numbers | 19 to 19d and 20: no page title, 48 point bar with hairline, the switch matching the meeting header (crop of 04 against 19b), one cap per shortcut, dropdown chips, `TranscriberEmptyState` on the empty index. the index list as the operator decided: search bar, day sections, 36 point rows, action bar (19c, 19e, 19f) | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it | Ten new tests in `chat-page-mode-tests.swift` (13 in the suite) passed in both gates | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and the records hold | `W/r403/render-after.log`: `wrote 114 pictures`; ten pictures copied; checkers 42, 0, 21 and 0; side-by-sides in `W/sbs403/` | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Closed on 2026-12-18 in the recB lane as superseded.

Every row is `Met` with evidence observed in the clone at 40385e5 on 2026-12-12 (the gate passed twice at 2099 tests in 194 suites and the build printed its `ok` line). The rows stay Met because they record what was observed at landing. The packet is superseded on purpose by 070-chat-popover-redesign, which replaced the Chat page with a separate chat window: `chat-terminal-page.swift` is deleted and `chat-popover-layout-tests.swift:405-415` asserts no source names the retired page, its mode switch or its tab route. The supersession is recorded in decision-record.md ADR-001. The recB lane updated `references/user-guide.md` on 2026-12-18 so it no longer documents the retired page. `TranscriberKeyedSegments` is deliberately not deleted: 107-component-library-reference records the operator's choice to merge the segment controls in a later packet. `scratch/050.patch` is gitignored (`.gitignore:41`) and absent, so the patch check cannot re-run.
<!-- /ANCHOR:closure -->
