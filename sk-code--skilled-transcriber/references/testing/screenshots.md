---
title: "Skilled Transcriber Screenshot Render Harness"
description: "The fixture-only screenshot render suite: TRANSCRIBER_SCREENSHOT_RENDER=1, synthetic CFFIXED_USER_HOME, output layout, index and check_set.py."
trigger_phrases:
  - "skilled transcriber screenshot render"
  - "TRANSCRIBER_SCREENSHOT_RENDER"
  - "synthetic CFFIXED_USER_HOME"
  - "screenshot reference index"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Screenshot Render Harness

Open this when a visible screen changes and its reference picture must be re-taken or checked.

---

## 1. OVERVIEW

### Purpose

Describe how the fixture-only render suite draws every screen and component, which environment variables it requires, where output lands and how the reference set is checked.

### When to Use

- A change alters what a screen or component looks like.
- Adding a render shot to `app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`.
- Checking the reference index and contact sheet.

### Source

`app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` lines 1-30, 31, 67-76 and 129, and `app/assets/screenshots/screens/index.md` line 36.

---

## 2. ENVIRONMENT

| Variable | Rule |
| --- | --- |
| `TRANSCRIBER_SCREENSHOT_RENDER` | Must be `1`. The suite is disabled in the normal gate otherwise |
| `TRANSCRIBER_SCREENSHOT_ROOT` | Required output folder. Screens go to `screens/<theme>/` and components to `components/<theme>/` with `manifest.tsv` beside them |
| `TRANSCRIBER_SCREENSHOT_THEMES` | Optional comma list. Dark is the only theme and the default |
| `TRANSCRIBER_SCREENSHOT_ONLY` | Optional comma list of shot names to redraw a few |
| `CFFIXED_USER_HOME` | Required synthetic home folder. The suite refuses the real home because pages scan folders under it |

- The suite is `@Suite("Screenshot reference renders", .serialized, .enabled(if: ...))` at lines 28-31.
- It draws from invented fixture data only. It never reads the operator's library.
- It sets the render locale to `en_150` with `AppleLanguages` `en`, so no picture carries the drawing Mac's locale format.
- It writes `manifest.tsv` with columns `kind`, `name`, `theme`, `file`, `width`, `height`, `stable`, `state`.
- Its last line reads `SCREENSHOT-RENDER wrote N pictures to <root>`.

---

## 3. OUTPUT AND CHECK

- Output belongs under the screenshot library in `app/assets/screenshots/` with `screens/index.md`, `components/` and `contact-sheet.html`.
- The two index files and the contact sheet are written from the manifest. `python3 app/scripts/check_set.py app/assets/screenshots` checks links, counts and that no picture is blank.
- Run `app/scripts/check_set.py` with plain `python3`, not `-I`, after a render.
- Never run a gate beside a render. The render suite is opt-in outside the gate.
- Re-take the pictures for every changed screen or state and update the index rows.
