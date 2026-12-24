---
title: "Implementation Summary"
description: "Phase 101 veil-port-widget-system closed on 2026-12-20 in the veil lane: the in-app widget data feed with sample and live sources, the seven widget kinds on the design tokens, the gallery, inspector and resize editor in the Appearance pane's Widgets section, and user-owned placement per screen with grid adaptation. Focused suites passed 67 tests in 10 suites, both gate runs passed 3284 tests in 308 suites, fork.sh build printed ok, the Appearance and widget editor renders were re-taken, and validate.sh --strict printed RESULT: PASSED. Not pushed and not installed. The written licence grant from the Veil owner before any push and manual checks in the running app stay operator items."
trigger_phrases:
  - "veil port widget system implementation summary"
  - "phase 101 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/101-veil-port-widget-system"
    last_updated_at: "2026-12-20T09:00:00Z"
    last_updated_by: "veil-lane"
    recent_action: "Closed the Veil port widget system packet in the veil lane"
    next_safe_action: "Operator holds the written licence grant and manual app checks, then phase 102"
    blockers:
      - "Written licence grant from the Veil owner before any push"
      - "Operator updates manual checks in the running app, weather city and Spotify client id"
    key_files:
      - "app/native/sources/native-app/widgets/widget-data.swift"
      - "app/native/sources/native-app/widgets/widget-kinds.swift"
      - "app/native/sources/native-app/widgets/widget-editor.swift"
      - "app/native/sources/native-app/widgets/my-widgets.swift"
      - "app/native/tests/transcriber-tests/widget-data-tests.swift"
      - "app/native/tests/transcriber-tests/widget-layout-tests.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "veil-101-2026-12-20"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Widgets are in-app only with no WidgetKit target"
      - "The seven packet kinds ship together on the design system tokens, with only the faces and styles the port uses"
      - "Sparkle, telemetry and calls to getveil.online stay off, and the weather lookup sends only the typed city name to Open-Meteo"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 101-veil-port-widget-system |
| **Status** | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| **Completed** | 2026-12-20 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The fifth Veil port phase ports Veil's widget system as in-app widgets inside the Appearance pane of Settings. Widgets keep Veil's feed shape, placement model, grid and editing session, while every widget card, label, button and icon draws on our design system roles and shared components rather than Veil's theme-coloured styling. The visible screen changes are the new Widgets section in Settings > Appearance, the three widget editor renders and the re-taken Appearance page renders.

### Widget data feed

`app/native/sources/native-app/widgets/widget-data.swift` is new and carries the provenance line `// Veil source: Sources/Veil/Widgets.swift lines 8-315`. `WidgetData` holds today's meetings (`WidgetData.Meeting`), the current track with its position estimate, weather, the next break and battery level. `attach(_:now:calendar:)` maps the app's `UnifiedCalendarEvent` rows to today's non-all-day, not declined meetings sorted by start time, keeps display names only and never emails. `useSamples(now:)` fills invented sample meetings, track, weather and battery for previews and tests. `refreshBattery(now:)` reads the battery through IOPowerSources at most once a minute and leaves sample data untouched. `nextUp(after:skipping:)`, `freeTime(now:start:end:)` and `load(now:)` answer the day queries. `refreshTrack(force:now:)`, `playPause()`, `seek(to:now:)` and `musicCommand` read and drive now-playing through an injected loader and command hook. `WidgetData.musicConfigured(defaults:)` reads `spotifyClientID` with an empty default. `refreshWeather(force:now:defaults:loader:)` reads the `weatherCity` default and asks Open-Meteo only when a city is typed, caches for half an hour, and exposes `parseForecast`, `place(fromGeocoding:fallbackCity:)`, `geocodingURL(city:)` and `forecastURL(latitude:longitude:)` for fixture tests. `WidgetData.symbol(_:)` maps WMO codes to stored symbol names.

### Placement and grid

`app/native/sources/native-app/widgets/my-widgets.swift` is new and carries the provenance line `// Veil source: Sources/Veil/MyWidgets.swift lines 5-166`; its doc comment also names `Sources/Veil/Scene.swift lines 193-532` for the widget records. `WidgetScreen` names the two screens (`widgets` and `home`). `MyWidgets` stores boards per screen, the board style and the page each board was laid out on in UserDefaults under `myWidgets`, with an injectable defaults suite for tests. `WidgetSpot` holds kind, fractional position, zoom, box size, card look, alignment, `WidgetOptions` and `WidgetStyle`, with `sizeLimits`, `clampBox`, `sanitised` and the half-tile grid helpers `stepped`, `tiles`, `gridOrigin`, `snapEdge`, `adapted(from:to:)`, `adapted(_:from:to:)` and `onGrid`. `WidgetOptions` carries the looks and per-kind settings (time zones, 24-hour time, countdown target, label, metrics, reminders list) with sanitising and local date parsing. `WidgetStyle` keeps card, radius, opacity, font, accent and text fields with merging and sanitising; rendering maps the card look and design roles rather than raw colours.

### Widget kinds, reminders and system stats

`app/native/sources/native-app/widgets/widget-kinds.swift` is new and carries the provenance line `// Veil source: Sources/Veil/WidgetKinds.swift lines 7-741`; its doc comment also names `Sources/Veil/RemindersSource.swift lines 9-190` and `Sources/Veil/SystemStats.swift lines 8-269`. `WidgetView` draws each kind in a `TranscriberCard` on TranscriberTheme roles and Inter fonts, with natural sizes, top or middle alignment and `estimate`. The seven kinds and their looks are: clock (clock, date, world clocks and month grid), calendar (today's list and get-ready prep), up next (next meeting and countdown), reminders (rows with due labels, or Allow Reminders / Open Settings), system stats (battery, CPU, memory and network rows with a Canvas sparkline), weather (conditions with the set-your-city state) and music (track, progress bar, play or pause, and the not-configured state). `WidgetRemindersSource` ports EventKit loading, access state and ticking off, with access requested only from the Allow button and `samples(now:)` for previews and tests. `WidgetSystemStats` ports the CPU, memory and network sampler, sampling every two seconds only while `start`/`stop` watchers are active, plus `rate(_:)` and the sample series.

### Editor, board layout and host

`app/native/sources/native-app/widgets/widget-editor.swift` is new and carries the provenance line `// Veil source: Sources/Veil/HomeWidgetEditor.swift lines 15-371`. It ports `WidgetEditState` and `WidgetEditSession`: per-screen boards, stable widget ids, undo and redo, `add(_:spot:)`, `update`, `place`, `resize`, `resetSize`, `fit(to:)`, `save()`, `hidden(_:on:)` and the home-screen look rules that hide the plain clock and today's list. The views built on it are new on the design tokens: `WidgetBoardView` lays out a board on a page size (or a fixed 1440 by 900 preview page scaled to fit), applies `WidgetSpot.adapted` and `WidgetBoardLayout.arrange`, and draws a selection ring; `WidgetLayout` keeps widgets on the page and clear of the Up next clock and agenda area through `avoid(on:in:)`, `box`, `spot` and `nearestFree`; `WidgetGalleryView` lists the seven kinds with symbol, label and blurb; `WidgetInspectorView` edits look, per-kind options, card, text alignment, grid size and remove; `WidgetEditorView` hosts the screen picker, board, gallery, inspector, undo, redo and reset size; `WidgetEditorModel` retains the store and sample source and `WidgetSettingsSection` mounts the editor.

`app/native/sources/native-app/settings-view.swift` adds `settingsSection("Widgets") { WidgetSettingsSection(events: appState.upcomingCalendarEvents) }` in the Appearance pane after Themes, and `app/native/sources/native-app/settings-section-list.swift` adds the Widgets heading to `SettingsSearchIndex`. The editor passes the app state's upcoming calendar events to `WidgetData.shared.attach` when not in sample mode. The `WidgetSettingsSection` and `WidgetEditorView` default to `WidgetData.shared` and `MyWidgets` on standard defaults, while tests and renders inject suites and sample data.

### Provenance, tests and gate registration

- `app/design-system/styles/veil-provenance.md` registers the four new ported files with their primary Veil source ranges and lists `WidgetDataTests` and `WidgetLayoutTests` under section 5.
- `app/native/tests/transcriber-tests/widget-data-tests.swift` (`WidgetDataTests`, 6 tests) covers the sample feed and day queries, live calendar mapping without emails or declined or all-day events, weather fixtures and cached loading, music fixtures and the empty client-id state, placement persistence across a relaunch and adaptation across window sizes, and grid maths and sanitising.
- `app/native/tests/transcriber-tests/widget-layout-tests.swift` (`WidgetLayoutTests`, 9 tests) renders every kind and look with sample and live data at natural and resized boxes, the music configured and not-configured states, the reminders access states, the system stats watcher, the gallery and editor session, the inspector and resize persistence, board layout, and the editor and board views at fixed sizes, printing 49 `WIDGET-RENDER` lines per run.
- `scripts/fork.sh` registers `WidgetDataTests` and `WidgetLayoutTests` in `TEST_FILTERS` after `CalendarAccountLoopTests`.
- `app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` adds the `widgetsShot` helper and three widget editor shots, and updates the Appearance state text and full page height.

### Renders, catalog, playbook and changelog

- `scratch/render.log` reports `SCREENSHOT-RENDER wrote 5 pictures`: the two Appearance page shots `29-settings-appearance` (940x640) and `29-settings-appearance-full` (940x1560) were re-taken, and `57-widgets-editor` (940x840), `57b-widgets-editor-inspector` (940x1050) and `57c-widgets-editor-home` (940x840) were added, all stable.
- `app/assets/screenshots/screens/index.md` and `app/assets/screenshots/screens/contact-sheet.html` list 193 screen states and 259 pictures, both screenshot index Head lines point at the feature commit `b45ddf3e`, and `check_set.py` with plain `python3` prints `pngs=259 linked=259 missing_links=0 unlinked=0`, `contact_sheet_images=259 contact_sheet_missing=0`, `blank=0 floor=20.0 lowest=140.9 (components/dark/sidebar-overlay.png)` and `RESULT: PASS`.
- `app/feature-catalog/app-shell/widgets.md` is a new catalog entry with anchored source and test rows and `Origin: fork-added (veil-widgets)`. `app/feature-catalog/feature-catalog.md` gains the Widgets section and the fork feature row, and `app/fork/features.tsv` gains the `veil-widgets` row. `app/manual-testing-playbook/app-shell/widgets.md` is the new MUE-281 scenario, and the root playbook section 22 and index list it. Nine existing catalog anchors in `settings-view.swift` and `settings-section-list.swift` were repointed for the inserted lines.
- `app/changelog/v0.1.1.0.md` gains a glance bullet and a Widgets section describing the kinds, editor, placement, privacy, weather, music, reminders and system stats behaviour.
- `specs/system/010-app-fork-improvements/101-veil-port-widget-system/scripts/done-check.sh` now checks the four widget sources, both test suites and both filter entries instead of the planned placeholders.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

By the DeepSeek worker in the veil lane clone on branch `veil`. Feature commit `b45ddf3e0686a85ecffbd88ecfaeae1c1735de09` with a body and the `Spec: system/010-app-fork-improvements/101-veil-port-widget-system` trailer adds the four widget source files, the two test files, the settings host, the provenance rows, the catalog entry, the MUE-281 playbook scenario, the `veil-widgets` feature row, the changelog section, the three new renders and the two re-taken Appearance renders. The closing records commit updates the packet docs, the screenshot index Head lines, the parent phase map row and the graph metadata. Nothing was pushed, installed or launched.

The build ran with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-veil bash scripts/fork.sh build` against the feature tree, and `scratch/build.log` starts `head=b45ddf3e0686a85ecffbd88ecfaeae1c1735de09`. Focused suites and both full gates ran through `~/transcriber-recovery/q061-work/bin/gate.sh` with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-recovery-app`. The render ran with the repository screenshot harness, `TRANSCRIBER_SCREENSHOT_RENDER=1`, `CFFIXED_USER_HOME` in a temporary home and `TRANSCRIBER_SCREENSHOT_ONLY` naming the two Appearance shots and the three widget editor shots. Logs are under the gitignored `scratch/` folder of this packet.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Departures

| Decision | Why |
|----------|-----|
| Ship the seven kinds the packet lists, not all twelve of Veil's kinds | Veil's `WidgetSpot.Kind` in `Sources/Veil/Scene.swift:197-204` has twelve kinds (`time, meetings, day, board, music, text, image, weather, system, bluetooth, reminders, breathe`). The packet lists calendar, clock, up next, reminders, system stats, weather and music, and the research plan assigns the notes board to phase 102 and Bluetooth audio to phase 106. The port ships those seven kinds with Veil's looks (clock, date, world, month; list, prep; next, countdown; bar, compact) and leaves the other five kinds unported. |
| Draw widgets on the design system tokens and shared components | The operator direction keeps Veil's layouts and flows but draws them with our design system, not a styling copy. Every widget uses `TranscriberCard`, TranscriberTheme roles, Inter fonts and `.Skilled Transcriber` button styles; `WidgetStyle` keeps its stored fields for compatibility but chrome does not take Veil's hex colours, glows or custom radii. The Appearance pane is chrome, so widgets do not read the overlay theme palette. |
| Build the editor UI fresh on the design system | `WidgetEditState` and `WidgetEditSession` port `HomeWidgetEditor.swift lines 15-371`, while the gallery, board and inspector are new views in the Appearance pane: a screen picker, a 1440 by 900 page preview scaled to fit, gallery buttons, per-kind inspector fields, card, alignment and resize buttons, and undo and redo. Veil's long-press drag and swipe gestures are not ported; the packet requires gallery, inspector and resize to work and persist. |
| Host the editor as a Widgets section in Settings > Appearance | There is no full-screen menu home in this window app, so the Appearance pane gets the Widgets section after Themes and the Settings search index gains its heading. The board preview uses a fixed 1440 by 900 page scaled into the section so stored fractional placements stay true to the page. |
| Ask reminders access only from the Allow button | Veil requests EventKit access the moment a reminders widget is added (`HomeWidgetEditor.swift:287`), which would show a system permission prompt in tests and previews. The port asks only when the operator presses Allow Reminders in the widget, and `WidgetRemindersSource` falls back to sample rows. |
| Keep Spotify and now-playing behind injected hooks | Phase 103 owns sounds and Spotify and Music now-playing. `WidgetData` accepts a `trackLoader` and a `musicCommand` hook, and the music widget shows a clear not-configured state when the `spotifyClientID` default is empty. No client id, key or AppleScript source is committed; the tests use a fixture track. |
| Port the Open-Meteo weather lookup with an injected loader | The weather lookup sends only the city typed in the widget's City field, never meeting content, and makes no call when the city is empty. No call goes to getveil.online or any Veil service. The parser, geocoding and forecast URL builders are pure for fixture tests. |
| Sample system stats only while a system widget watches | `WidgetSystemStats.start()` and `stop()` count watchers and run the two-second timer only while the count is above zero, as Veil does (`SystemStats.swift:6`). Battery reads are skipped in sample mode, and widget views take a passed-in `now` so renders stay pixel-stable without a running timer. |
| Add a new catalog entry, MUE-281 scenario and `veil-widgets` feature row | No existing catalog entry owned the widget system, so `app-shell/widgets.md` and its MUE-281 scenario are new and the `veil-widgets` row names them under `Origin: fork-added (veil-widgets)`. The `features.tsv` row has no marker entry because the feature adds no unique literal, the same way `mode-style-references` and other literal-free features are skipped. Nine existing anchors moved with the `settings-view.swift` and `settings-section-list.swift` edits and were repointed, keeping the baseline at 40 pre-existing violations. |
| Leave the pre-existing catalog anchor drift and changelog shape findings untouched | The catalog baseline at lane head is `entries=280 anchors=1114 violations=40`. The changelog shape checker already failed on the long prose in `app/changelog/v0.1.1.0.md` at lane head, and the new Widgets lines keep sentences short. Both pre-existing counts are recorded for the orchestrator. |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Focused suites (`scratch/focused.log`) | `Test run with 67 tests in 10 suites passed after 10.418 seconds`, `gate exit=0 seconds=63`, covering `WidgetDataTests` (6), `WidgetLayoutTests` (9), `VeilProvenanceTests` (4), `DesignSystemConventionTests`, `UIPolishConventionTests`, `NativeDropdownGuardTests`, `SettingsSectionListTests`, `DesignSystemManifestTests`, `TranscriberNeutralAccentTests` and `TranscriberDarkOnlyAppearanceTests` |
| Full gate run 1 (`scratch/gate1.log`) | `Test run with 3284 tests in 308 suites passed after 63.597 seconds`, `gate exit=0 seconds=83`, zero failures, at feature head `b45ddf3e`, with 49 `WIDGET-RENDER` lines |
| Full gate run 2 (`scratch/gate2.log`) | `Test run with 3284 tests in 308 suites passed after 52.314 seconds`, `gate exit=0 seconds=63`, zero failures, equal count to run 1, with 49 `WIDGET-RENDER` lines |
| Test count delta | 15 new tests in 2 new suites over the previous 3269 tests in 306 suites recorded by the phase 100 summary, with the count at 3284 tests in 308 suites |
| `fork.sh build` (`scratch/build.log`) | Starts `head=b45ddf3e0686a85ecffbd88ecfaeae1c1735de09`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`), reaches the signed staging `ok` line for signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and ends `build exit=0` |
| Screenshot render (`scratch/render.log`) | `SCREENSHOT-RENDER wrote 5 pictures` for `29-settings-appearance`, `29-settings-appearance-full`, `57-widgets-editor`, `57b-widgets-editor-inspector` and `57c-widgets-editor-home`, all stable |
| Screenshot set check | `python3 ~/transcriber-recovery/land/q094a/tools/check_set.py app/assets/screenshots` printed `pngs=259 linked=259 missing_links=0 unlinked=0`, `contact_sheet_images=259 contact_sheet_missing=0`, `blank=0 floor=20.0 lowest=140.9 (components/dark/sidebar-overlay.png)` and `RESULT: PASS` |
| Feature catalog checker | `entries=281 anchors=1120 violations=40`, the same pre-existing baseline, with the new widgets entry and nine repointed anchors |
| Playbook checker | `scenarios=281 entries=281 violations=0` |
| Convention checker | `files=1143 skipped=12 violations=0`, up from 1137 files because of the four new source files and the two new test files |
| README images | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Packet done-check (`scripts/done-check.sh`) | All five legs OK, `RESULT: PASS`, exit 0 on the closing head |
| `validate.sh --strict` on this packet | `Summary: Errors: 0  Warnings: 0`, `RESULT: PASSED` |
| Checks not run | No app install, no app launch, no VoiceOver or manual running-app check, no real-hardware reminder or system stats run and no push |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:evidence -->
## Evidence Paths

- `scratch/focused.log`: the 67-test focused run across the new widget suites and the provenance, convention, design, settings, dropdown and appearance suites
- `scratch/gate1.log`: full gate run 1 at `b45ddf3e`, including the 49 `WIDGET-RENDER` lines
- `scratch/gate2.log`: full gate run 2 at `b45ddf3e`, equal count to run 1 and the same 49 `WIDGET-RENDER` lines
- `scratch/build.log`: `fork.sh build` log with the head line and the signed staging `ok` line
- `scratch/render.log`: screenshot harness log for the two Appearance shots and the three widget editor shots
<!-- /ANCHOR:evidence -->

---

<!-- ANCHOR:limitations -->
## Known Limitations and Operator Items

1. **Written licence grant**: the Veil source has no `LICENSE` file. The owner permission of 2026-12-17 is recorded in `app/design-system/styles/veil-provenance.md`, but a written licence grant from the Veil owner is required before any push of ported code. This is the operator's.
2. **Push go-ahead**: the commits are local on branch `veil`. Nothing was pushed, installed or launched.
3. **Manual app check**: verify in the running app that the Appearance tab shows the Widgets section, that the gallery adds every kind, that the inspector changes look, options, card, text alignment and size, that placement persists per screen across a relaunch and adapts across window sizes, that the Up next board keeps widgets clear of the clock and agenda area, and that VoiceOver reads the controls clearly. The fixture renders cover the screen drawing, not a running-app interaction.
4. **Weather city and lookup**: the weather widget sends only the city typed in its City field to Open-Meteo and shows its set-your-city state when the field is empty. Enter the city in the running app and check a live reading. Any policy decision about that outside lookup is the operator's.
5. **Music source and Spotify app registration**: the music widget shows its not-configured state until the `spotifyClientID` default holds the operator's own Spotify app registration client id. The now-playing feed itself awaits phase 103 (sounds and Spotify/Music now-playing), and no client id or key is committed.
6. **Reminders and calendar permissions**: live reminders show their Allow Reminders state until the operator grants access from the widget. Live today's meetings depend on macOS calendar access, and the tests and renders use sample and fixture data.
7. **Unported widget kinds**: Veil's notes board kind belongs to phase 102, Bluetooth audio to phase 106, and the day progress, free text, pictures and breathing guide kinds are outside this packet's list and stay unported. WidgetKit system widgets stay out per the operator decision.
8. **Pre-existing catalog anchor drift and changelog shape baseline**: the 40 catalog violations at lane head come from the rebased anchor re-point in `e1653f51`, outside this packet. The changelog shape checker also fails on the long prose already present in `app/changelog/v0.1.1.0.md` at lane head. Both are listed here for the orchestrator.
<!-- /ANCHOR:limitations -->

---
