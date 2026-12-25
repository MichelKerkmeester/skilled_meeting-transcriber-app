---
title: "Implementation Plan: Remove the Widgets feature with its code and stored data"
description: "Delete the Widgets folder, follow the compiler through what reads it, purge its settings once and correct every document."
trigger_phrases:
  - "remove widgets plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Remove the Widgets feature with its code and stored data

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app, AppKit for panels |
| **Storage** | Four preferences to delete |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
The Widgets folder goes first and the compiler names what still reads it. A purge of its own deletes the stored settings, as the Board removal in packet 131 did. Documents, skills and pictures follow in the same change.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] The operator lifted the pause of 2026-12-25 and put this packet first

### Definition of Done
- [x] All acceptance criteria met
- [x] The suites of the changed files print `issues 0`
- [x] All checkers print `violations=0`
- [x] This packet passes strict validation
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Delete, then one guarded purge

### Key Components
- **RetiredFeatureCleanup.removeWidgets**: new, removes the four settings and writes `retiredWidgetsCleanup.v1`. Without its own record it would not run on this Mac, where the earlier passes are done
- **IdentityMigration**: its list of settings that travel loses the four names
- **DashboardTab.restored**: already sends the names of removed pages to Meetings
- **MusicControl**: keeps only what the meeting notice uses

### Data Flow
`TranscriberController.start()` calls the purge beside `removeBoard`. It removes the settings, writes its record and never looks again.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---|---|---|---|
| Widgets page, sidebar row and editor | Show and arrange the widgets | delete | Sidebar tests and pictures |
| `MusicControl` | Feeds a widget and pauses music for the notice | keep the second part only | `overlay-sounds-tests.swift` |
| `BluetoothAudio` and its panel | Serve the Bluetooth widget | delete | `rg -n BluetoothAudio app/native` prints nothing |
| `CalendarTimeField` | Time field of event editing and of the countdown widget | unchanged but its comment | Calendar suites |
| `transcriber-cli ui navigate` | Opens pages by name | remove `widgets` | CLI suite and `sk-cli--skilled-transcriber` |

Required inventories:
- Same-class producers: `rg -n "myWidgets|weatherCity|weatherLookupAllowed" app/native`.
- Consumers: every switch over `DashboardTab`, and every reader of `WidgetData`.
<!-- /ANCHOR:affected-surfaces -->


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
| Unit | Purge, second launch, library copy, saved order | `RetiredFeatureCleanupTests`, `IdentityMigrationTests`, sidebar suites |
| Unit | Music pause and Spotify start of the notice | `overlay-sounds-tests.swift`, `music-control-tests.swift` |
| Visual | Sidebar and Appearance at 100 and 150 percent | `ScreenshotReferenceRenderTests` |
| Full | The merged tree | The closing full test of packet 113 |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|---|---|---|---|
| Join of design round 14 | Internal | Runs beside it | Only `settings-section-list.swift` is shared, joined by hand |
| Packets 134 and 135 | Internal | Not a dependency | The operator put this packet first on 2026-12-25 |
| Shared heavy build slot | External | Free | Build and suites wait |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a suite of the notice, calendar or music fails for a reason of this packet.
- **Procedure**: revert the removal commits. Settings the first launch deleted do not come back.
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|---|---|---|
| Setup | The pause and round 14 | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Close and landing |
<!-- /ANCHOR:phase-deps -->

---
