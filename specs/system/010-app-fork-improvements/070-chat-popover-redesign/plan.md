---
title: "Implementation Plan: Phase 70: chat-popover-redesign"
description: "How the chat becomes one Raycast-style window: shared chrome and pure numbers in their own files, message views and a 44 point composer, the separate non-modal window that replaces the Chat page, then tests, renders and records."
trigger_phrases:
  - "chat popover redesign plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 70: chat-popover-redesign

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Surface** | `meeting-chat-view.swift`, `dashboard-root-view.swift`, `chat-terminal-page.swift`, `ai-elements-swift` |
| **New files** | `chat-popover-metrics.swift` (pure numbers), `chat-popover-chrome.swift` (header and composer), `chat-window-controller.swift` (the separate window) |
| **Testing** | The gate with `TEST_FILTERS`, `scripts/fork.sh build`, the screenshot render, the three checkers |

### Overview

The reference supplies proportions and the order of controls; every value comes from
`TranscriberTheme` and `rem`, every glyph from SF Symbols, every word from Skilled Transcriber's copy. The
panel and the window call the same three new pieces, so neither can drift. The Chat page
retires, and its history moves into the window's sidebar.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] Baseline gate, checker and render counts captured from the current tree
- [ ] OQ-1 (the find key) and OQ-9 (where Terminal lives) answered
- [ ] The reference shot measured and the five render targets named

### Definition of Done
- [ ] The gate passes twice and `fork.sh build` prints `ok`
- [ ] Five renders reviewed beside the reference, differences named
- [ ] The page is gone and no navigation path reaches it
- [ ] Every row of `acceptance-criteria.md` is `Met`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `chat-popover-metrics.swift`: panel and window widths, the 44 point header, the 44 point composer, the six line cap, the user pill's limits, all in `rem`.
- `chat-popover-chrome.swift`: `ChatHeaderBar` (history, New chat, two-line title, search, grouped Skills and Settings), `ChatMessageView` (gray pill, plain answer, streaming fade), `ChatComposerBar` (plus menu, placeholder, one square send or stop).
- `meeting-chat-view.swift`: adopts the three pieces; the inner card, the hint line and the waiting phrase go.
- `chat-window-controller.swift`: a non-modal `NSWindow` with one remembered frame, opened by the sidebar Chat item and Command-J.
- `dashboard-root-view.swift`: the panel keeps its outer card and 560 width; the inner card is gone.
- `ai-elements-swift`: two additive options on `AIPromptInput` (corner, focus ring) with today's values as defaults.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Measure and baseline (logic owner, DeepSeek)
Capture the gate, checker and render counts. Measure the reference shot: header height, composer height, widths, pill size. Record the harness command and the five render targets. No app code yet.

### Phase 2: Shared chrome, panel first (visual owner, Opus medium)
Add `ChatPopoverMetrics` and the three chrome pieces, then adopt them in the panel. Remove the inner card, the hint line and the waiting phrase. Render the panel on the Meetings list and on a meeting page.

### Phase 3: Message views and composer (visual owner, Opus medium)
Draw the user pill and plain answer, the streaming fade, and the 44 point composer with its plus menu. Keep every identifier from `spec.md` section 4.3. Render the panel at 200 percent and at the 520 point window minimum.

### Phase 4: The separate window (logic owner, DeepSeek)
Add the window controller with one remembered frame, non-modal and above Skilled Transcriber only. Point the sidebar Chat item and Command-J at it, keep the draft across open and close, and answer OQ-9 before the page is deleted. Render the window with its sidebar.

### Phase 5: Retire the page and record (logic owner, DeepSeek, with the visual images)
Remove the Chat page destination and the Chat and Terminal switch, move the history into the window's sidebar with its actions and keys, then update the catalog, playbook, changelog, design system note and architecture note.

### Phase 6: Verify and hand off (logic owner, DeepSeek)
Gate twice, build, checkers, the five renders, the manual inventory pass and the VoiceOver pass. Then the acceptance criteria and the packet docs.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `ChatPopoverLayoutTests` covers the metrics, the headless-free layout values, the title and model lines, the composer growth cap and the streaming state. Add the suite to `TEST_FILTERS`.
- The window controller is tested for one remembered frame, reopen after close, draft survival and Escape.
- The page retirement is proven by a source or navigation test: no destination and no command opens `chat-terminal-page.swift`.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `ai-elements-swift` must take the two additive options before the composer adopts them.
- The screenshot harness (`TRANSCRIBER_SCREENSHOT_RENDER=1`, a synthetic `CFFIXED_USER_HOME`).
- The operator's answers to OQ-1 and OQ-9.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No branch is created by this packet. If the build lands and must be undone, revert the
phase commits in reverse order: the page retirement first, because it is the only change
that removes a destination. No schema, config key or stored format changes.
<!-- /ANCHOR:rollback -->
