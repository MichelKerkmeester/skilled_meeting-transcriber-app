---
title: "Feature Specification: Phase 68: today-card-click-actions"
description: "The Today band's action rows read as labels: the upcoming card's 'Join Only' and key cap are plain text with no button, and the live card's Stop is a plain-styled button with no hover or pressed feedback. Make each row a real button that runs its action, keep the card body as selection, keep the capture mode control's hit area separate, and prove the action chosen for every card state. Landed as fa1ae82d, with the build, the screenshot render and both gate runs at the landed commit run by the orchestrator, and the hidden install and manual checks deferred to the operator."
trigger_phrases:
  - "today card click actions"
  - "today card action row"
  - "stop shortcut on today card"
  - "join only shortcut"
  - "today card hover state"
  - "clicking today card does nothing"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 68: today-card-click-actions

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator's reported UI defect |
| **Status** | Done, landed as fa1ae82d, hidden install and manual checks deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main, landed as fa1ae82d |
| **Parent Spec** | ../spec.md |
| **Phase** | 68 of 68 |
| **Predecessor** | 067-call-end-detection |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q5, and the build plan names every file, line, test suite, render and record it will touch. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the action row at the foot of a Today card, its hover and pressed feedback, the action each card state resolves to, the card's click routing beside the capture mode control, the VoiceOver and keyboard parity of that action, and the tests, renders, catalog, playbook and changelog the change needs.

It does **not** change the capture mode control itself, the card grouping, the sort, the day line, the detail pane, the meeting rows, the action panel, the meeting notification panel, or the controller entry points a join or a stop already uses. It adds no setting and no stored field. The card's single-click selection model changes only if Q1 is answered yes, which the plan does not assume.

**Dependencies**:
- Packet `062-capture-mode-switch`, because the capture mode control on a card is the neighbouring hit target this packet must not swallow (`meeting-capture-mode-control.swift:158-226`).
- Packet `055-raycast-dictionary-list`, for the limit its own scope records: the screenshot harness cannot hover a view.
- `TranscriberButtonStyle` for hover and pressed feedback, `MeetingJoinDefaultAction` and `TodayEventPrimary` for which join action is armed, and `MeetingsBottomEdge.stopShortcut` for the Stop key.
- `scripts/fork.sh` `TEST_FILTERS`, which already lists `TodayOverviewTests` (`scripts/fork.sh:312`) and `ScreenshotReferenceRenderTests` (`:308`).
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Overview
Both Today band action rows become real buttons with hover and pressed states; Stop asks for confirmation and Join runs the armed action.

### Problem Statement

On the Today band, the live card's footer reads "Recording" then "Stop" with a Command-period key cap, and an upcoming card's footer reads "Join Only" with a Return key cap, because a recording was already live and the armed action fell back to Join Only. The operator reports that both rows look like static labels: clicking them shows no hover state and appears to do nothing. In the operator's words: "also that stop shortcut, and join only shortcut. Clicking on those cards should show hover state and do the action (stop or Join)".

The code explains both halves. The upcoming footer is a `Text` and a `TranscriberShortcutHint` with no `Button` at all (`meetings-today-overview.swift:512-520`), so a click only reaches the card's selection gesture. The live footer does hold a `Button` (`:531-547`), but it is `.buttonStyle(.plain)` (`:543`) with no hover or pressed fill, and the card's own hover fill is skipped while the card is selected (`:436`). A grep of the whole file finds exactly two `Button`s: the live Stop and an accessibility action for the capture mode (`:457`); nothing else is clickable.

### Purpose

Make the action row a real, visibly interactive button on both card types: Stop on a live card, the armed join action on an upcoming card, with hover and pressed states from the Raycast system, without turning the card body into a click that joins or stops a call by accident.

### Operator Decision (2026-12-14)

> "Stop should give warning modal"

A click on the Stop row, and the Command-period path it mirrors, first opens a warning
confirmation that names the meeting and says the recording will be finalized. Confirming
stops the recording; cancelling returns to the card with nothing changed. A join is not
guarded, because a join can be left and does not destroy anything. This decision supersedes
the Q2 recommendation that shipped without a modal, and Q2 now records the answer.
Revised by the UI review fixes, 2026-12-17: the same warning now covers every user-started
stop surface, including the action panel, the meeting detail Stop controls, the floating pill
and notch, the recording hotkey toggle and the menu bar, while automatic call-end and
system-suspension stops stay direct and the notification prompt and Shortcuts entry stay
outside the named surfaces.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ grep -n "Button\|onTapGesture\|simultaneousGesture\|onHover\|buttonStyle" \
    transcriber-app/native/sources/native-app/meetings-today-overview.swift
448: .onTapGesture(count: 2, perform: onActivate)
449: .simultaneousGesture(TapGesture().onEnded { onSelect() })
450: .onHover { isHovering = $0 }
453: .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
457:     Button(MeetingCaptureModeControl.switchTitle(from: captureMode.mode)) {
531:     Button(action: onStop) {
543: .buttonStyle(.plain)

$ grep -n "stopShortcut\|listShortcuts" \
    transcriber-app/native/sources/native-app/meetings-list-layout.swift \
    transcriber-app/native/sources/native-app/meetings-view.swift
meetings-list-layout.swift:220: static let stopShortcut = TranscriberShortcut(".", .command)
meetings-list-layout.swift:229: static let listShortcuts: [TranscriberShortcut] = [
meetings-view.swift:1159: shortcut: MeetingsBottomEdge.stopShortcut, isEnabled: appState.isMeetingRecording,
```

N/A: no app command was run. This packet plans only, the running app and its data are out of bounds, and the operator's screenshot is the report this packet starts from. A static read of the cited lines is the whole evidence, and it confirms that no visible button exists for the upcoming action row and that the live row has no state feedback.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:findings -->
## 3. RESEARCH, AS FOUND IN THE CODE

### 3.1 What a card draws today

| Part | Source | What it is |
|------|--------|------------|
| The band and its cards | `meetings-today-overview.swift:261-388`, card view `:401-462` | A `LazyVGrid` of up to 8 columns, each card a `VStack` of a time line, a title and a footer |
| The time line | `:466-493` | The start time, and on a live or upcoming card the capture mode switch at the far end |
| The live footer | `:504-511`, `liveFooter` `:527-548` | A coral "● Recording" or "● Live" badge and a Stop button that holds the word and the key cap |
| The upcoming footer | `:512-520` | `Text(primaryLabel ?? "Add to meetings")` and `TranscriberShortcutHint(shortcut: .returnKey)`; no button |
| The recorded footer | `:521-524` | One `TranscriberBadge` with the status label |
| The capture mode control | `:390-395`, `meeting-capture-mode-control.swift:158-226` | Two icon segments, each its own `Button` (`:205-216`), 18 points tall in the mini size (`:160-161`), disabled while a switch is in flight |
| Card hover | `:413`, `:436-439`, `:450` | `backgroundHover` is drawn only while `isHovering && !isSelected` |
| Card clicks | `:447-450` | One click selects through a simultaneous `TapGesture`; two clicks activate |
| Card accessibility | `:451-461` | One combined element with one default action and one named capture mode action |

### 3.2 What the action rows actually are

| Row | Clickable today | Feedback today | The click's effect |
|-----|-----------------|----------------|--------------------|
| Live, "Stop ⌘." | Yes, `Button(action: onStop)` at `:531` | None from the button: `.plain` at `:543`, only `.help("Stop recording")` at `:545` | Calls `controller.stopMeetingRecording()` (`meetings-view.swift:1006`) |
| Upcoming, "Join Only ↵" | No button at `:512-520` | None | Selects the card (`:449`); a second click activates it |
| Capture mode switch | Yes, two buttons | Selected plate, hover and press from `.Skilled Transcriber(...)` (`meeting-capture-mode-control.swift:216`) | Switches the mode; never the card action |
| Recorded | Nothing | None | Selects, two clicks open |

The asymmetry is the defect: the live row is a button that cannot be seen as one, and the upcoming row is text that was never a button. The operator's two sentences are one finding, not two.

### 3.3 Which action each card state resolves to

| Card state | Row label today | Action behind it | Source |
|------------|-----------------|------------------|--------|
| Live | `card.statusLabel` "Recording", then "Stop" and the Command-period cap | `controller.stopMeetingRecording()` | `meetings-today-overview.swift:31-37`, `:504-511`, `:527-548`; `meetings-view.swift:1006` |
| Upcoming, has a meeting link | `TodayEventPrimary.label`, the armed join action | `performJoinAction`, then `joinAndRecord`, `joinOnly` or `recordOnly` | `:198-241`; `meetings-view.swift:999-1001`, `:1094-1105`, `:1441-1466` |
| Upcoming, no link | "Add to meetings" | `controller.createMeetingFromCalendarEvent` | `meetings-view.swift:1100-1105` |
| Upcoming while a recording is busy | Always "Join Only", or "Add to meetings" for a transcribe-only default | The non-recording half of the default | `meetings-today-overview.swift:213-225`; `meetings-view.swift:1108-1116` |
| Recorded | Status label only | None on the row | `meetings-today-overview.swift:521-524` |

`TodayEventPrimary.resolve` is the rule that produced "Join Only" in the screenshot: while `isRecordingBusy` is true, a `joinAndRecord` or `joinOnly` default collapses to `.join(.joinOnly)`, and `recordOnly` becomes `.addToMeetings` (`meetings-today-overview.swift:213-225`). The default itself is `MeetingJoinDefaultAction`, three cases with `joinAndRecord` as the fallback for existing installs (`meeting-join-default-action.swift:9-15`), a `buttonLabel` the card and the panel share (`:19-28`), a `resolved` rule that turns an unavailable join into transcribe-only (`:43-52`), and `availableAlternatives`, which lists the other two for the panel and the notification split button (`:57-70`). The controller entry points are `joinAndRecord` at `controller.swift:9508-9531` (the comment names the Today band as one of its two callers), `recordOnly` at `:9533-9553`, and `joinOnly` at `:9642-9649`, which opens the URL and suppresses detection for the event's remaining time. The brief's "around line 9470" lands on `try await meetingSession.start()`; the join entry point sits 38 lines below it, and the two are different code paths.

### 3.4 The Stop path the row must keep

| Step | Source |
|------|--------|
| The key is Command-period and it belongs to the Meeting menu, not the list | `meetings-list-layout.swift:219-220`; the key is absent from `listShortcuts` at `:229-232` |
| The menu item "Stop Recording" carries the key and targets the app delegate | `app-delegate.swift:325-334` |
| The delegate calls the controller | `app-delegate.swift:222-224` |
| The controller finalizes the live session | `controller.swift:10052-10119` |
| The Today card calls the same method, and the action panel marks the shortcut as menu-owned | `meetings-view.swift:1006`, `:1158-1160` |

A stop finalizes the meeting and cannot be undone, so the row must stay a deliberate target and must not be triggered by a click on the card body.

### 3.5 How selection and Return work today

| Behavior | Source |
|----------|--------|
| One click selects; two clicks activate | `meetings-today-overview.swift:448-449`; `meetings-view.swift:1004-1005` |
| A narrow window with no detail pane turns a row click into activation, but only for meetings with an id, not for a Today card | `meetings-view.swift:1076-1081` |
| Return runs the selected item's primary action | `meetings-view.swift:1391-1394` |
| On a live Today card the primary action is "Open notes", not Stop | `meetings-view.swift:1085-1093` |
| On an upcoming card the primary action is the armed join or Add to meetings | `meetings-view.swift:1094-1105` |
| Command-T selects the first Today card | `meetings-list-layout.swift:45-48`; `meetings-view.swift:1403-1407` |

So the live card already splits Return ("Open notes") from Command-period ("Stop"). The plan keeps that split and does not make Return stop a recording.

### 3.6 Why a card-wide button is not the fix

The capture mode switch already places two buttons inside the card's time line (`meetings-today-overview.swift:466-484`; `meeting-capture-mode-control.swift:203-220`). A `Button` wrapping the whole card would nest those buttons inside another button's label, where inner buttons are not separately hit testable, and it would make every click on the card body run Stop or a join. Both outcomes break requirements this packet must hold: the control keeps its own hit area, and a body click stays selection. The list rows use the same shape as today's card, a double click to activate and a simultaneous single click to select (`list-components.swift:266-268`), so the card's click model is already the house model; only the action row is missing its own button.

### 3.7 The design system this row must follow

| Reference | Rule | Where it lands |
|-----------|------|----------------|
| `transcriber-app/design-system/styles/raycast/DESIGN.md:153-156` | A ghost action is transparent at rest and changes on hover | The row has no resting chrome and a hover fill |
| `DESIGN.md:158-161` | The key cap treatment is a pressed, tactile surface, not a floating card | The row keeps the existing `TranscriberKeyCap` inside a filled hover plate |
| `mapping.md:39` | The hover surface is `backgroundHover` `#1C1916` | The card keeps its own hover fill; the row takes the shared quiet fill |
| `mapping.md:86` | The join action is a primary action, neutral Mist, not a hue | The upcoming row is neutral; no coral |
| `mapping.md:514-516` | Color marks meaning only; coral is live state and destructive actions | The live badge keeps coral; the Stop row stays neutral and the word Stop is not given a hue |
| `control-styles.swift:102-103`, `:438-441` | `.quiet` is the no-resting-chrome kind, with a neutral hover and press fill | The action row uses `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))` |
| `control-styles.swift:346-348` | A quiet control dims to 45 percent when disabled | The Stop row visibly disables when no recording runs |
| `ui-polish-convention-tests.swift:84-88` | Main window buttons use the Skilled Transcriber styles, not `.bordered` | The new row uses the shared style, so the convention test stays green |

`DESIGN.md` is `transcriber-app/design-system/styles/raycast/DESIGN.md`; `mapping.md` is `transcriber-app/design-system/styles/mapping.md`.
<!-- /ANCHOR:findings -->

---

<!-- ANCHOR:scope -->
## 4. SCOPE

### In Scope
- A real action button for the live footer and the upcoming footer, with the word, the key cap and a hover and pressed fill from `TranscriberButtonStyle.quiet`.
- One resolver that names the action of a row from the card state, and one click intent that keeps the action row, the capture control and the card body apart.
- VoiceOver: the row names its action and its shortcut, and the card keeps a named action that runs the same thing without exposing the row twice.
- Keyboard parity: Return keeps today's primary action per card state, Command-period keeps stopping through the menu, and no key is added to `listShortcuts`.
- Tests in `TodayOverviewTests` for the action chosen per state and for the hit routing, and render pages for rest, hover and pressed.
- The catalog entries, the playbook scenario, and the pending changelog.

### Out of Scope
- The capture mode control's own appearance or behavior, except that its hit area must stay separate. It belongs to 062.
- The join and stop controller entry points, the action panel, and the notification panel. The row calls them, it does not change them.
- A new keyboard shortcut, a new setting, or a stored field. None is needed.
- The notification panel's split button and its dropdown. The Today row runs the armed action only; alternatives stay in the action panel.
- The meeting rows, the detail pane and the day line.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/sources/native-app/meetings-today-overview.swift` | Modify | The footer row becomes a button on both card types; the card gains a named accessibility action and keeps its select and double-click gestures |
| `transcriber-app/native/sources/native-app/meetings-view.swift` | Modify | `todayBand` passes the row's action; a new `runTodayAction` resolves Stop, the armed join or Add to meetings and runs it |
| `app/native/sources/native-app/today-card-action.swift` | Create | Pure action resolution per card state and pure hit routing between the row, the capture control and the body |
| `transcriber-app/native/tests/transcriber-tests/meetings-list-layout-tests.swift` | Modify | Tests inside the gated `TodayOverviewTests` suite |
| `transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Modify | Rest, hover and pressed render pages for both rows |
| `transcriber-app/feature-catalog/meetings-library/today-overview.md` | Modify | The footer and click paragraphs, the source file rows |
| `transcriber-app/feature-catalog/meetings-library/meetings-list-keyboard.md` | Modify | What a click and Return do on a card, and what the Stop row does |
| `transcriber-app/feature-catalog/feature-catalog.md` | Modify | Only if the Today overview row's one line description needs the action row |
| `transcriber-app/manual-testing-playbook/meetings-library/today-overview.md` | Modify | Extend MUE-268 with a click on each row, the hover check and a live-recording pass for Join Only |
| `app/changelog/v0.1.1.0.md` | Modify | The pending changelog entry, the pending 0.1.x release |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The live card's action row is a `Button` that calls the same `controller.stopMeetingRecording()` the Command-period menu item calls, and the upcoming card's action row is a `Button` that runs the action `TodayEventPrimary` names for that card, so "Join only" runs Join only and "Join & transcribe" runs Join & transcribe (labels now sentence case, revised by the UI review fixes, 2026-12-17) |
| REQ-002 | Both rows show a hover fill and a pressed fill from `TranscriberButtonStyle.quiet`, a disabled state on the Stop row when no recording runs, and a pointer that reads them as clickable |
| REQ-002a | The Stop row and the Command-period path open a warning confirmation that names the meeting and the consequence, and the recording is finalized only after the person confirms; cancelling changes nothing |
| REQ-003 | A single click on the card body still selects only. It never stops a recording and never joins a call. A double click and Return keep today's activation per card state, so Return on a live card still opens notes |
| REQ-004 | The capture mode control keeps its own hit area: a click on either segment switches the mode, never runs the card action, and a click on the action row never switches the mode |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | VoiceOver offers one named action per card, named as its action with its shortcut in words ("Stop recording, Command-period", "Join only, Return"), and the visible row is not read twice (label revised to sentence case by the UI review fixes, 2026-12-17) |
| REQ-006 | Keyboard parity holds without a new key: Return on the selected card keeps its per-state primary, Command-period keeps stopping through the menu, Command-T and the arrow keys are unchanged, and `listShortcuts` gains nothing |
| REQ-007 | A pure resolver proves the action chosen for a live card, an upcoming card with a link while idle, an upcoming card with a link while a recording is busy, an upcoming card without a link, a transcribe-only default, and a recorded card; a pure hit-routing test proves the row never resolves to the capture control and the body never resolves to Stop or a join |
| REQ-008 | The changed suites pass in the gate, the new tests live in the already filtered `TodayOverviewTests`, and `ScreenshotReferenceRenderTests` draws the row in rest, hover and pressed states |
| REQ-009 | The two catalog entries, the canonical catalog line, the playbook scenario and the pending changelog follow the change, and the checkers hold their baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: A render page shows the live row and the upcoming row in rest, hover and pressed states, and the hover and pressed fills are visible against the card surface; or Q5's recorded fallback names the hover and draws the rest states.
- **SC-002**: The resolver test returns `.stop` for a live card, `.join(.joinOnly)` for an upcoming card with a link while a recording is busy, `.join(.joinAndRecord)` for the same card while idle, `.addToMeetings` for a card without a link or a transcribe-only default, and `.none` for a recorded card.
- **SC-003**: The hit-routing test returns the action only for the row, the mode switch only for the control, and selection only for the body.
- **SC-004**: The gate passes twice from the final tree, `scripts/fork.sh build` prints its `ok` line, and the catalog, playbook and convention checkers hold their baseline.
- **SC-005**: A click on Stop, and Command-period, each open one warning sheet; Confirm stops once and Cancel leaves the recording running, proven by the resolver test and the manual pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:context -->
## 7. CONTEXT

Two screenshots sit in `context/`, which is local-only: they show real calendar entries and
meeting names and must never be copied into app docs, tests, fixtures, a screenshot set or
the public repository. `context/README.md` describes each one and the decision.

| File | What it shows |
|------|---------------|
| `context/CleanShot 2026-12-14 at 16.23.52.png` | An upcoming card, "16:45 to 17:00, a team meeting", with the capture mode control and a static "Join Only" plus Return cap; the defect |
| `context/CleanShot 2026-12-14 at 10.28.46.png` | The band header with the Command-T hint and four "Join & Transcribe" cards from the Command-T patch; the label and key cap reference |

<!-- /ANCHOR:context -->

---

<!-- ANCHOR:risks -->
## 8. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A confirmation on every stop adds a step to a deliberate action | The person may feel punished for pressing Stop, and the warning adds a deliberate extra step | The warning is one small sheet with the meeting's name. Cancel is the default button, Return and Escape cancel, Stop recording takes a click or Command-Delete, and no user-started path stops silently. Revised by the UI review fixes, 2026-12-17 |
| Risk | Hover and pressed fills read alike on coral-tinted live cards | The pressed feedback is weak on the live card | Open for the operator: the hover versus pressed contrast on coral-tinted live cards is a `TranscriberButtonStyle` system-level press overlay matter outside this packet's surfaces and the review says to check it at the system level. A design-system pass and an operator decision on tinted press opacity decide it (UI review fixes, 2026-12-17) |
| Risk | A card-wide button would swallow the capture mode switch | The mode control on the card stops working | No card-wide button; the row alone is a button; a hit-routing test pins the control to itself |
| Risk | A single click on the body joins a call or stops a recording by accident | An unwanted join, or a recording finalized early and not undoable | The body stays selection only; the action needs the row, and a double click or Return keep the card's activation (Q1) |
| Risk | A click on the row also triggers the card's simultaneous select gesture | The selection changes while the action runs | Harmless: selection follows the click. A manual check confirms it, and the row does not become the selection's primary action |
| Risk | A double click on the Stop row also triggers the card's double-click activation | Stop runs, then "Open notes" opens | Verify in the manual pass; if it happens, consume the row's extra click or drop the card double click on a live card |
| Risk | The card's own hover fill is invisible while selected (`meetings-today-overview.swift:436`) | The operator still sees no hover on a selected card | The row's hover is independent of selection, so the row always answers the pointer |
| Risk | The screenshot harness cannot hover | No proof image of the hover state | A forced presentation state for renders (rest, hover, pressed), as 055 recorded the same limit |
| Risk | The join entry opens a real call during a manual check | An unwanted call | Manual checks use a disposable event and a test URL, never a real meeting |
| Dependency | Packet 062 | The capture mode control on the card | Its control is read, never edited; its buttons stay the only mode target |
| Dependency | `MeetingJoinDefaultAction` and `TodayEventPrimary` | The row's label and action | Both already resolve the label the card draws; the row reuses them rather than a second rule |
| Dependency | `TranscriberButtonStyle` | Hover, press, disabled and focus feedback | The row uses `.Skilled Transcriber(.quiet)`; no bespoke hover color and no `mapping.md` change |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS

| ID | Question | Why it matters | Recorded answer |
|----|----------|----------------|-----------------|
| Q1 | Does a single click on the card body run the armed action, or only the action row? | A body click that joins opens a call and can start a recording. One that stops finalizes a meeting and cannot be undone | No: the body selects, the row runs, a double click and Return activate. Default taken under the overnight directive, 2026-12-17 |
| Q2 | Should Stop ask first, or be undoable? | A stop cannot be undone once finalization starts, and the row is one click | Answered 2026-12-14: "Stop should give warning modal". The warning names the meeting and the consequence, Confirm stops, Cancel changes nothing, and the menu path opens the same warning so one rule covers both entries. Revised by the UI review fixes, 2026-12-17: every user-started stop surface opens the same warning, Cancel is the default button, Stop recording takes a click or Command-Delete, Escape cancels, and Command-period with no usable window shows the main window and retries the warning |
| Q3 | On a live card, does Return keep opening notes while the row stops? | It is today's split, and changing it would make Return destructive | Keep it: Return opens notes, while the row and Command-period stop. Default taken under the overnight directive, 2026-12-17 |
| Q4 | Does the upcoming row run the armed action only, or open a menu of the alternatives? | A split button adds a second target to a small card | Armed action only. Alternatives stay in the action panel and the notification panel. Default taken under the overnight directive, 2026-12-17 |
| Q5 | Is a forced hover state in the render acceptable as proof? | The harness cannot hover a real view | Yes: a rest, hover and pressed page, with the forced state named in the render title. Default taken under the overnight directive, 2026-12-17 |
| Q6 | Does the operator want the whole card to show a stronger hover, not just the row? | The card already has a hover fill that selection suppresses | Keep the card fill as it is. The row carries the new feedback. Revisit only if the operator asks. Default taken under the overnight directive, 2026-12-17. Revised by the UI review fixes, 2026-12-17: hovering the row suppresses the card hover fill so the row does not light the whole card as well |
| Q7 | Which owner takes which step? | The visual row and the logic resolver are different kinds of work | Visual: Opus medium (the row, its states, the renders). Logic: DeepSeek (the resolver, routing, accessibility wiring, tests, records). Default taken under the overnight directive, 2026-12-17 |

Q2 is the operator's recorded answer of 2026-12-14. Q1 and Q3 to Q7 take the packet's recommended defaults, recorded as default taken under the overnight directive, 2026-12-17.
<!-- /ANCHOR:questions -->
