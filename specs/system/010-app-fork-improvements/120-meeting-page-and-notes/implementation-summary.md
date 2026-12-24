---
title: "Implementation Summary"
description: "The first landing keeps the meeting page actions in the header, makes the path and the history navigate and lets a transcript speaker open a people picker. The notes editor is open."
trigger_phrases:
  - "meeting page and notes implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/120-meeting-page-and-notes"
    last_updated_at: "2026-12-22T00:00:00Z"
    last_updated_by: "w120"
    recent_action: "Added the path clicks and the place rows to the first landing"
    next_safe_action: "Finish the rebuild of the notes editor and land it on this part"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-120-meeting-page-and-notes"
      parent_session_id: null
    completion_pct: 40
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
<!-- FILL: Fill the folder name, the completion date and the level. Use the real date. GOOD: `004-rotate-logs-keep`. Completed 2026-10-24. Level 1. WEAK: Folder: TBD. -->

| Field | Value |
|-------|-------|
| **Spec Folder** | 120-meeting-page-and-notes |
| **Completed** | First landing 2026-12-22, the notes editor is open |
| **Level** | 2 |
| **Status** | In progress |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Today band

The Meetings page shows your day at the top again. Today's recorded, processing, live and upcoming meetings stand as cards above the list, with the finished group and a line for the present time. On a low page, as at 150 percent zoom, the band takes one row of cards, and the caret in its header folds it to the Up next line. Without calendar access it says so, with the button that mends it.

The meeting page keeps Copy notes, Ask and Actions in its header at the top, once each, and the row beside the tabs keeps only the actions of its tab. Every part of the path opens its place in one click on the list, in a folder, on a narrow window and on an opened meeting, every row that opens a place has one height, back and forward walk the pages you visited, and a click on a transcript speaker opens a people picker.

### First landing

Four reviews found ways to lose text in the new notes editor. It is being rebuilt, so this landing leaves it out and notes behave as in the installed version. The floating toolbar, the dividers, the empty notes row and the undo work are open.

The present editor has one fault of its own that this landing does not touch. Text typed into completely empty notes reaches no block and is not saved. The rebuilt editor fixes it. Until then the empty notes row with its Add notes button stays out, because it would lead straight into that fault.

### Recording start

A recording starts with the microphone. System audio gets a head start of one second and joins when it is ready. The log of 2026-12-22 showed the macOS question for system audio open for 30.4 seconds, and the old start gave up after 20 without ever starting the microphone.

The page says Starting until sound is recorded. A failed start leaves a notice with its cause, Try again and Record with the microphone only. The deleted draft of a failed start no longer keeps the status recording.

A review of that repair found four gaps, now closed. A system audio start that Core Audio ends after 30 seconds is tried again after the answer. A refused tap, which gives silence and no error, is found by the answer macOS stored. A failed start that kept nothing closes the open page of another meeting. The compact list says Starting.

A second review found four more, now closed. The System Audio row said Granted before anybody answered, so the first meeting brought up the question. It now reads the stored answer. The note offers Open permissions, names the permission only when macOS did not allow it, and does not claim a recording microphone while paused. The actions of a starting meeting no longer speak of another recording.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `app/native/sources/native-app/meeting-detail-view.swift` | Modified | Header page actions, crumbs and history, speaker picker wiring with Undo |
| `app/native/sources/native-app/transcript-speaker-picker.swift` | Created | Picker sections, line split and relabel logic |
| `app/native/sources/native-app/design-system/molecules/transcript-turn.swift` | Modified | Speaker trigger slot |
| `app/native/sources/native-app/design-system/molecules/pane-header.swift` | Modified | Crumbs that open their page |
| `app/native/sources/native-app/design-system/molecules/notice.swift` | Modified | One spinner in the processing row |
| `app/native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` | Modified | Path bar parts as links, carets that keep their room, the folded list and page history |
| `app/native/sources/native-app/design-system/organisms/sidebar-view.swift` | Modified | Row count on one line |
| `app/native/sources/native-app/app-state.swift`, `controller.swift`, `dashboard-root-view.swift`, `meetings-view.swift`, `insights-view.swift`, `meeting-speaker-assignment-view.swift` | Modified | Page history, history shortcuts, Insights crumbs, people list for the picker |
| `app/native/sources/native-app/meeting-page-models.swift` | Modified | One list of the actions each tab shows |
| `app/native/sources/native-app/meetings-today-overview.swift`, `today-finished-group.swift`, `meetings-list-layout.swift`, `calendar-monitor.swift`, `models.swift` and the settings files | Modified | Today band, its layout, calendar access and the two stored choices |
| `app/native/tests/transcriber-tests/*` | Modified | Visits, tab action, picker and header tests, render state text |
| `app/design-system/`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md` | Modified | Docs kept true |
| `app/native/tests/transcriber-tests/place-row-height-tests.swift` | Created | Reads every place row off the dashboard at 100 and 150 percent |
| `app/native/sources/native-app/meeting-recording-writer.swift`, `meeting-session.swift`, `controller.swift` | Modified | A kept recording survives a crash and the next launch attaches it or asks |
| `app/native/sources/native-app/meeting-mic-health-tracker.swift`, `meeting-session.swift` | Modified | An in-person microphone that stops is noticed and replaced |
| `app/native/tests/transcriber-tests/meeting-crash-recovery-tests.swift`, `meeting-microphone-arrival-tests.swift` | Created | Tests of both |
| `app/assets/screenshots/` | Modified | Re-rendered pictures and their manifest rows, one of them new |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The operator then asked that no folder row stand lower than the others. All meetings passed no newest meeting to the shared row, so it drew 26 points high beside rows of 38. The line is now required, the empty library uses the same row in place of its own 36 point one, and a folder being renamed keeps the row height. The list view stays a one line table whose Latest column is the description, and the sidebar rows stay one line. A review then found that the 28 point name field of a table cell pushed the description out under the row during a rename, so the place row gives its field 22 points.

The operator then reported that a click on the path of the Meetings list still opened a menu, and that pointing at it pushed the rest to the right. The path bar took its click target as an option and only the opened meeting passed one, so the list kept the menu. The target is now required, so no page can leave it out. New tests send real mouse events to the whole dashboard and read the location afterwards. All ten failed on the code before the change.

A review of that change found that a meeting opened from People went back to People, that a person filter stayed on, and that a narrow window showed the same list at Meetings and at All meetings. A path click now ends all of these, a pick from the path menu does the same, and the narrow library root lists its places. Five more tests start from each of those states, and taking the resets out makes all five fail. The pictures also showed the narrow icon view running wider than the page, which pushed the path aside, so its grid now counts the columns that fit.

A second review found that a click could still look dead. The list scrolled only when the selected row changed, so after scrolling down with the first row selected a click on All meetings moved nothing, and a parent folder could open part way down. Each click now draws the list afresh from the top. New tests scroll, click and read the offset, and five of their seven cases failed before the change.

A review of the repair branch found that the picker lost everyone after the first hundred people, that a refused save still read as saved, that the mouse and the swipe walked an older history than the arrows, that Back could open a deleted meeting or not leave the first one, and that Command-N and the history keys worked through an open search. Each is repaired where it starts: the store read, one writer for a pick, one step function for the history and one flag for a covered page. New live lines still cannot be named, and the changelog and catalog now say so.

The work was built on the lane `w120` and reviewed four times there. The history of those rounds, with the notes editor, stays on the lane up to `c1e8df39`.

For the first landing the net change of the lane was taken without every file of the notes editor, on top of the sidebar and Insights packet. The empty notes row and its save rule were taken out of the meeting page by hand, its tests of the page actions were kept, and the pictures were drawn again on the result. The commits of the lane were gathered into four, because most of them mix both parts.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| The transcript turn takes a speaker trigger closure | A molecule may not depend on an organism, so the app builds the action panel picker and hands it in |
| You and Others take per-line picks only | Each covers a channel or a group of voices, so naming every line after one person would be wrong |
| The notes editor lands later | Its reviews found ways to lose text, and the page actions, the path and the picker do not need it |
| The microphone never waits longer than one second for system audio | One late source must not cost the meeting, and the echo canceller places both sources on host time by itself |
| The stored answer for system audio is read through the private `TCCAccessPreflight` | A refused tap starts without an error, and silence alone is also what a quiet call gives. Default pending operator. Without the call the app falls back on 10 seconds of silence |
| Zeros from a tap without a known permission stay out of the recording | The tap joins at its first sound on the clock of the microphone, or is opened anew, so no track shifts |
| An open macOS question is found by its window | System audio has no permission status to read, and the call that asks returns only after the answer |
| One app-wide page history instead of folder-only history | The chevrons promised back and forward everywhere, and Insights and meetings sit outside the folder browser |
| The Today band stands above the list again | The operator decided against the default of packet 112 on 2026-12-22 |
| The separator after a part with folders is its caret | It shows the menu without a second glyph, and its 24 point square is the same at rest and under the pointer, so nothing moves |
| The date range and the source stay after a path click | They are settings of the page with their own controls in view. Default pending operator |
| A click on the path ends the search and the person filter | Both narrow one list, and the library root cannot show either |
| A meeting opened from an activity feed goes to the library from its path | Its path names the Meetings library. Escape still returns to the feed |
| A recording found under Never is asked about, not deleted | It began under a setting that may keep it, and a settings file that a power loss damaged reads as Never. Default pending operator |
| The interrupted part of a resumed meeting is joined behind the earlier recording | A meeting holds one recording, and swapping it would hide one of the two parts |
| A recovered recording stays WAV | It is attached at once and no conversion can fail at launch |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Focused suites of the start, capture, permissions, setup, Meetings area and conventions | 258 tests in 23 suites pass |
| The new tests on the code before | Not run. They call functions the old code does not have, and by reading it the old row counted any tap as a grant |
| Pictures `07f`, `07j` and `07l` at 100 and 150 percent | Viewed |
| Focused suites of the start, capture, Meetings list, navigation, activity, conventions and design system | 316 tests in 25 suites pass |
| The start suites with the four repairs taken out | 26 issues in 8 of 28 tests, the eight new ones |
| `TCCAccessPreflight` in a shell script | Found, and it told an allowed, a refused and an unanswered permission apart |
| Pictures `07j` and `07k` at 100 and 150 percent, and the failure over All activity | Viewed |
| Focused suites of the start, the capture and the live captions | 78 tests in 8 suites pass |
| Wider run around meetings, store, capture and design system | 834 tests, 18 issues. 11 are pointer tests of the floating pill that fail the same way before the change and are not in the gate. 7 are timing tests of the live captions that pass when run again |
| `MeetingStartSourceTests` on the code before | 5 issues in 4 of 5 tests |
| Full gate | Not run in the lane, it runs once on the merged tree |

Checks of the second review repairs, on the same lane at a9a1dfe8:
| Catalog anchors, playbook, conventions, licences, screenshot set, README pictures | Pass |

Checks of the four review repairs, on the same lane at 5447e022:
| Today band, gate | 3957 tests in 337 suites passed, exit 0, on 2026-12-22 before the last small edits (`g1.log` in the band lane's work folder). Full gate not run in the lane on the final commit, it runs once on the merged tree |
| Today band, focused suites | 172 tests in 10 suites passed at a756756b, and the zoom test passed on its own |
| Today band, mutation | With the band taken out 68 issues, with access, later events and the scrolling row taken out 15 issues |
| Today band after its review | 128 tests in 8 suites passed at 0cc609ef, and the two zoom tests on their own. With the old clicks, narrow keys and folder rule put back they fail with 10 issues |
| Today band after its review, pictures | 75 drawn, exit 0. Those with a visible change taken over and `check_set.py` reads PASS |
| Today band after its second review | 159 tests in 10 suites passed on the final code, and four tests on the Icons view and the band in the zoom run. The three commits were built together, not one by one |
| Today band, Command-T and left-over recordings | 271 tests in 16 suites passed on the code of 976eb53a, exit 0 (`k10.log` in the band lane's work folder), and the zoom tests of the band in their own run. No test presses Command-T on an event with a call, because that opens the call |
| Sheet guard of the meeting commands | The test failed alone as well: the guard that keeps test windows off the screen also held back the order that takes a sheet down. With the guard repaired 482 tests in 29 suites passed at 614ace05. The app was right all along |
| Today band, pictures | 246 screens drawn, exit 0, 20 new and the ones that show the page taken again. `check_set.py` reads pngs=370 linked=370, PASS |
| Place row tests at e696c8cc | 2 tests pass, and the same file fails on fb94b244 with rows of 26, 36 and 38 points |
| App gate once at e696c8cc | 3933 tests in 334 suites, 0 failures |
| Zoom suite at e696c8cc | 6 of 11 tests fail with 13 issues, the same 6 and 13 as on fb94b244, none of them a place row test |
| Fixture render for the place rows | Full set drawn, the pictures with the column re-taken and viewed, one added at 150 percent |
| Rename field test at b372598a | Fails with the 28 point field at 100 and 150 percent, passes with 22 points, and the picture was viewed at both zooms |
| Crash and microphone tests | 298 tests in 20 suites pass at a0858245, among them 11 crash cases, one with the file a running recording had half written, and 4 microphone cases. No full gate, no picture and no real device. A forced kill of the app was not tried |
| App gate once at a5a7145e | 3933 tests in 334 suites, 0 failures |
| Zoom suite at a5a7145e | 6 of 11 tests fail with 13 issues, the same counts as on fb94b244 |
| App gate after the path work | 3951 tests in 336 suites passed twice, gate exit=0 both times, at head ef0352ab (`gate4.log` and `gate5.log` in the `w120p` work folder). One run before that failed on a busy Mac because a new test read the page too early, and the test now waits for the page |
| Fixture render after the path work | 351 pictures, exit 0, 83 with a changed path row, every changed row viewed. 22 were drawn again after the lane moved on and 2 of them changed, both viewed |
| App gate after the path review | Focused suites passed: 295 tests in 18 suites, all but the path suite, at 4943a0ef (`f8.log`), and the 16 path tests at 2d1beb07 after a test fix (`f9.log`), both in the `w120p` work folder. Full gate not run in the lane, it runs once on the merged tree. Rows still marked a80b0f39 rest on the gate before this change |
| Fixture render after the path review | 16, 3, 9 and 4 pictures at the review fixes, exit 0. Three narrow Meetings screens stored, two of them new, all viewed. The path bar picture did not change |
| App gate after the second path review | Focused suites passed: 313 tests in 19 suites, the 18 path tests among them, at f2943659 (`s3.log` in the `w120p` work folder). Full gate not run in the lane, it runs once on the merged tree |
| Fixture render after the second path review | The path bar and five Meetings screens drawn again, exit 0, all viewed and byte-identical to the stored pictures |
| Focused suites at 96838c8d, with the path clicks and the place rows | 528 tests in 72 suites passed, the path suite among them, and both place row tests of the zoom suite passed. A first run stopped in the build on a damaged module cache and ran no test. No full gate and no app build at this head |
| Focused suites at 9228a3c8 | 278 tests of the notes, page action, history, speaker picker, sidebar, Insights and convention suites pass |
| Notes engine against `7cd0328d` | No difference in any source file named `notes-*` |
| Typing in empty notes | A throwaway test shows the text on the page and an empty saved document, so the fault of the present editor is real |
| App gate | 4127 tests in 345 suites passed at 64f92778, exit 0 |
| Release build | `scripts/app.sh build` exit 0 at 64f92778, signature and bundle checks ok |
| Fixture render at 9228a3c8 | 380 pictures, 1 new, changed ones replaced and viewed |
| Focused suites after the branch review | 1115 tests in 131 suites ran on the source of 5bdb9b7d. All but two passed, and those two, an older path test and a backfill test, passed when run again by themselves. Full gate not run on this side branch, it runs once on the merged tree. No picture changed, because the fixture always has an earlier page |
| `check_set.py` | pngs=380 linked=380 missing_links=0 unlinked=0, RESULT: PASS at 9228a3c8. It fails since the path clicks and the place rows, which list five new screens, until the full set is drawn |
| Catalog anchors, playbook scenarios, README images, conventions, licences | 0 violations |

Checks of the recording start, on the lane `recstart` at c92d2609:
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

0. **The page of a left-over recording still steers the meeting that records.** Its Pause and Stop act on the other meeting. It needs a failed status write to happen and is older than the band.

1. **The Today band was not tried in the running app.** Real calendar prompts, VoiceOver and System Settings links stay with the operator after the install.
2. **The floating transcript panel has no speaker picker.** Speaker picks work in the transcript tab and the live transcript pane. Open the meeting page to name a speaker from the floating panel.
3. **Text typed into empty notes is not saved.** The fault is in the present notes editor and older than this packet. The rebuilt editor fixes it.
4. **Long task text runs under its owner chip in a narrow column.** It did so before this packet and the row layout stays as it was.
5. **The pictures do not show the path clicks and the place rows yet.** The full set is drawn once, after the last repair is in.
6. **The processing card can read 00:00 of audio early on.** The duration label is outside this packet and stays as it was.
7. **The recording start was not tried on a real device.** Open: a first start under a new identity with the system audio question answered late and refused. Whether macOS reports a refusal as an error or as silence is unknown, and with silence the note would not show.
8. **A microphone that is late still fails the start.** Default pending operator: only system audio may join later.
9. **Return on a focused path part was not driven end to end.** The test host has keyboard navigation off, so a button there cannot take focus. The key rule, the VoiceOver press and the focus picture are checked.
10. **The arrow keys on the narrow list were not run yet.** They walk its places and its meetings, the list follows the marked row and Return opens it. The code and its tests of 22 December wait for the one test run of the release.
11. **New live lines cannot be named.** They carry You or Others, which stand for several voices, and the live text is still being written. Naming them needs its own design.
12. **Settings steps its sections first on the mouse and the swipe.** Command-[ and Command-] leave Settings at once, as before. Default pending operator.
13. **A crash can still take audio that is not on disk yet.** That is the last seconds before a power loss, and in a Live meeting the microphone audio that waits for a call side which delivers nothing.
<!-- /ANCHOR:limitations -->

---
