---
title: "Implementation Plan: See-through full screen meeting notice with Reduce transparency on"
description: "A second, blur-free ground for the meeting notice when macOS reduces transparency."
trigger_phrases:
  - "see through meeting notice plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: See-through full screen meeting notice with Reduce transparency on

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app, AppKit for panels |
| **Storage** | None |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
The ground of the live notice gets a third form beside blurred and opaque: a dark see-through layer without blur. The pure rule in `OverlayBackgroundView` decides which one is drawn, so tests can pin all three.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [ ] The operator lifted the pause of 2026-12-25, and round 14 of the design loop is joined

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The overlay artwork suite prints `issues 0`
- [ ] The notice looked at over a white and a dark ground
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One pure rule, three grounds

### Key Components
- **OverlayBackgroundView**: picks blurred, see-through or opaque from the theme, the desktop and the setting
- **ArtworkTokens**: holds the darkness of the see-through ground beside `desktopDimFloor`

### Data Flow
macOS reports Reduce transparency through the SwiftUI environment. The rule reads it, and the window is already see-through (`isOpaque = false` in `meeting-now-overlay.swift`).
<!-- /ANCHOR:architecture -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|---|---|---|
| Unit | The ground for each theme, desktop and setting | `overlay-artwork-tests.swift` |
| Visual | The notice over a white and a dark ground | `ScreenshotReferenceRenderTests` |
| Hand | The live notice with the setting on | The operator, after the install |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

The shared heavy build slot. No other packet.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the card cannot be read over a bright window.
- **Procedure**: raise the token first, revert the commit when that is not enough. No stored data changes.
<!-- /ANCHOR:rollback -->

---
