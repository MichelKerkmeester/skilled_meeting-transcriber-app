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

`app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` (the environment header, `ShotTerms` and `renderReference`), and `app/assets/screenshots/screens/index.md`.

---

## 2. ENVIRONMENT

| Variable | Rule |
| --- | --- |
| `TRANSCRIBER_SCREENSHOT_RENDER` | Must be `1`. The suite is disabled in the normal gate otherwise |
| `TRANSCRIBER_SCREENSHOT_ROOT` | Required output folder. Screens go to `screens/<theme>/` and components to `components/<theme>/` with `manifest.tsv` beside them |
| `TRANSCRIBER_SCREENSHOT_THEMES` | Optional comma list. Dark is the only theme and the default |
| `TRANSCRIBER_SCREENSHOT_ONLY` | Optional comma list of shot names to redraw a few |
| `TRANSCRIBER_SCREENSHOT_ZOOM` | Optional zoom percent that replaces the zoom of every shot except the shots pinned at 200 percent (`01c-meetings-chat-panel-200`, `04-200-meeting-notes`, `05b-notes-200`, `05c-notes-select-200`, `05j-notes-tasks-200`, `07-200-meeting-recording`, `12d-people-200`, `17f-dictionary-200`, `56r-meeting-now-zoom-200` and `59h-widgets-page-200`), which keep 200 under a run zoom and are skipped by a 150 run |
| `TRANSCRIBER_SCREENSHOT_SIZE` | Optional `WIDTHxHEIGHT` for every window shot, or `scaled` to grow each shot's own size by the zoom. A `WIDTHxHEIGHT` size (the run variable or an @ term) draws a sheet with a window form over the dimmed main window at that size and keeps that size at every zoom. Otherwise a sheet or gallery grows with the zoom. A floating surface keeps its size and must equal its picture at 100 percent |
| `TRANSCRIBER_SCREENSHOT_WINDOW` | `1` draws the Settings pages in the real window with its sidebar |
| `TRANSCRIBER_SCREENSHOT_PART` | Optional part of the catalog such as `2/8`, for several runs side by side. It counts for nothing once `TRANSCRIBER_SCREENSHOT_ONLY` names the shots |
| `TRANSCRIBER_SCREENSHOT_END` | `1` scrolls every page to its end, for a state that stands below the fold at a larger zoom. An end picture whose bytes equal its plain form is not filed and its stale file is removed. In an END run a shot that forces a drag is skipped and its stale file is removed |
| `TRANSCRIBER_SCREENSHOT_CONTRAST` | `1` forces Increase Contrast on every shot |
| `TRANSCRIBER_SCREENSHOT_MOTION` | `1` forces Reduce Motion on every shot |
| `TRANSCRIBER_SCREENSHOT_GREY` | `1` draws every picture grey |
| `CFFIXED_USER_HOME` | Required synthetic home folder. The suite refuses the real home because pages scan folders under it |

- A name in `TRANSCRIBER_SCREENSHOT_ONLY` can carry its own terms, each behind an `@`: a zoom percent such as `150`, a canvas such as `1410x690`, `window`, `bars` for scroll bars that always show, `contrast` for Increase Contrast, `still` for Reduce Motion, `grey`, `2x`, `end` to scroll the page to its end, `scale<N>` for the fluid scale, and `rest`, `hover`, `pressed`, `focused`, `disabled` or `selected`. The scale term runs from `scale90` to `scale112` in steps of 2, and without it every picture stays at scale 1. `22-shortcuts@window@150@1410x690` is written as `22-shortcuts--window-150-1410x690.png`, and `pages@window@100@2560x1300@scale102` names a page at fluid scale 1.02. An unknown term fails the run.
- `pages` stands for the main page of every tab, and it takes the same terms.
- A menu stands in a window of its own and does not take `still` or a forced state. A moving part never draws the same twice, so give it `still` before you compare two runs.
- The suite is `@Suite("Screenshot reference renders", .serialized, .enabled(if: ...))`, enabled only when `TRANSCRIBER_SCREENSHOT_RENDER=1`.
- It draws from invented fixture data only. It never reads the operator's library.
- It sets the render locale to `en_150` with `AppleLanguages` `en`, so no picture carries the drawing Mac's locale format.
- It writes `manifest.tsv` with columns `kind`, `name`, `theme`, `file`, `width`, `height`, `stable`, `state`.
- Its last line reads `SCREENSHOT-RENDER wrote N pictures to <root>`.

---

## 3. OUTPUT AND CHECK

- Output belongs under the screenshot library in `app/assets/screenshots/` with `screens/index.md` and `screens/contact-sheet.html`, `components/index.md` and `components/contact-sheet.html`, plus `manifest.tsv` at its root.
- The render suite writes the PNGs and `manifest.tsv` only. The two index files and the two contact sheets are maintained by hand beside the render output and kept consistent with `manifest.tsv`. `python3 app/scripts/check_set.py app/assets/screenshots` and the design-system catalog tests check them, including links, counts, that every table row has the cells its header has and that no picture is blank.
- Run `app/scripts/check_set.py` with plain `python3`, not `-I`, after a render.
- Never run a gate beside a render. The render suite is opt-in outside the gate.
- Re-take the pictures for every changed screen or state and update the index rows.
