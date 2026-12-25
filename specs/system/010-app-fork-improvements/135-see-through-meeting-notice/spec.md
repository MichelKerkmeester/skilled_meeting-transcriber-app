---
title: "Feature Specification: See-through full screen meeting notice with Reduce transparency on"
description: "The full screen meeting notice is solid black on a Mac with Reduce transparency on. It becomes see-through there too."
trigger_phrases:
  - "see through meeting notice"
  - "see through full screen meeting notice with reduce"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: See-through full screen meeting notice with Reduce transparency on

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 1 |
| **Priority** | P1, operator request of 2026-12-25 |
| **Status** | Draft |
| **Created** | 2026-12-25 |
| **Branch** | `d129-rel`, planned, not started |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25 with a picture of the notice: "btw veil overlay is fully black and not transparent and opague". Told that Reduce transparency is on in macOS and asked if it should stay black then, they answered: "reduce , make transparent".

### Problem Statement
With Reduce transparency on, the full screen meeting notice covers the desktop with an opaque dark ground, so the operator never sees the blurred desktop chosen on 2026-12-24. The rule returns no dim for that setting and the view then draws a solid colour.

### Purpose
The desktop stays visible, dimmed, behind the meeting notice, whatever Reduce transparency says.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ defaults read com.apple.universalaccess reduceTransparency
1
$ sed -n '594,597p' app/native/sources/native-app/overlay-artwork/animated-backgrounds.swift
    static func desktopDim(style: ThemeStyle, coversDesktop: Bool, reduceTransparency: Bool) -> Double? {
        guard style.background == .blur, coversDesktop, !reduceTransparency else { return nil }
        return min(1, max(style.dim, TranscriberTheme.ArtworkTokens.desktopDimFloor))
    }
$ grep -n 'desktopDimFloor =' app/native/sources/native-app/design-system/tokens/theme.swift
1044:        static let desktopDimFloor = 0.55
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Draw a plain see-through dark ground, without blur, when Reduce transparency is on and the theme shows the desktop.
- Add one token for how dark that ground is, starting at 0.75.
- Keep the card and its words readable over a white window.
- Update the test that pins the opaque ground, and the documents that describe it.

### Out of Scope
- The blurred ground with the setting off, which the operator chose on 2026-12-24.
- Themes with a colour, gradient or picture, which never show the desktop.
- Other surfaces that follow Reduce transparency, because the request names this notice only.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/overlay-artwork/animated-backgrounds.swift` | Modify | The ground under Reduce transparency |
| `app/native/sources/native-app/design-system/tokens/theme.swift` | Modify | The new dim token |
| `app/native/tests/transcriber-tests/overlay-artwork-tests.swift` | Modify | The see-through case replaces the opaque one |
| `app/design-system/`, `app/feature-catalog/`, `app/changelog/` | Modify | Documents and token export follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/overlay-artwork/animated-backgrounds.swift
app/native/sources/native-app/design-system/tokens/theme.swift
app/native/tests/transcriber-tests/overlay-artwork-tests.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | With Reduce transparency on, the live notice shows the desktop through a dark ground with an opacity under 1 and without a blur view. | `overlay-artwork-tests.swift` passes with the see-through case |
| REQ-002 | With it off, the blurred ground and its floor of 0.55 are unchanged. | The present tests for that case still pass |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-003 | The title, times and buttons of the card stay readable over a white window. | A picture of the notice over a white ground is looked at |
| REQ-004 | A preview or picture without a desktop behind it keeps its opaque ground. | The test with `coversDesktop: false` still passes |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The overlay artwork suite prints `issues 0`.
- **SC-002**: After the next install the operator sees the desktop behind the notice with Reduce transparency on.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Dependency | The pause of 2026-12-25 and layer 2 of design round 14 | No start before both end | Take the packet up after the join of round 14 |
| Risk | macOS draws a blur view opaque under this setting | High | Draw no blur view there, only the dark layer |
| Risk | The sharp desktop distracts from the card | Medium | Start at 0.75 and raise it when the picture over a white window says so |
| Risk | The setting asks for less transparency | Low | The operator asked for it by name, and the card itself stays opaque |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None that blocks. The exact darkness is judged on the pictures and by the operator after the install.
<!-- /ANCHOR:questions -->

---
