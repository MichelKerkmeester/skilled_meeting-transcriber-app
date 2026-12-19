---
title: "Feature Specification: Phase 006: floating surfaces"
description: "Build the approved floating surfaces: call-end, undo and signal-lost notices, the Meeting now overlay, the live instruction review and preview, the recording indicator style picker, the Quill answer panel and the Vidshot feedback pill, from the six approved audit-floating boards and all 30 High, Medium and Low findings."
trigger_phrases:
  - "floating surfaces redesign"
  - "call end notices"
  - "meeting now overlay"
  - "vidshot feedback pill"
  - "recording indicator style picker"
  - "quill answer panel"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 006: floating surfaces

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, approved by the operator on 2026-12-19 when all 60 design review boards were marked Build |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design-006` from the design wave base `bb70798c` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements/115-design-review-wave |
| **Phase** | 6 of 11 |
| **Predecessor** | 005-sheets-and-global-search |
| **Successor** | 007-sidebar-empty-and-experimental |
| **Design** | Six approved boards in `builds/audit-floating/project/` and `png/`, the 16 current renders in `builds/audit-floating/ref/`, `builds/audit-floating/AUDIT.md`, `builds/audit-floating/DESIGN-NOTES.md`, and the app design system in `app/design-system/` |
| **Handoff Criteria** | Two green gates at or above the recorded baseline, all affected screens re-rendered with a side-by-side check against the six approved boards, common actions stay always visible and clickable with Command-K as the power path, the six board rows for Signal, Meeting, Review, Vidshot, Answer and Indicator are complete in `../board-ledger.json` and set equal to the approved boards, the seven components follow the 011 A1 folders with relative symlinks and dedicated gallery renders, `scripts/done-check.sh` green except operator rows, Mistral review of component architecture, code style and comments recorded, and `validate.sh --strict --no-recursive` prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The floating surfaces are the app's least consistent layer. The call-end countdown notice says "Call ended. Stopping in 10 s." while the same call-end decision hides behind the generic "Stop transcribing" action on the signal-lost notice, which also truncates its own explanation and shares the timed blue strip that only the countdown notice should carry. The Meeting now overlay hides the two capture modes behind icon-only segments that differ by sound waves, silently flips to the microphone-only mode for an event without a link, repeats the timing on two lines and puts the join decision ahead of the capture choice at narrow width. The live instruction review state shows "Done" beside Dismiss and leaves "Your attention is needed." in small gray type underneath, so scanning the first line can close a pending review. The recording indicator style picker lays three cards in an adaptive grid with empty space, hides white controls on pale preview surfaces and labels its states twice in tiny type. The Quill answer panel leaves the pencil control unlabelled next to Follow up and lets the spacing between a short answer and its footer float. The Vidshot pill uses a bare cross for a destructive discard, shows a disabled Copy between white labels in the ready fixture, and reports a failure by naming the missing model without saying that the recording survived. The notch preview puts the state selector far from Mode and calls the trigger State while "Listening" can be mistaken for the real microphone.

### Purpose
Build the six approved boards and all 30 findings of the floating surfaces audit through the shared design system. Each surface gets its own shared component or a named variant of one, the six boards become the visual contract, the existing behaviour that works (local capture defaults, immediate stop on reliable call end, restore Undo between stop and commit, panel clamping, hover pause, Escape scoping, Reduce Motion) is preserved, and every requirement is proven by a focused test, a re-rendered screen or a recorded side-by-side check.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-19 at base head `bb70798c`:

```text
$ rg -o '^- \*\*(High|Medium|Low)' builds/audit-floating/AUDIT.md | sort | uniq -c
   8 - **High
   9 - **Low
  13 - **Medium

$ rg -n 'Call ended\. Stopping|Recording continues until|Meeting signal lost|Stop if the meeting ended|Stop transcribing' app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift app/muesli-native/sources/muesli-native-app/muesli-controller.swift
meeting-notification-controller.swift:702:    var title: String { "Call ended. Stopping in \(remainingSeconds) s." }
meeting-notification-controller.swift:703:    var subtitle: String { "Recording continues until the countdown ends." }
meeting-notification-controller.swift:710:        guard remainingSeconds > 0 else { return "Call ended. Stopping recording now." }
meeting-notification-controller.swift:712:        return "Call ended. Stopping in \(remainingSeconds) \(unit)."
muesli-controller.swift:12243:                ? "Is the meeting still happening?" : "Meeting signal lost",
muesli-controller.swift:12244:            subtitle: "Recording continues. Stop if the meeting ended.",
muesli-controller.swift:12245:            actionLabel: "Stop transcribing",
muesli-controller.swift:16384:            actionLabel: "Stop transcribing",

$ rg -n 'Your attention is needed|Review in app|Button\("Done"\)' app/muesli-native/sources/muesli-native-app/notch-indicator-controller.swift app/muesli-native/sources/muesli-native-app/notch-instruction-preview.swift
notch-indicator-controller.swift:806:                Text("Your attention is needed.")
notch-indicator-controller.swift:808:                Button("Review in app", action: onReview).buttonStyle(.borderedProminent)
notch-instruction-preview.swift:45:                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)

$ rg -n 'LazyVGrid|RecordingIndicatorPreview|At rest|Recording' app/muesli-native/sources/muesli-native-app/recording-indicator-style-picker.swift | head -4
46:        LazyVGrid(columns: [GridItem(.adaptive(minimum: rem(210)), spacing: rem(12))], spacing: rem(12)) {
47:            ForEach(RecordingIndicatorStyle.allCases, id: \.self) { style in
50:                        RecordingIndicatorPreview(style: style, accent: accent)
129:            Text(active ? "Recording" : "At rest").font(MuesliTheme.font(size: 11)).foregroundStyle(.black.opacity(0.7))

$ rg -n -i 'searchMatch|highlightTerms|snippetText|SearchExcerptHighlight|func highlighted' app/muesli-native/sources/muesli-native-app/notch-indicator-controller.swift app/muesli-native/sources/muesli-native-app/notch-instruction-preview.swift app/muesli-native/sources/muesli-native-app/recording-indicator-style-picker.swift app/muesli-native/sources/muesli-native-app/floating-indicator-controller.swift app/muesli-native/sources/muesli-native-app/feedback-capture-pill-view.swift app/muesli-native/sources/muesli-native-app/feedback-capture-pill-state.swift app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift app/muesli-native/sources/muesli-native-app/meeting-now-overlay-logic.swift app/muesli-native/sources/muesli-native-app/quill-assistant-view.swift app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift app/muesli-native/sources/muesli-native-app/meeting-capture-mode-control.swift
exit=1
```

The floating surface files hold no search highlight call site. The parent call-site ledger assigns none to child 006. The unrelated style and state tint matches in these files (recording accent, preview tinted option, capture region highlight) keep their state roles and move to design-system tokens where touched.

The checkers at the same base head report catalog `entries=280 anchors=1114 violations=40`, playbook `scenarios=280 entries=280 violations=0`, convention `violations=0` and README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=1`. The catalog violations and the stale screenshot index head predate this child. Child 006 records these as its checker baseline, keeps catalog violations at or below 40, keeps playbook and convention violations at 0 and refreshes the screenshot index head when it re-takes its renders so `check_readme_images.py` prints `RESULT: PASS`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The six approved boards from `builds/audit-floating/project/` and `png/`: `Signal` (880x140), `Meeting` (520x600), `Review` (420x184), `Vidshot` (420x67), `Answer` (460x242) and `Indicator` (560x638). Each board is the approved design for its surface.
- All 30 findings from `builds/audit-floating/AUDIT.md`: 8 High, 13 Medium and 9 Low. Every High and Medium finding becomes a requirement. Every Low finding becomes a requirement because no later packet replaces these surfaces.
- Call-end countdown, post-stop Undo and signal-lost notices, including their copy, countdown strip, close rules, action mapping, remaining-time display and focus behaviour.
- The Meeting now overlay states before start, started, no link and narrow, the named capture switch and source explanation, stable status line, action wrapping and Escape layering.
- The live notch instruction working and review states, the notch preview trigger and stage layout, and the shared review copy.
- The recording indicator style picker as three radio rows with shared column headers and dark preview fields.
- The Quill answer panel footer, control labels, spacing, minimum and maximum content sizing and long-answer scrolling.
- The Vidshot feedback pill recording, ready and failed states, discard wording, Copy wiring, microphone cue and failure recovery copy.
- Design-system first: seven new or changed manifest entries, each with an A1 component folder `app/design-system/components/<name>/README.md` holding relative symlinks with Git mode 120000 to its implementing Swift files and its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, a dedicated gallery render per component, README five-heading entries, HTML anchors and specimens, the updated design-system sections in `app/design-system/DESIGN.md` created by child 011, and the existing token role mapping recorded there.
- Focused tests, updated fixtures, re-taken renders for every affected screen, the six board rows in `../board-ledger.json`, the board comparison record, documentation updates, two gate runs and `scripts/done-check.sh`.
- Cross-cutting requirements CC-1 to CC-16 from section 5 and the parent spec.

### Out of Scope
- Child 011 and the shared foundation it owns: the shared search highlight component and token, the chart roles, `app/design-system/DESIGN.md` creation and the shared component fixes from `audit-components`. Child 006 consumes that foundation and updates only the sections it touches.
- Children 001 to 005 and 007 to 011 and the parent 115 map. Child 006 writes only its own folder.
- Installing, pushing or touching the live library. Everything stays local on this Mac.
- Any native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, menu-style `Picker` or `.contextMenu` outside `MuesliActionPanel`.
- Light mode or any appearance other than Dark.
<!-- /ANCHOR:scope -->

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift` | Create | Shared `MuesliCallNotice` and `MuesliCallNoticeLogic` for countdown, undo and advisory call notices |
| `app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift` | Modify | Countdown, undo and signal-lost notice copy, state, remaining time, hit space and presentation through `MuesliCallNotice` |
| `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Modify | Signal-loss and scheduled-end notice copy and action label, Undo focus return |
| `app/muesli-native/sources/muesli-native-app/meeting-capture-mode-control.swift` | Modify | Named `style` variant with visible Live meeting and In person labels and source explanation helpers |
| `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift` | Modify | Approved Meeting board layout, stable status line, capture block above actions, no-link variant, measured wrapping |
| `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-logic.swift` | Modify | Status line copy, capture source copy, no-link presentation and action fit rules |
| `app/muesli-native/sources/muesli-native-app/notch-indicator-controller.swift` | Modify | Working and review state layout, spinner role, operation summary, quiet collapse, focus preservation and review transition guard |
| `app/muesli-native/sources/muesli-native-app/notch-instruction-preview.swift` | Modify | Preview state trigger in `MuesliActionPanel`, sample-only caption, stage sizing and review state |
| `app/muesli-native/sources/muesli-native-app/notch-instruction-logic.swift` | Create | Shared `NotchInstructionLogic` model for copy, state transitions and focus rules |
| `app/muesli-native/sources/muesli-native-app/recording-indicator-style-picker.swift` | Modify | Three radio rows, shared column headers, dark preview fields, focus ring and token-only preview tints |
| `app/muesli-native/sources/muesli-native-app/quill-assistant-view.swift` | Modify | Labelled New conversation control, footer grouping, question gap, footer gap and content sizing |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-pill-state.swift` | Modify | Failure headline and detail, retained media flag actions, ready copy and microphone cue presentation |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-pill-view.swift` | Modify | Pill layout, discard label, status and action separation, Copy primary state and focus ring |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-pill-logic.swift` | Create | Shared `FeedbackCapturePillLogic` model for failure, ready and microphone presentation |
| `app/muesli-native/tests/muesli-tests/floating-surfaces-tests.swift` | Create | `FloatingSurfacesTests` covering the new copy, layout, state and focus rules and the no-highlight scan |
| `app/muesli-native/tests/muesli-tests/meeting-notification-controller-tests.swift` | Modify | Updated countdown, undo and signal-lost copy and presentation tests |
| `app/muesli-native/tests/muesli-tests/meeting-now-overlay-tests.swift` | Modify | Status line, named capture, no-link, narrow order, action wrapping and announcement tests |
| `app/muesli-native/tests/muesli-tests/meeting-capture-mode-control-tests.swift` | Modify | Named style labels, sizes and accessibility tests |
| `app/muesli-native/tests/muesli-tests/notch-indicator-tests.swift` | Modify | Working and review layout, collapse focus and preview tests |
| `app/muesli-native/tests/muesli-tests/recording-indicator-style-tests.swift` | Modify | Three-row picker, labels, preview roles and selection and focus tests |
| `app/muesli-native/tests/muesli-tests/feedback-capture-pill-tests.swift` | Modify | Failure and ready copy, discard semantics, copy wiring and microphone cue tests |
| `app/muesli-native/tests/muesli-tests/quill-assistant-tests.swift` | Modify | Footer label and grouping, spacing and height bounds tests |
| `app/muesli-native/tests/muesli-tests/fork-branding-tests.swift` | Modify | Review copy marker moves from "Your attention is needed." to "Review needed" |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Modify | Fixtures for the 16 floating renders, the six approved board states and the seven dedicated component gallery renders |
| `scripts/fork.sh` | Modify | Register `FloatingSurfacesTests` and the existing floating suites in `TEST_FILTERS` |
| `app/design-system/components.json` | Modify | Register Call notice, Capture mode switch, Meeting now overlay, Notch instruction, Quill answer panel, Recording indicator style picker and Vidshot pill with `page` set to `components/<name>/README.md` and extensionless dedicated gallery stems, and update Notice usage |
| `app/design-system/components/<name>/README.md` and relative symlinks | Create/Modify | Seven A1 component folders for Call notice, Capture mode switch, Meeting now overlay, Notch instruction, Quill answer panel, Recording indicator style picker and Vidshot pill, each with a five-heading README, relative symlinks with Git mode 120000 to its implementing Swift files and its dedicated gallery PNG, plus the Notice usage pointer |
| `app/assets/screenshots/components/dark/`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html` | Modify | Seven dedicated component gallery renders `call-notice.png`, `capture-mode-switch.png`, `meeting-now-overlay.png`, `notch-instruction.png`, `quill-answer-panel.png`, `recording-indicator-style-picker.png` and `vidshot-pill.png` with refreshed component index and contact sheet |
| `app/design-system/README.md`, `app/design-system/muesli-design-system.html` | Modify | Five-heading entries, HTML anchors and specimens with open-source references |
| `app/design-system/DESIGN.md` | Modify | Sections for floating surface tokens, type, spacing, radii, motion and the seven components |
| `app/design-system/tokens/tokens.json` | Modify only if a theme role is added | The six boards map to existing roles and the token export golden stays passing |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/`, `app/ARCHITECTURE.md` | Modify | Floating surface docs, scenarios, pending changelog and anchors aligned |
| `app/assets/screenshots/screens/dark/`, `index.md`, `contact-sheet.html` | Modify | Re-taken floating renders and updated indexes |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Add this child's six board rows Signal, Meeting, Review, Vidshot, Answer and Indicator set equal to the approved boards in `builds/audit-floating` and preserving the other children's rows |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/` | Create | This Level 2 packet, its scripts and its records |

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

Source counts: 6 approved mockup boards, 8 High findings, 13 Medium findings and 9 Low findings. Every requirement below traces to one source. R37 copies parent CC-14 and R38 records this child's six board rows in the wave board ledger.

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R1 | Call notices match the approved Signal board: each notice is its own raised card at 12 point corner radius with the 14 semibold title, 12 regular message, 28 point action buttons and 3 point bottom strip only on the countdown card. The countdown card shows "Recording stops in 10 seconds", "The call ended. Keep recording to continue.", "Stop now" and "Keep recording" with no close control. The signal-lost card shows "Meeting signal lost", "Recording continues even if this notice closes.", "Stop recording" and the close control. The board's 880x140 layout compares the two variants side by side and is not one paired surface. | Mockup Signal | P0 |
| R2 | The signal-lost notice names recording explicitly, moves its action off the message line so the action can never cut off the explanation, and allows the message to wrap before any truncation. The "Stop recording" action calls `stopMeetingRecording`. The transcript-inactivity notice keeps its own question title and uses the same "Stop recording" action label. | High 58E | P0 |
| R3 | Notice lifetime is distinct from automatic stop. Only the countdown notice carries the timed stop strip and says recording stops at expiry. The signal-lost advisory says recording continues even if the notice closes and explains what dismissing does. The two notices never share a timed strip. | High 58F | P0 |
| R4 | The post-stop Undo notice shows the actual remaining Undo time near Undo while it lasts, updates once per second with tabular digits, and returns keyboard focus to a predictable control when the notice retires. | Medium 58C | P1 |
| R5 | The countdown timed sentence names what stops, and the second line only adds useful context. Approved copy is "Recording stops in 10 seconds" over "The call ended. Keep recording to continue.". | Low 58A | P1 |
| R6 | The final countdown second reads "1 second" singular when it fits and reserves width for the longest value. The final title and strip take the warning amber role as the board shows. | Low 58B | P1 |
| R7 | The floating Undo notice keeps its source glyph, the explicit "Undo resumes this meeting." explanation and hit space outside the card when clamped to a screen edge. | Low 58D | P1 |
| R8 | Meeting now matches the approved Meeting board: a 472 point raised card with 28 point inset, 20 point corner radius and 24 point outer clearance. It shows one stable timing line, the 24 medium title, the platform row, the avatar stack with attendee names, a divider, the Capture block with named "Live meeting" and "In person" segments and the source explanation "Records call audio and your microphone.", then the actions Join & transcribe split button, Snooze 1 min and Dismiss with the esc cap. The overlay keeps its opaque background, title-only VoiceOver entry and never moves keyboard focus onto a recording action. | Mockup Meeting | P0 |
| R9 | Both capture modes are named and the selected input sources are shown before Join & transcribe. The capture choice and its consequence sit above the action row. No icon-only sound-wave pair is used in the overlay. | High 56A | P0 |
| R10 | The visible source explanation carries through the before-start to started transition without moving the join target. Action order and position stay stable across the start boundary. | High 56C | P0 |
| R11 | The no-link variant explicitly shows "In person" and "Microphone only." and never silently flips to an icon-only selector. | High 56E | P0 |
| R12 | At narrow width the named modes and their consequence come before the join decision, using the available vertical space. Join & transcribe sits after the capture block. | High 56G | P0 |
| R13 | The no-link variant adds "No meeting link" beside the time, keeps the single "Transcribe only" action and omits the platform row and the chevron menu. | Medium 56F | P1 |
| R14 | Actions are grouped together and wrap by measured width. The 24 point outer clearance, full title and attendee names survive at the 520 point minimum width with no horizontal scrolling. Escape stays local to the overlay window and closes an open action panel first. | Medium 56H | P1 |
| R15 | The repeated "Starting soon" heading and separate countdown are combined into one stable status line with the time range on the right, matching the approved board. | Low 56B | P1 |
| R16 | The started state keeps the useful elapsed value in the status line without a second "Meeting now" heading line, and repeated accessibility announcements are suppressed on every tick. | Low 56D | P1 |
| R17 | The live instruction review state matches the approved Review board at the 420x184 surface with a 388x152 panel: the Notes header with app glyph and quiet collapse chevron, the original request in 14 semibold, a divider, the amber warning icon and "Review needed" lead line, then Dismiss and Review in app on one baseline with Review in app as the sole primary action and its arrow glyph. It never claims the edit was applied. | Mockup Review | P0 |
| R18 | Review leads with "Review needed" instead of "Done" beside Dismiss or "Your attention is needed." underneath, and gives Review in app the sole primary treatment. | High 50A | P0 |
| R19 | Dismiss and Review in app are grouped on one baseline. When Working changes to the review state, a pending Space press on the former Cancel position cannot silently dismiss the result. | Medium 50B | P1 |
| R20 | The Working spinner is raised to the textSecondary role so it stays legible on black. The latest safe operation summary shows when available, and Cancel stays pinned through updates. | Medium 49A | P1 |
| R21 | The notch preview state selector trigger is labelled "Preview state", opens its choices in `MuesliActionPanel` with the current state checked, and keeps the sample-only explanation visible. | Medium 48A | P1 |
| R22 | The collapse control is a quiet button with a visible keyboard focus ring. Collapsing retains the instruction and focus returns to its trigger. | Low 49B | P1 |
| R23 | The notch preview preserves its top anchor and enough stage for expanded Selected text, and the stage shrinks on a short display before the caption or Done is lost. | Low 48B | P1 |
| R24 | The recording indicator style picker matches the approved Indicator board at 560x638: the "Recording indicator" 18 medium title, one shared header row Style, At rest and Recording, and three full-width selectable rows of 166 points with 12 point radius, a radio, the style name in 14 semibold and its description in 12 regular. Classic reads "A compact floating capsule.", Minimal reads "A quiet bar until you start recording." and Notch reads "Activity around your camera notch.". Each row holds two inert 150x124 preview fields and the selected row carries the 2 point selected border. | Mockup Indicator | P0 |
| R25 | The preview controls are crisp white controls on representative dark fields, and the At rest and Recording labels appear once in the shared column headers, not in tiny type inside every preview. | Medium 51A | P1 |
| R26 | Three radio rows align each state across columns and use the full width. Each row is one selectable radio choice, keyboard focus draws a ring distinct from the selected border, and both previews stay even where Classic and Minimal match while recording. | Medium 51B | P1 |
| R27 | The Quill answer panel matches the approved Answer board at 460x242: the black surface with 16 point bottom corners and 16 point inset, the 12 regular question, the 14 regular answer on 21 point line height, a 10 point question-to-answer gap, a 12 point gap before the footer, Copy on the left with inline Copied feedback, the labelled New conversation control with pencil glyph and the Follow up bordered capsule with microphone glyph in the 26 point footer. | Mockup Answer | P0 |
| R28 | The pencil control carries the visible label "New conversation" and is grouped apart from the spoken Follow up action while keeping its help text and accessibility name. | Medium 52A | P1 |
| R29 | Quill content sizing stays within 96 to 420 points with 16 point inset, 10 point question gap and 12 point footer gap. A two-line answer fits its content without the fixture's empty height, long answers scroll and the footer actions stay visible and in reach. | Medium 52B | P1 |
| R30 | The Vidshot failure pill matches the approved Vidshot board at 420x67: a raised capsule with 26 point radius, 18 point amber warning glyph, the 13 semibold title "Vidshot saved without transcript", the 12 regular detail "Transcription model isn't loaded." and the trailing "Open Vidshot" primary pill with reserved action width and a 10 point gap. | Mockup Vidshot | P0 |
| R31 | Failure states say what survived and name the object that opens so people recover retained media before recording again. "Open Vidshot" appears only when the local recording is retained. | High 55A | P0 |
| R32 | Each failure keeps a short stage-specific reason, reserves action width and moves diagnostic detail into the opened Vidshot. A failed save never promises recovery, omits the recovery action and reports the loss. | Medium 55B | P1 |
| R33 | The recording pill's discard control has an explicit discard label, or exposes the discard consequence on keyboard focus as well as hover. Dismissing or hiding the transient panel never discards media, and a test proves the distinction. | Medium 53A | P1 |
| R34 | The ready state's fixture wiring is checked so an available completed Vidshot shows enabled Copy as the main action and Open as the next action. Copy is dim only for genuine unavailability. | Medium 54A | P1 |
| R35 | A quiet microphone and a disconnected microphone are distinct. A confirmed disconnected microphone shows a text cue, while a quiet microphone keeps the waveform. | Low 53B | P1 |
| R36 | Ready status and its Copy and Open actions are separated by spacing, the focused action draws the shared focus ring, and the compact success state with inline Copied feedback stays. | Low 54B | P1 |
| R37 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. Every floating surface action (call notice Stop now, Keep recording and Stop recording, Meeting now Join & transcribe, Snooze 1 min, Dismiss and Transcribe only, review Dismiss and Review in app, preview Preview state and Done, the three recording indicator rows, Quill Copy, New conversation and Follow up, and pill Copy, Open Vidshot, Open and Discard) is a visible native button or control, no floating surface adds a native menu or context menu, no floating surface adds a Command-K action of its own and the Quill follow-up field keeps Return for typing. | Parent CC-14, operator amendment A7 | P1 |
| R38 | Board ledger: this child's six board rows for `Signal`, `Meeting`, `Review`, `Vidshot`, `Answer` and `Indicator` are written into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved source boards in `builds/audit-floating` and preserving the other children's rows. Each row records `child` as `006-floating-surfaces`, `board`, `source_id`, `source_hash`, exact viewport, `region`, `fixture`, `state`, `route`, `owner`, `test`, `render_path` under `app/assets/screenshots/screens/dark/`, `render_hash`, `code_sha` bound to the rendered code, `side_by_side` decision `Pass` and `fixes` naming every requirement id the row covers. The six rows cover R1 to R36 and all 30 findings. A collage, screenshot viewer, repeated render or deferred board cannot close the child. | Parent CC-13, parent section 5.4 item 7 | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:cross-cutting -->
## 5. CROSS-CUTTING REQUIREMENTS

These rules apply to child 006 as copied from the parent 115 spec and the operator directions of 2026-12-19.

| ID | Rule | Applies to 006 how |
|----|------|----------------------|
| CC-1 | One design-system search highlight exists with a theme token, matching rules and one match count style, defined by child 011. | 006 has no search surface and consumes nothing from it. No private `highlighted`, `highlightTerms`, `snippetText` or `subtitleHighlights` implementation may appear in the floating sources, which `FloatingSurfacesTests.noSearchHighlightInFloatingSources` checks. |
| CC-2 | Every search surface adopts the 011 highlight and deletes private tinting. | Not applicable to 006 beyond the no-call-site confirmation in CC-1. |
| CC-3 | Match counts use the one `MuesliMatchCount` style. | Not applicable to 006. |
| CC-4 | Search highlight treatment applies to all text surfaces and selection, citation and playback states stay separate. | Not applicable to 006. |
| CC-5 | Every dropdown, picker or menu goes through `MuesliActionPanel`, never a native menu. | The preview state trigger uses `MuesliActionPanel`. The Meeting now split chevron keeps `MuesliMenuTrigger`, the app's Menu panel. No native menu, pop-up button, picker or context menu is added. |
| CC-6 | Design-system tokens only, no raw colour, radius, spacing, type or motion literal. The convention ratchet enforces it. | All six boards map to existing `MuesliTheme` roles. Component sizes live in each shared component's `Metrics` enum. `DesignSystemConventionTests` and `design-system-baseline.tsv` stay at or below baseline. |
| CC-7 | Dark only. Everything stays on this Mac. | Every floating surface is Dark only and local. |
| CC-8 | No real names, email addresses or private meeting content in tracked files. | Board fixtures use invented names and titles already in the renders. No real name, email or private title is added to a tracked file. |
| CC-9 | No em dashes and no semicolons in prose, docs, notes and copy. | Applies to this packet, component pages, README entries, changelog and playbook copy. |
| CC-10 | Code comments explain the durable why only and never name packet, task or requirement ids. | Applies to every new and changed Swift file and test comment. The done-check scans added comments. |
| CC-11 | Keep accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour. | Focus rules for review, undo and overlay Escape are explicit in R4, R14, R19 and R22. Reduced motion keeps the existing collapse animation skip and static previews. |
| CC-12 | Update the feature catalog, manual testing playbook, changelog and architecture docs the change touches, and keep the anchor and scenario checkers at baseline. | The floating surface catalog entries, playbook scenarios, pending changelog and architecture notes are updated and the four checkers keep their baselines. |
| CC-13 | A machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` pins the approved source set for the wave. Each board row records its unique source id and source hash, exact viewport, proposed region for comparisons, fixture and state, production route, owner, test, actual render and render hash, code SHA, side-by-side decision and fixes. Every audit finding maps to its own row. A child closes only on two passing child gate runs plus its automated done-checks and complete ledger rows. | 006 writes its six board rows for Signal, Meeting, Review, Vidshot, Answer and Indicator into `../board-ledger.json`, set equal to the six approved source boards in `builds/audit-floating/project/`, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and fixes covering R1 to R36 and all 30 findings, verified by done-check leg 10. |
| CC-14 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. | 006 keeps every floating surface action a visible native control, adds no shortcut-only or menu-only action, keeps Command-K as the app power path with no floating Command-K action of its own and keeps Return reserved for typing in the Quill follow-up field, verified by done-check leg 11. |
| CC-15 | Design system first. Every child uses and updates the design system: tokens in `app/design-system/tokens`, `components.json`, a component page per new or changed component, the README five-heading entries, the HTML catalogue `muesli-design-system.html`, and the sections of `app/design-system/DESIGN.md` it touches (011 creates it as the app style reference: tokens, type scale, spacing, radii, motion including the bklit chart motion, component tiers, the search highlight and the dark theme rules). Components follow the atom, molecule and organism tiers with one shared component per pattern and no page-local copies. Code follows `sk-code` with inline comments that explain the durable why. Each child's tasks end with a Mistral review of its component architecture, code style and comments, and its checklist has a row for each. | 006 registers seven new or changed components following the 011 A1 component folders with README pages, relative Swift symlinks and dedicated gallery renders, records the floating surface role mapping and sections in `DESIGN.md`, moves shared drawing into `MuesliCallNotice` and `FeedbackCapturePillLogic`, follows sk-code and ends with the Mistral review in task T035 and checklist rows CHK-125, CHK-126 and CHK-127. |
| CC-16 | Each child's acceptance includes re-rendering its screens, a side-by-side check against its approved mockup boards, gates passing twice and its done-check. | Acceptance rows AC-011 and AC-012 plus `scripts/done-check.sh` cover this child. |

### Build order and dependencies

011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes). Child 011 lands with the shared design-system foundation and `DESIGN.md`. Child 006 builds in parallel from that foundation commit, consumes the shared tokens and component conventions landed there and in merged lane deltas, and does not duplicate them. If a shared token or component owned by 011 or an earlier child is missing, 006 records the gap as a requirement for the owning child or a default, never as a private raw value.
<!-- /ANCHOR:cross-cutting -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: All six approved boards are built and the 16 affected renders are re-taken with a recorded side-by-side comparison.
- **SC-002**: All 30 findings are requirements in section 4, and each one is proven by a focused test, a render or the board comparison record.
- **SC-003**: The seven design-system entries, A1 component folders with README pages, relative Swift and gallery symlinks, dedicated gallery renders and PNGs, README entries, HTML anchors and `DESIGN.md` sections exist, the manifest tests pass in enforced mode and the convention ratchet stays at baseline.
- **SC-004**: The build prints its `ok` line, two gate runs pass with zero failures and equal counts at or above the recorded baseline, the four checkers keep their baselines, the strict validator prints `RESULT: PASSED`, and `scripts/done-check.sh` reports every automated leg OK with only operator rows open.
- **SC-005**: The Mistral review of component architecture, code style and comments is recorded with every finding resolved.
- **SC-006**: Every floating surface common action stays always visible and clickable, Command-K remains the app power path with no floating Command-K action of its own, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- **SC-007**: The wave `board-ledger.json` holds 006's six complete board rows for Signal, Meeting, Review, Vidshot, Answer and Indicator, set equal to the six approved `builds/audit-floating` boards, with source id and SHA-256 hash, exact viewports, region, fixture and state, route, owner, test, render path and SHA-256 hash, code SHA bound to the rendered code, Pass side-by-side decision and fixes covering R1 to R36 and all 30 findings.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| The approved Review board uses a 388 point panel while the live notch panel is 440 points wide | Keep the 388 point board proportions on the 420x184 review surface and preserve the hardware-centered notch geometry. Record the live width as a default pending operator. |
| Rewriting the notice card can change hover pause, focus or auto-dismiss | Keep the panel host, hit frames and deadline logic. Drive only the card's content through `MuesliCallNotice` and add presentation tests for hover frames, close visibility and focus. |
| The ready-state Copy button is disabled only because the fixture passes no callback | Check the fixture and controller wiring. Add `readyCopyCallback` coverage to the floating suite and render the fixture with an enabled copy closure. |
| The No-link capture change could let a mic-only recording start from an ambiguous control | Name In person and Microphone only explicitly in the no-link variant, keep Transcribe only as the sole action and assert it in tests and the 56c render. |
| The Meeting now capture block moving above the actions shifts the join target across the start boundary | Keep one ordered layout with the capture block above stable action slots, and assert action positions in before and started tests and the 56b render. |
| Component manifest parity fails if a new Muesli type is not registered or its A1 folder stays flat | Register every new or changed shared type in `components.json` with its `components/<name>/README.md` page, relative Swift and gallery symlinks, dedicated gallery PNG, README anchor and HTML id, and run `DesignSystemManifestTests` and `DesignSystemCatalogTests` in both gates. |
| The board ledger rows are missing, stale or disagree with the approved boards | Write the six rows with source and render hashes, exact viewports, bound code SHA and Pass decisions, and check them in done-check leg 10. |
| A floating surface action becomes reachable only through a shortcut or menu, or Return stops typing | Keep every common action a visible native control, add no native menu or Command-K action to the surfaces, and check them in done-check leg 11. |
| The fork branding test still looks for the retired attention copy | Update its marker to "Review needed" in the same change that replaces the copy. |
| Re-taken renders could differ by fixture copy rather than layout | Update the screenshot fixtures to the approved copy and compare every board side by side before closing. |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 8. DESIGN

The six boards in `builds/audit-floating/project/` are the visual source of truth, with the audit findings filling the states no board draws. All board colours resolve to existing theme roles: the backgrounds use `backgroundBase` and `backgroundRaised`, the selected and pill surfaces use `surfacePrimary` and `surfaceSelected`, the preview field gradient uses `listIron`, `listBorder` and `surfaceSelected`, the borders use `surfaceBorder` and `borderStrong`, the text uses `textPrimary` and `textSecondary`, primary controls use `defaultAccent` with `onAccent`, the countdown strip uses `info`, the warning and final countdown use `warningText`, and the live recording waveform uses `recording`. No new colour primitive or theme role is required unless the build finds a gap, in which case the role is added to `MuesliTheme`, `styles/mapping.md` and `tokens.json` through the token export test.

The seven shared components follow the 011 A1 layout: each has one folder `app/design-system/components/<name>/` holding a five-heading `README.md`, relative symlinks with Git mode 120000 to its implementing Swift files and its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, and a dedicated component gallery render. `components.json` sets `page` to `components/<name>/README.md`, keeps `file` target-relative and sets `gallery` to the extensionless dedicated gallery stem.

The seven shared components are: Call notice (organism, tier 2, `MuesliCallNotice` with its `MuesliCallNoticeLogic` behaviour model and named title, message, action and countdown strip slots, gallery `call-notice`), Capture mode switch (molecule, tier 1, `MeetingCaptureModeSwitch` with a named style, axes and visible Live meeting and In person segment slots, gallery `capture-mode-switch`), Meeting now overlay (organism, tier 2, `MeetingNowOverlay` with `MeetingNowLogic` and named status, title, platform, attendee, capture and action slots, gallery `meeting-now-overlay`), Notch instruction (organism, tier 2, `NotchLiveInstructionView` with its `NotchInstructionLogic` behaviour model and named header, request, review lead line, working summary, collapse and action slots, gallery `notch-instruction`), Quill answer panel (organism, tier 2, `QuillAssistantView` with `QuillAssistantLayout` and named question, answer, footer and action slots, gallery `quill-answer-panel`), Recording indicator style picker (organism, tier 2, `RecordingIndicatorStylePicker` with its `RecordingIndicatorStyleLogic` behaviour model and named header, row, radio and preview slots, gallery `recording-indicator-style-picker`) and Vidshot pill (molecule folder, tier 2, `FeedbackCapturePillView` with its `FeedbackCapturePillState` state and `FeedbackCapturePillLogic` behaviour model and named status, detail, action and discard slots, gallery `vidshot-pill`). Each follows one shared component per pattern and reuses the existing atoms and molecules: `MuesliButtonStyle`, `MuesliIcon`, `MuesliIconButtonStyle`, `MuesliDivider`, `MuesliCard`, `MuesliKeyCap`, `MuesliAvatarStack`, `MuesliSegmentedControl`, `MuesliActionPanel` and `MuesliNotice` surface roles.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. **Countdown copy**: the approved board wording replaces "Call ended. Stopping in 10 s." and the repeating second line. Singular "1 second" is used in the final second when it fits, with reserved width for the longest value. Default, pending operator.
2. **Signal-lost copy**: "Meeting signal lost" over "Recording continues even if this notice closes." with the "Stop recording" action on its own line below the message and the close control. The transcript-inactivity notice keeps its own "Is the meeting still happening?" title and uses "Stop recording". The scheduled-time-ended notice also uses "Stop recording" because it calls the same stop. Default, pending operator.
3. **Undo remaining time**: the Undo notice shows the remaining value beside Undo, for example "14 s left" with a singular "1 s left", updating once per second and never taking focus. When the notice retires, focus returns to the control focused before it appeared, else the main window. Default, pending operator.
4. **Review focus handoff**: when Working changes to review, keyboard focus moves to "Review in app" and a held Space from the former Cancel position cannot activate Dismiss. Default, pending operator.
5. **Working operation summary**: the working row shows the latest successful tool or operation summary on one truncated line beside the textSecondary spinner, falling back to the status word when no summary exists. Default, pending operator.
6. **Preview trigger**: the trigger label is "Preview state". The options stay Listening, Working, Needs approval and Complete with a check mark on the current choice in `MuesliActionPanel`. The "Visual preview · sample content · no actions are executed" caption stays visible. Default, pending operator.
7. **Overlay source copy**: Live meeting explains "Records call audio and your microphone." and In person explains "Records your microphone only.". The no-link variant shows the named In person mode with "Microphone only." and hides the unavailable Live meeting segment. Default, pending operator.
8. **Overlay action wrapping**: one ordered layout keeps the Capture block above the actions. Actions stay on one row while they fit and wrap by measured width below that. Escape closes an open action panel before the overlay. Default, pending operator.
9. **Vidshot discard control**: the recording pill shows a visible "Discard" label with help and accessibility text "Discard Vidshot and delete this recording". Hiding or dismissing the transient panel keeps the recording, which a test proves. Default, pending operator.
10. **Vidshot failure copy**: the missing-model retained branch reads "Vidshot saved without transcript" over "Transcription model isn't loaded." with "Open Vidshot". Other retained failures keep the saved-without-transcript headline with their short stage reason. A save that lost media reports the loss and omits the recovery action. Default, pending operator.
11. **Vidshot ready wiring**: when a copy callback exists, Copy is the primary action and Open the secondary one. Copy is dim only when no callback exists. Default, pending operator.
12. **Disconnected microphone cue**: a confirmed disconnected microphone shows "No microphone signal" beside a quiet waveform. The exact cue wording is a default pending operator.
13. **Picker focus ring**: the selected row uses the 2 point `defaultAccent` inset border from the board, and keyboard focus uses a separate 2 point `accentText` ring with a 2 point offset outside the row so selection and focus never look the same. Default, pending operator.
14. **Quill footer grouping**: Copy stays left. New conversation sits in the right group with a 12 point gap before Follow up so the quiet labelled reset is visibly apart from the bordered spoken action. Default, pending operator.
15. **Review panel width**: the approved 388 point panel and 420x184 surface sizing drive the rendered review state. The live notch panel keeps its hardware-centered geometry. Default, pending operator.
16. **Component names**: the seven manifest names, Swift type names, A1 folder names and dedicated gallery stems in section 8 are the shared naming default. Any rename keeps the manifest, folder, README anchor, HTML id, page and gallery stem in step. Default, pending operator.

Open questions for the operator:

- None blocking planning. Each default above is recorded so the operator can amend it when reviewing the build.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent spec**: `../spec.md`
- **Operator picks**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/operator-picks.md`
- **Audit**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-floating/AUDIT.md`
- **Design notes**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-floating/DESIGN-NOTES.md`
- **Approved boards**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-floating/project/` (`Signal`, `Meeting`, `Review`, `Vidshot`, `Answer`, `Indicator` and `canvas.json`)
- **Current renders**: `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/screens/index.md`
- **Board ledger**: `../board-ledger.json` with this child's six board rows Signal, Meeting, Review, Vidshot, Answer and Indicator
- **Design system**: `app/design-system/README.md`, `tokens/tokens.json`, `components.json`, `components/<name>/` and `DESIGN.md`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `specs/system/010-app-fork-improvements/110-design-system-conformance/`
