---
title: "Implementation Summary"
description: "Custom menus everywhere built as Step B of the approved decision: every dropdown, pop-up button, pull-down, scope chip, context menu, picker list, the status item panel and the date field and calendar are custom Menu panel v2 design-system controls with a floating host, mark column, drill-in pages, type-to-select, full keyboard and AppKit accessibility, a native dropdown guard test and aligned design-system, catalog, playbook, changelog, architecture and screenshot docs. Landed locally on branch q094b from the q095 head 5a5d227e. Not pushed or installed. Manual and VoiceOver checks deferred to the operator."
trigger_phrases:
  - "custom menus implementation summary"
  - "stop and discard step b implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/094-stop-and-discard-recording"
    last_updated_at: "2026-12-18T12:30:00Z"
    last_updated_by: "o094b-review-session"
    recent_action: "Reviewed q094b and refined the triggers, chosen-row icons and renders on branch o094b"
    next_safe_action: "Operator lands o094b, installs when idle, ticks scratch/manual.md"
    blockers:
      - "Manual and VoiceOver rows need the installed app when nothing is recording"
    key_files:
      - "app/native/sources/native-app/menu-panel.swift"
      - "app/native/sources/native-app/date-field.swift"
      - "app/native/sources/native-app/custom-panel.swift"
      - "app/native/sources/native-app/folder-sections.swift"
      - "app/native/sources/native-app/status-panel-menu.swift"
      - "app/native/tests/transcriber-tests/native-dropdown-guard-tests.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q094b-2026-12-18"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Branch** | `q094b` in `~/transcriber-recovery/land/q094b/src`, from the q095 head `5a5d227e`, then the review refinement on `o094b` in `~/transcriber-recovery/land/o094b/src` from the q094b head `53f49548` |
| **Commits** | `d1c4805e` to `cca99786` for B1 to B15, then `02e21290`, `806cef0c` and `df07900a` for the marker, brand and render fixes, the screenshot commit and this record |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, manual and VoiceOver checks in the running app deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline

At `5a5d227e` the q095 gates passed with 3073 tests in 275 suites. The checkers read catalog 279 entries and 1085 anchors with the one known `agent-terminal` finding, playbook 279 scenarios and 279 entries with 0 violations, convention 0 and README images PASS. The round-three inventory search on the q095 tree found 49 native dropdown surfaces plus the status menu, the notification chevron and the date pickers, and the guard test recorded them in its starting allowlist.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### B1 to B8, the core and the shared surfaces

The Menu panel v2 core lives in `menu-panel.swift` and the extended row model in `list-components.swift`: `TranscriberActionMark` (`none`, `on`, `off`, `mixed`), `TranscriberActionGroupKind` (`plain`, `radio`, `checkbox`) with `staysOpen`, a back row on drill-in pages, the value on a row, type-to-select, wrapping movement with a full keyboard table, an AppKit menu accessibility tree, the borderless non-activating `TranscriberMenuPanelWindow` at the pop-up menu level and the `TranscriberMenuPanelHost` with placement, clamping and close rules. `NativeDropdownGuardTests` scans the app target for native dropdown APIs and fails outside the shrinking allowlist. `TranscriberPopUpButton`, `TranscriberMenuButton`, `TranscriberMenuTrigger` and the `transcriberMenuButton` modifier cover pop-ups and pull-downs, with selection by index and chosen-row-over-trigger placement. Item context menus move to the floating host at the pointer with a one point Mist outline and the showMenu accessibility action. The status item opens the custom status panel built by `StatusPanelMenu` in sentence case with upcoming events, recent dictations, dictation and cleanup model, meeting summary backend and Time Turner pages, refreshing while open. The native App menu gains About, What's New, Check for Updates, Settings in its own group and Services while the menu bar stays native. The notification card chevron becomes a pull-down with a Record as section header and radio capture modes. The settings, paste shortcut and onboarding pop-ups use `TranscriberPopUpButton`, and `FixedWidthPopUp` is gone. The Export page chooses PDF or Markdown before the save panel opens, `ExportFormatAccessory` is removed and chat answer export writes Markdown.

### B9 to B14, the call sites and the copy pass

The scope chips and the shared table sort chip become `TranscriberMenuTrigger` pull-downs. The remaining inline menus are converted: activity and dictations date ranges, dictionary bulk threshold, Models row chips, Cotypist Add app with a field, chat answer export, Time Turner chunk options, recap options with a Versions page, to-do reminder, participant add and suggestion, Assign to speaker with a field past eight speakers, join alternatives, Format notes with its Command-B key cap, recording template picker and transcript speaker filter.

The custom date field and calendar join the family in `date-field.swift`: `TranscriberCalendarLogic` reads the person's locale calendar, month names, weekday symbols and first weekday, builds the padded month grid with selected, today, enabled and range states, parses and formats ISO and locale dates, and `TranscriberDateField`, `TranscriberDatePickerModel`, `TranscriberCalendarPanelView` and `TranscriberDatePanelHost` provide the keyboard entry, the month grid, range navigation and VoiceOver day labels. Every menu-style `Picker` becomes `TranscriberPopUpButton` and every `DatePicker` becomes the custom date field or calendar.

`TranscriberFolderSections` is the one folder list builder for Command-K folder pages and the meeting folder pickers. `TranscriberCustomPanelHost` puts the speaker picker, tag picker with its create row, template icon grid and compact chat history list with its field on the floating surface, and recap sources become a staying-open checkbox pull-down. The narrow meeting header drops its four menus for the Actions Command-K button and the wide re-transcribe control becomes a custom pull-down. The final pass aligns the Command-K panels and context menus with the copy and order decisions.

### The design system, docs and screenshots

`components.json` registers Menu panel (`TranscriberActionPanel`, `TranscriberMenuPanelHost`), Pop-up button (`TranscriberPopUpButton`), Pull-down button (`TranscriberMenuButton`, `TranscriberMenuTrigger`), Date field (`TranscriberDateField`) and Calendar (`TranscriberCalendarPanelView`) with their tiers, enum axes, slots, parts and internal helpers. `README.md` gains the Menus subsection and the five entries under the five headings naming Untitled UI, Base UI, React Aria and Radix Primitives. `design-system.html` gains the `#menu-panel`, `#pop-up-button`, `#pull-down-button`, `#date-field`, `#calendar` and `#status-panel` specimens and the rewritten Status bar panel section. `styles/mapping.md` corrects the shadow ledger row and records the component token note.

The catalog entry `app-shell/custom-menu-panel.md`, root catalog section and fork row, `app/fork/features.tsv` row, playbook MUE-280, the `Custom Menu Panel` changelog section, `ARCHITECTURE.md`, the rewritten status bar panel and menu bar catalog prose and refreshed anchors are aligned. The full 215-picture reference render set was re-taken at the code tree with the repo harness, and the indexes and contact sheet were updated and checked with `check_set.py` under plain `python3`.
### Step A, landed before this branch

Step A, the stop and discard behavior, landed first with its own check, now kept as `scripts/done-check-step-a.sh`. Its refinement shares the warning header, notes accessory and buttons through `TranscriberRecordingConfirmation`. Cancel takes initial focus even when notes are present, both discard variants warn that unchecked notes will be deleted, a live response only acts on the session that prompted it, and the two warnings cannot queue behind one another. Its review added a Usage rules heading to the design-system README and a mapping row naming `TranscriberRecordingConfirmation` as the one component behind the Stop warning and both discard sheets. Both Step A gates passed 3034 tests in 268 suites. At this head its acceptance criteria are kept as AC-018 to AC-031, and the gaps they exposed are fixed: a discarded stop removes its final chunk WAVs, a confirmed live discard still applies when another stop starts while the sheet is open, and launch cleanup sweeps the microphone chunk, system chunk and microphone repair temp folders. The guard suites cover each fix.

### Review refinement on o094b

An independent review of the q094b build found these defects, each fixed on `o094b`:

1. The settings pop-ups lost the column's shared width and hugged an estimate of their own label (`27-settings-dictation`). `TranscriberPopUpButton` now fills the width its row offers unless the caller fixes one, as the native pop-up did.
2. The pop-up drew from its own enabled flag only, so an ancestor's disabled state blocked clicks without dimming it, and a chosen value that cannot be picked again no longer dimmed (Dictation model in `27-settings-dictation`). It now reads the environment's enabled state and dims an unpickable chosen value.
3. The width test still took an enabled argument but asserted neither the enabled state nor the shown title. It asserts both again through `TranscriberMenuTriggerLogic.closedState`, and its suite, which the gate never ran, is registered in `TEST_FILTERS`. Its conflicting-chord check now reads the app's display name.
4. The pop-up's hover fill sat behind the opaque rest fill and never showed. Up and Down did not open a pop-up and Down did not open a pull-down, as the spec and the approved frame require.
5. Every trigger read its frame through a zero-size background view, which SwiftUI centres, so pull-downs opened from the trigger's middle (`01r-folder-browser-sort-menu`, `31h-models-language-chip-menu`) and pop-ups shifted right by half the trigger. One `transcriberMenuAnchor` modifier now reports the whole frame for every trigger, the date field and the custom pickers, and a pop-up's list grows by its title shift so it reaches the trigger's right edge.
6. Twenty menu rows still swapped their icon for a checkmark, and six Command-K rows did so without the chosen flag, so chosen rows lost their icon (`19e-chat-model-picker`, `01r-folder-browser-sort-menu`). Every row keeps its icon and marks the choice in the mark column, a pop-up whose choices share one symbol drops the icon slot, and a source guard fails a new swap.
7. The Models chip render was a hand-drawn copy of a native menu, and no render showed a pop-up open. `31h-models-language-chip-menu` now opens the real chip, which registers under its row's id, and the new `27b-settings-dictation-provider-menu` opens the Provider pop-up.
8. The five component entries named their references without links. Each gains a References line linking the Untitled UI, React Aria, Base UI and Radix Primitives pages, checked live.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- The operator's rule is followed: no native SwiftUI or AppKit dropdown remains except the macOS menu bar menus, the system text editing menu, save and open panels, `NSAlert`, and the share and contact pickers.
- The operator's date decision is followed: date fields and the graphical calendar are custom, over the person's locale calendar and first weekday, with keyboard entry and VoiceOver, and every `DatePicker` is converted.
- Architecture follows the 107 tiered hybrid: the Menu panel family is Tier 2, an extended tested value model plus data-driven views, and every new or changed component is registered in `components.json` with tier and enum axes and documented under the five README headings naming Untitled UI first and Base UI, React Aria and Radix Primitives where Untitled UI has none.
- Defaults taken, pending operator: the mixed mark draws an 8 by 2 point accentText dash because the Phosphor subset has no plain minus glyph. The date field uses `yyyy-MM-dd` as its typed example and also accepts the locale medium, short and long forms. The Dictionary Show filter stays a single-choice radio section rather than a staying-open checkbox section. The Meetings list Edit people action opens the meeting page because the list has no participants editor of its own. The chat answer export always writes Markdown after the save panel accessory removal. The narrow meeting header's Actions button is the visible Command-K entry. The speaker picker and tag picker keep their content views on the shared floating surface. The content popovers that remain (citation, recording details, insights hover, people editor, recap schedule, Time Turner search and the dictionary threshold slider) are not choice lists and stay outside the native dropdown rule. The `custom-menu-panel` features row uses `-` as its number.
- Review defaults taken, pending operator: no r094b refinement existed, because the refine lane skipped it when a stale `r094b-summary.md` from an earlier design round already stood, so `o094b` starts from the q094b head as if the refinement were empty. The reference screenshots commit only the 22 pictures the refinement moves and keep the earlier bytes for the other 194, which differ in the new run only by sub-visible rendering noise and the chat window's live clock. The settings pop-up render opens Provider rather than Microphone, because the Microphone list shows the input devices of the Mac that draws it.
- Defaults taken, pending operator on the data model: `TranscriberAccessibilityMenuItem` stores `AXMenuItemMarkChar` and `CmdChar` values and exposes them through `accessibilityValue` and `accessibilityHelp` because the SDK lacks setters.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

The work ran in the main session only with no subagents or CLIs. B1 to B15 landed as fifteen commits in order with scoped subjects, bodies and the Spec trailer, the full screenshot set was re-taken in one commit, and this record with the packet closure is the last commit. The build, two gates, render, check-set and done-check logs live in the packet `scratch/` folder, which is git-ignored. The clone started from `5a5d227e`, the q095 head. The live tree was not edited and the installed app was never touched.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

- New suites in `TEST_FILTERS`: `MenuPanelV2Tests`, `MenuPanelTriggerTests`, `MenuContextV2Tests`, `StatusPanelMenuTests`, `NotificationChevronMenuTests`, `SettingsDefinitionOrderTests`, `ExportFormatTests`, `DateFieldCalendarTests`, `FolderSectionsTests`, `ActionCopyOrderTests` and `NativeDropdownGuardTests`.
- Build: `scratch/build.log` at head `df07900a1a64c1c172f367a4ff13a59325ec5627`, `ok` line for the staged app, `build exit=0`.
- Gate 1: `scratch/gate1.log`, head `df07900a1a64c1c172f367a4ff13a59325ec5627`, 3115 tests in 286 suites passed, `gate exit=0` (160 s).
- Gate 2: `scratch/gate2.log`, head `df07900a1a64c1c172f367a4ff13a59325ec5627`, 3115 tests in 286 suites passed, `gate exit=0` (55 s).
- Against the q095 baseline of 3073 tests in 275 suites: plus 42 tests and 11 suites, zero failures.
- Spec validator `--strict`: `Errors: 0  Warnings: 0`, `RESULT: PASSED`.
- Checkers at HEAD: catalog 280 entries, 1106 anchors, violations=1 (the one known `agent-terminal` finding), playbook 280 scenarios and 280 entries with violations=0, convention violations=0, README images PASS.
- Renders: `scratch/render.log`, head `df07900a1a64c1c172f367a4ff13a59325ec5627`, `SCREENSHOT-RENDER wrote 215 pictures`, `render exit=0`. `check_set.py` with plain `python3`: `pngs=215 linked=215 missing_links=0 unlinked=0`, `contact_sheet_images=215 contact_sheet_missing=0`, `blank=0 floor=20.0 lowest=198.4 (screens/dark/16-dictations-empty.png)`, `RESULT: PASS` (`scratch/check-set.log`).
- Screenshots: 112 of the 215 pictures changed from the q095 set and were committed in the screenshot commit: 109 screens (the Meetings, meeting page, People, Dictations, Dictionary, Models, Settings, chat and search pages whose chips, pop-ups, pickers and copy changed, plus the ten menu shots `01q-folder-browser-path-menu`, `01r-folder-browser-sort-menu`, `19e-chat-model-picker`, `19i-chat-skills-menu`, `context-menu-meetings`, `context-menu-today`, `context-menu-people`, `context-menu-dictionary`, `context-menu-chat` and `context-menu-flipped`) and three component galleries (`form-parts`, `inline-table-parts`, `player`). The screenshot harness composites the floating Menu panel over the host window and hides the panel window while rendering.
- Done-check: `bash specs/system/010-app-fork-improvements/094-stop-and-discard-recording/scripts/done-check.sh` at HEAD passes every automated leg. Its only FAILs are the ten operator rows in `scratch/manual.md`: seven `Manual:` rows (status panel, pop-up and pull-down anchors, context menus, settings and picker surfaces, custom date field and calendar, narrow header Actions button, front-app focus) and three `VoiceOver:` rows (menu role and marks, pop-up and date and calendar values, trigger labels and hints). Each needs the installed app when nothing is recording.

Review refinement on `o094b`, at head `05ab59ce4c453f886bfe084665a8d76a7c95ce08`:

- Build: `scratch/build.log`, `ok` line for the staged app, `build exit=0`, README images `stale=0`.
- Gate 1 and gate 2: `scratch/gate1.log` and `scratch/gate2.log`, 3136 tests in 287 suites passed each, `gate exit=0`. Against q094b's 3115 tests in 286 suites: plus 21 tests and one suite, the paste shortcut suite now in `TEST_FILTERS`, zero failures.
- Renders: `scratch/render.log`, `SCREENSHOT-RENDER wrote 216 pictures`, `render exit=0`. That run drew part of the set at 2x after a display change, so the committed pictures stay those of the 11:42 to 11:53 UTC run at `f9ddb27a`, the same app code. A downscaled comparison of the two runs shows no content change beyond that scale and placement frame, the chat clock and sub-visible noise. `check_set.py` with plain `python3`: `pngs=216 linked=216 missing_links=0 unlinked=0`, `contact_sheet_images=216`, `blank=0`, `RESULT: PASS`.
- Checkers: catalog 280 entries, 1106 anchors, violations=1 (the known `agent-terminal` finding), playbook 280 scenarios and 280 entries with violations=0, convention violations=0, README images PASS.
- Done-check at the final tree: all nine automated legs OK, and the only FAILs are the same ten operator rows in `scratch/manual.md`, seven `Manual:` and three `VoiceOver:`.
- Spec validator `--strict` in the clone: `Errors: 3`, `RESULT: FAILED`, the same three errors with or without this record: generated metadata drift in `graph-metadata.json` and `description.json`, and `decision.md` linking `research/research.md`, which is gitignored and absent from clones. `repair-derived.cjs` refuses to run without a `.skilled` tree at the clone root, so the drift is left for the live tree.
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The manual and VoiceOver rows need the installed app when nothing is recording and are left for the operator.
- The `TranscriberPopUpButton` opens on Space, Return, Up and Down, and the accessibility mark and command characters are exposed through `accessibilityValue` and `accessibilityHelp` because the SDK lacks setters.
- The content popovers that are cards, editors or sliders rather than choice lists stay native popovers and are allowlisted in `NativeDropdownGuardTests`.
<!-- /ANCHOR:limitations -->
