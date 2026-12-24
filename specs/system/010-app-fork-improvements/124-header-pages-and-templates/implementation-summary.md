---
title: "Implementation Summary"
description: "Header pages and templates built on branch w124 from 1cdab970: the shared header edit session in the action bar, Templates rebuilt on the redesign boards with one Cancel and an inline leave guard, People and Dictionary editing through the same header, and the count context and Ask on the other headers, with docs and re-taken renders. Not pushed or installed."
trigger_phrases:
  - "header pages implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/124-header-pages-and-templates"
    last_updated_at: "2026-12-22T20:25:00Z"
    last_updated_by: "w124-session"
    recent_action: "Tied the remembered layout caret to its text"
    next_safe_action: "Build the merged tree, run the Templates and Meetings suites, draw four pictures"
    blockers:
      - "Manual checks need the installed app"
      - "The preview sample choice is not compiled, not run and has no picture"
      - "The sixth to tenth round fixes are not compiled and not run"
    key_files:
      - "app/native/sources/native-app/design-system/organisms/action-bar.swift"
      - "app/native/sources/native-app/design-system/molecules/line-numbered-editor.swift"
      - "app/native/sources/native-app/meeting-templates-view.swift"
      - "app/native/sources/native-app/people-view.swift"
      - "app/native/sources/native-app/dictionary-view.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "w124-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 124-header-pages-and-templates |
| **Completed** | 2026-12-21 |
| **Level** | 2 |
| **Branch** | `w124` from `1cdab970` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline

The brief sets the gate floor at 3800 tests. At the base the catalog anchor, playbook, convention and README image checkers passed, and the Templates, People and Dictionary suites passed.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Header edit session

`TranscriberEditSession` holds a draft's context, status, error count and validity. The action bar draws the page title, the context, Editing or a warning dot with Unsaved, an error jump, one Cancel with Escape and one Save with Command-S, filled only for a changed valid draft. A `context` slot shows the selected item or the count beside the title outside editing.

### Line-numbered editor

The gutter numbers use the editor's own monospaced face at the real line pitch, so they no longer drift below their lines on a long layout. A hairline rule sits beside the gutter, and a read-only form draws a starter's layout.

### Templates

The page follows the eight redesign boards and the Leave, Starter, Empty and Repair header boards. Edit mode shows one Cancel. The custom header holds Import and New, starters read as one read-only section, and an empty library shows Create your first template. The editor has a plain title with an inner focus ring, an icon chip, a staged Use for new meetings switch and one Insert placeholder menu that inserts at the caret the layout editor last held. Preview reuses the title row. Leaving a dirty draft asks in an inline banner.

### People and Dictionary

Both edit through the header session. People offers Edit email beside Rename. A malformed email adds the error jump and holds Save. Dictionary shows its insertion row only after Add word. The People tree guide already ran as one continuous line, confirmed in render `12g-people-1440`.

### Other headers

Dictionary, Models, Shortcuts and Templates read the page title with the count as context and offer Ask, which Command-J now opens on each.

### Review round 1

The bar dropped a second action that named no key, so Edit email never drew. The key is now optional, and People is the only caller with a label and no key, so no other header gains a button. The bar also takes a filled primary action. Escape closes an empty new template as Cancel does. The preview card says Sample meeting, the selected Edit or Preview segment is filled, and an empty Templates page leads with a filled New template. The empty Dictionary leads with Add word in the header, offers only Import in the group and takes the board's copy and suggestions row. A scope chip keeps its chevron 2 points clear of the label.

Two fixture faults surfaced while the pictures were re-taken and are fixed. A board picture left a Contacts identity on the calendar person, which changed every later People picture. The Dictations pictures named the app in front of the drawing Mac.

### Review round 2

The two multi-line template editors kept Escape, so Cancel's own key did nothing there. A page can now list Escape among the keys its editors give up, and Templates does. Escape and Cancel run one rule: a dirty draft is discarded, a new draft closes, and in one column closing a new draft or leaving an unchanged one returns to the list. The wide layout used to take an Escape that had nothing to do and now lets it go.

A header bar fits itself. It gives up the key hint and Ask first, then the second action, and keeps the label, the primary action and Actions. People asked for this at the minimum window, and a full render showed Meetings had it worse: its page name was gone and Actions was cut. The two per-page switches for a compact bar are removed.

An edited table cell drew the stored value until it took the keyboard, so the malformed email picture showed a valid address. It now draws the typed text. The People picture selects a person as its caption says, the Dictionary caption no longer claims a cut bar, and the action bar gallery shows every state it names. DESIGN.md states the empty Dictionary, the header Edit email, the filled primary and the tight header.

### Third review round

The header that fits itself still had nothing to give up while a draft was open, so the edited person and Unsaved were cut at the smallest window. An open draft now moves its label to a line of its own above Cancel, Save, Ask and Actions, as the narrow boards draw it. Ask only goes when the actions alone outgrow their line. Templates, Models, Shortcuts and Dictionary had no Ask row in Command-K although their headers drop Ask, and now have one.

On Templates the leave guard outlived its draft. It now closes when nothing is left to lose, Cancel answers it as Escape does, and Command-S, Command-J and Command-K work while it shows. Discard changes on the way back to the list used to keep the changed draft and now puts the saved template back.

The compact Meetings pictures of the Ask panel never opened it, because only the wide page read that request. The same page ignored the Move key it draws. Both are fixed. The Dictionary filter of one picture also narrowed the two after it, so the pictures now start from a cleared filter. The captions, the design system pages, the catalog and the playbook say what the header does.

### Fourth review round

Cancel in the Templates Actions panel still discarded a new draft while the leave guard showed. It now runs the same rule as the header's Cancel and Escape.

The compact Meetings page opened its Actions panel but kept the keys, so Return on the Move to folder page opened the meeting. The empty library had the same fault and more: it drew Command-K and Command-J and answered neither. All three layouts now ask one function first, which hands keys to an open item menu, a folder name being typed and the Actions panel. On the compact list the panel acts on the highlighted meeting instead of the first place, the arrows walk the rows and the search and Ask panel close on Escape. Icons and Columns at that width use the browser's own bar and keys. Their grid also follows the narrow width, where it used to run past the window edge. Move pressed twice keeps one folder page.

A new folder made from the panel lost its open name, because the search field took the caret back. The compact list could not show that name at all, so the page shows Columns until it is saved.

The Models Actions panel picture showed no panel, and the captions of two item menus, the narrow People page and the narrow Icons view promised something else than they show. All are corrected, and the compact Actions panel has a picture of its own.

### Fifth round, after the fourth re-review

A new folder made on the empty library now opens its name on that page, so an edit no page showed no longer holds Command-K and Command-J. Compact Icons scrolls to the highlight, compact Icons and Columns select by typed letters and their preview shows the highlighted place instead of the first meeting. The hidden people count beside the avatars stays on one line. No independent review of this round has run.

### Sample choice in the template preview

The rebuilt preview drew one fixed sample, so a template could not be judged against another kind of meeting. A compact tinted switch beside the card's Sample meeting caption picks Planning session or Customer call, for a custom template and a starter, and What is sent to the model follows the pick. The switch drops under the caption when the two do not fit side by side. The notes stay one accessibility element and the switch sits outside it, so its segments can be reached.

This part is written only: not compiled, not run, no picture.

### Sixth round, three findings on the two parts above

- Icon view now follows a highlighted folder tile or pinned row. The readers asked for the browser item, while the tiles carry the grid's String id and the pinned rows had none. One helper serves the wide and the compact page, and columns gain the pinned ids.
- The empty library marks the row and names in its path the folder it opened, the same folder New meeting and Import audio file into. With no meeting in the library the pane no longer asks to move one there.
- The no-model notice of the template preview is the hint of the combined notes element again, so VoiceOver reads it with the notes. Nothing drawn changes.

This round is written only: not compiled, not run, no picture. No independent review of it has run.

### Seventh round, placeholder undo and the starter's preview

- Insert placeholder wrote the token into the draft from outside the text view, a fault this packet brought in with the Templates rebuild, so Command-Z could not take it out. The token is typed into the layout editor again, at the remembered caret or on its own line at the end, as an undo step of its own. A view behind the editor finds its text view, so no key window is needed. The draft is written directly only when no editor is found.
- A starter's Preview compared its draft, which has no id, with the default, so the default starter showed no badge. It now uses the starter's id and draws the icon without a caret and the name without the field inset, as Details does.

The three findings of the fourth reviews that the fifth round answered were read again in the code and are in place. This round is written only: not compiled, not run, no picture. No independent review of it has run.

### Eighth round, the last caret for Insert placeholder

- A review of the seventh round found that a second placeholder could land at the offset kept from the first one. The caret was read only while the layout editor had the keyboard, so more typing followed by a click into Instructions left an old offset that could fall inside another token. A caret held before any insert was forgotten the same way and the token went to the end.
- The page now notes when the editor first holds a caret for the open draft and from then on reads the text view's own selection, which moves with every edit and stays after the keyboard leaves. A draft whose layout never had the caret still gets the token on its own line at the end. The return from Preview puts the caret back through the same text view, without waiting for the keyboard.

This round is written only: not compiled, not run, no picture. It changes nothing drawn.

### Ninth round, the error jump and a rebuilt layout editor

- A review of the eighth round found that the error jump from Preview left the caret at the last typing place, because the return to Edit restored the remembered caret after the jump had selected the token. The jump now remembers the token's range first and uses that same restore. It no longer asks for the key window either.
- The same review found that a new text view, built by a resize across the one-column width or by Back and Return, was read as if it had held the caret, so the token was glued to the last line. The page now ties the remembered selection to its text view and reads another one only when it has the keyboard. It also follows every selection change, because a range kept from the first caret would be too old once that view is gone.

This round is written only: not compiled, not run, no picture. It changes nothing drawn.

### Tenth round, a caret that outlived its text

- A review of the ninth round found that the remembered caret outlived a discarded draft. After Discard changes and Return in one column, or Cancel in Preview and back to Edit, a chosen placeholder could land inside another token of the saved layout and block Save. Discarding now forgets the caret.
- The same fault had three more places, closed with it. Remove line and Create layout from headings write the layout from outside and now forget the caret too, which closes the Remove line limitation the ninth round recorded. Save trims blank lines around the layout, and the caret now moves with the text that stays.
- The return from Preview gave the new text view the keyboard even with no caret remembered, so its own selection counted as one. It now takes the keyboard only when there is a caret to put back.

This round is written only: not compiled, not run, no picture. It changes nothing drawn.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| The edit session lives in the shared bar, not per page | One look and one key path for every editor |
| Templates Preview keeps What is sent to the model | It is an existing feature the boards did not remove on purpose |
| The no-model notice stays spoken only, not a visible line | The rebuilt boards draw no such line. Default pending operator |
| The sample choice sits in the preview card, beside its caption | It changes what that card shows, and the title row stays as in Edit |
| No Templates Loading or Saving state | Config loads and saves synchronously, so there is no phase to draw |
| The scope chip gap is fixed in the shared chip, not on People | Every chip had the same cramped chevron, so one fix keeps them alike |
| The Add word key cap stays on the empty Dictionary and is absent on Templates | Each follows its own board |
| An open draft takes a second line before Ask gives way | The People and Dictionary narrow boards draw it so every command stays |
| The compact page names a new folder in Columns | The list draws no folder, so the name could not be typed there |
| Cancel under the leave guard keeps the draft | The button names Escape, and Discard changes stands beside it for the other choice |
| Every header gives up actions by itself, not by a per-page switch | The pages that never set the switch were the ones that broke |
| Cancel on an unchanged template stays enabled in the wide layout and does nothing | The board draws it enabled. Default pending operator |
| Models and Shortcuts keep immediate writes | Staging them changes how settings persist and needs its own packet |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

Five local commits on `w124`: the design-system session, the Templates rebuild, the People and Dictionary headers, the screenshot index Head re-point, and this packet. The review round adds six more: the header action, the Templates fixes, the empty Dictionary, the fixture pins, the re-taken pictures and this record. The second round adds five: the template Escape, the header fit, the fixture pictures, the re-taken pictures and this record. The third adds six: the leave guard, the compact Meetings page, the second header line, the Dictionary fixture reset, the re-taken pictures and this record. The fourth adds five: the panel Cancel, the Meetings keys, the fixtures, the re-taken pictures and this record. The fifth adds seven: the Meetings fixes, their picture test, the people count, the picture, the source check with its record, the moved anchors and the index Head re-point. The sample choice adds two: the choice and this record. The sixth round adds five: the followed highlight, the empty library, the preview notice, the moved anchors and this record. The seventh adds three: the placeholder undo, the starter's preview and this record. The eighth adds two: the last caret and this record. The ninth adds three: the error jump, the rebuilt editor and this record. The tenth adds three: the forgotten caret, the caret over a save and this record. Not pushed or installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

The rows after the first three cover the first four rounds.

| Check | Result |
|-------|--------|
| Fifth round gates | Two runs, exit 0, 3908 tests in 334 suites passed each, lane logs `f5/gate1.log` and `f5/gate2.log`, after the anchor commit and before the index Head re-point, which changes no code |
| Fifth round build | The last build printed BUILD SUCCEEDED, but its log has no final exit line because the session was stopped, so it is not counted |
| Sample choice | Not compiled, not run, no picture. Its Swift files were parsed with `swiftc -frontend -parse`, exit 0. Catalog anchors `violations=0`, playbook scenarios `violations=0`, conventions on `app` `violations=0`. No build, test, gate or render |
| Sixth round | Not compiled, not run, no picture. The changed Swift files and tests were parsed with `swiftc -frontend -parse`, exit 0. Catalog anchors `entries=264 anchors=1138 violations=0`, playbook scenarios `violations=0`, conventions on `app` `violations=0`. README image check FAIL on `stale=1` only, the index Head left for the merged tree. No build, test, gate, render or strict packet validation |
| Seventh round | Not compiled, not run, no picture. The changed Swift file and test were parsed with `swiftc -frontend -parse`, exit 0. Catalog anchors `entries=264 anchors=1138 violations=0`, playbook scenarios `violations=0`, conventions on `app` `violations=0`. README image check still FAIL on `stale=1` only. No build, test, gate, render or strict packet validation |
| Eighth round | Not compiled, not run, no picture. The changed Swift file and test were parsed with `swiftc -frontend -parse`, exit 0. Catalog anchors `entries=264 anchors=1138 violations=0`, playbook scenarios `violations=0`, conventions on `app` `violations=0`. No build, test, gate, render or strict packet validation |
| Ninth round | Not compiled, not run, no picture. The changed Swift file and test were parsed with `swiftc -frontend -parse`, exit 0. Catalog anchors `entries=264 anchors=1138 violations=0`, playbook scenarios `violations=0`, conventions on `app` `violations=0`. No build, test, gate, render or strict packet validation |
| Tenth round | Not compiled, not run, no picture. The changed Swift file and test were parsed with `swiftc -frontend -parse`, exit 0. Catalog anchors `entries=264 anchors=1138 violations=0`, playbook scenarios `violations=0`, conventions on `app` `violations=0`. The pure offset helper of the save ran alone in a small program and gave the seven expected answers. No build, test, gate, render or strict packet validation |
| Build | `scripts/app.sh build` exit 0 on the re-taken pictures commit, README images leg PASS, staged app signature valid, lane log `build-7.log` |
| Gate 1 | exit 0, 3905 tests in 334 suites passed, 0 failures, lane log `pre10.log`, on the re-taken pictures commit |
| Gate 2 | exit 0, 3905 tests in 334 suites passed, 0 failures, equal to gate 1, lane log `pre11.log`, on the same commit |
| Renders | Round 1: 120 screens and 8 galleries. Round 2: the whole set drawn and compared, 10 screens and 1 gallery re-taken, each viewed, none moving. Round 3: the whole set drawn and compared, 6 screens and 1 gallery re-taken, each viewed, none moving. The 9 pictures left as committed differ by a chat clock time, a date or a weekday the clock sets, checked on three of them. Round 4: the whole set drawn and compared, 2 screens re-taken and 1 added, each viewed, none moving, and the same 9 pictures left as committed. Round 5: 1 screen added, `01k-meetings-compact-icons-preview` |
| `check_set.py` | `pngs=361 linked=361 blank=0`, RESULT: PASS |
| `check_readme_images.py` | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, RESULT: PASS |
| Catalog anchors | `entries=264 anchors=1138 violations=0` |
| Playbook scenarios | `scenarios=264 entries=264 violations=0` |
| Conventions | `violations=0` on the changed Swift files and on `app` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- Models Draft, Downloading, Paused, Failed, Update, Narrow and Language boards: the header context and Ask are built, the staged settings draft is not, because chips write settings at once today.
- Shortcuts Ready, Conflict, Search, NoResults and Narrow boards: the header context and Ask are built, the review step before Save is not, because recording commits on release today.
- People Failure, Narrow and Actions and Dictionary Duplicate, Bulk, Narrow and NoResults boards keep their existing layouts apart from the shared header.
- The Templates Loading board has no real loading phase to draw.
- At the 520 point window the Settings tab strip is wider than its column and pushes the Models and Shortcuts headers past the window edge. The pages themselves fit. The strip is rebuilt in the Settings page packet.
- The back row at the top of an Actions panel page does nothing on a click on the list pages, because no page passes it an action. Escape goes back. It predates this packet and touches every list page.
- Insights runs a few points past the same window. Its layout is rebuilt in the sidebar and Insights packet.
- The sixth round tests have never run, so it is not shown that they fail on the old code or pass on the new. None of its fixes is expected to change a picture, which no render has confirmed.
- The seventh round tests have never run. It is not shown that they fail on the old code or pass on the new, that the view behind the editor finds its text view, or that Command-Z works in the running app.
- The eighth round test has never run. It is not shown that it fails on the old code or passes on the new, or that SwiftUI's text view keeps its selection in the running app as AppKit's does.
- The ninth round tests have never run. It is not shown that they fail on the old code or pass on the new. That a rebuilt SwiftUI text editor starts with its selection at the end is inferred from AppKit. Back and Return in one column takes the same path as the resize and has no test of its own.
- The tenth round tests have never run. It is not shown that they fail on the old code or pass on the new. When a button replaces the layout while the editor has the keyboard, the token goes to the caret the text view shows after that, and where AppKit puts it was not checked.
- The error range of a layout is measured on the trimmed text and applied to the untrimmed one, so with blank lines above the layout Go to error, the error line and Remove line can point too early. Read in the code, predates this round and is not changed.
- No picture shows a starter's Preview, and the seventh round is expected to change none of the pictures in the set.
- Icon view counts the pinned All meetings and Unfiled rows as grid tiles when the arrows move, so Down from All meetings passes over Unfiled once the grid has two or more columns. Read in the code, predates this round and is not changed.
- The path header draws the calendar glyph before its last part, a folder name included, on the compact page and now on the empty library.
- Manual checks in the running app are the operator's.
- Pictures still to draw for the sample choice: `57c-templates-preview`, `57i-templates-preview`, `57o-templates-clean-preview` and the gallery `sample-notes-preview`, at the zoom levels the merged tree run names. Until then the manifest caption of that gallery and both screenshot index Head lines are behind, so the README image check reports the index as stale.
- The catalog and the playbook say the Preview of a template with instructions only lists the sections those instructions ask for. The page draws the sample notes card instead, and did so before this branch. Nothing here changes it.
<!-- /ANCHOR:limitations -->
