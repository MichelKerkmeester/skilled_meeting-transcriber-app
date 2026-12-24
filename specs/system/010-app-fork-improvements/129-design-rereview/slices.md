---
title: "Build Slices: Design re-review and approved changes"
description: "The sixteen build slices and the closing slice of the design re-review, each with a builder brief, its files and its items, plus the settled contradictions and the check against the code."
trigger_phrases:
  - "design rereview slices"
  - "design rereview builder brief"
  - "widgets page specification"
  - "meetings list without figures"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Build Slices: Design re-review and approved changes

> The complete work for the builders: every item with its place, target, states, copy, accessibility, limits, tests, renders and done check. `plan.md` holds the approach and `tasks.md` the order. A builder who has not seen the reviews needs only this file.

Written on 2026-12-22 from eight read-only design reviews of the lanes of packets 120 to 128 and two whole-app reviews of layout balance and design system. The ids in square brackets name the findings of those reviews. Pictures are named by their file in `app/assets/screenshots/`. Board names such as `audit-browse/Browser` mean the approved boards of the design workspace, which stay outside the repository. All Swift paths are under `app/native/sources/native-app/` unless they start with `app/`.

---

<!-- ANCHOR:before-build -->
## 1. BEFORE THE BUILD STARTS

The build starts only after packets 120 to 127 have landed on the identity cleanup. Packet 128 (Mistral and model choice) must also have landed for the items marked "needs 128". If it has not, skip those items and report them open.

Line numbers below come from the lanes and will have moved. Find the symbol first and use the path as a hint. All paths are under `app/native/sources/native-app/` unless they start with `app/`. Rebase `w129` on the wave gate head first, because every product commit of this packet must follow it. The identity cleanup may rename files and symbols again. The lanes still use two names for the shared button style, and lane 128 already has `.buttonStyle(.transcriber(...))`. Use the name the landed head has.

Re-check these first, in this order, and write the answers in the packet:

1. `git log` shows packets 120 to 127, and which of 128 is present.
2. `TranscriberButtonLabel` exists in `design-system/atoms/button-style.swift`. Packet 121 added it: a text label with `spacing10` side padding. It already repairs Review access, the About notices buttons, Insights Try Again, onboarding Retry and Skip, and Quill Follow up. Do not write a second padded button atom.
3. `transcriberScopeChip()` keeps the caret clear of its label. Packet 124 fixed this. Only look at the picture.
4. `TranscriberActionBar` carries the changes of packets 122 (`pageActionLabel`), 123 (`showsActions`) and 124 (`context`, `editSession`, `Room`). All three edited this file, so check that the merge kept each one.
5. `TranscriberFocusModality` from packet 127 decides when a focus ring shows. Every new focus ring reads it.
6. Line numbers in `TranscriberLineNumberedEditor` stand beside their own lines (fixed in packet 124).
7. The notes page has no fixed toolbar and no bottom action bar. The operator removed both. Do not bring them back.
8. A surface whose sources or pictures changed after the head its review names is read again before its slice starts.
9. Re-take the full render set once at the landed head and keep it outside the repository as the "before" set. An item whose fault is no longer visible or present in code is closed as "already fixed", with evidence.
<!-- /ANCHOR:before-build -->

---

<!-- ANCHOR:rules -->
## 2. RULES FOR EVERY SLICE

- Follow `sk-code--skilled-transcriber/SKILL.md` and `app/design-system/DESIGN.md`. Colours, type and spacing come from `TranscriberTheme`, local lengths from a named metric or `rem(_:)`. No raw hex, no new private style.
- Dark only. No native `Menu`, menu-style `Picker`, `.contextMenu` or `.popover`. Every menu is a `TranscriberActionPanel`.
- Common actions stay visible and clickable. Command-K is only the power path. Every search match uses `TranscriberSearchHighlight`.
- One owner per file. Section 4 gives each file to one slice. If you need a change in a file you do not own, write it in your handoff under "Requests" and do not edit it.
- Nobody but slice Z edits these shared files: `app/design-system/README.md`, `DESIGN.md`, `components.json`, `design-system.html`, `app/assets/screenshots/**`, `app/feature-catalog/**`, `app/manual-testing-playbook/**`, `app/changelog/**`, `ROADMAP.md`, `scripts/gate-config.sh` and `screenshot-reference-render-tests.swift` (A3 prepares that last one once). `design-system-baseline.tsv` never rises.
- A slice does edit the folder page `app/design-system/components/<name>/README.md` of a component it owns, and the folder `README.md` beside code it changes.
- Put new pictures in the fixture file A3 made for your slice (section 3, A3-01). Render with `TRANSCRIBER_SCREENSHOT_ONLY` into a folder of your own outside the repository, open every picture, and compare it with the board and with the "before" set. Slice Z writes the pictures into the repository.
- Fixtures are invented: no real names, meeting titles, companies or addresses.
- Add tests to existing suites of your area, so `GATE_TEST_FILTERS` does not change. If a new suite is needed, name it in the handoff for Z.
- Every new or changed control: visible label or accessibility label, native focus order, 2 point `accentText` ring under keyboard navigation, `textTertiary` once when disabled, Reduce Motion honoured, hit area at least 24 points in the main window. Check 100 and 200 percent zoom and the 520 by 600 minimum window.
- Copy is short sentence case, with no em dash and no semicolon.
- Never use the operator's running app. Heavy steps go through the shared `heavy-slot` queue of the lane workspace, whose path the builder prompt gives. Commits are small, have a body and the packet's Spec trailer, and are never pushed by a builder.

**Done check for every slice:** each item is done with a file and line or reported open with the reason, the focused tests pass and fail without the change, the gate passes twice with equal counts, `python3 -I scripts/checks/convention_check.py` is clean, every named render was opened, and the handoff lists: head, items, renders changed, documents for Z, requests to other slices.

**Who builds.** Sonnet 5.6 medium owns every slice, except that Opus 5.6 medium builds the items each brief names, because they touch state, concurrency, stored data or the editor model. One builder at a time works in a slice. When both work in one slice, Opus starts from the head Sonnet left, unless the brief says otherwise, and the slice is handed off once.

Size: S is up to about half a day of ordinary work, M one to two days, L more. `within` means no approved board choice is reversed. `no-board` means that no board draws it, so it is also free to build. `operator` means that the operator approved a change to an older board on 2026-12-22. Such an item names the board rows it replaces, and nobody restores them. Section 6 records the answers.

### Code under the licence hold

Code ported from Veil goes to no remote before the owner's written grant, and the landing check fails when a commit breaks these rules.

- **Which files.** A Veil file is a Swift file with a `Veil source:` line, a file that packet 121 or 122 added or renamed (`recording-island.swift`, `design-system/organisms/bluetooth-audio-panel.swift`, `board/board-list.swift`), or a file that an earlier commit of this packet marked as held back. Before the first commit run `git grep -l 'Veil source:' -- 'app/*/sources/*.swift'`. The table in section 4 names them per slice.
- **Commit apart.** A commit that changes, moves or deletes a Veil file, or adds a new overlay, board or widget file, holds nothing else. Its message has the line `Veil: held back` alone on its own line, beside the Spec trailer. Tests, documents and shared code of the same item go in their own commits without that line. The check cannot recognise a new file, so the builder marks it.
- **Order inside an item.** First the shared part, then the Veil commit that uses it, then the tests. When a shared file calls into a Veil file, as the Widgets route does, the Veil commit comes first. Every commit builds.
- **Shared names stay.** Never remove or rename a shared token, type or input that a Veil file still uses. Keep the old name as a forward until the hold is lifted, because the held-back files may stand in the public tree in an older version.
- **Changed by 121 or 122.** `controller.swift`, `app-state.swift`, `dashboard-root-view.swift`, `settings-view.swift`, `button-style.swift`, `segmented-control.swift`, `action-bar.swift`, `theme.swift`, `palette.swift` and others were changed there too. A change needs no marker when it is not Veil work, but such a file is never published whole. Name each one in the handoff.
- **The padded label.** `TranscriberButtonLabel` comes from packet 121 and is not public. Do not write a second one. List every file that needs it in the handoff, so the landing session can write `<path><tab>Veil: needs 121` in its list of held-back files. That holds for every slice, since A1-03 spreads the label.
- **Trailer.** Every product commit carries the packet's Spec trailer.

### Page grid

One enum, `TranscriberPageGrid` (A0-05), holds these values or points to the token that has one already. All numbers are unzoomed points.

| Rule | Value | Token |
| --- | --- | --- |
| Page bar | 38, always the first row, title inset 12 | `TranscriberActionBar.height` |
| Path row | 40, always the second row where a page has a path, the meeting page included (C-20) | `TranscriberBrowserMetrics.header` |
| Page actions row | 36 | B-09 |
| Search row | 48 | as built |
| Card and form gutter | 24 at every width | `pageInset`, now 32 |
| List page | plate inset 6, text line 16 | `TranscriberInlineTableMetrics` |
| Side list column | plate inset 12 on both sides, in Settings and Templates (I-07), divider from the bar's rule to the window edge | `sideListInset`, new |
| First content under the bar on a card page | 20 | `contentTop`, new |
| Gap between cards | 16 | `spacing16` |
| Reading column | 760 wide with 720 text | `MeetingPageMetrics` |
| Meeting page header | the left edge of the document text (C-17), at least 32 wide and 24 narrow. Recording keeps 32 | `MeetingPageMetrics` |
| Form column | 784 | `SettingsPageMetrics.formWidth` |
| Board column | 1048, centred | `BoardListMetrics.contentMaxWidth` |
| Widest list, table, chart or widget page | 1240, centred | `pageWideMaxWidth` |
| Main list beside other panes | at least 400 | `mainListMinimum`, new |
| Preview pane | 284 or 344, plus 28 percent of the pane above 1243, up to 520 | `TranscriberBrowserMetrics` |
| One column below | 760 of page width. Insights and Templates change at 900, widget tiles at 640 | as built |

### Target tokens

| Kind | Target | Item |
| --- | --- | --- |
| Control height | 22 compact, 28 regular, 36 large (`largeControlHeight`), side padding 8, 10, 12 | A0-09 |
| Radius | key cap 4, chip and badge 6, control, field and row 8, floating panel 12, card and sheet 16, full-screen notice 20 | Z-04 |
| Elevation (black opacity, radius, y) | `drag` 0.35, 7, 3. `floating` 0.60, 18, 10. `overlay` 0.80, 25, 18. `spotlight` 0.90, 40, as built | A0-06 |
| Motion | `feedback` 0.12, `navigation` 0.15, `reveal` 0.20, `pressIn` 0.06, `pressRelease` 0.14 | A0-06 |
| Status tint | `statusFill` 0.12 and `statusBorder` 0.30 for every tone | A0-07 |
| Disabled | text `textTertiary` once, shapes `disabledGraphic` 0.45 | A0-04 |
| Scrim | black at 0.30. Global search and the tour keep their own | A0-06 |
| Hover and press | `stateOverlayHover` 0.06, `stateOverlayPressed` 0.11 | A0-04 |
| Activity colours | step 3 `#268A80`, step 4 `#4CB987`, the others stay | A0-08 |
| Names | `listAsh` to `textMetadata`, `listIron` to `avatarFill`, `listBorder` to `controlBorder`, `listHairline` to `hairlineQuiet`, values unchanged | Z-07 |

Items written before the renames use the old names. They stay valid until Z-07.
<!-- /ANCHOR:rules -->

---

<!-- ANCHOR:stage-1 -->
## 3. STAGE 1: SHARED PARTS, BEFORE ANYTHING ELSE

A0 lands first and alone. A1, A2 and A3 then touch different files and may run in parallel. Land them in the order A1, A2, A3. Stage 2 starts from that head. A1 works in the files A0 had, so it starts from A0's landed head.

If time is short, A0-01 to A0-03 and the zoom repairs (A0-10, D-08, E-13) give the most: visible focus and a correct app at every zoom.

### Slice A0: design system foundations

> **Builder brief A0.** Owner: Sonnet 5.6 medium. Opus: none. Order: stage 1, before everything else, alone. Depends on: the landed head and section 1. Files: those of A1, plus `design-system/tokens/motion.swift` (new), `design-system/tokens/forced-state.swift`, `design-system/atoms/focus-ring.swift` (new) and `design-system-convention-tests.swift` with its baseline. Build in the order written, one commit per item. Hands on: the ring, the interaction value, elevation, motion, tints, sizes and the grid.

**A0-01 Close the holes in the ratchet.** High, S, no-board. [system-23]
- Where: `design-system-convention-tests.swift`. It skips whole files, among them `models-view.swift` and the indicator picker, and does not see opacity, duration, shadow, control heights or double scaling.
- Target: rules `doubleScale`, `focusRing`, `shadow`, `duration`, `opacity` and `controlHeight`, each with today's count per file as baseline, so nothing has to be repaired first. `models-view.swift` and the indicator picker enter the scan. Floating files get a rule that forbids live length tokens, also at today's count. This is the one time that rows are added to the baseline. After it the numbers only fall.
- Check: one planted violation per rule fails. The pattern for `doubleScale` is `rem\([^)]*TranscriberTheme\.(spacing|corner|glyph|control|focusRing|page)`, 78 plain calls in lane 128.

**A0-02 One focus ring that can be seen.** High, M, within. [system-02, system-04]
- Where: 14 places draw the ring by hand. On the round play button it is `accentText` inside a fill of the same colour, so the contrast is 1.00:1.
- Target: `.transcriberFocusRing(_:isFocused:placement:)` in `focus-ring.swift`. `.outside`, behind a 2 point dark gap, is the default. `.inside` is for full-width rows, table cells and fields. It reads `TranscriberFocusModality`, the forced state and the exempt flag. Use it in every atom and in the A1 molecules, the play button first. The time link drops its second ring. Other owners swap theirs in their adoption item.
- Must not change: search fields show focus with the caret alone.
- Check: the ring reads 3:1 or better against what lies beside it. Player-controls gallery on a wider canvas, and one gallery page with every focusable control focused.

**A0-03 The pop-up style keeps its title.** High, S, within. [system-03]
- Where: `TranscriberTriggerButtonStyle` in `screen-control-styles.swift`. The open or pressed fill is an opaque overlay above the label, confirmed in code. Lane 125 repaired it, so keep its version in the merge: frame first, one fill, behind the label.
- Target: also the shared ring, `cornerMedium` and `controlHeight`. A2-11 uses it in the button itself.
- Check: a test that the fill lies behind the label. Pop-up gallery at rest, hover, open, focused and disabled.

**A0-04 The gallery shows only what the app does.** High, M, within. [system-06]
- Where: `TranscriberSwitchStyle` draws hover and pressed only when a gallery forces them. In the app it answers nothing.
- Target: one `TranscriberInteraction` value (hover, pressed, focused, enabled, forced) for button, icon button, switch, player and triggers. `forced` may replace the input of a state and is never the only way in. The switch reads hover and `isPressed` with the two shared overlays. Disabled text is `textTertiary` once, disabled shapes `disabledGraphic`.
- Must not change: selected, tinted and disabled looks of the galleries. Check: a test that a file which reads a forced state also has the real input.

**A0-05 One page grid.** Medium, M, within. [layout-04, layout-12]
- Target: add `TranscriberPageGrid` with the table of section 2. `pageInset` becomes 24, `TranscriberPaneHeaderMetrics.pageInset` goes and its callers read the theme value. Export `tokens.json`.
- Also changed by the token: the terminal pages, dictation formatting, About and narrow Templates. Look at each picture. The meeting page keeps 32.
- Add a sweep helper for tests: pure layout functions over windows from 520 to 2560 at zoom 1 and 2, no negative width, and no list that gets narrower while the window grows, except at a named breakpoint. B, C, G, I and K add their page. Z-11 closes it.
- Check: 57e, 57r and the terminal pictures start 24 from the page edge. Board does already.

**A0-06 Elevation and motion have names.** Medium, M, within. [system-09, system-12]
- Target: `TranscriberElevation` with one modifier, black only, radius and offset following zoom and the exempt flag. Move `TranscriberMotion` from `control-styles.swift` to `motion.swift` and add `reveal`. Add `scrim` and `topHighlight`. The shimmer reads `shimmerSweep`. Export all of it.
- `MotionTokens` is used by Veil files, so it stays, and Z-07 gives it a second name. Owners swap their own calls (adoption items). Artwork glows, the switch knob and the two guides that imitate System Settings keep theirs.
- Check: menus are equal to the byte. A test sets Reduce Motion and expects no animation.

**A0-07 One strength for a status.** Medium, S, within. [system-08]
- Target: `TranscriberStatusTone` (accent, success, info, warning, destructive, neutral) with `ink`, `fill` 0.12 and `border` 0.30. Notice and badge use it, badge gains info. Today an amber edge is 0.40 and a red one 0.20, so the lesser message looks heavier. The destructive button steps stay.
- Check: notice and badge galleries, badge text at 4.58:1 or better. A1-04 sets the layout on top.

**A0-08 Even steps in the activity colours.** Medium, S, no-board. [system-10]
- Target: `chartSequential3` `#268A80` and `chartSequential4` `#4CB987` as new primitives. The two busiest steps are 1.33:1 apart now and become 1.71:1. `tealHex` and `successGreenHex` stay for the chart series.
- Check: neighbouring steps differ by 1.6 or more. Calendar-heatmap gallery and 21, also in grey.

**A0-09 One size name for all controls.** Medium, M, within. [system-14]
- Target: `TranscriberControlSize` with `compact` 22, `regular` 28 and `large` 36, and `height`, `glyph`, `sidePadding` and `font`. Button, icon button, segmented control, menu label, field, pop-up and search field take it. The old enums forward and stay, since Veil files use them. `TranscriberButtonLabel` reads `sidePadding`.
- Must not change: the switch and key caps. Check: a gallery row with every control at each size on one baseline, and all other pictures equal to the byte.

**A0-10 Lengths are scaled once.** High, S, within. [system-01]
- Problem: `TranscriberTheme.spacing8` already holds `rem`. `rem(TranscriberTheme.spacing8)` is 32 instead of 16 at 200 percent. From code, so first render one page at 200 percent that shows it.
- Target here: `time-link.swift` and `action-item-row.swift`. Write the rule in both files' comments and for `DESIGN.md`: a `static let` metric is in plain points and needs `rem`, a `static var` is already scaled. D, C, B, A2 and J repair their own files.
- Check: pictures at 100 percent equal to the byte.

### Slice A1: controls, notices and tokens

> **Builder brief A1.** Owner: Sonnet 5.6 medium. Opus: none. Order: stage 1, lands after A0. Depends on: A0. Files: the list below. Hands on: `disabledPlate`, the padded label, the panel notice, the Done row, the sheet label, the stacked action item, the two choice faces.

Owns: `design-system/atoms/**`, `control-styles.swift`, `design-system/tokens/theme.swift`, `design-system/tokens/palette.swift`, `app/design-system/tokens/tokens.json`, `app/design-system/styles/mapping.md`, and in `design-system/molecules/`: `segmented-control.swift`, `scope-chip.swift`, `menu-label.swift`, `notice.swift`, `sheet-footer.swift`, `action-item-row.swift`, `pane-header.swift`, `search-bar.swift`, `empty-state.swift`, `form-parts.swift`, `underline-tabs.swift`, `toolbar-tabs.swift`, `slider.swift`, `stepped-slider.swift`, and `design-system/organisms/sort-chip.swift`. In stage 1 only it also makes the history chevron edit in `design-system/organisms/meetings-folder-browser.swift` (`TranscriberPathBar`).

**A1-01 Make the unset segment readable.** High, S, within. [boards-29, sidebar-insights-chat-01, first-run-and-system-01]
- Where: `TranscriberSegmentedControl.switchSegment`. Seen in 19f, 19g and the segmented-switch gallery: "Provider default" is white on a near-white plate. The function computes `kind` and then passes `selectedKind` to the style.
- Target: pass `kind` to the button style. An unset selection wears the `.secondary` face with `textPrimary` text, and `TranscriberSegmentedControlLogic.showsSelectionOutline` returns true for it. The accessibility value stays "Default".
- Must not change: selected, tinted and disabled segments.
- Check: test the resolved kind of a selected unset option. Render segmented-switch, 19f, 19g.

**A1-02 Draw disabled history chevrons bare.** Medium, S, within. [meetings-disabled-chevrons, meeting-page-26, sidebar-insights-chat-07]
- Where: `TranscriberButtonStyle`, `TranscriberPaneHeader`, `TranscriberPathBar`. Disabled Forward has a filled box while working Back has none.
- Settled: the approved Buttons board draws a disabled quiet text button with a plate, and the approved meeting and browse boards draw the disabled chevron bare. Both hold when the change is limited to icons. Do not change the disabled look of text buttons.
- Target: an opt-in on the style, `disabledPlate: false`, used by Back and Forward in both history controls. Disabled is then only the glyph in `textTertiary`, no fill, no border. Slice C uses the same input for the find arrows and slice B for the preview copy icon.
- Check: path-bar gallery, 01h, 04p, 21. Update the button and icon-button pages.

**A1-03 Finish the padded button rule.** High, S, within. [settings-02, first-run-and-system-16]
- `TranscriberButtonLabel` stays the one label for a text button. Give it an optional trailing Phosphor glyph and the `fixed` metrics when the view is zoom exempt. A regular button is `controlHeight` 28 high, a compact one 22, with a 28 point hit area when it is a recovery action in the main window.
- Add a test beside `DesignSystemConventionTests` that fails when a `Button("text")` takes a filled or bordered app style without padding. Give it a list of the present offenders by file so the other slices can empty it: insights, calendar, board, widgets, shortcuts, about and settings files.
- Check: button gallery. The other slices replace their own call sites.

**A1-04 One layout for every notice panel.** Medium, S, within. [first-run-and-system-17, overlay-14]
- Where: `TranscriberNotice`, panel presentation only.
- Target: glyph `glyphSmall` centred on the first text line, inset `spacing12`, radius `cornerMedium`, title `captionSemibold`, message `caption`, action at the trailing edge. Only ink, tint and border differ per style. Info gets `TranscriberIcon(.info)` and honours the existing symbol input. A one-line message without a title aligns on the first baseline with its button.
- Must not change: banner, progressBanner, blocker, bar, toast and outcome.
- Check: notice, people-parts, capture-mode-control and bluetooth-audio-panel galleries, 56i. Test one-line, wrapped and titled forms.

**A1-05 Let a processing row report Done.** Medium, S, within. [part of meeting-page-21]
- `ProgressStatusRow.transcription` in `notice.swift` gains a complete form: green check, "Transcription", trailing "Done". Slice C passes the state.

**A1-06 Sheet buttons have one shape.** Medium, S, within. [part of first-run-and-system-05]
- Add `TranscriberSheetActionLabel` in `sheet-footer.swift`: `headline`, `spacing12` sides, 28 high, optional leading glyph. Slice M uses it.

**A1-07 Stacked action items.** High, S, within. [part of meetings-action-items]
- Where: `TranscriberActionItemRow`. In a narrow preview the text has a column one letter wide (01w), because 110 points are kept for an owner and 68 for a date even when both are empty.
- Target: a `layout` input, `.columns` (default, as today) and `.stacked`. Stacked gives the text the full width beside the checkbox. Owner chip and date sit on a second line at `spacing4`, drawn only when they have a value. A finished row shows no Done word but keeps it in the accessibility label.
- Check: gallery row for both layouts at 243 points wide. No word is split.

**A1-08 Two faces for a choice.** Medium, M, no-board. [first-run-and-system-18]
- A field in a form is `TranscriberMenuTrigger`: border, 28 high, up-down caret. A filter or view choice in a header is `transcriberPanelChip()`: border, 22 high, down caret at `glyphSmall`. A bare label is allowed only inside a table row and gets its border on hover and focus.
- Bring the shared components of this slice and their galleries to these faces with the chrome of A1-11. `TranscriberMenuTrigger` and the pop-up button live in A2's files, so A2-11 does those. Slices G, H and J move their own screens.
- Check: setting-control, settings-rows, pop-up-button, menu-label, menu-trigger, pull-down-button, scope-chip and sort-chip galleries. "Summary language" looks the same in both galleries that show it.

**A1-09 Check the ticks beside capsules.** Low, S, within. [overlay-15, first-run-and-system-19]
- Pictures show a short vertical tick outside each end of a stroked capsule. It is not confirmed in a live window. Draw one capsule in an offscreen window at 2x first. If the tick is real, `TranscriberControlShape` returns a `RoundedRectangle` with half the height as radius, and `switch-style.swift` uses it. If only the harness draws it, change nothing and tell Z.

**A1-10 Room under the two Insights charts.** Medium, S, within. [part of sidebar-insights-chat-12]
- Raise the chart and heatmap card heights together to 324 only if slice K's layout still lacks 12 points between the axis labels and the footer. Do it here, export `tokens.json`, and tell K.

**A1-11 Triggers answer the pointer.** Medium, M, within. [system-07]
- Where: the scope chip, the sort chip and the chip menu label have no hover, pressed or open state, so nobody can tell which chip owns the open panel.
- Target: one `TranscriberTriggerChrome` in `design-system/atoms/` with the faces `field`, `chip` and `bare`, the same faces as A1-08. Hover adds `stateOverlayHover`, open and pressed `stateOverlayPressed`, focus the ring of A0-02, disabled `textTertiary`. The sort chip becomes 22 high.
- Check: one gallery with three faces in five states. Open one chip on Meetings.

### Slice A2: rows, menus, tables and the page bar

> **Builder brief A2.** Owner: Sonnet 5.6 medium. Opus: A2-06, because one shared bar carries every page's state after three merged edits. Order: stage 1, lands after A1. Depends on: A0, and A1-11 for A2-11. Files: the list below. Build A2-06 last with A2-08 and A2-09, since all three edit `action-bar.swift`.

Owns: `design-system/molecules/list-row.swift`, `design-system/organisms/action-bar.swift`, `action-panel.swift`, `menu-panel.swift`, `item-context-menu.swift`, `editable-table.swift`, and `inline-table-layout.swift`, `custom-panel.swift`, `page-layout.swift`.

**A2-01 Menus use the room they have.** High, M, within. [pages-22, first-run-and-system-11]
- Lane 128 meanwhile fits the width of a menu to its second lines. The height cap is untouched and still at fault.
- Where: `TranscriberListMetrics.actionPanelScrollCap` (340), `TranscriberActionPanelLogic.listHeight`, `TranscriberContextMenuPlacement`. Forget voice is hidden or cut in 12b and context-menu-people with free space below.
- Settled: one rule for both. The list may use the room between its anchor and the window edge, up to 560 unzoomed points. When it still scrolls, fade the last 24 points into `backgroundRaised` at each cut edge and end the visible part halfway a row. A caller's `maximumHeight` still wins.
- A subtitle may take two lines in every row, and the measured height counts it.
- Check: 12b, 15b, 15e, both context menus, and a 520 by 760 picture with the fade. Global search and the slash list keep their bounds.

**A2-02 A menu starts on the checked row.** High, S, within. [meeting-page-17, settings-21]
- Where: `open()` and `selectedID` in the menu panel host, and `TranscriberActionPanelState.selectedID`. From code, `open()` uses the stored selection when the request carries one, else the first enabled row. Pop-up buttons and right-click child pages already pass or find the checked row, so the fault is in menu triggers that pass none. In 05p Return would rename every line, in 04s it starts the wrong model, in 31h it changes the language.
- Target: with an empty filter use the stored selection, then `TranscriberActionPanelLogic.checkedID(in:)`, then the first enabled row. The same rule holds for child pages. Trace the Models language chip, because its cause is not confirmed.
- Check: tests for host, child page and chip. 05p, 31h, 04s.

**A2-03 A submenu names itself once.** Medium, S, no-board. [first-run-and-system-12]
- Child pages use the placeholder "Search…", skip a section title equal to the page title, and hide the filter when the parent action sets `filtersPage: false`. Typing and Escape keep working.
- Check: the three meeting-model menu galleries (needs 128) and 27b.

**A2-04 A model name outranks its badges.** Medium, S, within. [sidebar-insights-chat-16]
- In a row without a subtitle put the badges in `ViewThatFits`: all, the first, none. The title keeps its full width and Default leaves last.
- Check: 19e shows "Claude Sonnet 5.5" whole.

**A2-05 Rows get the slots the pages need.** High, M, within. [meetings-live-status, meetings-trailing-columns, sidebar-insights-chat-25]
- `TranscriberListIcon.status(symbol, tone)`: recording in `destructiveText`, processing and interrupted in `warningText`, failed in `destructiveText`.
- Extend the existing `.column` accessory, which is fixed at 31 points, instead of adding a new kind. Fixed right-aligned widths for time and length, measured from the widest value the locale can show ("Wed 28" or the clock, and "10h 59m"), in `metadata` with monospaced digits. A missing length keeps its column.
- A horizontal inset input, default `spacing10`, so a row without a plate can pass 0.
- Check: list-row gallery with live, processing, failed and mixed rows. Times, lengths and faces each end on one x.

**A2-06 The page bar fits and names the page.** High, M, within. [pages-05, pages-13, meetings-narrow-action-bar, boards-23, first-run-and-system-07, first-run-and-system-09, sidebar-insights-chat-03]
- Where: `TranscriberActionBar`.
- A notice stands after the page label and its context, never in place of them, and gives way first.
- When room runs out, drop in this order: notice, hint, key caps of secondary actions, second action, context. The page name, primary action, Ask and Actions stay. A detail that does not fit is replaced by the plain title ("Meetings / Board" becomes "Board"), with the full text in the accessibility label. Measure with `fixedSize`, so an ellipsis selects the next form.
- Add a leading glyph with title, and allow the existing filled page action to carry any glyph, so Insights can show Save image.
- Add `setupPrimaryKind` and `setupPrimaryIsDefault` for the setup footer. The second gives the button `.defaultAction` without a visible key cap.
- The bar draws without Ask when the page passes none (A3-11). The page name still comes first.
- Must not change: the bar's 38 point height and the edit session's order. The Unsaved look changes only as A2-08 says.
- Check: action-bar gallery at 1225, 740 and 520. 58r, 17g, 01c-min, 01s.

**A2-07 Table cells and columns.** High, M, within. [pages-08, pages-12, pages-28]
- An open cell draws the ring of A0-02 with placement `.inside`, hover keeps the hairline, and an invalid cell adds the `destructiveText` edge through `TranscriberFieldStyle.edges`. Text does not move.
- Move the width rule of `PeopleTable.tableWidth` into `TranscriberInlineTableLayout`, so rows end before a visible scroll bar. Make it a helper that lists can use too, and that keeps the room when the list is short, so plates end on one x and nothing shifts while a search shortens the list [layout-11]. Overlay scroll bars reserve nothing.
- `TranscriberTableColumn` gets an optional header inset for a column that starts with an arrow.
- Check: the editable table gallery with rest, hover, focused and invalid.

**A2-08 Unsaved looks the same everywhere.** Medium, S, operator. [O-10, pages-21]
- Where: `editLabel` in `action-bar.swift`. A session with a context draws a 6 point `warningText` dot and the word in `warningText`. A session without one, which is Templates, draws "/ Unsaved" in `textTertiary`.
- Target: one status view for both branches: the dot, `spacing4`, then the word in `caption()` and `warningText`. The slash goes. After the title stand `spacing6` and the status, and with a context the order is title, divider, context, status.
- States: Unsaved is amber with the dot. "Saving…" and "Editing" stay `textTertiary` without a dot. An error count stands after the status, as now. A clean draft without a context says nothing. In a tight bar the item name gives way first, never the status.
- Copy: "Unsaved" and "Saving…" stay.
- Accessibility: the dot is hidden, the word is read as part of the title group. The colour is never the only sign, since the word is there.
- Must not change: People and Dictionary pictures, Cancel, Save and their keys.
- Test: both branches return the same ink and dot for unsaved, and none for saving. Renders: action-bar gallery rows for unsaved with and without a context. Slices I and J re-take their screens.
- Documents: action-bar folder page, `DESIGN.md` section 5a through Z. Done: the two gallery rows match apart from the context.
- Replaces: `redesign-1221/Templates-Clean-Edited`, only the grey "/ Unsaved".

**A2-09 Cancel can rest.** Low, S, operator. [seam of O-12, pages-25]
- Where: `TranscriberEditSession.canCancel`, which is true in every state but saving.
- Target: an input `hasSomethingToCancel`, default true, so only a page that knows better passes false. `canCancel` is that value and not saving. Disabled Cancel draws its label and key cap once in `textTertiary`, with the bare look the bar's quiet buttons already have.
- Accessibility: the button stays in the tree as dimmed. Escape is not swallowed while it is disabled.
- Must not change: People, Dictionary and every other caller, which pass nothing. Test the three states: clean, dirty, saving. Gallery row with a resting Cancel. Slice I passes the value (I-06).

**A2-10 A row says which second line it has.** Medium, M, within. [system-15, list part of system-06]
- Where: `TranscriberListRow`, in the same run as A2-05. Five inputs draw a second line and can collide.
- Target: `detail: TranscriberRowDetail` with `inline`, `below` and `excerpt`, each a text with its own highlights. A row with a second line is 44 high. The old inputs forward to it and stay while a Veil file uses them. The row reads `isEnabled`, drops its 0.45 dimming and draws title and accessories in `textTertiary`. It loses its forced focus state, because a list moves a selection.
- Check: list-row gallery equal before and after the forwarding step, then the rows whose style changes.

**A2-11 Menu triggers and panels take the shared parts.** Medium, S, within. [system-03, system-07, system-09, system-01]
- `TranscriberMenuTrigger` and `TranscriberPanelButton` in `item-context-menu.swift` wear the chrome of A1-11 instead of `.plain` and pass `isOpen` from the menu host. `TranscriberPopUpButton` uses A0-03.
- `action-panel.swift` and `custom-panel.swift` use the `overlay` elevation. `action-bar.swift` loses its one double scaling.
- Check: menu-trigger, pull-down, pop-up and action-panel galleries. Menus at rest are equal to the byte.

**A2-12 Pages stop growing at 1240.** Medium, S, no-board. [layout-07]
- Target: `transcriberPageColumn()` in `page-layout.swift` caps content under the bar at `pageWideMaxWidth` and centres it. It replaces the unused `wide` option of `transcriberPage`. The bar and its rule stay full width. B, F, J and K use it.
- Check: pictures up to 1440 change by 2 points at most.

### Slice A3: seams between screens

> **Builder brief A3.** Owner: Opus 5.6 medium for the whole slice, because it changes the controller, the running recording and the page routes. Order: stage 1, lands after A2. Depends on: A0, and A2-06 for the bar's missing Ask in A3-11. Files: the list below plus the single lines each item names. Those lines belong to a stage 2 slice afterwards.

Owns in stage 1: `controller.swift`, `app-state.swift`, `dashboard-root-view.swift`, `meeting-session.swift`, `meeting-exporter.swift`, `feature-tour.swift`, `recent-history-window-controller.swift`, the fixture catalog, and the few call signatures and lines named below. After stage 1 nobody edits these named files.

**A3-01 One fixture file per slice.** Medium, S, no-board.
- Follow `MeetingModelShots`: add an empty enum with `screens()` and `components()` per slice, for example `meetings-state-shots.swift`, `meeting-page-state-shots.swift`, `notes-state-shots.swift`, `floating-state-shots.swift`, `board-state-shots.swift`, `settings-state-shots.swift`, `models-state-shots.swift`, `templates-state-shots.swift`, `library-state-shots.swift`, `insights-state-shots.swift`, `chat-search-state-shots.swift` and `setup-sheet-state-shots.swift`. Join them in the catalog list of `ScreenshotReferenceRenderTests`.

**A3-02 One export menu.** High, S, within. [part of meetings-export-page]
- Move the page that `MeetingDetailView.exportPage(_:)` builds into a shared builder on `MeetingExporter`: sections Notes and Full meeting, each with PDF and Markdown. The meeting page calls it and does not change. Slice B uses it.

**A3-03 Ask carries its quote.** High, M, within. [seam of meeting-page-05]
- `showMeetingChatWindow` takes an optional quote (meeting id, plain text, optional time). `onAskBlock` in the notes editor passes that value instead of only a block id, and both call sites in `meeting-detail-view.swift` hand it on. Slice D fills in the text and slice L draws the chip.
- Check: test that the quote reaches the chat state and clears after sending or removing it.

**A3-04 Recorded time and level.** High, M, within. [seam of meeting-page-10, meeting-page-11, overlay-03]
- Publish recorded time without pauses, and the smoothed microphone level through the mapping `NotchWaveform` uses. Use one source for page, sidebar and island. Read the level at the rate the indicator already uses, and only while a view shows it.
- Check: time does not change between two dates while paused. -160 dB maps to the lowest bar.

**A3-05 New conversation really starts one.** High, S, within. [seam of overlay-09]
- `showQuillAnswer` takes `onNewConversation`: reset `quillConversation`, then start listening as Follow up does. Closing only resets.
- Check: controller tests for both paths.

**A3-06 The inactivity question has an answer.** Medium, S, within. [seam of overlay-07]
- For "Is the meeting still happening?" pass a secondary action Keep recording that runs the same path as Close, and the message "No speech for a while. Recording continues until you stop it." The signal lost notice does not change.

**A3-07 Ask over the list survives a resize.** Medium, M, within. [sidebar-insights-chat-19]
- `MeetingsView.onDisappear` sets `chrome.chatPanelOpen` to false. Changing between the wide and compact layout probably rebuilds the view and so closes the panel (inferred, prove it first). Close the panel on a real page change instead, and keep the draft. In stage 1 this one line in `meetings-view.swift` is yours.
- Check: test the crossing at 760 points. 01c-min and 01c-200 show the panel with 16 points of margin.

**A3-08 Way back from Insights and remembered period.** Low, S, within. [part of sidebar-insights-chat-03, sidebar-insights-chat-24]
- Record `insightsReturnTab` from any page when Insights opens, the sidebar path included. Store the chosen `InsightsRange` beside the other view preferences.

**A3-09 One bar for Settings sections.** Medium, S, within. [seam of settings-07]
- Add the preference value that a section publishes: title, count, primary, secondary, toast and recording state. Slice H publishes it and slice G draws it.

**A3-10 A route for the Widgets page.** High, M, operator. [seam of O-01]
- Add `DashboardTab.widgets` in `app-state.swift` and answer it in every switch of the same commit: `SidebarSection.of` (Library), `SidebarOrder.defaults` (directly after Board), `sidebarLabel` "Widgets" and `sidebarIcon` `square.grid.2x2`, which already maps to the Phosphor `squaresFour`, and the detail switch in `dashboard-root-view.swift`. In stage 1 only, `sidebar-order.swift` is yours. Slice K owns it afterwards.
- A saved sidebar order without the new name must still load. `SidebarOrder.tabs(from:)` appends unknown defaults at the end, and the section filter puts Widgets last in Library. Test it with an order saved before this change.
- The operator chose "Command-6 for Widgets". The row keys count from the top, so Widgets takes Command-6, and Dictations, Insights and Chat move to 7, 8 and 9. All nine rows still have a number. A person who moved rows keeps that order, and the numbers follow it. H-08 and Z tell people. Update the tests that name those keys.
- Commit order: first the Veil commit with the new page file and the new parameter in `widget-editor.swift`, marked `Veil: held back`, then the route and the call site in the shared files, then the tests. The public tree lacks the page, so name `dashboard-root-view.swift` and `settings-view.swift` in the handoff.
- Create `widgets/widgets-page.swift` with `WidgetsPage(events:calendarAllowed:onReviewCalendar:onEdit:onAsk:)` that draws only the page bar. F-02 fills it. The root passes `appState.upcomingCalendarEvents`, the same `CalendarAccountsPresentation.suppliesMeetings` value Settings uses, the calendar permission request, and `onEdit`, which calls `openSettings(.pane(.appearance), anchor: "Widgets")`.
- Add an optional `onOpenPage: (WidgetScreen) -> Void` to `WidgetSettingsSection` and `WidgetEditorView`, and pass it at the one call site in `settings-view.swift`: it stores the chosen screen and selects the new tab. Slices F and G then never need each other's file.
- Keep the chosen segment in `AppState.widgetsPageScreen`, default `.widgets`, for as long as the app runs.
- Test: the tab opens and restores by name, an old saved order keeps its order, the numbers are 1 to 9, and the editor's call selects the tab with its screen.

**A3-11 The bar can leave Ask to the page.** Medium, S, operator. [seam of O-03]
- `MeetingsActionBarContent` in `meetings-list-layout.swift` gets `showsAsk`, default true. `headerBar` in `dashboard-root-view.swift` passes `onAsk` only when it is true. In stage 1 only, that one struct is yours, slice B owns the file afterwards.
- Command-J and Shift-Command-M are answered by the page's own key handler and must keep working without the button. Test both keys with `showsAsk` false.

**A3-12 The tour finds Insights in the sidebar.** Medium, S, operator. [seam of O-04]
- The feature tour points at the figures line through `.featureTourTarget(.insightsEntry)` in `meetings-view.swift` and `activity-feed-view.swift`. The same mark in `stats-header-view.swift` is dead code, which Z-03 deletes. B-14 removes that line from Meetings, so the step would point at nothing.
- Return `.insightsEntry` for `.insights` in `DashboardTab.sidebarFeatureTourTarget` and remove the two old marks in the same commit. Read the step's text and correct it if it speaks of figures above the list. In a window that shows only the rail, the mark sits on the rail glyph.
- Test: the step resolves to the sidebar row on Meetings at 1225 and at 740 points.

**A3-13 The window keeps its size.** Medium, S, no-board. [layout-09]
- Where: `buildWindow` and `apply(_:to:)` in `recent-history-window-controller.swift`. The window opens at 1120 by 790 every time, confirmed in code.
- Target: restore the saved frame when it still fits a connected screen, else centre the default size on the active screen. Save after a move or resize by the person. Never save the narrow frame beside a call. The zoomed minimum still wins.
- Must not change: the first start, full screen, the compact frame's own way back.
- Test with a separate defaults store: save and restore, a screen that is gone, the compact frame, the minimum at 200 percent. No running app is needed.
<!-- /ANCHOR:stage-1 -->

---

<!-- ANCHOR:stage-2 -->
## 4. STAGE 2: SLICES THAT RUN IN PARALLEL

Each file belongs to one slice. Tests in the same area follow their slice.

| Slice | Files it owns |
| --- | --- |
| B Meetings and activity | `meetings-view.swift`, `meetings-list-layout.swift`, `meeting-notes-view.swift`, `meetings-today-overview.swift`, `activity-feed-view.swift`, `design-system/organisms/meetings-folder-browser.swift`, `design-system/molecules/page-actions.swift`, `design-system/molecules/stats-line.swift`, `design-system/molecules/browser-metrics.swift` |
| C Meeting page and recording | `meeting-detail-view.swift`, `meeting-detail-chrome.swift`, `meeting-page-models.swift`, `transcript-pending-view.swift`, `transcript-speaker-picker.swift`, `meeting-model-surfaces.swift`, `meeting-model-menu.swift`, `glyph-translation.swift`, `design-system/tokens/meeting-page-metrics.swift`, `design-system/molecules/recording-bar.swift`, `transcript-turn.swift`, `design-system/organisms/context-rail.swift`, `player-controls.swift`, `meeting-model-control.swift` |
| D Notes editor | `notes-block-editor.swift`, `notes-block-document.swift`, `notes-ai-suggestions.swift`, `design-system/tokens/notes-editor-metrics.swift`, `design-system/molecules/block-handle.swift`, `design-system/organisms/selection-bubble.swift`, `notes-toolbar.swift` |
| E Floating surfaces | `notch-indicator-controller.swift`, `notch-instruction-preview.swift`, `meeting-notification-controller.swift`, `floating-indicator-controller.swift`, `recording-island.swift`, `design-system/organisms/notch-instruction.swift`, `meeting-now-overlay.swift`, `call-notice.swift`, `quill-answer-panel.swift`, `recording-indicator-picker.swift`, `bluetooth-audio-panel.swift`, `recording-indicator-style-picker.swift`, `floating-meeting-transcript-panel.swift`, `computer-use-question.swift`, `overlay-*.swift`, `overlay-artwork/**` |
| F Board, calendar, widgets | `board/**`, `widgets/**` with the new `widgets/widgets-page.swift`, `calendar-client.swift`, `calendar-event-editing.swift`, `calendar-integration-views.swift`, `bluetooth-audio.swift`, `music-control.swift`, `design-system/organisms/date-field.swift` |
| G Settings pages | `settings-view.swift`, `settings-page.swift`, `settings-section-list.swift`, `settings-definitions.swift`, `settings-options.swift`, `local-storage-usage-view.swift`, `mistral-connection-settings.swift`, `appearance-view.swift`, `dictation-formatting-settings-view.swift`, `claude-logo-shape.swift`, `design-system/organisms/setting-row.swift`, `setting-control.swift` |
| H Models, Shortcuts, About | `models-view.swift`, `models-list-layout.swift`, `shortcuts-view.swift`, `shortcuts-table-layout.swift`, `about-view.swift`, `about-acknowledgements.swift` |
| I Templates | `meeting-templates-view.swift`, `design-system/molecules/line-numbered-editor.swift`, `sample-notes-preview.swift` |
| J People, Dictionary, Dictations | `people-*.swift`, `dictionary-*.swift`, `dictations-view.swift`, `activity-list-components.swift`, `activity-list-layout.swift`, `design-system/organisms/person-card.swift` |
| K Sidebar and Insights | `design-system/organisms/sidebar-view.swift`, `dashboard-sidebar-overlay.swift`, `sidebar-order.swift`, `dashboard-icloud-sync-button.swift`, `insights-view.swift`, `insights-share-view.swift`, `date-formatting.swift`, the chart organisms, `achievement-card.swift`, `design-system/molecules/stat-strip.swift`, `sparkline.swift`, `app/native/sources/transcriber-core/achievements.swift` |
| L Chat and global search | `meeting-chat-*.swift`, `chat-*.swift`, `global-search-*.swift`, `agent-terminal-screen.swift`, `design-system/organisms/markdown-response.swift`, `side-panel.swift` |
| M First run, sheets, stop dialogs | `onboarding-*.swift`, `granola-import-view.swift`, `new-meeting-contact-view.swift`, `transcript-cleanup-prompts-manager-view.swift`, `speaker-backfill-review-view.swift`, `iphone-bridge-card.swift`, `recording-confirmation.swift`, `meeting-discard.swift`, `today-card-action.swift`, `feature-tour-view.swift` |

If fewer builders are free, build in this order: B, C, D, F, G, H, J, L, M, K, E, I. H never lands before G. The list was checked again after the twelve approved items and the two whole-app reviews moved in: no file has two owners in stage 2, and the files that A1 and A3 touch in stage 1 pass to their stage 2 owner when stage 1 has landed. A file that no row names needs a request to Z, except a new test or a folder page of your own. Every slice also replaces its own unpadded text buttons with `TranscriberButtonLabel` and removes them from the A1-03 list.

**Veil files per slice.** Everything else a slice owns is committed without the marker.

| Slice | Veil files, committed apart with `Veil: held back` | Items that touch them | Changed by 121 or 122, named in the handoff |
| --- | --- | --- | --- |
| A0, A1 | none | none | `button-style.swift`, `segmented-control.swift`, `shimmer.swift`, `empty-state.swift`, `theme.swift`, `palette.swift` |
| A2 | none | none | `action-bar.swift` |
| A3 | `widgets/widget-editor.swift`, the new `widgets/widgets-page.swift` | A3-10, first commit | `controller.swift`, `app-state.swift`, `dashboard-root-view.swift`, `settings-view.swift`, `meetings-view.swift` |
| B | none | none | `meetings-view.swift` |
| C, H, I, J | none | none | H: `about-acknowledgements.swift`, `shortcuts-view.swift` |
| D | none | none | `block-handle.swift` |
| E | `recording-island.swift`, `bluetooth-audio-panel.swift`, `overlay-*.swift`, `overlay-artwork/**` | E-02, the island part of E-10, E-11 (preview states), E-13 | `notch-indicator-controller.swift`, `floating-indicator-controller.swift`, `meeting-now-overlay.swift`, `quill-answer-panel.swift` |
| F | `board/**`, `widgets/**`, `calendar-client.swift`, `calendar-event-editing.swift`, `bluetooth-audio.swift`, `music-control.swift` | All but F-10. F-09 is split: the date field is shared, the event form is Veil | `calendar-integration-views.swift`, `date-field.swift` |
| G | `appearance-view.swift` | none planned. G-01 and G-10 wrap and move the Themes section from `settings-view.swift` | `settings-view.swift`, `settings-page.swift`, `settings-section-list.swift`, `settings-options.swift`, `setting-control.swift` |
| K | none | none | `insights-view.swift` |
| L | none | none | `global-search-panel.swift`, `meeting-chat-scope-picker.swift` |
| M | none | none | `onboarding-view.swift` |
| Z | all of the above that Z-03 to Z-07 reach | Z-04, Z-05, Z-07 | as they come |

### Slice B: Meetings and activity

> **Builder brief B.** Owner: Sonnet 5.6 medium. Opus: B-04, the narrow page with its keys and selection state. Order: stage 2, first choice when few builders are free. Build B-16 to B-18 first, then B-01 to B-03 and B-05 to B-15, then B-19, then B-04 last, so the narrow page takes over the finished parts. Depends on: A1-02, A1-07, A2-05, A2-06, A3-02, A3-07, A3-11, A3-12, and 128 for the Up next card. Files: row B of the table.

**B-01 Export exports.** High, S, within. [meetings-export-page] In `allMeetingsPageActions` the Export button opens the ordinary meeting menu, Delete included. Open the shared page of A3-02 with title "Export". Copy notes calls `showToast("Copied the notes")`, so the message leaves by itself. Test: the page has four export rows and no Delete. New render of the open page.

**B-02 Action items read in the preview.** High, S, within. [meetings-action-items] `MeetingNotesView.actionRow` passes `.stacked` (A1-07) when `compact` is true. Check 01e, 01i, 01w at 740 points.

**B-03 Empty searches tell the truth.** High, S, within. [meetings-search-empty, meetings-empty-folder] In `emptyStateTitle`, `emptyStateInstruction` and `folderEmptyState` choose by cause, in `TranscriberEmptyState`:
- Query: "No matches for “<query>”", detail "Searched in <scope>.", secondary "Clear search", and outside All meetings also "Search all meetings", which keeps the query.
- Filter only: "No meetings match these filters" and "Clear filters".
- Empty folder: "Drag a meeting here or start one in this folder." with `TranscriberCreationActions`.
- Unfiled: "Everything is filed", no buttons.
- Five new renders.

**B-04 One narrow Meetings page.** High, L, within. [meetings-compact-rows, meetings-compact-context, meetings-compact-icons, meetings-compact-keyboard] Below a 760 point detail column the page is a second, poorer implementation. Build it as one change:
- Rows: delete `compactMeetingRow` and draw `browserMeeting`, with the folder path as `subtitleLine`, status badge trailing, faces, match count, double-click and drag.
- Context: Privacy and the date menu stand in the search row as B-14 says. There is no figures line. Show the preparing notice with Cancel from one shared view, and `FolderBrowserTodayLine` above the first day.
- Icons view: `folderGridColumns` follows the real list width. The path reads only Meetings for icons and columns, and the bar's primary action opens the highlighted folder. The narrow page has no page action row, so its bar keeps Move, Open meeting, Ask and Actions (B-13).
- Keys: route through the same handler as the wide page: arrows with scroll into view, Return on the panel's row while it is open, Escape closes chat and then clears the search, and row shortcuts work.
- Match the approved board `builds/audit-browse/png/Rail.png`, apart from its figures line, which B-14 replaces. Test each key with the panel open and closed. Check 01d, 01j, 01s, 01w, 01z2, 02i, and add a narrow search with and without matches.

**B-05 Up next fits on one line.** High, S, within. [meetings-up-next-card] In `FolderBrowserTodayLine` Join uses `TranscriberButtonLabel` at `controlHeight`, because its label has only 4 points around it. "2 more today" is `textTertiary` and gives way first. Lane 128 has already fixed the wrapped Capture mode: the control has a fixed size and shares a second row with the model. Build on that, and see B-15 for its words. Check 02 at 1225 and 01u at 1440.

**B-06 Live and interrupted meetings are clear.** Medium, M, within. [meetings-live-status, meetings-interrupted-recording] Use A2-05 status icons for recording, processing and failed in `MeetingsListLogic.icon` and in the activity feed. Draw `TranscriberBadge` for those states in the preview. One rule beside `MeetingsRecordingOwnership`: a stored recording state without a live recording reads "Interrupted" in warning tone, in row, preview and panel. The panel leaves out "Recording on another meeting" when nothing records. The word is a default pending operator. Check 01, 01b, 01d, 02.

**B-07 Columns line up.** Medium, S, within. [meetings-trailing-columns, meetings-folder-subtitle] Use the fixed columns of A2-05 in `browserMeeting`. In `FolderBrowserColumnRow` pass title and date apart: the title truncates, the date keeps its width. The whole text stays in help and accessibility value. Check 01u, 01v.

**B-08 A click on the path goes there.** Medium, M, within. [meetings-path-click] In `TranscriberPathBar` a click on a part navigates. A caret beside it with a 24 point target, and a right click, open the sibling menu, whose first row is "Open Meetings". Use the calendar glyph for All meetings. Build the narrow header from the same component. The operator asked for this behaviour on the meeting page already. Check 01q and a compact render with Back enabled.

**B-09 The page actions stay in every folder.** Medium, S, within. [meetings-page-actions-scope] Show the action row in All meetings, Unfiled and folders. New folder uses the open folder as parent. Centre the row in a 36 point band and give Ask the standard emphasis. With B-13 this row is the one home of Move and Ask on a wide page, so it may never hide. The search row keeps the same y in 01, 01i and 01o.

**B-10 Meetings and Board switch in one place.** Medium, S, within. [boards-12] On Meetings draw `viewSwitch` first in the search row at regular size, in the order B-14 gives. The switch keeps two segments. Widgets is a page of its own and does not join it. It starts within 8 points of the x it has on Board. Check 01, 01s, 01c-min, 58.

**B-11 Activity has a name and a way back.** Medium, M, within. [meetings-activity-page] Add `TranscriberPathBar` with Meetings, then the scope. Meetings returns to the list. Empty: "No activity yet", detail "Meetings and dictations appear here." With a query or filter: "No matches" and Clear filters. Error: a failure notice with Try again. Check 14 and three new renders.

**B-12 Small finish.** Low, S, within. [meetings-panel-title, meetings-icons-list-polish] The Actions panel shows the meeting title once. "FOLDERS 5" becomes the sentence-case list header with its count. `spacing12` stands between the path figure and the size slider. The selected row in List view keeps its right corners. Check 01b, 01h, 01l at 200 percent.

**B-13 Move and Ask show once.** Medium, S, operator. [O-03, meetings-duplicate-actions]
- Place: `folderBarContent` and `allMeetingsPageActions` in `meetings-view.swift`. Both draw Move and Ask, about 70 points apart (01, 02).
- Target: on a wide page the page action row keeps New folder, Move, Copy notes, Export and Ask. The bar keeps the scope name, the primary action and Actions. Pass no `secondaryLabel` and `showsAsk: false` (A3-11).
- The narrow page has no page action row. There the bar keeps Move and Ask, so a common action is never only in a menu.
- States: without a selected meeting, Move, Copy notes and Export in the row are disabled, and the bar keeps its primary action. While chat is open, Ask in the row shows its pressed plate and closes it.
- Copy: the row's help names the keys: "Move the selected meeting, Shift-Command-M" and "Ask about these meetings, Command-J". Return stays on the bar's primary action.
- Accessibility: one Move and one Ask in the tree at every width. Focus runs bar, path, page row, search row, list.
- Must not change: the keys, the Actions panel, the meeting page bar, and every other page, whose bar keeps Ask.
- Test: count Move and Ask in the tree at 1225 and 740 points, and press both keys. Renders: 01, 01b, 01i, 01o, 01u, 01v, 01z, 02, 02j, 01c, and 01d and 01w for the narrow form.
- Documents: folder browser catalog entry and playbook, `DESIGN.md` through Z. Done: each action appears once at every width and both keys work.
- Replaces: Move and Ask in the bar of `audit-browse/Browser`, `Nested`, `Matches`, `Search` and `Today`. `Rail` keeps them.

**B-14 The figures leave the Meetings list.** Medium, M, operator. [O-04, meetings-figures-line]
- Place: `statsLine` and `searchRow(compact:)` in `meetings-view.swift`, `TranscriberPrivacyControl` in `stats-line.swift`.
- Target: remove `TranscriberStatsLine` with its row and hairline from the Meetings list, wide and narrow. Day streak, words and WPM stay in Activity and Insights, and the sidebar's Insights row is the way there. The search row reads, from the left: Meetings and Board switch, search field, person filter when set, sort chip, scope chip, Privacy, date menu. Gaps are `spacing8`, the side inset stays `spacing16`, and the row closes with one `listHairline`.
- Privacy: the 14 point eye glyph, the word and the small switch as now, with a new input `showsTitle`. The date menu keeps its glyph, and a chosen range keeps its label in `accentText`.
- Widths of the page content, unzoomed: from 900 points all words show. From 600 to 899 Privacy drops its word first and the sort chip its field name second, and the search field never goes under 160. Below 600 the row becomes two: the switch, then Privacy and the date menu at the trailing edge, and under it search, sort and scope. That matches Board in 58r.
- States: privacy on shows `TranscriberPrivacyNote` directly under the row. A narrowed date range shows its name. While a search runs, Clear and the match count stay in the field.
- Copy: no new text. Without the word, the switch keeps the label "Privacy mode" and its help sentence, which also shows on focus.
- Accessibility: focus order follows the row. The explanation bubble must stay inside the window at the trailing edge, so anchor it to the control's trailing side there.
- Must not change: what Privacy does, the date filter, the figures in Activity (14) and on Dictations, sort and scope.
- Test: no figures in the Meetings tree, Privacy and the date menu present at 1225, 760 and 520 points and at 200 percent, and the note under the row. Renders: every Meetings screen from 01 to 02j, a new one with privacy on and one with a date range. The figures row gives 38 points back and the 36 point actions row of B-09 takes 8, so the first meeting stands about 30 points higher in 01 (header 162 instead of 192).
- Documents: folder browser and activity entries, stats-line page, playbook, `DESIGN.md` through Z. Done: figures appear on Activity, Dictations and Insights only.
- Replaces: the figures row in `audit-browse/Browser`, `Nested`, `Matches`, `Search`, `Today` and `Rail`.

**B-15 The Up next card names its mode.** Medium, S, operator. [O-05, meetings-capture-value]
- Place: `captureTrigger` in `meetings-folder-browser.swift`, on the second row lane 128 made.
- Target: the glyph `MeetingCaptureModeControl.symbol(for: current)` at `glyphSmall`, then `current.label`, "Live meeting" or "In person", then the caret. It has the field face of A1-08 at 22 points beside the compact model control, one line, fixed size.
- States: a mode chosen for this event shows at once. Without a link the card offers only In person, so it shows the glyph and word without a caret and without a button. On hover and focus as every field. The panel lists both modes with their detail and starts on the checked one (A2-02).
- Copy: the panel title stays "Capture mode". Accessibility label and help: "Capture mode, Live meeting" and "Choose how the next meeting is captured".
- Must not change: which mode is stored, the shortcut, the recording that already runs, the Join labels.
- Test: the trigger's label follows the choice, and an event without a link offers no menu. Renders: 02, 02d, 01u, 01z3 and the packet 128 card. 02 reads Live meeting and 02d In person.
- Documents: today overview entry and the folder browser page. Done: the mode can be read without a click.
- Replaces: the words "Capture mode" on the control in `audit-browse/Today`.

**B-16 The meeting list gets its room first.** High, M, within. [layout-01]
- Where: `folderBrowserPage` in `meetings-view.swift`, `FolderBrowserLogic.defaultView`, `columnWidths` and `MeetingsListLogic.detailPaneMinimumWidth`. At 1120, the size the app opens in, the list is 311 wide beside a preview of 344, and between 957 and 1029 it jumps 476, 267, 476, 220. Calculated again from the code.
- Target: one pure function returns preview, places and list from the pane width in unzoomed points. From 1012: preview 344, places 268. From 904 to 1011: preview 284, places 220. From 760 to 903: preview 284, no places column, List view. Under 760 the narrow page of B-04. `defaultView` asks this function. A view the person picked stays picked. The list is then 419 at 1120.
- Must not change: 1225 and 1440.
- Test: a sweep from 760 to 2400 at zoom 1 and 1.5, where an unpicked view never has a list under 400. The old 488 rule in `meetings-folder-browser-tests.swift` changes. Render Meetings at 1120 by 790 and 1029 by 790 with faces and long titles.

**B-17 The open folder stays readable in Columns.** High, S, within. [layout-02] In `columnWidths` the last column gets what is left, 244 points at 1225 and 139 at 1120 in a second-level folder. It becomes `max(available - used, min(available, rem(400)))`. The row already scrolls sideways and opens on its newest column. Test two, three and four columns at 639 and 684. Render 01v at 1225 and 1120: the list is 400 wide and a parent column is in sight.

**B-18 The preview grows on a wide window.** Medium, S, no-board. [layout-08] After B-16. The preview is 344 plus 28 percent of the pane above 1243, rounded, at most 520. That is 344 at 1440, 425 at 1728 and 478 at 1920. Add the sizes to the sweep. Render Meetings at 1920 by 1080 with notes and action items.

**B-19 Adopt the shared parts.** Medium, S, within. [layout-07, layout-11, system-01] Activity uses `transcriberPageColumn()`, and Activity and the Meetings lists use the scroll bar helper of A2-07. Meetings itself is exempt from the widest size, because its panes use the room. Remove the double scaling in `meeting-notes-view.swift` and `page-actions.swift`. Check: 14 and 15 end their plates on one x, and a search that leaves one row does not move it.

Must not change: search highlighting, sort menu, person card, the words of the privacy note, first-run library.

### Slice C: meeting page and recording

> **Builder brief C.** Owner: Sonnet 5.6 medium. Opus: C-01 and C-06, because both can save the wrong note text. Order: stage 2, second. Depends on: A1-02, A1-05, A2-06, A3-02, A3-03, A3-04, and 128 for C-05 and C-15. Build C-20 and C-08 first, because every later picture has the new header, and C-17 after C-09. Works beside D: C-08 changes the page header, D-02 the note's own gap, and both name it in the handoff. Files: row C.

**C-01 Bring back the notes switch.** High, S, within. [meeting-page-01] From code, `contentToolbar` is called only while the transcript is edited, so AI notes and My notes cannot be switched on a finished meeting. Draw the existing segmented control (identifier `meeting.notes.sourceSwitch`, `.tinted`, `.compact`) at the leading edge above the document whenever `offersMyNotesSwitch` is true, or while adding notes beside a summary. Leaving an empty My notes returns to the summary. Test that the switch is in the finished page. Two new renders, one per side.

**C-02 The live transcript follows.** High, S, within. [meeting-page-02] `LiveRecordingTranscriptPane` says Following live, but its `ScrollView` does not follow. Use `.defaultScrollAnchor(.bottom)` and `TranscriptFollowingState`. A manual scroll changes the label into a quiet "Resume following" button that jumps to the newest turn. Reduce Motion snaps. Two renders with 20 or more turns.

**C-03 The recording bar tells the truth.** High, M, within. [meeting-page-10, meeting-page-11] In `TranscriberRecordingBar` replace the fixed pattern with the level of A3-04. New bars enter at the right in `recording`. After about 10 quiet seconds show "No sound heard" in `warningText`. Paused: bars flat in `textTertiary`, an amber dot and "Paused" in the transcript header, no Following live, no partial dots, and the clock stands still. Reduce Motion draws a still level bar. Renders: loud, silent, paused.

**C-04 Capture mode is a control.** Medium, M, within. [meeting-page-16] The microphone label in the recording bar becomes a `TranscriberMenuTrigger` with the two shared capture choices, and it reads "Live meeting" or "In person" with the same glyph as the Up next card (B-15). What each mode records stays as the detail line in the menu. A refused switch shows a warning glyph, "Couldn't switch to Live meeting" in `warningText` and a quiet Retry in the same bar. Check 07b, 07c.

**C-05 The model choice moves into the bar.** Medium, M, no-board, needs 128. [meeting-page-23, meetings-model-default-menu] On wide pages put `MeetingModelControl` at `.fitting` after the capture mode and drop the extra row. A second line stays only for a hosted model's privacy sentence or a fallback: "Using Parakeet instead of Voxtral" with "Choose model". In the start control order the menu by the label: Default first when the chip reads Default. Rename the other section "Only the next meeting you start" and start on Final transcript. Check 07r, 07s, 07v, 01r.

**C-06 Add to notes takes the right line.** High, M, within. [meeting-page-03] Use the playing turn, else the current match, never the first line. With neither, disable the action with help "Play or find a line first". `TranscriberTranscriptTurn` gets a trailing icon button on hover and keyboard focus, and the same row in its item menu. Stay on the transcript and show the toast "Added to notes" with Show. Test the quoted turn and its time.

**C-07 The current match is visible.** Medium, S, within. [meeting-page-19] `isCurrentMatch` draws the row on `surfaceSelected`, apart from the playing row's raised plate. Words keep the shared highlight. A new query selects and scrolls to match 1 while focus stays in the field. Disabled find arrows are bare (A1-02).

**C-08 Less space above the text.** High, S, within. [meeting-page-09] The approved boards give the whole page header 144 points. Now it takes 184, since the action row moved to the top. Set `headerVerticalPadding` to 8 above and 16 below and `headerHeight` to 80. Drop the bold Notes or Transcript word when tabs show, and keep the saved status there. Slice D lowers the note's own gap. Build it together with C-20: with the bar 38 and the path 40 above it, the title block starts at y 78 and the whole header takes 158. Check 04p and 05m: the first heading rises by 50 points or more.

**C-09 Use the right column well.** High, S, within. [meeting-page-12] Without voice durations fill People from the transcript speakers, without time or meter. Hide the rail through `ContextRailModel.isEmpty` when loading ends, and let the text use the width. Check 05, 04k.

**C-10 People can be opened.** Medium, M, within. [meeting-page-18, picker part of meeting-page-17] "4 people" opens a `TranscriberActionPanel` with one avatar row per person and Edit people last. Rail rows are quiet buttons: a named person opens the person card, an unnamed speaker opens the speaker picker. The picker draws `TranscriberAvatar` per person.

**C-11 Headers span their pane.** Medium, S, within. [meeting-page-13] Use the height, inset, hairline and trailing inputs of `TranscriberPaneHeader` for My notes and Live transcript, with Live at the right edge. The tab hairline spans the whole tab row. Check 07m, 08, 10m, 04p.

**C-12 Narrow recording layout is honest.** Medium, S, within. [meeting-page-14] When only one pane fits, offer Notes and Transcript as named segments bound to `RecordingLayoutMode.effective`. Keep the stored choice for a wider window. Check 08 and a narrow transcript render.

**C-13 Copy notes has one key.** Medium, S, within. [meeting-page-15] Every state shows Shift-Command-C, never Return. The action is disabled when there is nothing to copy. Test that an empty copy leaves the pasteboard alone.

**C-14 Processing says what is done.** Medium, S, within. [meeting-page-21] Pass `transcriptExists` to A1-05. Tabs show only for a completed meeting, as the Processing board draws it. Remove Show transcript from the processing panel, and delete `TranscriptPendingView` if nothing else uses it. Tell Z that render 10b goes.

**C-15 A failed re-transcription looks like one.** Medium, S, within, needs 128. [meeting-page-24] Draw it with `TranscriberNotice` failure: "Transcription stopped", the reason, Retry and a quiet Dismiss, in the document column. Running uses the progress style.

**C-16 One time format and clear skip buttons.** Low, S, within. [meeting-page-25, meeting-page-27] Turns with a known offset show 00:05, and 1:02:03 after an hour. The two skip buttons carry a small 15 inside the arrow. `spacing4` stands between 1x and its caret.

**C-17 The meeting title lines up with its text.** Medium, M, operator. [N-02, layout-06]
- Place: `pageHeader`, `finishedPage`, `processingPage` and `manualNotesPage` in `meeting-detail-view.swift`, `MeetingPageLayout.headerHorizontalPadding` in `meeting-page-models.swift`. The title stands at 32 while the 760 column is centred, so the text starts 38 points further right at 1440 and, by calculation, 181 at 1728 and 277 at 1920.
- Target: one pure function, `MeetingPageLayout.documentLeadingInset(width:railWidth:factor:)`, returns the x where the document text starts. Title, date line, player card, tabs row, notices under the header and text all use it, so they cannot drift apart. It is never below 32, or 24 in a narrow window. The column stays 760 wide and centred in the room beside the rail. The people control keeps its place at the right with an inset of 32, and the title still gives way to it with its marquee.
- States: with the right column the edge is that of the column beside it. Without the right column (C-09) the column is centred on the full width, and the title follows. While it is not known whether the rail has content, keep its room, so the title moves once at most and without animation. Processing uses the left edge of its card, notes without a recording the left edge of the note. Recording keeps 32, because its panes fill the page.
- Accessibility: no change in order. At 200 percent the inset scales once.
- Must not change: the column widths, the rail, the header hairline over the full width, 1225 and narrow windows, where both edges already agree.
- Test: widths 760 to 2400 at zoom 1 and 2, with and without the rail: title, player, tabs and first text line share one x within 1 point. Add it to the width sweep. Renders: 04p, 05m, 10m, and a finished meeting at 1920 by 1080 with and without the right column.
- Documents: meeting page entry and playbook, `DESIGN.md` section 8 through Z. Done: no step between title and text at any width.
- Replaces: the 38 point step between title and text in `mock-meeting/Notes` and `mock-notes-editor/Editor` at 1440, and the same step wherever another board of those two sets draws a finished or processing meeting. Nothing else on them changes.

**C-18 Recording notes start under the title.** Low, S, within. [layout-10] With C-11. The text inset of My notes is the header's inset, 32 wide and 24 narrow. The glyph of the pane header stays at 24. Check 07m and 08: title and first line start within 1 point of each other.

**C-19 Adopt the shared parts.** High, S, within. [system-01, system-04, system-12] Remove the six double scalings in `meeting-detail-view.swift`, swap the numeric duration for `reveal` and draw every focus ring through A0-02. Check: 04p equal to the byte at 100 percent, and a new meeting page at 200 percent with even gaps.

**C-20 The bar comes first on the meeting page too.** High, S, operator. [N-01, layout-03]
- Place: `meetingPageContent` in `meeting-detail-view.swift`, where `pagePathBar` stands before `pageActionBar`. Every other page has the bar first. Opening a meeting moves Ask and Actions down by 40 points and Back up by 38, so Ask lands where Back was.
- Target: swap the two calls. Row 1 is the 38 point `TranscriberActionBar` with its centre at y 19, row 2 the 40 point `TranscriberPathBar` with Back at y 58, exactly as on Meetings. Both rows stay at the top. The recording layout switch stays in the path row.
- The action panel now drops from the bar: anchor it `rem(TranscriberActionBar.height)` from the top, over the path row, as Insights does. The window drag area and the room for the window buttons and a hidden sidebar belong to the first row, so move them to the bar.
- States: finished, recording, paused, processing, failed, notes only, transcript, narrow and 200 percent all have the same two rows. A notice or an unsaved state in the bar behaves as in A2-06.
- Copy: none. Accessibility: focus and VoiceOver go bar, path, title, tabs, text. Every key stays.
- Must not change: what the two rows contain, the heights, the pages that already have this order, and chat and global search, which keep their bar at the foot.
- Test: turn the guard in `action-bar-header-tests.swift` around, so it asks for `pageActionBar` before `pagePathBar`, and correct its comment. Measure that the Ask row and Back have one y on Meetings and on a meeting. Renders: every meeting page picture, `04*`, `05*`, `07*`, `08*` and `10*`, with 01, 04p, 07m and 10m measured.
- Documents: meeting page and folder browser entries, playbook step 3 of the meeting detail scenario, `DESIGN.md` section 14 ("under the path bar") through Z. Done: opening a meeting and going back moves neither Ask nor Back.
- Replaces: the row order in `mock-meeting/Notes`, `Transcript`, `Recording` and `Processing`, which draw the path first and the bar along the bottom.

Must not change: player layout, transcript gutters, Stop, the page action order.

### Slice D: notes editor

> **Builder brief D.** Owner: Opus 5.6 medium for the whole slice, because every item works in the TextKit layout, the undo steps or the Markdown round trip. Order: stage 2, third. Depends on: A3-03 for D-05. Files: row D. Build D-08 first, then in the order written, D-07 last.

The Markdown round trip stays byte for byte equal. Run the corpus tests after every item. Input methods, undo and selection across blocks stay intact.

**D-01 Task text never runs under its chips.** High, M, within. [meeting-page-06] Set the task's tail indent to the measured chip group plus `spacing12`, so long text wraps. The chip group ends at the text column's right edge. When less than 200 points are left for text, the chips take their own line below. Check 04, 04d, 04j, 07m.

**D-02 Sections have air.** High, S, within. [meeting-page-08, part of meeting-page-09] Use the defined but unused metrics: `headingGapBefore` on every heading but the first, 40 point rows for tasks and decisions, a `listHairline` rule under both, finished tasks struck through in `textSecondary`. Set `documentTopGap` to 16. Match `builds/mock-notes-editor/png/Editor.png`.

**D-03 Improve does not hide the note.** High, M, within. [meeting-page-04] In 04u the suggestion card covers what follows and redraws only tasks. Reserve real space under the block for the measured card height plus `spacing8` twice, so the document moves down as on the Review board. Delete the cover, `tailTasks` and `cardHeightEstimate`. Render a proposal on Summary with everything below still visible.

**D-04 Action items by owner can be reached.** High, M, within. [meeting-page-07] The grouped view exists, but only a render flag sets `session.grouped`. On the Action items heading draw "1 of 4 complete" with `ProgressMeter`, as the boards do, and a compact quiet button "By owner", which becomes "In order". Remember the choice, and keep the rest of the note reachable. Take 04v by pressing the button.

**D-05 Ask sends the selection.** High, S, within. [part of meeting-page-05] Ask in the floating bar and Ask about this block pass the selected text, or the block's text, through A3-03. Test that the text equals the selection.

**D-06 Handle and bar stay in place.** Medium, S, within. [meeting-page-20] Centre the handle on the first text line. When the margin is too small draw only the 24 point grip, with Insert below first in its menu. The bar sits above the line while it fits inside the document. Check 04w, 04r, 04t.

**D-07 Common Markdown is drawn.** Medium, L, within. [meeting-page-22] Do this last. A block the editor does not model shows its table, fence or heading through `TranscriberMarkdownResponse` until the caret enters it, then its source. Numbered rows count on in their run, so 1. 1. 1. shows 01, 02, 03. Check 04j.

**D-08 The note scales once.** High, S, within. [system-01, system-09] 66 of the 78 double scalings are here: `notes-block-editor.swift` 53, `notes-ai-suggestions.swift` 5, `selection-bubble.swift` 5 and `notes-toolbar.swift` 3. Remove the outer `rem` around theme tokens. Where a sum mixes both kinds, scale only the plain metric. The suggestion card, the selection bubble and the drag preview use the `floating` elevation. Do this first, because D-01 to D-04 work with these lengths. Check: 04p equal to the byte at 100 percent apart from the shadows, and new pictures of a note and the bubble at 200 percent where every gap doubles.

### Slice E: floating surfaces

> **Builder brief E.** Owner: Sonnet 5.6 medium. Opus: none, the state behind it is A3's. Order: stage 2, eleventh. Depends on: A1-04, A3-04, A3-05, A3-06. Files: row E. The island, the Bluetooth panel and the overlay parts are Veil files. Commit them apart (section 2).

These surfaces stay at 100 percent zoom and read `TranscriberTheme.fixed`. Settled operator choices: the capture switch stays under its label, and there are no theme changes.

**E-01 Say why review is needed.** High, S, within. [overlay-01] The controller replaces the real reason with "Review needed". Pass `instructionStatus` on. Under the amber lead draw the reason in `caption`, `textSecondary`, two lines, full text in help. Leave it out when it repeats the lead. Size the panel to its content. Test that the reason arrives. Check 50.

**E-02 The island shows elapsed time.** High, M, no-board. [overlay-03] Without a notice and while not paused, show the time of A3-04 in the label slot, semibold with monospaced digits, in its own `TimelineView`. Controls keep their x. VoiceOver says Meeting and the time, but no ticks. Gallery rows at 04:12 and 1:02:04.

**E-03 New conversation starts listening.** High, S, within. [overlay-09, overlay-10] Wire A3-05. Copy and New conversation become compact quiet capsules with `spacing8` sides, and Copy keeps its glyph on the 16 point inset. 52 looks the same at rest. Render hover.

**E-04 One operation, one line.** Medium, S, within. [overlay-04, overlay-05] While results are listed, the spinner row reads "Working". Delete both private button styles: Cancel is compact secondary, Dismiss and collapse compact quiet, Review in app primary. Collapse has a 22 point target. Check 49, 50, hover and focus.

**E-05 The Undo clock stops while held.** Medium, S, within. [overlay-06] The label reads the remaining time while the notice is paused, else the time to `dismissDeadline`. Remove the second deadline. Test: pause at 9 seconds, wait 5, still 9.

**E-06 Keep recording is an answer.** Medium, S, within. [overlay-07] Draw the secondary action of A3-06 in the call notice. Render it with the whole message at 416 points.

**E-07 The notch preview shows a notch.** Medium, S, within. [overlay-08, picker part of overlay-15] In `RecordingIndicatorStylePicker` draw a menu bar strip and a camera housing flush with the top edge. Recording hangs the bar below it. Follow `builds/audit-floating/png/Indicator.png`. Rows stay 166 high. Add `showsTitle`, default true, and inset the At rest and Recording headers over their previews, for G-10.

**E-08 Name the other meeting.** Medium, M, within. [overlay-11] With two events at once draw "Also now: <title>" in `caption`, `textSecondary`, one line, full title in help, and "+ 1 more" when needed. New render with a long invented title.

**E-09 Explain the held keys.** Medium, S, within. [overlay-12] On the first held key show "Press Tab to use the keyboard" with a Tab key cap in a `backgroundRaised` capsule 12 points under the card, and announce it once. It leaves on Tab. No button moves, and the guard stays.

**E-10 Discard looks like discard.** Medium, S, no-board. [overlay-13] In the island and the classic pill use the trash glyph of `MeetingDiscardCopy.symbol` in `textSecondary` instead of a bare x. Label, help and the confirmation stay. Default pending operator.

**E-11 Preview trigger and missing pictures.** Low, M, within. [overlay-16, overlay-17] The debug preview trigger gets side padding, names its state ("Preview state: Listening") and loses its em dash. Add renders: a 520 by 600 veil, a veil with a long title, six people and an overlap, finished and failed notch outcomes, a long Quill answer. The notch README stops promising keyboard entry into the live panel.

**E-12 No claim of recording while access is off.** High, S, operator. [O-02, overlay-02]
- Place: `captureBlock` and `MeetingNowLogic.sourceExplanation` in `meeting-now-overlay.swift`.
- Target: `sourceExplanation` takes `microphoneBlocked`. When it is true the line under the capture switch reads "Nothing is recorded until access is on." in the same `callout()` and `textSecondary`. The amber notice under it stays the only warning colour on the card.
- States: blocked with a link, blocked without a link (it replaces "Microphone only." too), and access granted while the card is open, when the usual sentence returns without moving the card. The block keeps its minimum height, so nothing jumps.
- Accessibility: VoiceOver reads the switch, this line, then the notice and Review access. When access changes, announce the new line once.
- Must not change: the switch and the stored mode, the notice text "Microphone access is off.", Review access, Join only, Snooze, Dismiss, keys and artwork.
- Test in `floating-surfaces-tests.swift`: both modes and the no-link event return the new sentence when blocked, and the three present sentences when not. Renders: 56i and a new blocked card without a link. 56 and 56f do not change.
- Documents: the Meeting now overlay catalog entry and playbook step for denied access. Done: no text on the blocked card says that something is recorded.
- Replaces: the sentence "Records call audio and your microphone." on `mock-veil/Meeting-Blocked` only.

**E-13 Floating surfaces keep their size.** High, M, within. [system-05]
- Where: `meeting-notification-controller.swift` reads live tokens 14 times beside raw points, `notch-indicator-controller.swift` reads live `glyphSmall` 9 times, the floating transcript 4 and the computer-use question 2. From code, at 200 percent window zoom the call notice gets 56 point buttons in a card laid out for 28.
- Target: these files read `TranscriberTheme.fixed`. Parts that can appear in them read `\.transcriberZoomExempt`. Parts of A1 and A2 that still lack it come as a request. The Meeting now overlay and its artwork follow the same rule, because the design system says that floating surfaces stay at 100 percent. Default pending operator.
- Commits: the four controllers together, the overlay's own file, then the Veil files apart.
- Check: the floating galleries at zoom 200 equal those at 100 to the byte. The A0-01 rule for floating files falls to zero. Add Meeting now at 1280 by 720 and 2560 by 1440.

### Slice F: board, calendar and widgets

> **Builder brief F.** Owner: Sonnet 5.6 medium. Opus: F-02 (the Widgets page and one shared store), F-06 (hold and Undo) and F-07 (closing a note that did not save). Order: stage 2, fourth. Opus builds F-02 first, because F-01, F-12 and F-14 edit the same editor file after it. Depends on: A1-03, A1-08, A2-06, A3-10. Files: row F. Nearly every file here is a Veil file, so almost every product commit carries `Veil: held back`, and tests, `calendar-integration-views.swift` and `date-field.swift` go in commits of their own (section 2).

**F-01 Editing never presses a widget.** High, S, within. [boards-02] From code, the tiles stay live while a board is arranged, so a tick completes a real reminder. The first review said that Preview screen runs the controls. It does not: from code the preview turns all hit testing off, so today the only place where a control works is the editor, where it should not. While `editing` is set, turn hit testing off for the tile content. The Widgets page (F-02) is where controls work. Select, drag and hover stay, and so does Review access. Test that a click on a tick selects the tile and calls no source.

**F-02 The Widgets page.** High, L, operator. [O-01, boards-01, settings-18]

The boards a person arranges are drawn only inside the editor in Settings. `WidgetBoardView` has no other call site and nothing reads `MyWidgets.shared`. The app gets one page that shows them live. Opus builds this item.

*Navigation.* A3-10 made the route: a Widgets row in the Library section of the sidebar, directly under Board, glyph `squaresFour`, no count, Command-6. On the rail the same glyph stands in the Library group. The page has no Back.

*Page bar.* `TranscriberActionBar` in the header, title "Widgets" with its glyph, the filled page action "Edit widgets" with the `pencilSimple` glyph, then Ask and Actions. When room runs out Edit widgets keeps its place and Ask gives way first (A2-06). Edit widgets opens Settings, Appearance, scrolled to Widgets, with the same segment chosen. Back from Settings returns here.

*Segments.* On the page grid: gutter 24, first content 20 under the bar, then 16 to the board. There stands the shared `TranscriberSegmentedControl` with "Widgets" and "Up next", regular size, at the leading edge. It is bound to `AppState.widgetsPageScreen`, so the page returns to the last choice.

*Live board, wide.* From 640 points of content width draw `WidgetBoardView` with `editing: nil`, `live: true`, the spots, stored page and style of `MyWidgets.shared`, and `pageSize: WidgetEditorModel.defaultPage`, so tiles stand exactly where the editor put them. The board has the page's `backgroundBase` with no well, no grid dots, no dashed Add tiles and no selection ring. Width is the content width less the gutter of 24 on both sides, at most 1240 points, centred (`transcriberPageColumn()`). Height is 0.625 of the width, and at least 480. A taller board scrolls with the page.

*Live board, narrow.* Below 640 points a six column grid would draw tiles too small to read. Draw the same widgets in reading order, top to bottom and then left to right as `firstEntry` sorts them, in two equal columns, and in one below 420, each tile at least 176 points high, gap `spacing12`. Stored positions never change.

*Up next.* The middle column shows the day for real, not "Reserved for your agenda". It is a raised card with the next meeting's title in `title3()`, its time range, Join as a compact secondary button when it has a link, and the later meetings of today as time and title rows as far as they fit whole. "Nothing else today" stands there when the day is over. In the narrow form this card comes first. The editor keeps its reserved placeholder.

*Controls work here.* Ticking a reminder, playing and pausing, seeking, connecting a device, Join, Allow Reminders and Review access act as each widget already does. The watchers for system figures, Bluetooth and reminders start when their tile appears and stop when the page leaves. A one second `TimelineView` drives clocks and countdowns, runs only while the page is visible, and asks for the battery and the track through their existing throttled refresh, since today both are read once and then go stale. The page attaches the calendar events itself and installs the music hooks that only the editor model installs now.

*One store.* `WidgetEditorModel` makes its own `MyWidgets(defaults:)`, so the page would show an old board after an edit. With the standard defaults it must use `MyWidgets.shared`. Tests and renders keep their own store. An edit in Settings shows on the page at once, both ways through Undo too.

*First load.* Placement is read at once, so there is no loading page. Until the width is measured the three by three shimmer of the editor stands in, without its Add tile. A tile whose data has not arrived shows its own quiet placeholder, a dash, and never sample data.

*Empty.* With no widgets on the Widgets segment: `TranscriberEmptyState`, glyph `squaresFour`, "No widgets yet", "Choose what you want to see here, such as a clock, your next meeting or reminders.", and the primary button "Edit widgets". The filled bar button rests as a bordered one in this state, so there is one filled button. Up next is never empty, because it has the agenda. When nothing else is on it, one line under the board says "Add widgets beside your agenda in Edit widgets." in `caption()` and `textSecondary`.

*Error.* Today a stored board that cannot be read becomes an empty one without a word, and the next save overwrites it. `MyWidgets` gets an `isUnreadable` flag when data exists and does not decode, keeps that data untouched and refuses to save while the flag is set. Page and editor then show an outcome `TranscriberNotice`: "Couldn't read your widgets", "Your saved boards are kept as they are.", a secondary "Try again", and a quiet destructive "Start over…", which asks first and only then replaces the data. A single widget that fails shows its own state in its tile and never blocks the page.

*Calendar off.* The Calendar and Up next tiles and the agenda card say "Calendar access is off" with "Review access", padded with `TranscriberButtonLabel`.

*Keyboard.* Tab goes: bar, segments, then the controls inside the tiles in reading order. A tile without a control is not a stop. Arrow keys move in the segments. Escape closes the Actions panel and does nothing else. Command-J asks, Command-K opens Actions with Edit widgets, Show Widgets or Show Up next, and Ask. No new global key.

*VoiceOver.* The page is a group "Widgets". Every tile is one group with its name as heading and its value, in reading order. The clock does not announce ticks. With Reduce Motion the tiles appear without movement, and bars do not grow.

*The editor.* "Preview screen" and its in-place preview go. In their place stands the secondary button "Open Widgets", or "Open Up next", which opens the page on the segment being edited. The line under the board reads "Shown on the Widgets page. Widgets stay on this Mac." The calendar and weather sentences follow it as now.

*Must not change.* The stored format, tile designs, positions, the editor's gallery, move and keys, the weather consent, no WidgetKit and no network call beyond the ones the widgets have now.

*Tests.* A second call site draws the board without editing. An edit through the editor's session is seen by the page's store. Unreadable data is kept byte for byte and not saved over. A tick on the page reaches the reminders source, and in the editor it does not (F-01). Watchers are at zero after the page leaves. Reading order below 640 points. An old saved sidebar order.

*Renders*, all with invented data: `59-widgets-page` at 1225 by 800, `59b-widgets-page-up-next`, `59c-widgets-page-empty`, `59d-widgets-page-narrow` at 740, `59e-widgets-page-minimum` at 520 by 600, `59f-widgets-page-error`, `59g-widgets-page-calendar-off`, `59h-widgets-page-200`, `59i-widgets-page-loading`, and `59j-widgets-page-1920`. Re-take every `57*-widgets-*` editor picture, and through Z the sidebar pictures with the new row.

*Documents.* Widgets catalog entry and playbook scenario with the page, sidebar and app menu entries with the new numbers, sidebar and settings-window playbooks, `widgets` folder page, README, `ROADMAP.md`, changelog, through Z.

*Replaces.* "Preview screen" in all twelve `redesign-1221/Widgets-Gallery-*` boards and the seven `mock-veil/Widgets-*` boards, with their notes that it opens a preview in Settings, and the default "Preview screen expanded inside Settings" of packet 122. The Library section of every sidebar board (`mock-sidebar/*`, and the sidebar drawn in `redesign-1221/*` and `mock-header-edit/*`) gains one row. Nothing else on them changes.

*Done.* A widget placed in Settings can be seen and used on the Widgets page, at 520 points and at 200 percent, and the texts name that page.

**F-03 Widget options without code.** High, M, within. [boards-03] Countdown: date field, time field and a Next meeting choice. World clocks: one row per city with remove, and Add city as a filterable action panel over the known time zones. Reminders: a menu with All lists and the real lists. No format string is visible. Three new renders at 1100 and 720.

**F-04 The whole Add row adds.** High, S, within. [boards-04] Make each gallery row one button with the plus as trailing glyph. Without calendar access it opens the review. One accessibility element. Test one press, one widget.

**F-05 Search shows why a row matched.** High, S, within. [boards-05] For a match outside the title replace the detail line by a one-line excerpt, which keeps the row at the 56 points of F-15, around it with the shared highlight. Render the list searching for "password".

**F-06 Ticking a task can be undone.** High, S, within. [boards-06, boards-07] Move the 0.9 second hold out of `TaskRail` into a shared helper and use it in the list. Offer "Task done" with Undo through `BoardUndoBar` in both views. Completed keeps its place, with the finished rows below it. Reduce Motion snaps.

**F-07 A failed note can be closed.** Medium, S, within. [boards-08] While saving fails, More offers a destructive "Close without saving". The stored note stays as it was.

**F-08 Board controls are visible.** Medium, M, within. [boards-09, boards-10, boards-11, boards-13] Cards always show More in `textTertiary`. List rows show a note's colour as a small dot before the title, with its name in the accessibility label. A compact switch with list and grid glyphs stands after Filters, and View leaves the Filters menu. The search field becomes the boxed `TranscriberSearchField` with `TranscriberMatchCount` and Clear. Check 58, 58b, 58g, 58k, 58p, 58q, 58r.

**F-09 Dates say the weekday.** Medium, M, within. [boards-14] `TranscriberDateField` gets a weekday display ("Thursday, 9 October 2025") in the boxed style of its neighbours, short when two dates share a row. "Ends another day" becomes a secondary button "Add end date" in the Date row.

**F-10 Calendar accounts are calm and lead on.** Medium, M, within. [boards-15, boards-16, inner part of settings-16] Without a writable account the line beside Add event reads "To add events, allow editing on an account below." Outlook setup gets "Open app registrations" and names the value "Application (client) ID". Accounts are plain rows: address with badge, "View only" with Allow editing, a small switch. Connect Google and Connect Microsoft share one row. The client ID sits in a closed "Outlook setup" and opens by itself only when Microsoft is chosen without an ID.

**F-11 The dictation widget reads as a chart.** Medium, S, within. [boards-17] One letter per day in `chartAxisLabel`, today in `textPrimary`. Hover dims the others to 0.3 and shows the shared tooltip. Growth uses the `TranscriberChartMotion` bar roles.

**F-12 An empty widget board stays small.** Medium, S, within. [settings-18] Without widgets the editor shows `TranscriberEmptyState` at about 160 points: "No widgets yet", "Add one from the list." and the present Add clock button. Beside the board at wide sizes the panel keeps its height. The full board returns with the first widget. Reset size already sits only in the inspector since packet 122, so there is nothing to hide.

**F-13 Small finish.** Low, M, within. [boards-18, boards-22, boards-24, boards-25, boards-26, boards-27] Texts name the tile's own title ("Move the date to an open tile"). The task prompt reads "Add a task, like Call Alex tomorrow 3pm", and `!` shows a star. Format glyphs are 14 points in 28 point buttons. Tick boxes share the title's left edge. Clear search says when it also clears filters. The Completed placeholder is centred.

**F-14 Narrow widget options have names.** Medium, S, operator. [O-06, boards-19]
- Place: `compactBody` in `widget-editor.swift`. Three rows of segments stand there without a word.
- Target: before each control a caption, "Display", "Card" and "Align", through the present `row` helper with its 76 point caption column, `caption()` in `textSecondary`, centred on the control. The segments fill what is left. The two column inspector keeps its gaps.
- States: a kind with one look has no Display row, as now. If a segment label would be cut under 200 points, the caption goes above its control, for that inspector as a whole.
- Copy: "Align" only here. The wide inspector keeps "Text alignment".
- Accessibility: the caption is hidden from VoiceOver, because the control already says "Widget display", "Widget card" and "Widget alignment".
- Must not change: the wide inspector, the option values, the right column.
- Test: the captions are in the compact tree and the panel grows by 4 points at most. Renders: `57m-widgets-narrow-selected` and the same at 200 percent. Documents: widgets entry. Done: None and Solid stand beside the word Card.
- Replaces: the unnamed rows in `redesign-1221/Widgets-Gallery-NarrowSelected`.

**F-15 Shorter Board rows.** Medium, S, operator. [O-07, boards-20]
- Place: `BoardListMetrics.rowHeight` in `board/board-list.swift`, now 74.
- Target: `rem(56)`. Title 14 points, detail 12, `lineGap` 4, tick and glyph centred on the row. Task rows, note rows, the typing row and the placeholder rows all read this one number. Completed stays 38.
- States: a row being renamed keeps its height. A row without a detail centres its title. The important star, the colour dot (F-08) and More stay on the centre line. Hover and selection plates fill the row.
- Accessibility: tick and More keep a 28 point target. At 200 percent the row scales with its text.
- Must not change: type sizes, the hairlines, Cards, the entry row's understanding of a date.
- Test: ready, loading and entry rows have one height. Renders: 58, 58b, 58d, 58g, 58i, 58j, 58r and 58s. At 800 points high about eleven rows fit. Documents: board entry. Done: loading and ready rows line up.
- Replaces: the row height in `redesign-1221/Board-Loading-*`, all nine.

**F-16 One tick shape.** Low, S, operator. [O-08, boards-21]
- Place: `TaskRow` in `board/task-rail.swift`, which draws a private circle.
- Target: `TickBox`, with the frame correction `TaskListRow` already uses, and the private circle removed. Boxes stand on the left edge of "Add a task".
- States: open, done with check and strike, pressed, focused with the shared ring, held for 0.9 seconds after a tick (F-06). `TickBox` animates even with Reduce Motion today. Make it snap there, for checklists too.
- Accessibility: labels "Mark as done" and "Mark as not done" stay. Target 28 points.
- Must not change: checklist items, the ticking behaviour, task order.
- Test: Cards draw `TickBox`, and with Reduce Motion no animation runs. Renders: 58k, 58o, 58q. Documents: board entry and `DESIGN.md` on tick shapes through Z. Done: one shape on the whole page, the same as in chat answers (L-06).
- Replaces: the circles in `mock-veil/Board-Overview` and `mock-veil/Board-Tasks`, and wherever else a Board board draws a task.

**F-17 Adopt the shared parts.** Medium, S, within. [system-09, system-12, system-04] The board card lift uses the `drag` elevation, the note sheet `floating` with `scrim`, the date panel `overlay`. Two numeric durations in `note-editor.swift` become `reveal`. Focus rings come from A0-02. Commit `date-field.swift` apart from the Veil files. Check 58c, 58l, the date-field gallery and a card being dragged.

Must not change: tile designs and refused-move texts.

### Slice G: Settings pages

> **Builder brief G.** Owner: Sonnet 5.6 medium. Opus: G-09, because its answer decides whether audio leaves the Mac. Order: stage 2, fifth, and it lands before H, so a section never loses its bar. Depends on: A1-03, A1-08, A3-09, and 128 for G-09. Files: row G.

**G-01 Nothing touches a card edge.** High, M, within. [settings-01] Only `SettingsRow` pads itself, so other content sits on the border (27-full, 28-full, 29-full). Add `SettingsCardBlock` beside it: 16 points above and below under `.formCard`, 12 for the summary notice and Muted apps. Wrap the seven callers: summary notice, App formatting, Themes, Widgets, Recording indicator, Muted apps, Calendars links. Remove their own paddings.

**G-02 A missing model has a button.** High, M, within. [settings-03, settings-20] `TranscriberSettingAvailability` gets a recovery title. For a missing model show "Not downloaded" and "Open in Models" once, on the model row, which opens that model. "Watch text appear" says "Needs a downloaded model" under its label. A recovery button shows only when a grant is what is missing. Screen OCR context gives one reason and no dead button. With 128 landed, use its Download wording.

**G-03 Search results are the real rows.** High, M, within. [settings-05, settings-06, settings-11] Results use the form card style: small switch, centred control, reason in the label column, recovery beside the control, a divider between rows, one model name. Lane 123 already gives a row with a missing grant one Review access in its label column. What remains is the switch size and position, the other reasons, the missing dividers, the doubled model name and the Permissions rows. Permission results show "Used by" and Grant or Granted, through a shared `permissionStatusControl`. Form, results and skeleton share the same left and right edges with an always-visible scroll bar. Check 23h, 23i, 23k, 23l, 23o, 26d, 26f.

**G-04 One bar per section.** High, M, within. [settings-07] Draw the A3-09 value in the page's one bar: "Settings / Models", the count, the section's actions, Ask, Actions. Slice H drops its own bars. The section search stands directly under the settings search. Check 31 and 22 after both slices land.

**G-05 The open section stands out.** Medium, S, within. [settings-10] Unselected names are regular in `textSecondary`, the open one medium in `textPrimary`. During a search, sections with hits are `textPrimary` and the rest `textTertiary`.

**G-06 The transcript model comes first.** Medium, S, within. [settings-14] Order: Microphone, Final transcript, Live transcript model, Show transcript on hover, speaker rows, bleed filter. The threshold shows only while the filter is on and does not repeat its percent. Keep `SettingsSearchIndex` in the same order.

**G-07 Words for people.** Medium, S, within. [settings-15] "Summary provider" and "Planner provider". Readiness shows its state: "Ready", "Needs a local model" or "Sign in to ChatGPT to use the planner". One data warning. Retries: "Tries again when the provider fails to answer." No visible "backend".

**G-08 Clearing data names its scope.** Medium, S, within. [settings-19, settings-24] Two rows, "Dictation history" and "Meeting history", each with what goes and stays and a "Clear…" button. The restart line moves under the permissions card: "Changed access in System Settings? Restart to apply changes." and "Restart app…", only when it applies. The storage row reads "App data and downloaded models".

**G-09 Mistral answers sit with their question.** Medium, M, within, needs 128. [settings-22, settings-23] Put "Send audio to Mistral" and "Keep audio on this Mac" inside the notice, and "Waiting for your answer" on the Provider row. "Languages you speak" becomes a checklist panel with full names, a filter and a limit of five. The key field has the same style and 28 point height.

**G-10 Appearance starts with what people look for.** Medium, S, within, together with F-02. [settings-17, boards-28, outer part of settings-16] Order: "Menu bar and sounds", Recording indicator, Themes, Widgets. Hide the second Recording indicator and Widgets headings, but keep the anchor "Widgets", because Edit widgets on the Widgets page scrolls to it. Calendars has one outline, and its two blue links become compact secondary buttons.

**G-11 The loading form shows its controls.** Low, S, within. [settings-26] In the settings form skeleton in `setting-row.swift` the rows have nothing at the right, so half the card looks empty and controls appear from nothing. Every row gets one short trailing bar at the width of its usual control: 34 for a switch, 120 for a menu, 22 high at most, `cornerSmall`, in the same shimmer. Vary them as the real first cards do. The bars stand on the x where the controls will stand (G-03). Hidden from VoiceOver, and still with Reduce Motion. Check: `settings-form-skeleton` beside 23g, where no row shifts when the form arrives.

**G-12 Adopt the shared parts.** Low, S, within. [system-08, layout-12] The Settings success note and `claude-logo-shape.swift` use `TranscriberStatusTone`. Add Settings to the width sweep of A0-05. Check the note and one connected account.

### Slice H: Models, Shortcuts and About

> **Builder brief H.** Owner: Sonnet 5.6 medium. Opus: none. Order: stage 2, sixth, lands directly after G. Depends on: A1-03, A1-08, A3-09, G-04. Files: row H.

**H-01 Publish one bar.** High, M, within. [settings-07] Models and Shortcuts publish A3-09 and drop their own bars. Both put their search directly under the settings search. The recorder state and toasts still show.

**H-02 Third-party notices open there.** High, S, within. [settings-04] The row sends `.top`, confirmed in code. That the scroll in 23c misses its place is seen in a picture only and may be the harness, so prove it first. Add a third-party focus and use it. Scroll after the texts are loaded, and let the title follow the visible section. Test the target per row. Check 23c.

**H-03 Shortcuts read quickly.** High, S, within. [settings-08, settings-09] Fixed shows once per row, under Availability. Editable key caps carry a caret in `textTertiary`. Find in chat, Choose the chat model and Show chat settings get the scope "In chat". Ask about meetings is answered by the Meetings list and stays "In lists", unless a check of the landed head shows that it works everywhere. While recording show "Press keys…" only until a modifier is held, then the caps, never cut. The People row reads "Edit the selected name or email" (J-12). Check 22-full, 22b.

**H-04 About is a settings page.** Medium, M, within. [settings-12] Replace its private card and row with `SettingsGroup`, `SettingsRow` and `SettingsDivider`, 784 wide. Switching from General shifts nothing.

**H-05 The notices sheet follows its board.** Medium, M, within. [settings-13] The introduction shows once. Done sits in `TranscriberSheetFooter` with "Bundled notices" at the left. Jump to section has a caret and opens over the text. A hairline closes the header.

**H-06 Downloads say how much.** Medium, S, within. [settings-25] "Download · 1.27 GB". During a download "534 MB of 1.27 GB" and status "Downloading". Precision is as wide as Language. Check 31b, 31i.

**H-07 Adopt the shared parts.** Medium, S, within. [system-12, system-14, system-23] `shortcuts-view.swift` animates two scrolls and never reads Reduce Motion: route both through `TranscriberMotion`. `models-view.swift` is in the ratchet now, so replace its raw lengths and heights by tokens and `TranscriberControlSize`, one commit, pictures equal. Check: a test with Reduce Motion, and the baseline rows of both files fall.

**H-08 The Shortcuts page shows the moved numbers.** Low, S, operator. [Widgets key, part of O-01]
- Place: the Navigation rows of `shortcuts-view.swift` and `shortcuts-table-layout.swift`. They are read from the View menu, so Widgets with Command-6 and Dictations, Insights and Chat with 7, 8 and 9 appear by themselves after A3-10.
- Target: the nine page rows stand together in number order. Under the Navigation header one line in `caption()` and `textSecondary` reads "Page numbers follow the order of the sidebar." It tells people why a number changed. Searching for "widgets" or "command 6" finds the row.
- States: with a moved sidebar row the numbers here change at once. While the page is filtered to rows without a page number the line is hidden.
- Accessibility: the line is read after the header. Must not change: the keys are fixed, so no recorder.
- Test: the nine rows, their caps and their order for the default and for a changed sidebar order. Renders: 22 and 22-full. Documents: shortcuts entry and playbook. Done: no text in the app or its documents still names the old numbers.

### Slice I: Templates

> **Builder brief I.** Owner: Sonnet 5.6 medium. Opus: I-05, because it colours text inside a native editor with undo and input methods. Order: stage 2, twelfth. Depends on: A1-03, A2-07, A2-08, A2-09. Files: row I.

**I-01 Preview shows this template.** High, M, within. [pages-01] The preview card always shows the same three sections. Feed it from the skeleton preview that exists in the code: sections in the template's order with their own headings. Without a layout list the headings of the instructions. With a broken layout say "Fix the layout to see its preview." `SampleNotesContent` takes an ordered list and keeps today's drawing for known kinds. Test order, a starter and an instructions-only template.

**I-02 A disabled Save explains itself.** High, S, within. [pages-02] Count a missing name once there is text, and missing text once there is a name, in `editSession`. The error count jumps to the title, then Instructions, then the layout. A fresh draft stays quiet. Test the three targets.

**I-03 Layout editor states.** High, S, within. [pages-09, pages-18] The editor's edge follows `TranscriberFieldStyle.edges`, so focus and error show as on Instructions. The error reads "Unknown placeholder {{owner}} · Line 12" in `destructiveText` and "Remove the line or use Insert placeholder." in `textPrimary`, with "1 of 3" when there are more.

**I-04 Straight edges and room.** Medium, M, within. [pages-12, pages-20, pages-30, pages-31, pages-32] The scroll bar sits in the page margin, so fields and switch share one right edge. Rows with a second line are 44 high. A long name takes two lines. The title does not move between Edit and Preview. The placeholder menu ends at its button's right edge.

**I-05 Placeholders stand apart.** Medium, M, within. [pages-24] Do this last. Fixed text in `textSecondary`, valid placeholders in `textPrimary`, unknown ones in `destructiveText`. Undo, input methods and the gutter stay right on 40 lines. If the native editor cannot hold all three, report it open.

**I-06 Cancel rests when there is nothing to cancel.** Low, S, operator. [O-12, pages-25]
- Place: `editSession` in `meeting-templates-view.swift`, with the input of A2-09.
- Target: pass false when `TemplatesEscapeOrder.action(...)` returns none and no leave guard is open. Read the same function Escape uses, so key and button never disagree.
- States: a clean saved template beside the list is dimmed. An edited one, a new draft, an open "Leave this draft?" guard, and a clean template in one column, where Cancel goes back, are live. While saving it is dimmed as now.
- Copy and accessibility: "Cancel" stays. VoiceOver says dimmed. A dimmed Cancel leaves Escape to the window.
- Must not change: Escape, Save, the guard, the focus after saving.
- Test each state above. Renders: `57j-templates-1440` dimmed, the edited and new-draft pictures live, and the narrow one live. Re-take every Templates picture that shows Unsaved for A2-08. Documents: templates entry. Done: button and Escape agree in all states.
- Replaces: the full-strength Cancel in `redesign-1221/Templates-Clean-Main`, `-Insert`, `-Preview` and `-TitleFocus`, wherever the template is unchanged.

**I-07 The Templates list stands against the sidebar.** Medium, S, operator. [N-03, layout-05]
- Place: `pageContent` and `listColumn` in `meeting-templates-view.swift`. Build it with I-04. The page pads the row by 24 and the list pads again, so the plate starts at 30, its icon at 40, and the divider floats 16 under the bar's rule.
- Target in two columns: no outer padding. The list column takes `TranscriberPageGrid.sideListInset`, 12, left and right and 16 above, so plates start at 12, the same x as the Settings list, and icons 10 points further in. The divider runs from the bar's rule at y 38 to the window edge. The editor keeps 24 at both sides, its cap of 760 and 16 above. The column stays 270 to 320 wide.
- States: in one column list and editor use the page gutter of 24. The "Leave this draft?" notice and banners keep the full width under the bar. Selection, hover and the focus ring fill the 12 point plate. The scroll bar stands in the margin (I-04).
- Must not change: row heights, the editor, Edit and Preview, the empty page.
- Test: add Templates to the width sweep, and compare the plate x with that of the Settings list in one test. Renders: every Templates picture, with 57 and 57j measured: plate at 12, divider from y 38. 57e and 57r keep 24.
- Documents: templates entry, and the sentence about 24 point margins in `DESIGN.md` section 14 through Z. Done: going from Settings to Templates does not move the list edge.
- Replaces: the 16 point plate inset (icon at 30) in `redesign-1221/Templates-Clean-Main` and the other `Templates-Clean-*` boards that draw the list. Their colours and texts stay.

### Slice J: People, Dictionary and Dictations

> **Builder brief J.** Owner: Sonnet 5.6 medium. Opus: J-05, because it guards stored words. Order: stage 2, seventh. Depends on: A1-08, A2-05, A2-06, A2-07, A2-08. Files: row J.

**J-01 Check boxes at rest.** High, S, within. [pages-03] Dictionary rows always draw the unchecked box in `textTertiary`. A click marks that word only. Columns do not move. Check 17, 17d.

**J-02 The tags panel opens at its row.** High, M, within. [pages-04, pages-29] It has a fixed top inset today. Anchor it to the trigger through the shared panel host, as `transcriberTagPicker` already does,, title at the left, focus back to the trigger. The Dictionary Actions panel hangs under its button. Render a word on row five.

**J-03 Edit email works in a narrow window.** High, M, within. [pages-06, pages-19] The header's own Edit email button also does nothing there, since it aims at a cell that is not drawn. When the Email column is hidden, draw the field on its own line inside the selected plate, with the error below it and an invalid edge. For a Contacts person add "Only this Mac uses the new address. Contacts stays unchanged. Clear the field to remove it."

**J-04 Dictations names itself and shows full text.** High, S, within. [pages-05, pages-07] "Dictations | 8 dictations", then the tip. The bar shows "Show details" or "Hide details" and answers it. New render with one long dictation open.

**J-05 No word twice.** Medium, M, within. [pages-11] While adding or renaming compare without case. On a hit hold Save, mark the field and say "Silparth already exists. Enter a different spelling or open the existing word." with Open word. A word may keep its own name.

**J-06 Adding and marking words follow the boards.** Medium, M, within. [pages-10, pages-14] The new row has the one lit plate, a "New" badge, "Leave Write as blank to keep the spoken spelling." and Add tag. With words marked, the shared bar reads "Dictionary | 3 selected" with Clear, Delete…, Add tag, Set match, Ask and Actions.

**J-07 Narrow Dictionary cuts nothing.** Medium, M, within. [pages-13, pages-12] Drop the meter first, then the band word, before "Same as heard" is cut. Rows end before the scroll bar (A2-07). Check 17f, 17g.

**J-08 Empty pages look alike.** Medium, S, within. [pages-15, first-run-and-system-14] People uses one header titled People with New meeting, and the group is centred by the viewport height. Dictionary's filter result uses `TranscriberEmptyState`, and `DictionaryFilterEmptyState` goes.

**J-09 Actions explain themselves in full.** Medium, S, within. [pages-17] Rename "Changes the local name on this Mac.", for a Contacts person "Contacts sets this name." Edit email "Keeps the address separate from Contacts." Merge "No matching duplicate found." Match "How close the heard word must sound." Remove the repeated Tags line.

**J-10 Edges and chips.** Low, S, within. [pages-20, pages-26, pages-27, pages-28] Unnamed voices are 44 high and start where names start. The Write as heading stands over its words. The dictation date filter wears the chip of All apps, and the match count sits inside the lit row.

**J-11 The empty Dictations page has one header.** Medium, S, operator. [O-09, pages-16]
- Place: `dictationsHeader`, `content` and `barContent` in `dictations-view.swift`.
- Target: remove `dictationsHeader`. The bar reads "Dictations", the divider, then "No dictations yet" as context in `caption()` and `textSecondary`, with Ask and Actions. The group "Dictate into any text field" is centred in the free height under the 38 point bar.
- States: first use as above. Without microphone access the present empty state with its recovery stays, under the same bar. Failed dictations, when there are any, stand above the group. A search or filter without hits is not this state and keeps the search row. The first dictation brings search and figures without a jump of the bar.
- Copy: both texts exist already. Accessibility: the bar title is the page's one heading.
- Must not change: the hold-and-speak group, Change shortcut, the notices of a filled page.
- Test: one header in the tree, title first. Render: `16-dictations-empty`, at 1225 and 740. Documents: dictations entry. Done: one 38 point header row, about 54 points less above the group.
- Replaces: the icon header of `audit-experimental/Dictation` and the status in its footer, which no longer exists. This is the Dictation row of the packet 115 ledger.

**J-12 Return edits the email of a Contacts person.** Medium, S, operator. [O-11, pages-23]
- Place: `PeopleListLogic.primaryLabel(for:)`, `barContent` and the Return key in `people-list-layout.swift` and `people-view.swift`. The header leads with Rename for a name that Contacts owns, and that always ends in an alert.
- Target: for a person with `namedByContacts` the primary action is "Edit email" with Return, and there is no second action. Everyone else keeps Edit email as the second and Rename as the primary action. One function answers the label, the button and the key.
- States: with an email the caret stands in it with the text selected, without one in the empty field. In a narrow window the field of J-03 opens. An invalid email keeps the caret and shows the error. After saving, focus returns to the row. An unnamed voice keeps Name voice.
- Copy: Rename stays in Actions with "Contacts sets this name." (J-09). It and Command-R still open the explanation. A click on the lock too.
- Accessibility: the row's hint says "Edit email" for such a person, else "Rename".
- Must not change: Contacts itself, the locally kept address, Merge, Play.
- Test: label and Return for a Contacts person, a local person and a voice. Renders: `12b` with the Contacts person selected and one with a local person. Documents: people entry and playbook, and the row "Edit the selected name" in the shortcuts table becomes "Edit the selected name or email" through slice H. Done: Return never opens the alert.
- Replaces: Rename as the filled action for a Contacts person in `mock-header-edit/People-Selected`.

**J-13 Adopt the shared parts.** Medium, S, no-board above 1440. [layout-07, layout-11, system-01] People, Dictionary and Dictations put search row, table header, figures and rows in `transcriberPageColumn()`, so all keep one edge. Their lists use the scroll bar helper. Remove the double scaling in `person-card.swift` and give the ring to A0-02. Check: 12g and 15 change by 2 points at most, and new pictures at 1920 by 1080 have equal room at both sides.

### Slice K: sidebar and Insights

> **Builder brief K.** Owner: Sonnet 5.6 medium. Opus: none. Order: stage 2, tenth. Depends on: A1-10, A2-05, A2-06, A3-08, A3-10, A3-12. Files: row K. The Widgets row exists when K starts, so K-02 and K-08 include it.

Charts keep bklit's look and `TranscriberChartMotion`. The wider palette is the operator's choice.

**K-01 Insights has one header.** High, M, within. [sidebar-insights-chat-03] Follow `builds/redesign-1221/png/Insights-Overview-Main.png`: one bar with the chart glyph, "Insights", a filled Save image, Ask, Actions. Drop the breadcrumb. The lock line moves under the last card. Escape still goes back. This newer approved board replaces the older breadcrumb and packet 125's own choice, so record that. Check 21, 21c, 21e.

**K-02 One chevron column, one count column.** High, M, within. [sidebar-insights-chat-04] Every tree row has a full-width plate with its indent inside. One leading slot inside the plate holds the chevron or the grip, for Meetings too. Counts end on one x, New folder stands before the count, and the selection-inside caret keeps `spacing4` from it. A `listHairline` guide marks nested rows. Follow the Tree and Order boards. Drag, fold and arrow keys stay as they are. Check 23i, 23j, 23q, 23t.

**K-03 Stop looks like a button.** Medium, S, within. [sidebar-insights-chat-05] Stop has the secondary plate with a `destructiveText` glyph. On the rail the pill shows the time in `metadataMonospaced`, and Stop stands `spacing12` below with a 40 by 36 target. Check 23h, 23p.

**K-04 Loading does not jump.** Medium, S, within. [sidebar-insights-chat-06] Remove the extra status card and rotating lines. The streak skeleton has the calendar grid. Announce "Loading your activity" once. A refresh uses the bar's toast.

**K-05 Charts have room and names.** Medium, S, within. [sidebar-insights-chat-12, sidebar-insights-chat-11] The subtitle stands on the title line, 12 points lie above the footer and 8 above the legend, and the months show at the right of Dictation streaks. The sparkline tooltip adds "7-day trend 1,540" when the line is smoothed.

**K-06 Achievements show progress.** Medium, S, within. [sidebar-insights-chat-09, sidebar-insights-chat-10, sidebar-insights-chat-23] Tiles read "9 Nov · 86 of 100", or "9 Nov · Every tier". Each measure has the colour of its total, by an explicit switch. The celebration shows only the thank-you line. The detail reads "Next: 200 meetings".

**K-07 Errors and first use are calm.** Medium, S, within. [sidebar-insights-chat-13, sidebar-insights-chat-28] The error uses the outcome presentation of `TranscriberNotice`, and Refresh hides beside Try again. First use is centred in the free area.

**K-08 Meetings has one glyph and the rail has groups.** Low, S, within. Widgets is the last glyph of the Library group (A3-10). [sidebar-insights-chat-20, sidebar-insights-chat-21] The page Meetings uses `person.wave.2` in sidebar, rail and Insights. The rail follows `SidebarOrder.sections` with short rules and pins only Settings.

**K-09 Small alignment.** Low, S, within. [sidebar-insights-chat-22, sidebar-insights-chat-25, sidebar-insights-chat-24] A strip shows icons in all cells or in none. Dictations by app aligns with its title (row inset 0). The period starts at the stored choice.

**K-10 Insights stands on the grid.** Medium, S, within. [layout-04, layout-07, system-09, system-12] With K-01. Use `pageInset` 24 at both widths instead of 32 and 16, `contentTop` 20, and `transcriberPageColumn()` so charts keep their shape on a wide window. The sidebar overlay uses the `overlay` elevation. Numeric durations in `insights-view.swift` and the sync button become `reveal`. Judge A1-10's card height after this, since the first card starts 8 points lower. Check 21, 21c, 21e with cards 24 from the edge, and a new one at 1920 by 1080.

### Slice L: chat and global search

> **Builder brief L.** Owner: Sonnet 5.6 medium. Opus: L-02, because the quote enters the question that is sent. Order: stage 2, eighth. Depends on: A1-01, A2-03, A2-04, A3-03. Files: row L.

**L-01 The slash list fits.** High, S, within. [sidebar-insights-chat-02] In 19j a fixed 440 point panel pushes composer and header past the window edge. Use the smaller of `describedPanelWidth` and the composer width. "Review before sending" goes first under 420. Check 720 points and a 420 point column.

**L-02 Ask shows what it asks about.** High, M, within. [part of meeting-page-05] Draw the A3-03 quote as a removable chip in the composer with the `TranscriberAttachment` look, and put the caret in the question. The quote goes with the question.

**L-03 Search starts with choices.** Medium, M, within. [sidebar-insights-chat-14, first-run-and-system-13] Before typing: "Search everything, or start with", then the kinds as compact secondary buttons with glyphs, wrapped in `TranscriberWordFlowLayout`. A press sets the kind and keeps the caret, and People lists at once. No match: "No matches for “zeppelin”", with Clear filters when a filter is on. Loading keeps the old rows, then shimmers after 300 ms. Error: glyph, reason, Retry. The panel keeps its 229 point height.

**L-04 Search rows say one thing once.** Medium, S, within. [sidebar-insights-chat-15, meetings-global-search-rows, sidebar-insights-chat-20] Strip ellipses before comparing, and drop an excerpt that repeats the title. Settled: a meeting row uses the waveform and a dictation the microphone, as the approved Search board draws them. The speaking person marks only the Meetings page or kind. Section titles read "Meetings · 6", with a plus while more can load.

**L-05 A new chat has a first step.** Medium, M, within. [sidebar-insights-chat-17] Show the four prepared questions as secondary buttons under the empty title. They fill the composer and never send. They leave first at short heights. Check 19c and 19.

**L-06 Tasks and bullets differ.** Medium, S, within. [sidebar-insights-chat-18] Open and done tasks in answers are 11 point rounded squares, done with a check, at every depth.

**L-07 Small finish.** Low, S, within. [sidebar-insights-chat-26, sidebar-insights-chat-27] Skills gets its own glyph from the shipped Phosphor subset, not the sparkle. Ask A1 to add one only if none fits. The private-mode terminal page gets "Open Settings", reachable by VoiceOver.

**L-08 Adopt the shared parts.** Low, S, within. [system-09, system-12, layout-04] The side panel uses the `floating` elevation, global search `spotlight`. The chat scrim reads `scrim`. Numeric durations in `meeting-chat-view.swift` and `global-search-layout.swift` become named ones. The terminal pages follow the 24 gutter. Tell Z whether chat has a plan for the unused Message component, since Z-03 deletes it otherwise. Check 01c, 01z5 and the terminal pages.

### Slice M: first run, sheets and stop dialogs

> **Builder brief M.** Owner: Sonnet 5.6 medium. Opus: M-03, because the dialogs end or delete a recording. Order: stage 2, ninth. Depends on: A1-03, A1-04, A1-06, A2-06. Files: row M.

**M-01 The shortcut step confirms.** High, S, within. [first-run-and-system-02] Three faces: waiting ("Press the key you want", current key named, no red dot), holding (as on the board), saved (check in `successText`, "Shortcut set", "Press another key to change it"). Esc to cancel shows only while holding. VoiceOver says "Shortcut set, Right Option". Three renders.

**M-02 Return imports.** High, S, within. [first-run-and-system-04] With meetings listed, `Import N meetings` is the default action and Cancel stays with Escape. Choose different files… moves to the left without a key. Write "1 meeting". The lock line hides while Processing export… shows. Test both keys.

**M-03 The stop dialogs are ours.** High, M, within. [first-run-and-system-03] Build one `TranscriberConfirmationCard` after `builds/audit-components/png/Recording.png` and host it as a window sheet from `TranscriberRecordingConfirmation.make`, with the same answers. Glyph, title, meeting name, message, checkbox with its outcome line, stacked actions with key caps, optional Discard instead…. Return and Escape cancel, Command-Delete runs the coral action, first focus is Cancel, focus returns afterwards. All present alert tests pass unchanged. If a caller needs a modal answer when no window exists, keep the alert there and report it.

**M-04 The preset form is in sight.** High, M, within. [first-run-and-system-06] While creating or editing, the form replaces the lists, focus in Name, with Cancel and Create preset or Save changes in the footer. Lists clip each prompt to three lines with "Show full prompt".

**M-05 Every sheet ends the same way.** Medium, M, within. [first-run-and-system-05] New contact, Cleanup presets and all phases of Review older meetings use `TranscriberSheetFooter` with the A1-06 label. Cancel is secondary with Escape, the main action primary with Return. Meeting templates stays as its board draws it.

**M-06 Setup works with Return.** Medium, S, within. [first-run-and-system-07, first-run-and-system-10] Return runs the main button on every step, but not while a shortcut key is held. The name field has focus and is prefilled with the Mac user's first name, selected. The two model cards have equal height.

**M-07 Try it has one forward button.** Medium, M, within. [first-run-and-system-09, first-run-and-system-08] Ready, unavailable and error show a secondary "Skip test". Listening and processing keep "Finish test". Success shows primary "Continue" and "It works". While the model downloads show its progress line. The closing sentence follows the chosen use: dictation, voice notes or meetings. Renders per phase.

**M-08 Pairing says one thing.** Medium, S, within. [first-run-and-system-15] Copied shows only on the button, for two seconds. An expired code is covered by `backgroundRaised` at 0.9 with a primary Retry. "No camera?" heads the link option.

**M-09 Adopt the shared parts.** Low, S, within. [system-09, system-12] The tour card and its spotlight use the `overlay` elevation and named motion with Reduce Motion. Check the feature-tour gallery and one step at 740 points.
<!-- /ANCHOR:stage-2 -->

---

<!-- ANCHOR:stage-3 -->
## 5. STAGE 3: SLICE Z, CLOSING

> **Builder brief Z.** Owner: Sonnet 5.6 medium. Opus: the final design review in step 6. Order: stage 3, alone. Depends on: every slice landed. Files: the shared files of section 2, and any product file that Z-03 to Z-11 name.

Starts when all slices have landed.

1. Resolve the "Requests" of each handoff. Re-run A1-03's list: it is empty.
2. **Z-01 Repair pictures that hide faults.** Medium, M, no-board. [first-run-and-system-20] Five people in the avatar overflow. Wider canvases for buttons, player-controls, meeting-row, notch-instruction, callout and path-bar. The two item-menu pictures show the page they are named for or get another name. Replace the old name in page-header, use the setup glyphs in list-row and the exact words of 58e in the empty-state gallery [boards-30]. Add a check that a gallery's content fits its canvas.
3. **Z-02 Full render set.** Medium, M, no-board. Re-take all screens and components, the ten new `59*` pictures and the wide and 1120 point pictures included, update both indexes, manifest and contact sheet, run `python3 app/scripts/check_set.py app/assets/screenshots` and `check_readme_images.py`. Open every changed picture beside the "before" set. A changed picture that no item explains blocks the close.
4. The items Z-03 to Z-11 below, before the final render set. Then the documents. `DESIGN.md`: sections 1 to 6 (bare disabled chevrons, two faces for a choice, menu height and start row, notice layout), 5a, 8 (header 80), 9 (no fixed toolbar, row height), 10, 12, 13, 14. Component pages, README, `components.json` and `design-system.html` for new parts: stacked action item, sheet action label, confirmation card, settings card block and the Widgets page. Correct every list of sidebar rows and Command numbers, among them the app menu, sidebar and shortcuts entries and their playbooks. In the pending app changelog (today `app/changelog/v0.1.1.0.md`, section "Operator Navigation and Pages") say plainly: "Widgets is a new page under Board with Command-6. Dictations, Insights and Chat moved to Command-7, 8 and 9. The numbers follow the order of the sidebar." `sk-code--skilled-transcriber/references/swiftui/`, feature catalog, manual testing playbook, `ROADMAP.md`, root README pictures and one changelog entry.
5. Gates: the full gate twice with equal counts, token export, manifest, catalog and playbook checkers, convention check, strict packet validation with `RESULT: PASSED`.
6. An Opus medium design review of the final pictures against this plan. Its findings are closed before the packet closes.

One landing per item, in this order. "Equal" means that no picture changes by a byte. Each item names its Veil files and commits them apart.

**Z-03 Delete what nothing uses.** Medium, S, within. [system-16] Tokens without a use, among them the join colours, the glass opacities and `chartCardPadding`. Dead views: `meeting-list-item-view.swift`, `search-results-view.swift` and `stats-header-view.swift`, which no code draws (checked by name in lane 128, one test file still names the second). Components without a use: Floating glass button, Activity row, and Message if L-08 agrees. `TranscriberEditableTable` is never built, so its manifest row points at the parts. Take the tests, pages, galleries and rows along. A name that a Veil file uses stays. Search all targets again before each deletion. Equal.

**Z-04 One radius per kind of thing.** Low, S, within. [system-13] Panels read `cornerPanel` instead of nine copies of 12. The 10 point cards become 8 or 12 by kind, the 7 point rows 8. Global search and the notch keep the shapes their boards draw. The ratchet scans corner constants for raw numbers. Check pop-up-button, inline-table-parts and action-panel.

**Z-05 Honour Increase Contrast.** Medium, S, no-board. [system-11] With the macOS setting on, `surfaceBorder` and `listBorder` draw as `borderStrong`, `listHairline` as `surfaceBorder`, and the selection plate gets the 1 point `textSecondary` outline. Do it in divider, card, plate, field and chip. Check those galleries and one Meetings picture with the setting forced. Normal pictures are equal.

**Z-06 Shared parts are apart from product surfaces.** Medium, M, within. [system-18, system-22] `TranscriberStatsLine` and `TranscriberPrivacyControl` take values and closures instead of the app state. `ActivityNoticeCloseButton` and `TranscriberShortcut` move into the atoms. `components.json` gets `scope`, `layer` and `states`, and `tier` becomes `kind`. No file moves. Tests: atoms and molecules name no app type, the gallery draws each listed state, `layer` equals the folder. Equal.

**Z-07 Roles are named after their job.** Medium, M, within. [system-17, name part of system-12] Rename as in section 2, values unchanged, `mapping.md`, `tokens.json` and the pages in the same landing, when no other branch is open. The review wanted one commit. Four Board files use `listHairline` and seven Veil files use `MotionTokens`, so it takes two: shared code moves to the new names while the old ones stay as deprecated forwards, then a Veil commit moves the Veil files. The forwards go when the hold is lifted. Equal.

**Z-08 One text per component.** High, M, within. [system-19] The folder page is the only text. The design system README keeps one generated table with name, layer, one sentence and link. Move correct sentences to the page before deleting them. The type table becomes a link to `DESIGN.md` section 2, and names that no longer exist go, the old type prefix included. A check proves that every type and Swift file named in these documents exists.

**Z-09 A first page for a new builder.** Medium, S, no-board. [system-20] `DESIGN.md` opens with one page: the six surfaces and their job, three text steps, the size, elevation and grid tables, a "Need, use, not" list, the states every control has, and how to add a component. Page-specific sections move unchanged to `patterns/<area>.md`. Check: a reader with this page alone builds a settings row and a notice without a new style.

**Z-10 The catalogue reads the tokens.** Medium, S, within. [system-21] `app/design-system/scripts/generate_catalogue_tokens.py` writes the variable block and the token tables of `design-system.html` between two markers from `tokens.json`. Component sections show gallery pictures. A `--check` mode fails when the block differs. Run it from an existing suite, so the gate list does not change.

**Z-11 Guard the grid and the zoom.** Medium, S, no-board. [layout-12, system-01] Every page is in the width sweep of A0-05 with a main list of at least 400 and a gutter of 24. `doubleScale` stands at zero. New pictures at 1120 by 790 and 1920 by 1080 of Meetings, a finished meeting and Insights stay in the set.
<!-- /ANCHOR:stage-3 -->

---

<!-- ANCHOR:answers -->
## 6. THE OPERATOR'S ANSWERS

Asked on 2026-12-22 in three questions with twelve options. Every option was chosen, so all twelve are approved and replace the older boards where they differ. The full text stands in the item.

| Id | The operator chose | Item | Board rows replaced |
| --- | --- | --- | --- |
| O-01 | "New Widgets page" | A3-10, F-02 | Preview screen in the Widgets boards, sidebar rows |
| O-02 | "Honest no-mic message" | E-12 | `mock-veil/Meeting-Blocked`, one sentence |
| O-03 | "Move and Ask once" | A3-11, B-13 | bar of the wide `audit-browse` boards |
| O-04 | "Remove the stats row" | A3-12, B-14 | figures row of all `audit-browse` boards |
| O-05 | "Show the capture mode" | B-15 | `audit-browse/Today`, one label |
| O-06 | "Named widget options" | F-14 | `redesign-1221/Widgets-Gallery-NarrowSelected` |
| O-07 | "Shorter task rows" | F-15 | row height in `redesign-1221/Board-Loading-*` |
| O-08 | "Square ticks everywhere" | F-16 | circles in `mock-veil/Board-*` |
| O-09 | "One Dictations header" | J-11 | `audit-experimental/Dictation` |
| O-10 | "Amber Unsaved mark" | A2-08 | `redesign-1221/Templates-Clean-Edited` |
| O-11 | "Return edits email" | J-12 | `mock-header-edit/People-Selected` |
| O-12 | "Dim unused Cancel" | A2-09, I-06 | unchanged `redesign-1221/Templates-Clean-*` |

A second round on the same day, two questions. All three layout changes were recommended and chosen. For the key of the Widgets page the recommendation was no number, and the operator chose otherwise.

| Id | The operator chose | Item | Board rows replaced |
| --- | --- | --- | --- |
| N-01 | "Same bar order everywhere" | C-20 | row order in `mock-meeting/Notes`, `Transcript`, `Recording`, `Processing` |
| N-02 | "Align the meeting title" | C-17 | 38 point step in `mock-meeting/Notes` and `mock-notes-editor/Editor` |
| N-03 | "Templates list margin" | I-07 | list inset in `redesign-1221/Templates-Clean-*` |
| Key | "Command-6 for Widgets" | A3-10, H-08 | numbers in any sidebar board that draws them |

Nothing waits for the operator. Defaults built without waiting, to confirm when seen: the word "Interrupted" (B-06), the trash glyph on the island (E-10), the match count in Board search (F-08), and choices inside F-02 and E-13: the reflow below 640 points, "Start over…" for a board that cannot be read, and the Meeting now overlay that stays at 100 percent when the window zooms (E-13).
<!-- /ANCHOR:answers -->

---

<!-- ANCHOR:contradictions -->
## 7. CONTRADICTIONS SETTLED AND ITEMS REJECTED

| Point | Decision |
| --- | --- |
| Disabled quiet button: bare (three reviews) or plate (Buttons board) | Icon-only history and find arrows are bare. Text buttons keep the plate. The app-wide version is rejected, because it would reverse the Buttons board. |
| New padded button atom (settings, first run) | Rejected. Packet 121 already added `TranscriberButtonLabel`. |
| Scope chip caret [sidebar-insights-chat-08] | Rejected as work. Packet 124 fixed it. Check the picture only. |
| Meeting glyph: waveform or person | A meeting row is the waveform, the Meetings page the speaking person. |
| Empty global search: one Browse people button or all kinds | All kinds as buttons, with the error, loading and no-match states of the other review. |
| Menu cap: 480 with a 16 point fade or 560 with 24 | 560 or the free room, 24 point fade, for every menu. |
| Empty People page: two proposals | One header as on People-Empty, centred by the viewport. |
| Task ticks, row height and the other reversals | Approved. Built in the items of section 6. |
| Move and Ask in the bar (O-03) against the narrow page (B-04) | The narrow page has no action row, so there the bar keeps both. On wide pages only the row has them. |
| Figures yield first on the narrow page (B-04, older text) against O-04 | O-04 wins. The figures are gone at every width. |
| Meetings and Board switch first in the search row (B-10) against Privacy and date in the same row (O-04) | One order and one set of widths, written in B-14. |
| Unsaved look must not change (A2-06, older text) against O-10 | O-10 wins. A2-08 changes it in the shared bar. |
| Bar order name, count, tip (J-04) against the empty page (O-09) | Same bar. The context reads "No dictations yet" in place of the count. |
| Edit email as second action (packet 124) against O-11 | First action for a Contacts person only. |
| Capture mode in words of what is recorded (recording bar) or of the mode (Up next) | The mode's name in both places. What it records is the detail in the menu. |
| Preview screen (packet 122) or a page (O-01) | The page. The in-place preview goes. |
| A footnote that says the boards show in the preview only (older F-02) | Dropped. The footnote names the page. |
| Insights breadcrumb (packet 125) or one bar (r1221 board) | The newer approved board wins. |
| Ratchet at zero (system-01) or at today's count (system-23) | Today's count per file first. Each owner takes its files to zero, Z-11 proves it. |
| Focus edge of a table cell (A2-07) against one ring (system-04) | The shared ring with placement `.inside`. |
| Pop-up and menu triggers in A1 (A1-08) | Their code is in A2's files. A1 makes the chrome, A2-11 applies it. |
| Gutter 16 and widest size 1440 of the Widgets page (first O-01 text) | The page grid: 24 and 1240. |
| Meeting preview from 820 points (code) and the narrow page under 760 (B-04) | One function, B-16. 760 stays the border of the narrow page. |
| Templates plate at 12 (Settings board) or 16 (its own board) | 12 in both. Approved, I-07. |
| Title and text of a meeting on wide windows (layout-06) against its board | No step at any width. Approved, C-17. The version that kept 38 points is dropped. |
| Bar and path of the meeting page (layout-03) against C-08 | Bar first, path second. Approved, C-20. C-08 only makes the title block lower, so both are built together. The first packet 120 order is replaced. |
| One rename commit (system-17) against the Veil rule | Two commits with forwards, Z-07. |
| Removing forwards and unused names (system-14, 15, 16) against held-back files | A name a Veil file uses stays until the hold is lifted. |
| Tour mark in `stats-header-view.swift` (A3-12) | The file is dead code. Z-03 deletes it. |
| Overlay follows the window zoom or not (system-05) | Not, as `DESIGN.md` says. Default pending operator. |
| First meeting 38 points higher (O-04) or 30 (layout) | 30 net, since the actions row of B-09 takes 8. |
| A number for Widgets, or none so that no key moves | Command-6, as the operator chose. Dictations, Insights and Chat move by one, and H-08 and the changelog say so. |
| Capsule ticks | Check first. No change if only the render harness draws them. |

The points that the reviewers themselves refuted stay refuted. See the last sections of their files.
<!-- /ANCHOR:contradictions -->

---

<!-- ANCHOR:no-change -->
## 8. SCREENS THAT NEED NO CHANGE OF THEIR OWN

Shared changes from stage 1 may still alter a detail in these pictures.

- Meetings: the sort menu in 01r, the person card in 01x, the stop panel in 02j, 03 first-run library, 14c privacy note, the chat panel in 01c, and the event model menu 01s of packet 128. The page around them changes with B-13 and B-14, so all are taken again.
- Meeting page: action panels 04b, 04h, 07d and 10c, slash menu 04s, block menu content 04r, empty notes 07n.
- Floating: 56, 56b, 56c, 56e, 56f, 56g, 56h, 56j, 58, 58b, 58d and the Bluetooth audio panel.
- Board and widgets: 58d loading, 58e error, 58f empty, 57e move and 57k apart from its words, and the galleries block-handle, shimmer, calendar and text-area.
- Settings: 23e, 23f, 23j, 23m, 23n, 26e, 28c, 31c, 33, 34, 35.
- Library: 18 empty Dictionary, the heading helper in the instructions-only template, and leaving a template. Pictures that show Unsaved change with A2-08.
- Sidebar, Insights, chat: 01t overlay, 23k, 23l, 23m, 23n, 23o, 23r, 23s, 21j, 21o, 19b, 19d, 19k, 19l, 46c, 46d, 46e.
- First run and sheets: 36 Welcome, 39 permissions, 40 Meeting templates, 43 speaker picker, and the galleries for call notice, model uses, reasoning, tool, source passage and decision row.
<!-- /ANCHOR:no-change -->

---

<!-- ANCHOR:not-verified -->
## 9. WHAT WAS NOT VERIFIED

- Medium and low items were not all checked in code again.
- Hover, focus, motion, VoiceOver and live zoom were judged from code only.
- The causes of A2-02 (Models chip), A3-07, the 23c scroll in H-02 and the ticks of A1-09 are not confirmed.
- Wide and zoomed faults (B-16 to B-18, C-17, A0-10, E-13) are calculated or read from code. No picture above 1440 exists, and only two at 200 percent. The first step of each is the picture or test that shows it.
- The ideas that the two whole-app reviews dropped stay dropped. Their reasons are in section 6 of `layout-balance.md` and section 7 of `design-system.md`.
- The widths in B-14 and F-02 are worked out from the present controls, not rendered. The builder checks them first and keeps the order in which things give way, even if a number moves.
- The landed head does not exist yet, so all of section 1 must be run before the first edit.
<!-- /ANCHOR:not-verified -->

---

<!-- ANCHOR:high-check -->
## 10. CHECK OF THE HIGH-IMPACT ITEMS

On 2026-12-22 all 59 items that this plan rated high before the answers came in, with the high findings of the reviews behind them, were read against the code of lanes 120 to 125 and 128. The lanes were still being built, so this is their state that morning. None was rejected as a whole.

| Items | Lane | Result |
| --- | --- | --- |
| A1-01, A1-07, A2-06, A2-07, A3-02, A3-03, A3-04, A3-05 | 120, 121, 122, 124, 128 | Hold |
| B-01, B-02, B-03, B-04 | 128, same files in 124 | Hold. In B-03 the wrong title shows in All meetings and Unfiled, a folder already has its own title |
| C-01, C-02, C-03, C-06, C-08, C-09 | 120 | Hold. In C-03 the paused level is already -160 dB, only the bar ignores it |
| D-01 to D-05 | 120 | Hold |
| E-01, E-02, E-03 | 121 | Hold |
| F-03, F-04, F-05, F-06 | 122 | Hold |
| G-01, G-02, G-04, H-01 | 123, 124 | Hold |
| I-01, I-02, I-03, J-01, J-02, J-04 | 124 | Hold |
| K-01, K-02, L-01, L-02 | 125, 123, 120 | Hold. L-01 also seen in its picture |
| M-01, M-02, M-03, M-04 | 128 | Hold |
| A1-03 | 121 | Partly fixed: Review access is padded in lane 121, but as a compact button, so its 28 point target is still missing. Every other call site is unchanged |
| A2-01 | 128 | Partly fixed: a menu now fits the width of its second lines. The 340 point cap remains |
| A2-02 | 128 | Corrected: pop-up buttons and right-click child pages already start on the checked row. Menu triggers do not |
| A2-05 | 124 | Corrected: a fixed `.column` accessory exists and is extended, not added |
| B-05 | 128 | Partly fixed: the wrapped Capture mode is gone. The tight Join label and the bright count remain |
| F-01 | 122 | Corrected: Preview screen does not run the controls, it blocks them. The editor does run them |
| F-02 | 122 | Replaced by the page. New facts: the editor has its own store, an unreadable board is overwritten in silence, and the battery and track are read once |
| F-12 (medium) | 122 | Corrected: Reset size already shows only in the inspector |
| G-03 | 123 | Partly fixed: a missing grant is already shown once in the label column |
| H-02 | 123 | Half confirmed: the wrong target holds, the missed scroll is seen in a picture only |
| H-03 | 123 | Corrected: three chat rows have the wrong scope, not four |
| J-03 | 124 | Holds, and it is worse: the visible Edit email button in the header does nothing in a narrow window either |

The two whole-app reviews were checked on the points that carry the most work. Confirmed in lane 128: 78 plain double scalings in 11 files, the play button ring in the fill colour, the opaque overlay of the pop-up style, a switch that answers only forced states, three views that nothing draws, the fixed start size of the window. The list widths of layout-01 and layout-02 and the contrast of the heat steps were calculated again and agree.
<!-- /ANCHOR:high-check -->

