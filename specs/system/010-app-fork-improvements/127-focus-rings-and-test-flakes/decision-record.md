---
title: "Decision Record: Focus rings and test flakes"
description: "The decisions behind the shared focus modality, its keyboard key set, and recording the two already-landed test fixes without duplicate changes."
trigger_phrases:
  - "focus rings and test flakes decision record"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/127-focus-rings-and-test-flakes"
    last_updated_at: "2026-12-22T00:10:00Z"
    last_updated_by: "w127-session"
    recent_action: "Recorded the one ring per tab row decision"
    next_safe_action: "Operator installs when idle and walks MUE-265 with macOS Keyboard navigation on"
    blockers: []
    key_files:
      - "app/native/sources/native-app/design-system/tokens/focus-modality.swift"
      - "app/native/sources/native-app/design-system/molecules/toolbar-tabs.swift"
      - "app/native/tests/transcriber-tests/design-system-atom-tests.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "w127-2026-12-21"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
# Decision Record: Focus rings and test flakes

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Fix custom focus rings at the shared design-system source with one input modality

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-21 |
| **Deciders** | Lane session, under the operator report |

### Context

Shared button styles draw rings from SwiftUI's `isFocused` environment. Clicking a button focuses it in SwiftUI, and a focusable tab container can make its child tab buttons all see `isFocused` true. The operator saw white rings persist on the Notes and Transcript tabs after mouse clicks. Per-view `.focusEffectDisabled()` patches hid some system rings but could not tell keyboard focus from pointer focus.

### Decision

**We chose**: one process-wide observable `TranscriberFocusModality` fed by a local `NSEvent` monitor and one pure `TranscriberFocusModalityLogic.showsFocusRing` rule. The shared button chrome, tab controls and every custom control that draws a ring read it. Pointer down sets pointer modality and clears every ring. Keyboard focus navigation keys set keyboard modality while typing in a field editor or text editor leaves it alone, and a fresh launch starts in pointer modality. Forced gallery focus still draws a ring.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Shared focus modality** | One source of truth, clears all rings at once, testable pure rules | One monitor at launch and each custom control reads the shared state |
| Per-view click tracking | No global state | Duplicated in every control and easy to miss, and does not clear sibling tab rings |
| Removing custom rings and relying on system ring | Less code | Loses the shared token ring, unselected tab ring and forced gallery focus |

### Consequences

Keyboard users still see the shared two point `accentText` ring. Mouse users never see a stuck ring. Each new custom focus ring must call the shared rule. Text fields keep their existing focus and caret behavior because editing focus is not a button ring.
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Treat the two 2026-12-20 test findings as verified at current paths

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-21 |
| **Deciders** | Lane session, under the lane brief |

### Context

The lane brief lists the zoom-global metrics test gate and the agent terminal guardrail hardening as open. History on this branch already carries `947b404e`, which gated `shareImageFixedPointsAtEveryZoom` behind the zoom global switch, and `98c2af91`, which hardened the foreground job fixture against termination notification posts and removed the fixed sleep. The identity cleanup renamed the environment variable, test paths and suite names.

### Decision

**We chose**: verify both fixes at the current `transcriber-tests` paths, record their line and commit evidence, and make no duplicate code change. Any gap found by verification would reopen work.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Verify and record** | Keeps the lane faithful to the actual head | Needs evidence in the summary and packet |
| Re-apply the fix | Looks symmetrical | Duplicate or conflicting edits on code already correct |

### Consequences

The lane commit scope stays focused on the focus ring fix, docs, playbook and renders. The summary records the existing evidence for both test items.
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: Close the review defects with responder roles, per-button tab chrome and rendered behavior tests

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-21 |
| **Deciders** | Lane session, under the independent review report |

### Context

An independent review found four defects in the first lane range. Typing a space in a text field flipped the modality to keyboard so a ring returned after a pointer-only flow such as Actions, type a query, Escape. Underline tabs computed the ring at container level and could lose it when a tab button held focus directly. The source-string tests passed even if an overlay ignored the modality. AC-003 was marked Met without the operator run, the doc comment described focus instead of keyboard focus, and AC-002 rested on a source check.

### Decision

**We chose**: classify the first responder in the pure focus rule. A field editor keeps only Tab for moving focus out, a text editor leaves the modality alone, and a launch starts in pointer modality. Underline tabs draw their ring from a per-button chrome, with a per-tab `@FocusState` plus the container focus state for the selected tab. Replace the source-string sweep with rendered pixel behavior tests for the shared chrome, the switch, sidebar, Insights, tag and tab controls, and share one pure Privacy explanation rule. Mark AC-003 Deferred to the operator and state keyboard focus in the stats line comment.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Responder roles and rendered tests** | Fixes typing at the event source, proves the overlay cannot silently drop gating, keeps selected-tab arrows and direct button focus visible | Adds a test host and pixel helper to the atom suite |
| Drop Space from the navigation set only | Smaller change | Still lets Return or arrows typed in a field flip the modality, and does not cover other typing keys |
| Keep source-string checks beside behavior tests | Cheap guard | Does not detect an overlay that reverts while the unused property stays in the file |

### Consequences

Typing in any text field or editor leaves the shared modality unchanged and Tab still moves on from a single-line field. A tab button focused on its own draws the shared ring, while the selected tab rings the row container focus. Rendered behavior tests fail if an overlay reverts to plain `isFocused`, AC-002 names that test, AC-003 is honestly deferred to the operator and the stale comment reads keyboard focus.
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: Close the round two review findings with editor Tab, per-button toolbar chrome and deterministic behavior tests

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-21 |
| **Deciders** | Lane session, under the second independent review report |

### Context

A second review of the round one fixes found no P0 or P1 and three P2 defects plus one note. Tab leaving a multi-line text editor still returned nil and left pointer modality, so the next keyboard-focused control showed no ring. The toolbar tab ring still read a container-level `isFocused` condition, so a tab button holding focus itself could miss its ring under Full Keyboard Access or VoiceOver. The rendered test rewrite left six files with no revert coverage and the Privacy view wiring untested, while the typing test's final assertion read the shared key window and could flake across parallel suites.

### Decision

**We chose**: treat Tab in both field and text editor responders as keyboard focus navigation while every other text-editing key stays out of the modality. Move the toolbar tab ring into `TranscriberToolbarTabButtonStyle` and its private chrome, with a per-button `@FocusState` plus the container focus for the selected tab. Extract the time link and recording indicator ring views and the Privacy control chrome so rendered pixel tests host them under pointer and keyboard modality, and host the notch quiet button style and the floating glass button in the same rendered check. Classify a first responder separately from an event, let `apply` take the classified responder, and pass explicit responders in the typing tests. Update the docs, playbook step, manifest internals and packet records to match.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Explicit responder overload and rendered chrome tests** | Deterministic across parallel suites, covers every uncovered ring site and the Privacy render rule | Adds three focused chrome helpers and two internal model overloads |
| Source-string assertions beside a few rendered tests | Cheaper to write | Does not fail when an overlay ignores the modality in rendered pixels and still misses Privacy view wiring |
| Gate Tab only in SwiftUI `TextEditor` hosts | Narrower rule | Raw AppKit text views share the responder role and the next control still needs a ring after keyboard Tab |
| Keep container-level toolbar focus | Fewer lines | Repeats the missing-ring defect for a tab focused on its own |

### Consequences

Keyboard Tab out of a notes or chat text editor rings the next control. A toolbar tab focused on its own rings, as does the open tab while the row container holds focus. The ring chrome of every custom site named by the review plus the Privacy explanation chrome has a rendered behavior test that fails on a plain `isFocused` revert. For the tabs that covers the chrome only, and ADR-005 adds the rule each tab button uses. The typing tests never read another window's first responder. The operator still walks MUE-265 in the installed app, including the updated notes-editor Tab step, after an install.
<!-- /ANCHOR:adr-004 -->

---

<!-- ANCHOR:adr-005 -->
## ADR-005: Prove the tab ring rule at the button with a pure helper and rendered tab buttons

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-21 |
| **Deciders** | Lane session, under the third independent review report |

### Context

The third review found two P2 defects. The rendered toolbar and underline tab tests hosted the button style alone, so a tab button that went back to the row-level rule passed every test while a tab focused on its own lost its ring. The range slider track had become internal under a name without the `Transcriber` prefix, so the manifest gate could not see it and the records wrongly said every helper was registered.

### Decision

**We chose**: move the rule into `TranscriberToolbarTabsLogic.showsFocus` and `TranscriberUnderlineTabsLogic.showsFocus`, unit test every focus placement, and render the real tab buttons with button focus and with row focus. Each button takes an optional `buttonFocus` that only a render host sets. Rename the track to `TranscriberRangeSliderTrack` so the gate sees it, and list it in the manifest internals.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Pure rule plus the real button rendered** | Fails when either the rule or the button that calls it goes back | Adds one optional property to each tab button |
| Pure rule alone | Smallest change | A button that stops calling the rule still passes |
| Drive real button focus in a test window | Covers the `.focused` modifier too | An offscreen window does not give a button focus without Full Keyboard Access, which is a setting of the machine |
| Make the range slider track private again | No manifest entry needed | The rendered slider test loses its host |

### Consequences

The old rule in the helpers fails the atom suite with 8 issues, and in the buttons with 4. A deleted `.focused` modifier on a tab button still passed, which MUE-265 did not check either. ADR-006 closes both and replaces the `buttonFocus` option. A later rename or removal of the range slider track fails the manifest gate.
<!-- /ANCHOR:adr-005 -->

---

<!-- ANCHOR:adr-006 -->
## ADR-006: Let the tab row own tab focus and test it with real window focus

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-22 |
| **Deciders** | Lane session, under the fourth independent review report |

### Context

The fourth review found that nothing checked the `.focused` binding of a tab button: the rendered tests supplied the focus themselves, and MUE-265 had no step that reached an unselected tab. It also asked, without counting it, whether a row reports focus while one of its buttons holds it. A probe in an offscreen window showed that it does. With macOS Keyboard navigation on, a focused unselected tab and the selected tab would therefore both ring.

### Decision

**We chose**: the row holds one `focusedTab` state and binds every tab button to it through `transcriberTabButtonFocus`. The rule rings the focused tab, or the selected tab only when no button holds focus. The arrow keys leave from the focused tab, and arrows and clicks take its focus along. A render host can set `transcriberTabButtonsTakeFocus`, which makes the buttons focusable on any machine, so the tests walk real window focus over whole rows. The `buttonFocus` option is gone. MUE-265 turns Keyboard navigation on and walks to an unselected meeting tab and an unselected Settings tab.

### Alternatives Considered

| Option | Pros | Cons |
|--------|------|------|
| **Row owned focus with a host switch** | One ring per row, and the tests fail when the binding goes | Adds one environment value the app never sets |
| Add the playbook step only | No code change | Leaves two rings in one row and the wiring to a manual run |
| Turn Keyboard navigation on in the test process | No host switch | SwiftUI ignores a process level override, and the lane does not change a setting of the machine |

### Consequences

The tests fail when the rule rings the selected tab beside a focused one, when a button loses its focus binding and when an arrow key leaves the focused button behind. What only the installed app can show is that macOS itself gives a tab button focus, which MUE-265 checks.
<!-- /ANCHOR:adr-006 -->
