---
title: "Implementation Plan: Phase 37: screenshot-reference"
description: "How the screenshot reference is drawn: a fixture-only SwiftUI render suite in the test target, run in a private cache against the installed main HEAD, and written to transcriber-app/assets/screenshots with indexes and a contact sheet."
trigger_phrases:
  - "screenshot reference plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 37: screenshot-reference

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing, Python for the index and the checks |
| **Clone** | `~/transcriber-recovery/shots`, a clone of main, moved to the installed HEAD before the capture |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-shots`, an APFS clone of the 036 cache with its module caches removed |
| **Testing** | The harness run (`render.sh`), the full gate (`TEST_FILTERS` of `scripts/fork.sh`), `check_set.py` |

### Overview
The 035 build's private render harness hosted the dashboard in a borderless window over a temporary store and wrote one PNG per page. This phase grows it into a suite in the repo: every page and state, every Settings section and Models category, the onboarding steps, the sheets, the floating surfaces and a gallery per shared component, in three themes. A Python script turns the suite's manifest into the indexes and the contact sheet, modeled on the Skilled bots screenshot set.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] The model set read: `.skilled/skills/system-skilled-bots/assets/screenshots/`
- [x] The 035 harness and its runner found under `~/transcriber-recovery/035-work/bin/`

### Definition of Done
- [x] The capture runs from the HEAD the history file records as installed
- [x] `check_set.py` reports no missing link, no unlinked file, matching counts and no blank picture
- [x] The harness run and the full gate pass
- [x] Nothing in the main tree changed besides the harness, its filter entry and the screenshots folder
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `Fixture` builds a controller over a temporary store and config with invented meetings, people, dictations and words. A second, empty fixture draws the empty states.
- `ScreenCatalog`, `NotchCatalog` and `ComponentCatalog` list the shots, each a name, a state line, a size and a view builder.
- `Capture` hosts the view in a borderless window with the theme's appearance and keeps the first picture that repeats. A view that never repeats is kept and marked `moving`.
- The suite writes `screens/<theme>/`, `components/<theme>/` and `manifest.tsv`. `build_index.py` writes the two indexes and the contact sheet from the manifest.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Harness
Write the suite in the clone on the merged 036 tree, run it, read every picture, fix what draws wrong.

### Phase 2: Capture
Wait for the install row on main, move the clone to that HEAD, compare with `scripts/status.sh`, draw the set.

### Phase 3: Publish
Copy the harness, its filter entry and the pictures into the main tree, write the indexes, run the checks and the full gate.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- The harness run itself: one test, which fails when a picture draws nothing.
- `check_set.py`: links, counts and a pixel variance floor for every PNG.
- The full gate with the new filter, so the disabled suite does not break the gate.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Phase 036 commits, pushes and installs the merged tree.
- No worker agents: the harness is one file and its checks are local.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is committed. Delete `transcriber-app/assets/screenshots/` and the harness file, and drop the `ScreenshotReferenceRenderTests` line from `TEST_FILTERS`.
<!-- /ANCHOR:rollback -->
