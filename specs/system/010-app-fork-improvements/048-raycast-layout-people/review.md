---
title: "Design review: Phase 48, People screen"
description: "Independent read-only design review of the People screen against the mockup, with the fixes required before landing."
trigger_phrases:
  - "raycast layout people review"
importance_tier: "normal"
contextType: "review"
---
# Design review: Phase 48, People screen

Reviewer: independent design review (Opus high), read only. Date: 2026-12-12.

Inputs checked: `scratch/048.patch` (55 files) as applied in `~/muesli-recovery/048` on `31e36ad`; mockup `~/muesli-recovery/mockups/people.png` and the CSS in `people.html` and `proposal/index.html`; proposal section 3.4 of `041-raycast-full-look/layout-proposal.md`; renders `~/muesli-recovery/048-work/after/screens/dark/12-people.png`, `12b-people-action-panel.png`, `13-people-empty.png` and the three `sbs/` composites; `audit.md` read last. Method: the sk-design route (`sk-design-md-generator`, sk-code handoff rules), so mockup and Raycast values count as locked values and are compared verbatim. Nothing was built, run or captured.

File references below are paths inside `muesli-app/native/muesli-native/sources/` of the applied tree.

---

## 1. VERDICT

**Land after fixes.**

The structure is right and matches section 3.4: one list with Voices and Unnamed voices sections, a 330 pt detail pane, the action bar with Rename `⌘R` and Play sample `↵`, and a `⌘K` panel with coral destructive rows. Row, avatar, pane, facts, play line and bar geometry match the mockup CSS in code and in the render. Every former action is still reachable, the confirmation copy is carried over word for word, and the new rename is guarded in the store. Three small, People-owned issues need fixing first: one visible mockup gap and two copy dead ends. A sheet hand-off needs a manual check.

---

## 2. MUST FIX BEFORE LANDING

| # | Issue | Mockup / expected | App | Where | Fix |
|---|---|---|---|---|---|
| M1 | Pane meeting titles are white, which makes them the loudest text in the pane after the name | `.pane` color `--soft` `#b4b4b5`, inherited by `.row .t` (weight 500) | `textPrimary` `#ffffff`, weight 500 | `muesli-native-app/muesli-list-components.swift:237-239` (title ink hard-coded), used by `muesli-native-app/person-voice-detail-view.swift:38-46` | Add `var titleInk: Color = MuesliTheme.textPrimary` to `MuesliListRow`, use it at line 239, pass `MuesliTheme.textSecondary` from the pane. The audit says one parameter "would widen the shared piece for one place", but this patch already added `.swatch` to the same row for that same place. A defaulted parameter changes no other screen. |
| M2 | Empty state with voice memory off sends the user to a section that is no longer on the page | A path the user can follow | "Turn on Remember voices under Speaker names to keep voice samples." Before the patch, Speaker names was a card on this page. Now it is only in the `⌘K` sheet or in Settings. | `muesli-native-app/people-view.swift:797` | Name a reachable place, for example: "Turn on Remember voices in Settings, or press ⌘K and choose Voice settings and calibration." |
| M3 | The rename refusal for a taken name gives advice the screen cannot follow | A next step that exists | "Someone else already has that name. Merge the two people instead." Merge is only offered for pairs that share an email or a Contacts identifier, so a plain name clash leaves Merge greyed out. | `muesli-core/dictation-store.swift:43`; merge gating at `muesli-native-app/people-view.swift:409-416` and `muesli-native-app/people-view-model.swift` (`loadSamples` candidate filter) | Reword to "Someone else already has that name. Choose another name." Mention merge only when a candidate pair exists for this person. |

**Must verify (manual, before landing):** in the voice settings sheet, "Review…" sets `sheet = .review` while `.settings` is still presented (`muesli-native-app/people-view.swift:650`). `sheet(item:)` has to dismiss one sheet and present the other, and `onDismiss` reloads in between. Nothing renders or tests this switch. If it fails, the review flow (a former page action) breaks. Check it by hand once. If it is unreliable, dismiss first and present the review sheet on the next run loop turn, or put the review inline in the settings sheet.

---

## 3. VISUAL GAPS, RANKED BY VISIBILITY

People-owned gaps first. Shared items the fix pass owns are listed separately and do not count against this phase.

| Rank | Gap | Mockup | App | Where | Fix |
|---|---|---|---|---|---|
| 1 | Pane meeting titles | `#b4b4b5` | `#ffffff` | see M1 | M1 |
| 2 | Pane fact labels ("Samples", "Contact") and sample length "0:12" | Ash `#9c9c9d` (`.pane .k span:nth-child(odd)`, `.small`) | `textTertiary` `#8c8d8d` | `muesli-native-app/person-voice-detail-view.swift:177` and `:217` | These follow the fix pass only if it changes the `textTertiary` token. If it only changes the row accessory color, switch these two to the same Ash token. Note: the audit says "the app has no Ash token", but `muesli-theme.swift:216` already holds `toggleAccentHex = 0x9C9C9D`. |
| 3 | Unnamed voice pane | Not drawn in the mockup | Header "Heard 12 Dec", facts, a note, an "Open meeting" button | `muesli-native-app/person-voice-detail-view.swift:103-121` | No render exists. Add `12c-people-unnamed-voice` to the harness so the pane is reviewed once. |
| 4 | Bar label for an unnamed voice says "Name voice", but Return opens the meeting | Row shows `↵ name` (mockup), bar shows only Play sample | Bar "Name voice ↵" | `muesli-native-app/people-list-layout.swift:151`, action at `muesli-native-app/people-view.swift:330-331` | Low. Either keep "Name voice" and accept the hand-off, or say "Open to name". Copy decision for the operator. |

Shared items, noted only (the fix pass or a later shared change owns them; nothing in People blocks them):

- Selected row: mockup `#26272a` with inset highlight; app `MuesliSelectionPlate` (raised fill plus 15% Mist, computed `#313234` from code, not measured). The fix pass changes it.
- Row accessories and section headers: mockup 11.5 pt / 10.5 pt, weight 400 / 500, Ash; app 11 pt medium `#8c8d8d` via `MuesliTheme.metadata()`. The fix pass changes the color. The size and weight stay as they are.
- Unnamed row subtitle: mockup `.st` Ash; app `textSecondary` `#b4b4b5` (shared row subtitle).
- Search lens ring versus SF `magnifyingglass`, scope chip `▾` versus chevron, content background `#000` versus `#07080a`, sidebar 196 pt, logo, title bar strip.
- People does not override any of these locally. The pane, list and bar all use the shared pieces, so the fix pass reaches People without People-specific changes. The one exception is rank 2 above.

Contrast note backing the fix pass: `#8c8d8d` gives 6.02:1 on `#07080a` but only 4.49:1 on the mockup's `#26272a` and 3.86:1 on the app's computed plate `#313234`. Selected-row accessories ("1 meeting 1 sample") are therefore below 4.5:1 today. Ash `#9c9c9d` gives 7.30:1, 5.44:1 and 4.68:1. The audit's reason for keeping `#8c8d8d` ("the role map lifts for 4.5:1 contrast") has it backwards: Ash is the lighter and higher-contrast value. Ratios computed with the WCAG formula from hex values, not measured off pixels.

Matched, checked in code and in the 1x render: search bar 48 pt; list padding 4 / 6; rows 36 pt, 10 pt padding and gap, 7 pt radius; avatar 22 pt Iron `#454647`, 9 pt regular, white; title 13 pt / 500; pane 330 pt with a `#1b1c1e` hairline; pane padding 16 / 18; header avatar 36 pt with 12 pt type and a 10 pt gap; name 15 pt / 600; last heard 12 pt `#b4b4b5`; facts grid 80 pt / 10 pt / 6 pt with 12 pt type between hairlines; play button 11.5 pt with a `#2f3031` edge, `#1b1c1e` fill and 6 pt radius; bars 2 pt every 5 pt, 18 pt high, Iron; Meetings heading 13 pt / 500 white; pane rows with a 15 pt Iron swatch of 4 pt radius; bar 38 pt with Rename `⌘R`, Play sample `↵`, Ask `⌘J`, Actions `⌘K`; action panel about 328 pt wide, about 45 pt above the bottom, with coral destructive rows.

---

## 4. BEHAVIOR RISKS

| Rank | Risk | Evidence | Severity | Suggested action |
|---|---|---|---|---|
| 1 | Settings to Review sheet switch untested | `people-view.swift:650` sets a new sheet item while one is presented | Medium | Must verify (section 2) |
| 2 | Empty-state path stale | `people-view.swift:797` | Medium | M2 |
| 3 | Rename-taken advice is a dead end | `dictation-store.swift:43` | Medium | M3 |
| 4 | Speaker switches duplicated, not moved | Proposal `index.html` People section: "The speaker-name switches move to Settings." Settings already holds all three (`settings-view.swift:1197`, `:1204`, `:1211`). The patch adds a second copy in the People sheet. Both write the same config through `MuesliSettingControl`, so there is no data risk. | Low, decision | Operator decision: keep the sheet for calibration, review, undo and forget all, and drop the duplicate switches (or point to Settings), or record the deviation. |
| 5 | Undo last review is harder to find | Before: a row on the page right after a review. Now: `⌘K`, then Voice settings and calibration, then the row (`people-view.swift:669-698`) | Low | Consider a toast with Undo when a review finishes, or a panel action "Undo last review" while one exists. |
| 6 | Merge candidates run a global self-join on every selection change | `people-view-model.swift` `loadSamples` calls `duplicateMeetingPeople()` (`dictation-store.swift:2073`), which caps each CTE and the result at 100 pairs and then filters to this person. Arrowing through the list runs it once per row. Past 100 global pairs, a real candidate can drop out, leaving Merge disabled. | Low, unmeasured | Query by person ID, or load candidates when the panel opens. Not measured, so no cost is claimed. |
| 7 | Selection after a merge | `merge` reselects the target in the model, but the list selection (`list.selection`) still holds the removed source ID. The list then falls back through `effectiveSelection` and `reconciled`, and `follow()` may move the pane to whatever row the list settles on. | Low, inferred from code | Set `list.selection = "person:\(target)"` after a successful merge. |
| 8 | Rename tests assert the error type, not the case | `tests/muesli-tests/people-list-layout-tests.swift:160-163` use `DictationStoreError.self`, so a wrong case (wrong user message) would still pass | Low | Assert `.invalidPersonName`, `.personRenameTaken`, `.personNamedByContacts`. |
| 9 | Shared avatar change reaches global search | `global-search-panel.swift:513` uses `.avatar`, now 22 pt Iron (was 16 pt). This matches the search mockup. All `46*` renders are byte-identical before and after, so the fixture shows no person result and the change is unrendered. | Low | Add a person hit to a global search fixture, or accept it as unreviewed. |

Checked and sound:

- **Keyboard safety with dialogs.** `MuesliKeyMonitor` returns early when `window.attachedSheet != nil` (`muesli-list-keyboard.swift`, `handle`), so Return in the rename alert or a confirmation never reaches the list. `isActive: sheet == nil` covers the two sheets.
- **Rename rules.** `renamePerson` (`speaker-identity-store.swift`, new block after line 1134) trims, refuses empty, refuses a missing person, refuses a Contacts-sourced person inside the transaction, and refuses a case- and accent-insensitive duplicate excluding self. The UI sends Contacts-named people to an explanation alert first (`people-view.swift:364-371`). Failures surface as a toast with the store's reason.
- **Rename propagation.** `meeting_speaker_assignments` stores `person_id`, not a name (`speaker-identity-store.swift:256-268`), so speaker labels resolve to the new name. This is inferred from the schema; names baked into exported notes or other text are not covered.
- **Forget voice.** Same title and the same message text as before (`PeopleConfirmations.forgetVoiceMessage`), destructive role, stops the player, toast on success. Reachable from the panel, `⌃X`, and the row context menu.
- **Delete sample.** Same title and message. Reachable from the sample line's context menu and the panel's "Delete a sample…" submenu. The visible per-sample delete button is gone, which lowers discoverability, as section 3.4 intends.
- **Forget all voices.** Same copy and disabled rule, now in the panel and the sheet.
- **Former actions, inventory against `31e36ad`.** Play per sample: pane and Return. Delete per sample: context menu and panel. Forget this voice: panel, `⌃X`, context menu. Open meeting for an unnamed voice: Return, panel, pane button. Review older meetings, Undo last review, Calibration, Forget all voices, the three switches: all in the sheet; review and forget all are also in the panel. Back from a person page: no longer needed. Nothing is lost.

---

## 5. CLAIMS I COULD NOT CONFIRM

- **Audit section 2, measured positions** (pane bands within 1 pt, insets equal). I did not run `measure.py`, and Pillow is not installed for pixel sampling. Coarse checks on the 1x render agree: row pitch 36 pt, pane 330 pt, bar 38 pt. The sub-point figures remain the designer's.
- **Gates and build.** I did not rerun anything. Read only: `gate-final3.log` and `gate-final4.log` end in "2066 tests in 191 suites passed", `build.log` ends in `ok` and `build exit=0`. `gate-final2.log` failed with 6 issues, all in `MeetingHookRunner` timing tests. That matches the disclosed flake and does not touch People.
- **Settings sheet appearance.** No render of the voice settings sheet exists, so its look is unreviewed.
- **Unnamed voice pane and the merge flow.** Not rendered. The implementation summary notes merge is untested in a picture.
- **Rename propagation to every surface.** Inferred from the schema only (section 4).
- **Selected plate color `#313234`.** Computed from theme code, not measured.

---

## 6. NEXT STEPS

1. Apply M1 to M3 in the 048 tree, then rerender `12-people` and the people composites.
2. Check the settings-to-review sheet switch by hand in a build.
3. Have the operator decide on risk 4: duplicate switches, or point to Settings.
4. After the shared fix pass lands, recheck rank 2 (fact labels and sample length on Ash) and the selected-row contrast.
