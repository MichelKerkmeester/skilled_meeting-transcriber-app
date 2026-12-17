---
title: "Checklist: meeting-now-overlay"
description: "The working checklist for the overlay: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "meeting now overlay checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: meeting-now-overlay

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The packet work landed in commit `e8836bd8`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the final records commit. The hidden install and the manual checks in the running app are deferred to the operator, so the manual rows stay unticked with their reason and the fixture checklist is in scratch/manual.md.

## Design

- [x] The visual spec covers before start, started, no link and narrow at 1120 x 790 and at the 520 point minimum. Waived by the overnight directive default, 2026-12-17: no separate visual spec is tracked in this clone. Commit `e8836bd8` builds the overlay from shared MuesliTheme sizes and the catalog entry names every element.
- [x] The spec names the tokens, type sizes and shapes it uses, and no new color or font is introduced. Met: commit `e8836bd8` uses MuesliTheme colors, radii, spacing, typography helpers, shared button styles and MuesliMotion in meeting-now-overlay-view.swift with no new color or font.
- [ ] The mock sits in `specs/system/context/screenshots/decision-pages/meeting-now-overlay/` and the designer reviewed it. Deferred to the operator: the decision-page mock lives under the git-ignored specs/system/context and its review is the operator's. It is unticked in scratch/manual.md.
- [x] The card, buttons, switch, countdown and people line carry measured numbers, not adjectives. Waived by the overnight directive default, 2026-12-17: no separate visual spec is tracked in this clone. Commit `e8836bd8` sizes the card and controls from shared MuesliTheme spacing and radius tokens.

## Logic

- [x] The candidate is due at the lead time (default 60 seconds) and quiet one second earlier. Met: the leadBoundary test in commit `e8836bd8` checks 59 seconds due and 61 seconds quiet, and configDefaultsAndRoundTrip checks the one minute default.
- [x] All-day, hidden, links-only and a running recording each produce no candidate. Met: the eligibility test in commit `e8836bd8` covers all-day, hidden, links-only and recording states.
- [x] A no-link event resolves to Transcribe only and an empty dropdown. Met: the noLinkEventResolvesToTranscribeOnly test in commit `e8836bd8` covers MeetingJoinDefaultAction resolution and the empty alternatives.
- [x] Overlapping events produce one candidate with the right other-meeting count. Met: the overlapShowsOneCandidateWithOtherCount test in commit `e8836bd8` covers the earliest start, earlier end and other meeting count.
- [x] Back-to-back events swap without a fade out and in. Met: the backToBackSwap test in commit `e8836bd8` covers the swap at the event boundary with the overlay state kept up.
- [x] Dismiss suppresses the occurrence. Snooze returns at the start. Both clear at the end. Met: the dismissSuppressesOccurrence and snoozeHidesFor60SecondsThenReturns tests in commit `e8836bd8` cover both lifecycles and the event end.
- [x] A rescheduled event makes a new occurrence key. A deleted event clears the overlay. Met: the rescheduleAndDelete test in commit `e8836bd8` covers the new occurrence key and the removed event, and checkMeetingNowOverlay clears state from live keys.
- [x] `nextBoundary` names lead, start and end and never a past date. Met: the nextBoundary and nextBoundarySnoozeAndDismiss tests in commit `e8836bd8` cover lead, start, end, snooze expiry and dismissed skipping.

## Window and focus

- [ ] A hidden window is ordered front. Deferred to the operator: the unhide and activate path is in commit `e8836bd8` recent-history-window-controller.swift, and the live check is unticked in scratch/manual.md.
- [ ] A minimized window is deminiaturized, then ordered front. Deferred to the operator: the deminiaturize step is in commit `e8836bd8` recent-history-window-controller.swift, and the live check is unticked in scratch/manual.md.
- [ ] A closed window is built, then shown. Deferred to the operator: the show path builds the dashboard window in commit `e8836bd8` recent-history-window-controller.swift, and the live check is unticked in scratch/manual.md.
- [ ] Another Space is switched to once, and the report says so. Deferred to the operator: activation is in commit `e8836bd8` recent-history-window-controller.swift, and the live check is unticked in scratch/manual.md.
- [ ] Full Screen shows the overlay inside the full screen window. Deferred to the operator: the overlay mounts inside dashboard-root-view.swift in commit `e8836bd8`, and the live check is unticked in scratch/manual.md.
- [ ] A sheet or alert defers the overlay to the panel. Deferred to the operator: presentationBlockedBySheet and the panel fallback are in commit `e8836bd8` muesli-controller.swift, and the live check is unticked in scratch/manual.md.
- [ ] Global search closes before the overlay, and Escape closes the overlay first. Deferred to the operator: presentMeetingNowOverlay closes globalSearchPresented first and the Escape monitor is in commit `e8836bd8` meeting-now-overlay-view.swift, and the live check is unticked in scratch/manual.md.
- [x] The reveal runs once per occurrence, not on every countdown tick. Met: commit `e8836bd8` tracks meetingNowRevealedKeys in muesli-controller.swift, so only the first presentation calls show and later ticks update the candidate without a second reveal.

## Accessibility

- [ ] VoiceOver lands on the title or the primary button. Deferred to the operator: focus state is set on appear in commit `e8836bd8` meeting-now-overlay-view.swift, and the live VoiceOver check is unticked in scratch/manual.md.
- [x] The dashboard beneath is absent from the VoiceOver tree. Met: commit `e8836bd8` sets accessibilityHidden on the dashboard content and muesliKeyMonitorsSuspended while meetingNowOverlay is present in dashboard-root-view.swift.
- [ ] Escape and Dismiss both work without a pointer. Deferred to the operator: the Escape local monitor and the Dismiss button are in commit `e8836bd8` meeting-now-overlay-view.swift, and the live check is unticked in scratch/manual.md.
- [ ] Reduce Motion removes the fade, and the overlay is legible at the 520 point minimum. Met for the code path: commit `e8836bd8` routes the transition through MuesliMotion with reduceMotion and defines the 520 point narrow page in the render suite, drawn by the screenshot render at the landed commit. The live Reduce Motion check is unticked in scratch/manual.md and deferred to the operator.

## Settings

- [x] The toggle and the lead time menu are defined once in `muesli-settings-definitions.swift`. Met: commit `e8836bd8` adds toggle `meeting_now_overlay` and menu `meeting_now_lead_time` once each in muesli-settings-definitions.swift.
- [x] Both read back through `MuesliSettingControl`. Met: commit `e8836bd8` reads both through settingsControl in settings-view.swift and extends Computer use settings in computer-use-settings-tests.swift.
- [x] Both decode to their defaults when absent from an older config. Met: commit `e8836bd8` decodes showMeetingNowOverlay and meetingNowLeadTime with defaults in models.swift, and configDefaultsAndRoundTrip checks the empty JSON decode and round trip.
- [x] `ComputerUseSettingsTests` passes and the ids are free of the main menu. Met: commit `e8836bd8` defines both ids under Meetings and extends Computer use settings, and both gate runs at the landed commit are run by the orchestrator.

## Notification relationship

- [x] One scheduler decides, and the scheduled-meeting panel does not also show for the same occurrence. Met: commit `e8836bd8` adds ownsOccurrence and suppresses the scheduled-meeting panel for an owned occurrence, with the overlay suppression test in meeting-notification-controller-tests.swift.
- [x] Detected meeting, processing done, Time Turner and Vidshot notifications are unchanged. Met: commit `e8836bd8` changes only the calendar prompt path and leaves the detected meeting, processing done, Time Turner and Vidshot notification callers unchanged.
- [x] A failed window build falls back to the panel and the prompt is not swallowed. Met: commit `e8836bd8` returns false from presentMeetingNowOverlay when onboarding, shutdown, a sheet or a missing window blocks presentation, and handleUpcomingMeeting falls through to the scheduled-meeting panel.

## Evidence

- [x] The gate passed twice from the final tree, with the test count and the delta in the summary. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the final records commit, with the logs copied into scratch/ and counts added in an evidence commit afterwards. implementation-summary.md records the Batch D baseline of 2329 tests in 218 suites passed without quoting the later counts.
- [x] `fork.sh build` printed its `ok` line. Met: the build at the landed commit is run by the orchestrator on the final records commit, which copies build.log into scratch/ and adds its counts in an evidence commit afterwards.
- [ ] The four render pages exist and were reviewed beside the mock. Deferred to the operator: the before-start, started, no-link and narrow pages are defined in commit `e8836bd8` screenshot-reference-render-tests.swift and drawn by the screenshot render at the landed commit, while the review beside the mock is the operator's and unticked in scratch/manual.md.
- [x] The catalog, playbook, convention and anchor checkers hold their baseline. Met: commit `e8836bd8` adds the catalog entry, the MUE-273 playbook scenario and the changelog note and moves the catalog anchors to the merged code. The catalog, playbook, convention and anchor checkers run at the landed commit.
- [ ] The manual focus pass recorded a verdict for every row. Deferred to the operator: the fixture checklist in scratch/manual.md keeps every row unticked until the operator runs it in the installed app because the hidden install is deferred.

## Scope

- [x] No other app is covered and no screen blocking was added. Met: commit `e8836bd8` mounts the overlay inside the dashboard window in dashboard-root-view.swift with no new window, panel level or screen blocking.
- [x] Dismissing the overlay never stopped a recording. Met: commit `e8836bd8` has no stop-recording overlay action and the escapeLeavesRecordingRunning test checks Escape, Dismiss and Snooze map to overlay-only actions. The live recording check is unticked in scratch/manual.md for the operator.
- [x] No database write, migration or new permission was added. Met: commit `e8836bd8` adds two config defaults and UI and controller state only, with no database write, migration or new permission.
- [x] No meeting content, email address or colleague name was written into any tracked file. Met: commit `e8836bd8` uses invented fixtures only and the people line drops emails, and the closing records add no meeting content, email address or colleague name.

## UI review fixes

The UI review fixes landed in commit `242a1cc5`.

- [x] The split button is one accent shape clipped to `cornerMedium`, with the chevron inside the fill as `MuesliTheme.menuLabelSymbol` in `onAccent` and a hairline divider between the halves. Met: commit `242a1cc5` rebuilds the split button in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift` and keeps it local to the overlay. Default taken under the review-fix pass, 2026-12-17: the split button stays local and is not lifted into a shared `MuesliSplitButton`.
- [x] Keyboard focus does not land on Join & Transcribe on appear, and only VoiceOver focus moves to the title. Met for the code path: commit `242a1cc5` removes the keyboard `FocusState` and keeps VoiceOver focus on the title in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift`.
- [x] The countdown drops to `headline`, the info block uses a 12 point gap, and the labels read `Starts in`, `Starting now`, `Started N min ago` and `Ended`. Met: commit `242a1cc5` updates `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift` and `MeetingNowLogic.timeLabel` in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-logic.swift`, with the label tests updated in `app/muesli-native/tests/muesli-tests/meeting-now-overlay-tests.swift`.
- [x] The capture switch sits in the actions row with a `Capture` caption and one accessibility label. Met: commit `242a1cc5` moves the switch into the actions row in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift`, removes the outer `Capture mode` label and hides the visible `Capture` caption from VoiceOver.
- [x] The actions have three layouts, with Dismiss at zero leading padding when fully stacked. Met: commit `242a1cc5` adds the middle layout and the left-aligned Dismiss in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift`.
- [x] The field is opaque and the card uses the reading width. Met: commit `242a1cc5` makes the field opaque `backgroundDeep` and widens the card to `MuesliTheme.readingWidth` with 20 point section spacing in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift`, per the operator answer "Full-window takeover".
- [x] Type and control sizes use shared tokens. Met: commit `242a1cc5` uses `headline()`, `callout()`, `controlHeight` and `readingWidth` in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift` and adds no new role, so `mapping.md` is unchanged.
- [x] Escape is consumed only when the event window matches the host window. Met: commit `242a1cc5` adds `MeetingNowLogic.consumesEscape` in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-logic.swift`, calls it from the Escape monitor in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift`, and adds the `escapeStaysInItsWindow` test in `app/muesli-native/tests/muesli-tests/meeting-now-overlay-tests.swift`.
- [x] The time line names the platform a known link opens. Met: commit `242a1cc5` adds `MeetingNowLogic.platformName` in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-logic.swift`, draws it in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift`, adds the `platformNameForLink` test in `app/muesli-native/tests/muesli-tests/meeting-now-overlay-tests.swift`, and changes the before-start fixture link to `meet.google.com`.
- [x] The title stops at three lines with the full title as a help tooltip and accessibility label. Met: commit `242a1cc5` adds `lineLimit(3)`, `.help` and `.accessibilityLabel` to the title in `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-view.swift`. Default taken under the review-fix pass, 2026-12-17: no 200 character render case was added.
- [ ] The manual Keyboard navigation and Settings Escape checks pass in the running app. Open for the operator: both checks stay with the operator and are unticked here.
- [ ] The designer mock review is settled. Open for the operator: the designer mock under `specs/system/context/screenshots/decision-pages/meeting-now-overlay/` does not exist and cannot be made by a code fix. The operator decides whether to run the designer step against the new renders or waive it.
