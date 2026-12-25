---
title: "What's New in Skilled Transcriber"
description: "The What's New in Skilled Transcriber menu item opens the feature tour from the application menu or the menu bar icon menu."
trigger_phrases:
  - "what's new in skilled transcriber"
  - "whats new"
  - "feature walkthrough"
  - "new features tour"
version: 1.0.0.0
---

# What's New in Skilled Transcriber

## 1. OVERVIEW

The What's New in Skilled Transcriber menu item opens the feature tour from the application menu or the menu bar icon menu. The menu bar icon menu spells it "What's new in Skilled Transcriber", because that panel uses sentence case.

The user meets the menu item in the application menu and in the menu bar icon menu. It starts the latest feature tour.

---

## 2. HOW IT WORKS

`showWhatsNew` takes `FeatureTourCatalog.latest`, calls `beginFeatureTour` with the source set to manual and then calls `markOffered` on the tour store.

`beginFeatureTour` checks that the tour has steps and that onboarding is finished. It clears a pending invitation, opens the dashboard, sets `activeFeatureTour` and resets `featureTourStepIndex`. The first step is shown right away.

The tour shows a step at a time and lets the user move through it or skip it. Because `showWhatsNew` marks the tour offered, the automatic invitation does not offer the same tour again.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/controller.swift` | Handler | line 1730: showWhatsNew starts the latest tour from the menu command |
| `native/sources/native-app/feature-tour.swift` | Shared | line 164: FeatureTourCatalog declares the latest tour steps |
| `native/sources/native-app/app-delegate.swift` | Handler | line 203: showWhatsNew forwards the application menu command |
| `native/sources/native-app/status-bar-controller.swift` | Handler | Adds the menu bar menu item that calls the controller |
| `native/sources/native-app/feature-tour-view.swift` | Handler | Renders the tour steps and their controls |
| `native/sources/native-app/app-state.swift` | Shared | line 527: activeFeatureTour stores the active tour, and `featureTourStepIndex` on the next line stores its step |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/feature-tour-tests.swift` | Automated test | Covers the tour catalog, presentation policy and store |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/whats-new.md`
- Origin: upstream

Related references:
- [feature-tour.md](feature-tour.md) - Walks through the tour steps
- [app-menus.md](app-menus.md) - Holds the What's New command
