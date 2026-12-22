---
title: "Implementation Plan: Phase 68: today-card-click-actions"
description: "One button per card footer: Stop on a live card, the armed join action on an upcoming card, hover and pressed feedback from the shared quiet button style, a pure resolver for the action and the hit routing, the capture mode control left alone, then tests, renders, catalog, playbook and changelog."
trigger_phrases:
  - "today card click actions plan"
  - "today card action row button"
  - "today card hover plan"
  - "join only row plan"
  - "card hit routing plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 68: today-card-click-actions

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing |
| **Tree** | `transcriber-app/native`, edited directly in a worktree and built with `scripts/fork.sh` from the repository root, per `transcriber-app/AGENTS.md` |
| **Cache** | `$HOME/Library/Caches/transcriber-spm`, a channel per `transcriber-app/AGENTS.md`; never two builds into one scratch path |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, then `scripts/fork.sh build` |
| **Checkers** | `transcriber-app/fork/conversion/check_catalog_anchors.py`, the playbook checker and the convention source checker |
| **Testing** | Pure resolver and hit-routing tests in the already filtered `TodayOverviewTests`, plus `ScreenshotReferenceRenderTests` |
| **Out of bounds** | The running app, `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/`, `config.json`, `local-settings.json` |

### Overview

The defect is small and exact: the upcoming footer is not a button at all, and the live footer is one that draws no state. The fix adds one button shape to both footers, one resolver that names the action per card state, and one routing rule that keeps the row, the capture mode switch and the card body apart. Nothing behind the buttons changes: Stop still calls `stopMeetingRecording`, and the join row still calls `performJoinAction` and the controller entry points it already uses (`joinAndRecord` at `controller.swift:9508-9531`, `recordOnly` at `:9533-9553`, `joinOnly` at `:9642-9649`). The card body stays a selection target, because a body click that stops a meeting cannot be undone and a body click that joins can start a recording.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] The operator answers Q1 to Q5 in `spec.md`; Q1 decides the body click, and Q2 is answered ("Stop should give warning modal"), so the plan assumes select-only and a warning before Stop.
- [ ] A hover render path is agreed (Q5), either a small forced-state environment override or rest-only renders with the hover described, as 055 recorded.
- [ ] The gate baseline is taken from the tree the build starts on, with suite and test counts and the three checker counts recorded.
- [ ] `TodayOverviewTests` and `ScreenshotReferenceRenderTests` are confirmed in `scripts/fork.sh` `TEST_FILTERS` (`:312`, `:308`).

### Definition of Done
- [ ] The gate passed twice from the final tree, with the delta against the baseline recorded.
- [ ] `scripts/fork.sh build` printed its `ok` line.
- [ ] The catalog anchor checker, the playbook checker and the convention checker hold their baseline.
- [ ] Rest, hover and pressed renders exist for both rows, or rest renders plus the described hover where Q5 says the harness cannot hover.
- [ ] No real meeting was joined, stopped or read during any check, no real URL was opened, and every manual pass ran on a dev lane, never the operator's running app.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:verdict -->
## 3. VERDICT, AS FOUND IN THE CODE

Confirmed:

1. The upcoming action row is `Text` plus `TranscriberShortcutHint`, with no `Button` and no hit shape (`meetings-today-overview.swift:512-520`). A click reaches only the card's simultaneous select gesture (`:449`).
2. The live action row is a `Button` (`:531-547`) but `.buttonStyle(.plain)` (`:543`), so it draws no hover, press, focus or disabled treatment of its own; its only affordance is `.help("Stop recording")` (`:545`).
3. The card's hover fill is skipped while the card is selected (`:436`), so the one hover the card has can disappear exactly when the operator has just clicked it.
4. A grep of the file finds two `Button`s: the live Stop and an accessibility-only capture mode action (`:457`). No other visible action is clickable.
5. The capture mode switch is two real buttons inside the card's time line (`meeting-capture-mode-control.swift:203-220`; `meetings-today-overview.swift:466-484`), so a card-wide button would nest them and break them.

Inferred, and what would settle it:

6. Whether the live Stop click currently reaches the controller is not measured. The code places a `Button` there, so it should, but the operator reports "does nothing visible", which the absent state feedback explains on its own. The manual pass in Phase 1 settles it on a dev lane with a disposable live recording, without reading any meeting content.
7. Whether a click on the live Stop also selects the card through the parent's simultaneous gesture is not measured. If it does, the effect is a harmless selection change; the manual pass notes it.
<!-- /ANCHOR:verdict -->

---

<!-- ANCHOR:design -->
## 4. DESIGN DECISIONS

### 4.1 Item (a): the action row becomes a button

**New value, one per row**: `TodayCardRowAction`, beside `TodayCardCaptureMode` in `meetings-today-overview.swift` (the capture mode value is the precedent, `:390-395`).

```text
struct TodayCardRowAction: Equatable {
    let action: TodayCardAction     // .stop, .join(MeetingJoinDefaultAction), .addToMeetings, .none
    let label: String               // "Stop", "Join Only", "Join & Transcribe", "Transcribe Only", "Add to meetings"
    let shortcut: TranscriberShortcut    // .command + ".", or .returnKey
    let spokenShortcut: String      // "Command-period", "Return"
}
```

- The band takes `rowAction: (TodayCard) -> TodayCardRowAction?` in place of `primaryLabel`, so the label and the action cannot disagree. The current call site is `meetings-view.swift:999-1001`; the footer use is `meetings-today-overview.swift:512-520`.
- The live row builds `.stop` with the word "Stop" and `MeetingsBottomEdge.stopShortcut` (`meetings-list-layout.swift:220`). The upcoming row builds the action from `TodayEventPrimary.resolve` (`meetings-today-overview.swift:213-225`), whose label is already what the card draws.
- One private `rowButton` helper draws `Text` and `TranscriberShortcutHint` inside a `Button`, with `.padding(.horizontal, rem(4)).padding(.vertical, rem(1))`, `.buttonStyle(.Skilled Transcriber(.quiet, shape: .rounded(rem(5))))`, and `.help(...)`. The key cap sits inside the button, so clicking the cap runs the action, which is true for Stop today (`:539`) and would become true for the join row.
- The quiet style supplies all four states from the system, not from the row: hover is a 6 percent white overlay, press 11 percent, the disabled label dims to 45 percent, and keyboard focus draws a 2 point Mist ring (`control-styles.swift:438-441`, `:346-348`, `:325-329`). It also compresses the drawn control by 2 percent on press and keeps the full shape clickable (`:188-197`, `:338-341`).
- No coral on either row. The live badge keeps coral (`meetings-today-overview.swift:529`), and `mapping.md:514-516` reserves coral for live state and destructive actions; the Stop word is an ordinary action label. This keeps `mapping.md` unchanged.
- The `ViewThatFits` sequence on the live card (`:507-511`) stays: full tag and word, then short tag and word, then short tag and cap. In the third variant the button holds only the cap and keeps its hover plate, so the narrow card still shows a target.

### 4.2 Item (b): the body stays select-only, and Stop asks first

Q1 is still a recommendation; Q2 is answered.

- A single click on the card body selects. It does not stop and does not join.
- The row's action runs from the row. A double click on the body and Return on the selected card keep the card's activation, which is the same join or add on an upcoming card and "Open notes" on a live card, exactly as today (`meetings-today-overview.swift:448-449`; `meetings-view.swift:1085-1105`, `:1391-1394`).
- Stop asks first. The operator's decision of 2026-12-14 is "Stop should give warning modal". The row and the Command-period menu item both call one request; a small sheet names the meeting and says the recording will be finalized; Confirm runs `stopMeetingRecording` once and Cancel or Escape changes nothing. A join is not guarded, because leaving a join costs nothing.
- Reason a card-wide click is rejected, not merely deferred: it would swallow the capture mode switch (4.3), and it would make an accidental join or stop possible on every click, including a click intended to read the card.

### 4.3 Item (c): the capture mode control keeps its own hit area

- No card-wide button, no `onTapGesture` around the time line, and no change to `MeetingCaptureModeSwitch` (`meeting-capture-mode-control.swift:158-226`).
- The row is a sibling in the footer (`meetings-today-overview.swift:426-428`), the control stays at the end of the time line (`:466-484`), so the two targets never overlap in the layout.
- The row button's clickable shape is exactly its padded frame. The card's border overlay already refuses hit testing (`:441-445`), so no decorative layer intercepts either target.
- The routing rule is pure and tested: `.actionRow` resolves to the row action, `.captureMode` resolves to the mode switch, `.body` resolves to selection. A future change that wraps the card would fail that test, not the operator's click.

### 4.4 Item (d): accessibility and keyboard parity

- The card is one combined element today (`meetings-today-overview.swift:451-461`), so a nested row button is not a separate VoiceOver stop. Keep that model and add one named action that mirrors the row, beside the existing capture mode action (`:455-461`). Name the action with the action and its spoken shortcut, for example "Stop recording, Command-period" or "Join Only, Return". Mark the visible row `.accessibilityHidden(true)` so it is not read twice, and leave the card's label as title, time and status (`:495-499`) so the action is not repeated in it.
- The spoken shortcut is words, not glyphs: `TranscriberShortcut.label` is the glyph string (`list-components.swift:45-63`), which VoiceOver reads poorly, so the row carries `spokenShortcut` for its own label and the card's named action. The key cap keeps its glyph and its own label (`:145-152`).
- Keyboard: the row is a real button, so Full Keyboard Access reaches it and Space or Return activates it, with the focus ring the shared style draws. Return on the card keeps its per-state primary (live: open notes, upcoming: the armed join, recorded: open meeting) and does not become destructive. Command-period stays menu-owned: it is absent from `listShortcuts` (`meetings-list-layout.swift:229-232`) and the action panel marks it menu-owned (`meetings-view.swift:1158-1160`). No key is added.
- The row's `.help` names the action and the spoken shortcut, so the tooltip and VoiceOver agree.

### 4.5 Item (e): tests, renders and records

- Extend `TodayOverviewTests` (`meetings-list-layout-tests.swift:236-386`) rather than add a suite, so no `TEST_FILTERS` entry is needed. A new suite would need its own name in the array that starts at `scripts/fork.sh:133`.
- Resolver cases: live, upcoming with a link while idle, upcoming with a link while busy (`Join Only`), upcoming without a link (`Add to meetings`), a transcribe-only default while busy (`Add to meetings`), recorded (`.none`), and the label and spoken shortcut for each.
- Routing cases: row plus a real action runs it, row plus `.none` selects, capture mode switches, body selects. One test asserts that no path returns `.run(.stop)` from the body or from the capture mode.
- Renders: a rest page and a hover/pressed page for a live card and an upcoming card. The harness cannot hover (055's recorded limit), so the preferred proof is a small, test-only forced-state environment value read by `TranscriberButtonChrome`, defaulting to nil and set only by the render page. If Q5 declines that shared hook, draw the rest states and describe the hover in the packet, as 055 did.
- Records: the two catalog entries, the canonical catalog line if it changes, the playbook scenario, the pending changelog, and the `history-and-open-items.md` line after the build.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:architecture -->
## 5. ARCHITECTURE

```text
TodayOverviewBand
  overview, selection, rowAction: (TodayCard) -> TodayCardRowAction?
        |
        v
  TodayCardView
    timeLine: time, MeetingCaptureModeSwitch (its own buttons, untouched)
    footer:
      live     -> TodayCardRowAction(.stop, "Stop", Command-period)
      upcoming -> TodayCardRowAction(join or add, label, Return)
      recorded -> badge only
        |
        | Button(action: onRunRowAction)
        v
  meetings-view.runTodayAction(id)
        |
        +-- .stop          -> controller.stopMeetingRecording()
        +-- .join(action)  -> performJoinAction(action, event, meetingURL)
        +-- .addToMeetings -> controller.createMeetingFromCalendarEvent(...)
```

| Concern | Home | Why there |
|---------|------|-----------|
| Which action a card offers | `today-card-action.swift` | Pure, no view, no controller, one table of card states |
| Which target a click hits | `today-card-action.swift` | Pure, testable with three enum values |
| What the row draws and how it feels | `meetings-today-overview.swift` | The card owns its layout and the shared button style owns the states |
| What the action does | `meetings-view.swift` | It already owns `runPrimary`, `performJoinAction` and the controller calls |
| When a join or a stop enters the engine | `controller.swift` | Unchanged entry points; this packet only calls them |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 6. IMPLEMENTATION PHASES

### Phase 1: Baseline and one manual click (visual owner, Opus medium)
Capture the band as it is on a dev lane: a live card and an upcoming card at rest, and a screenshot after a click on each row. Record that the harness cannot hover. One manual click on a disposable live recording settles verdict item 6. Records: the baseline gate counts, the before images, the click note.

### Phase 2: The row and its states (visual owner, Opus medium)
Add `TodayCardRowAction` and the `rowButton` helper, apply `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))`, move the key cap inside the button on the upcoming row, keep the three live variants, set the disabled state and the help text. Render rest, hover and pressed for both rows, and draw the Stop warning sheet from the shared confirmation style. No controller call yet beyond the Stop the live row already makes. Records: `ScreenshotReferenceRenderTests` pages, rest/hover/pressed images, the warning sheet render.

### Phase 3: Action resolution and routing (logic owner, DeepSeek)
Add `TodayCardActionLogic.resolve` and `TodayCardHitRouting.resolve`; replace `primaryLabel` with `rowAction`; add `runTodayAction` in `meetings-view.swift` and pass it from `todayBand`; keep `onActivate` for double click and Return. The Stop path becomes a request that a warning presenter answers (confirm or cancel) before it calls the controller. Records: the resolver, routing and presenter tests.

### Phase 4: Accessibility and keyboard parity (logic owner, DeepSeek)
Add the card's named action, hide the visible row from VoiceOver, carry the spoken shortcut into the action's name, confirm the focus ring and Space/Return on the row, and assert `listShortcuts` still excludes the Stop key. Records: the manual VoiceOver pass and the routing test that pins one action per card.

### Phase 5: Records (logic owner, DeepSeek, with the visual images from Phase 2)
The two catalog entries, the canonical catalog line if needed, the playbook scenario and index row, the pending changelog, and `history-and-open-items.md` after the build. Records: the three checker outputs.

### Phase 6: Gate and handoff (logic owner, DeepSeek)
Gate twice, build, checkers, the final render, the manual click and VoiceOver pass, then the packet's acceptance criteria. Records: `gate1.log`, `gate2.log`, `build.log`, the checker outputs, the final images.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 7. TESTING STRATEGY

### Suites and filters

| Suite | State | Filter entry |
|-------|-------|--------------|
| `TodayOverviewTests` | Exists, extended | Present (`scripts/fork.sh:312`) |
| `ScreenshotReferenceRenderTests` | Exists, extended | Present (`:308`) |
| `UIPolishConventionTests` | Exists, unchanged | Present; the new row uses `.Skilled Transcriber(...)`, so `mainWindowButtonsUseTranscriberStyles` stays green (`ui-polish-convention-tests.swift:84-88`) |

### What is a test

| Test | Proves |
|------|--------|
| `resolve` per card state | The action and label match the screen: Stop, Join Only while busy, the armed default while idle, Add to meetings without a link or with a transcribe-only default, none for recorded |
| `resolve` with no meeting URL | A card without a link never offers a join |
| `resolve` while starting | `isRecordingBusy` includes `isMeetingStarting` (`meetings-view.swift:1108-1110`), so a card cannot offer a recording join in that window |
| `route` per target | The row runs, the control switches, the body selects, and nothing else |
| `spokenShortcut` | The words are "Command-period" and "Return", not glyphs |
| `listShortcuts` | `stopShortcut` is still absent, so the menu keeps the key |

### What is not a test

Hover and pressed are not unit-testable states; the render page and the manual click are their proof, and the forced state is named in the render title. A real join does not belong in a test or a routine check: the manual pass uses a disposable event and never a real call, and the operator's own meeting is never joined to prove a button.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## 8. DOCS AND RECORDS

### App
- `transcriber-app/feature-catalog/meetings-library/today-overview.md`: the footer paragraph (line 28) and the click paragraph (line 34), plus the source table rows for `meetings-today-overview.swift` and the new `today-card-action.swift`.
- `transcriber-app/feature-catalog/meetings-library/meetings-list-keyboard.md`: one sentence on the row's click and the Return split on a live card, in the selection paragraph (line 25) or the action bar paragraph (line 31).
- `transcriber-app/feature-catalog/feature-catalog.md`: the "Today overview" row only if its one line description changes; the anchor checker must hold.
- `transcriber-app/manual-testing-playbook/meetings-library/today-overview.md`: extend MUE-268 with a click on each row, a second pass while a recording is live for "Join Only", and the hover observation. Update the index row at `transcriber-app/manual-testing-playbook/manual-testing-playbook.md:4819` only if the title changes.
- `app/changelog/v0.1.1.0.md`: the pending entry, the pending 0.1.x release.
- `mapping.md`: no change expected, because the row reuses the quiet style and adds no color role. If a new role appears, it changes in the same commit, as the theme test requires. The file is `transcriber-app/design-system/styles/mapping.md`; `DESIGN.md` above it is `transcriber-app/design-system/styles/raycast/DESIGN.md`.

### Skill
- `references/history-and-open-items.md`: a dated line after the build, per the change protocol.
- No CLI or system map change: no command, setting or stored field moves.

### Evidence
- Before and after images for both rows, rest and hover and pressed where Q5 allows.
- `gate1.log`, `gate2.log`, `build.log`, the three checker outputs, and a manual note naming what was clicked without naming a person or a meeting.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:logic-visual -->
## 9. LOGIC VERSUS VISUAL

| Item | Kind | Owner | Why |
|------|------|-------|-----|
| (a) The row as a button, its padding and key cap | Visual | Opus medium | Layout, type, hover, pressed, focus and disabled states |
| (a) `TodayCardAction`, `TodayCardRowAction`, their labels and spoken shortcuts | Visual | Opus medium | The presentation values the row can draw |
| (a) `TodayCardActionLogic.resolve` and the action table | Logic | DeepSeek | One pure table of card states, no view |
| (b) Body select-only and the Stop warning | Logic | DeepSeek | Routing, the confirmation state and the safety rule |
| (c) Capture control separation | Logic | DeepSeek | The hit-routing enum and its test; the control itself is untouched |
| (d) VoiceOver named action and spoken shortcut | Logic | DeepSeek | Accessibility wiring, one place |
| (d) Focus ring and row activation | Visual | Opus medium | It is the shared style's visible result |
| (e) Resolver and routing tests | Logic | DeepSeek | Pure values |
| (e) Rest, hover and pressed renders | Visual | Opus medium | The images are the proof |
| (e) Catalog, playbook, changelog | Logic | DeepSeek | Prose and records |

The split is one line: Opus medium owns the row's drawing and the images, DeepSeek owns every decision, action call, accessibility label and test.
<!-- /ANCHOR:logic-visual -->

---

<!-- ANCHOR:dependencies -->
## 10. DEPENDENCIES

- Packet 062, for read-only sequencing: it owns the capture mode control on the card, and this packet must not edit it.
- The operator's answers to Q1 to Q5, with Q1 and Q2 frozen before Phase 3.
- No worker agents beyond the visual and logic split in section 9.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 11. ROLLBACK PLAN

- Code: revert the commits. No setting, no stored field, no migration and no data changes, so a revert restores today's cards exactly.
- If the row ships and the operator dislikes the body rule, the body rule is one line in `TodayCardHitRouting.resolve`; the row itself is unaffected.
- The render override, if it lands, defaults to nil, so no runtime appearance depends on it and its removal is one environment read.
- No real meeting was joined or stopped; every check used a disposable dev-lane fixture, so there is nothing to undo outside the tree.
<!-- /ANCHOR:rollback -->
