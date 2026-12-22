---
title: "Design review: Settings and Models on the Raycast form"
description: "An independent design review of the Settings and Models form, its search index, narrow windows and type sizes, with the fixes asked for before landing."
trigger_phrases:
  - "settings models design review"
  - "raycast settings form review"
importance_tier: "normal"
contextType: "general"
---
# Design review: 049 Settings and Models on the Raycast form

Reviewer: independent design review, Opus high, 2026-12-12. Read only; no build, test, launch or capture.

## What was read

- Code: `scratch/049.patch` (Swift hunks) applied to a `git archive` of `31e36ad` in a private scratch folder. The eight patched source files were byte-identical to `~/transcriber-recovery/049` at the time of reading (worktree HEAD `45a4898`, rebase in progress, two files then in conflict: `screenshot-reference-render-tests.swift` and `scripts/fork.sh`). Line numbers below are from that patched tree.
- Mockup: `mockups/settings.png`, `settings.html`; the `#settings` CSS in `proposal/index.html` is identical for every settings class (`.setnav`, `.form`, `.fr`, `.tg`, `.btn`, `.ok`, `.fh`, `.si`, `.sh`). Proposal section 3.7.
- Renders: the 16 copied pictures in `transcriber-app/assets/screenshots/screens/dark/` (1225 x 800 at 1x, so pixels are points), the `before` pictures from `31e36ad`, and `049-work/sbs/`.
- Rules: `transcriber-app/AGENTS.md` (Typography and design system; Finite Settings), `design-system/styles/mapping.md`, Raycast `DESIGN.md`.
- Designer claims (`implementation-summary.md`, `audit.md`) read last.

## Verdict

**Land after fixes.** The page geometry matches the mockup closely and the settings contracts hold (every persistent control still goes through `settingsControl` / `TranscriberSettingControl`, settings order is unchanged, no control was removed). Six items should be fixed before landing: three break repo rules, one is a search feature that misses most of what it offers to find, one is an unverified narrow-window layout, and one is the rebase gate.

## Matched against the mockup (confirmed on the renders)

| Item | Mockup | App | Status |
|---|---|---|---|
| Search bar | 48, hairline under | 48, hairline y 47 | match |
| Section list | 190, rows 28, radius 6, 13 px | 190 (x 241 to 431), rows 28, `cornerSmall`, callout 13 | match |
| Section order | General, Dictations, Meetings, Appearance, Experimental; Models: Dictation, Streaming, Post-processing | same five; Models: Dictation, Live Meetings, Cleanup, Quill (+ Cotypist when built) | match; app names kept, acceptable |
| Form inset | 22 sides, 6 top | 22, 6 (form text starts x 454) | match |
| Heading | 10.5 px, 500, Ash, 14 above | 11, medium, tertiary, 14 above | match within rounding |
| Row | 40 incl. hairline, label 13 | 40 (hairlines y 125, 165, 315, 355 ...), label 13 | match |
| Tall row | 50 with 11 px subtitle | about 52 with 11 subtitle | match |
| Button | 11.5 px, 3/9 padding | 12, 26 high, 10 side padding | match |
| Granted | green dot, 12 px | 8 pt dot, caption 12, `successText` | match |
| Local storage | one row, size right | one row, size right, breakdown on demand | match |
| Switch | 30 x 18, off knob #777, on track Ash | about 35 x 15 measured (designer says 36 x 16), white knob both states | deviation, see gap 7 |

## Gaps, ranked by visibility

| # | Gap | Expected | App now | Where | Fix |
|---|---|---|---|---|---|
| 1 | Search misses most row labels | Every visible setting findable ("speaker", "voices", "OCR", "language", "thinking", "timeout" are natural queries) | 39 of 90 `settingsRow`/`settingsCompactRow` labels are in the index. Those six queries return "No matching settings". Missing visible labels include Identify in-room speakers, Remember voices, Name speakers automatically, Show live speaker names, Live transcript model, Show transcript on hover, Summary backend, Screen OCR context, Keep visible when idle, Position, Rewrite selected text, Recording format, Enable post-meeting hook, Re-transcribe after each meeting, Execution timeout, Planner model, Watch text appear during hands-free mode | `settings-section-list.swift:72-112`; test `settings-section-list-tests.swift:67-101` | Add the visible labels per heading. Extend `indexMatchesSource` to extract every `settingsRow(`/`settingsCompactRow(` label per pane and require it in the index, with a short allowlist for backend-only duplicates (Account, Model, API Key, URLs). The test today only proves headings, not labels, and its keyword check is a substring match over whole source files, comments included. |
| 2 | Heading case is mixed on every pane | Sentence case, as the mockup and the code comment at `settings-row-layout.swift:140` say | "iCloud sync", "Local storage" sit beside "Meeting Context", "Meeting Summaries", "Speech Recognition", "Dictation Cleanup", "App Formatting", "Auto Export", "Meeting Notifications". Models: list says "Live Meetings", heading says "Live meetings" (`models-view.swift:396`, `app-state.swift:73`) | `settings-view.swift` `settingsSection("...")` calls, e.g. 961, 1626, 2430 | Sentence-case all headings and the index entries together (the index test keeps them in step). Pick one case for the Models category titles. Designer lists this as a known limitation; it is cheap and visible on the first screen. |
| 3 | Warnings and errors shrink to 11 in the form | AGENTS.md: "Do not shrink instructions or warnings into metadata to make them fit." | `SettingsNote` sets 11 for every tone in the form, including `.warning` and `.error` (10 call sites) | `settings-row-layout.swift:201-204` | Keep `.helper` at 11 in the form; keep `.warning` and `.error` at 12 (`captionMedium`). |
| 4 | Type values changed without the rule and ledger | AGENTS.md: row labels 14, "Settings group headings use 11 semibold"; mapping `sectionHeading` 11/600; `settings-row-layout.swift:6` says roles live in `docs/typography.md` | Form labels 13 (`:254`), form headings 11 medium via `metadata()` (`:143-144`), notes 11 (`:202`). The patch touches no AGENTS.md, `docs/typography.md` or `mapping.md` | as listed | LOGIC-SYNC: the approved mockup (13 px labels, 10.5 px / 500 headings) contradicts the AGENTS.md type rule. If the mockup prevails, amend the AGENTS.md Typography bullet ("Settings form rows 13, form headings 11 medium"), `docs/typography.md` and the mapping text hierarchy in the same commit. Operator decision. |
| 5 | Narrow windows not verified, and the list never yields | AGENTS.md: "Verify normal and narrow windows." | No settings render at the 860 narrow size. The 190 pt list is fixed, so the form shrinks fast (table below). At the 520 pt window minimum the form content is 89 pt wide with a 196 sidebar (45 pt with today's 240), against 260 / 216 before | `settings-section-list.swift:170-185` | Below a page width (suggest form content under about 320 pt), swap the list for the compact section menu the patch removed (`Picker` in `.menu` style, still listing the Models group), or an icon rail. Add narrow renders for General and Meetings. |
| 6 | Quill "Rewrite selected text" row squeezed (pre-existing, now worse) | Label left, switch right, the access note under the label | "Review access" and an unbounded one-line reason sit in the control column; the label wraps to four lines in a 200 pt column (two lines before). Same pattern on "Screen OCR context" | `setting-control.swift:25-45` (row is `settingsCompactRow`, so the control is `fixedSize` horizontally) | Bound the reason text (`.frame(maxWidth: rem(240), alignment: .trailing)`) or move it under the label as a `SettingsNote(.warning)`. Not caused by 049, but the narrower form column makes it the most broken-looking row on Experimental. |
| 7 | Switch size and state | 30 x 18; off knob gray, on track Ash | about 35 x 15, white knob in both states | `setting-control.swift:118-129` | Justification accepted: the native switch offers only mini, small and regular, and mini is the closest width. Record it as an "adapted" row in `mapping.md`. Note: the on track renders dark gray in both the before and after pictures, so the Ash tint is unproven in offscreen renders; check it once in the live app. |
| 8 | Cotypist availability read from disk in a view body, two sources | AGENTS.md Finite Settings: no model-file probes in view bodies; one availability source | The list calls `ModelsCategory.visible`, which runs `FileManager.fileExists` (`cotypist-setup.swift:60`) on every Settings and Models body; search hides Cotypist from `settingsModelAvailability.cotypistAvailable`. The probe existed on Models before; 049 spreads it to every Settings pane | `settings-section-list.swift:173` vs `:194` | Filter with `appState.settingsModelAvailability.cotypistAvailable` in both places. |
| 9 | Stale picture | One design in the screenshot set | `28-settings-meetings-full.png` stays the old card layout (cropped by 45a4898) | screenshot index | Redraw with the fixture calendars the designer is adding, before or with landing. |
| 10 | Cotypist render has no selected row | The open page is selected in the list | `35-models-cotypist.png` shows the Cotypist page while the list omits Cotypist (harness has it unavailable) | render harness | Make Cotypist visible for that shot, or drop the shot. |
| 11 | VoiceOver label differs from the visible label | Name matches the text | Visible "Skilled Transcriber data and downloaded models", spoken "Storage breakdown" | `local-storage-usage-view.swift:46` | Use the visible text as the label; keep the expanded/collapsed value. |
| 12 | Render locale leaks region format | Neutral fixture locale | "System Language - en_US@..." and "444,1 MB" show the render Mac's region | render harness | Pin a fixture locale in the harness. Low. |

## The 540 point breakpoint

The breakpoint now measures the form column: content width = window - sidebar - 191 (list and hairline) - 44 (insets). Before it was window - sidebar - 64.

| Sidebar | Stacks below (after) | Stacks below (before) | Form content at 860 | Form content at 520 min |
|---|---|---|---|---|
| 240 (today) | 1015 | 844 | 385 | 45 |
| 196 (fix pass) | 971 | 800 | 429 | 89 |
| 68 (collapsed) | 843 | 672 | 557 | 217 |

- The default window (1120 wide) stays inline at either sidebar width. The mockup frame (980) is inline only after the 196 sidebar lands, by 9 points.
- Regression band: windows between about 800 and 971 pt (after the fix pass) now stack rows that were inline. Stacking is the designed fallback and keeps editors alive (the window-appearance test covers both styles), so this is a look change, not a break.
- Real risk is below about 730 pt, where the fixed list leaves too little form (gap 5). The proposal flagged this as the medium risk; it was not rendered.
- Optional: in the form style, a 240 control width with a 480 breakpoint would move the band down by 60 pt. Not required.

## Reachability and flows

- Every setting is still reachable: the five panes render the same `paneContent` as before; only the segmented picker was removed, and the list replaces it. The Models sidebar entry stays, and both pages draw the list, so each reaches the other.
- Settings contracts kept: no new toggle or menu binding; switch styling is a modifier inside `TranscriberSettingControl`; no new view-body probe other than gap 8; `SettingsRow`, `SettingsSectionHeading`, `SettingsNote` remain the building blocks.
- Models download, select, update and delete: the patch changes only containers (`modelFormGroup()` replaces the card padding, fill and stroke) and section spacing. No action, button or state path changed. The accent edge on the active card is gone; the "Active" badge carries the state, as the Dictation render shows.
- Feature tour: `.modelLibrary` lost its scroll id (it was on the removed category strip), so its `scrollTo` is a no-op; the spotlight now lands on the list's "Models" header. Harmless; pointing it at the Dictation row would match the step copy ("Models → Dictation") better.
- Permission rows: the System Settings link is invisible until hover but still focusable by keyboard. Low risk.
- `compactActionButton` now ignores its `systemImage` argument (`settings-view.swift:3972-3985`). Fine visually; the parameter is dead.

## Privacy

None of the 16 pictures 049 copies shows an account, email address, calendar name or file path. I opened 26, 26-full, 27-full, 28, 29-full, 30-full, 31-full, 32, 33-full, 34 and 35. The Meetings full picture with real calendars was deliberately not copied, and 45a4898 already cropped it. Residual: region format in gap 12.

## Behavior risks

- Search scroll after a cross-page open: the anchor scroll waits one `Task.yield()` after the pane mounts. Coming from the Models tab, the Settings view is created fresh and its first layout may not be complete. Unproven either way; no test drives the scroll.
- Rebase onto 45a4898 brings in f9fe32b (People) and had conflicts in the render test catalog and `fork.sh`; the 2063-test gate ran on 31e36ad only.

## Designer claims checked

| Claim | Result |
|---|---|
| Gate: 2063 tests in 191 suites passed (gate3, gate4, gate5) | Confirmed in the logs, on 31e36ad only |
| Build ok, render wrote pictures | Confirmed (`build-run.log` exit 0; render log exit 0) |
| Geometry numbers in `audit.md` | Confirmed on the renders (48, 190, 28, 22, 6, 40-pt pitch, 13 labels) |
| Switch 36 x 16 | Consistent with my 35 x 15 measurement |
| "People, About, Dictionary and the Time Turner page render as before" | Unconfirmed: not rendered side by side in this review; the code keeps the card style as the default, which supports it |
| "Return or a click opens the result and scrolls to its heading" | Unconfirmed: the test proves state, not the scroll |
| 540 breakpoint now stacks under about 1015 | Confirmed by arithmetic (240 sidebar); the narrow-window consequence was not examined |

## Must-fix list

1. Search index: add the visible row labels and make the test require every row label (gap 1).
2. `SettingsNote`: warnings and errors stay at 12 in the form (gap 3).
3. Type rule: operator decides mockup vs AGENTS.md; then amend AGENTS.md, `docs/typography.md` and `mapping.md` in the same commit (gap 4).
4. Narrow windows: add a compact section fallback below about 320 pt of form, and narrow renders (gap 5).
5. Cotypist availability from `settingsModelAvailability` in the list (gap 8).
6. After the rebase: rerun the full gate and the renders, including `28-settings-meetings-full.png` with fixture calendars (gap 9).

Should fix before landing if cheap: sentence-case headings (gap 2), the Quill row width (gap 6), the mapping ledger row for the mini switch (gap 7).
