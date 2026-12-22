---
title: "Implementation Plan: Phase 82: today-finished-meetings-collapse"
description: "How the Today band collapses finished meetings: one pure grouping rule and local expanded state, DeepSeek logic and accessibility work, Opus medium visual design of the Finished (N) disclosure and compact rows, fixture-only renders through ScreenshotReferenceRenderTests with a synthetic CFFIXED_USER_HOME, tests, catalog and screenshot library updates, one app changelog line, and a closing /local-skilled-alignment report-only run."
trigger_phrases:
  - "today finished meetings collapse plan"
  - "phase 82 today finished plan"
  - "finished meetings disclosure plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 82: today-finished-meetings-collapse

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing |
| **Tree** | `transcriber-app/native`, built with `scripts/fork.sh` from the repository root, per `transcriber-app/AGENTS.md` |
| **Cache** | `$HOME/Library/Caches/transcriber-spm`, one channel per agent or build; never two builds into one scratch path |
| **Files** | `meetings-today-overview.swift`, `today-finished-group.swift` (new pure logic), `meetings-list-layout.swift`, `meetings-view.swift`, the two existing test files, the catalog, playbook, screenshot library and changelog |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`: `TodayOverviewTests` (`:312`), `TranscriberListSelectionTests` (`:309`), `ScreenshotReferenceRenderTests` (`:308`); then `bash scripts/fork.sh build` |
| **Checkers** | `transcriber-app/fork/conversion/check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` |
| **Testing** | Pure grouping, selection and Command-T tests in the already filtered suites; fixture-only renders in `ScreenshotReferenceRenderTests`; manual keyboard and VoiceOver pass on a dev lane |
| **Rendering** | `CFFIXED_USER_HOME` pointing at a mirrored temp tree, `TRANSCRIBER_SCREENSHOT_RENDER=1`, `TRANSCRIBER_SCREENSHOT_ROOT` set to `.../screens`, per `transcriber-app/assets/screenshots/screens/index.md:27-34` |
| **Owners** | DeepSeek for logic, state, selection, accessibility wiring, tests, docs and records; Opus medium for visual UI design and fixture render pages only |
| **Out of bounds** | The running app and its data, `meeting-notes/`, `config.json`, `local-settings.json`, `~/Library/Application Support/Skilled Transcriber`, `~/Library/Application Support/CleanShot`, and `transcriber-app/design-system/` (read only) |
| **Prerequisite** | Land or rebase the 059 next-meeting patch first; coordinate with 068 so its card action rows are untouched |

### Overview

The Today band draws every card of the day as the same full-size tile, so finished meetings with "Notes ready" compete with the one upcoming meeting (`meetings-today-overview.swift:345-369`, `:418-447`). Option A from `spec.md` section 4 is the recommendation: full cards for live, upcoming, processing and failed meetings on top; one quiet "Finished (N)" disclosure below them; collapsed by default; expanded into compact single-line rows.

The change is small in surface and precise in behavior. One pure rule splits the day's cards into active and finished, caps the expanded rows and names the Command-T target. One local state value in `MeetingsView` remembers whether the disclosure is open for the current day. One set of views draws the disclosure and compact rows with existing design-system components only. The rest of the plan proves the edge cases, updates the fixture renders and records the change.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] This packet validates with `RESULT: PASSED`.
- [ ] The operator answers Q1 to Q8 or accepts the recommended defaults recorded in `spec.md` section 10.
- [ ] The 059 next-meeting patch state is confirmed: either landed on the build base or recorded as a prerequisite rebase onto current main; its "next meeting" hint and live/upcoming target rule are the starting point.
- [ ] 068's state is confirmed: landed first, or its files and hit-routing tests are read and the visual change rebases cleanly around them.
- [ ] Baseline gate suite and test counts, three checker counts and current render picture count are captured in `W/baseline.txt`.
- [ ] Current Today renders are saved as before images from the fixture harness with a synthetic `CFFIXED_USER_HOME`, never from the real app or home.
- [ ] The tree contains no staged or committed work from this planning packet; unrelated user changes stay untouched.

### Definition of Done
- [ ] The gate passed twice from the final tree with the same suite and test totals and zero failures; any load flake reran alone and was recorded.
- [ ] `bash scripts/fork.sh build` printed its `ok` line from the final tree.
- [ ] The catalog anchor, playbook and convention checkers equal the baseline counts.
- [ ] The new fixture render pages exist for collapsed with upcoming and live, expanded, zero upcoming, many finished and narrow, and every changed existing Today page has a named reason.
- [ ] `transcriber-app/assets/screenshots/screens/index.md` and `contact-sheet.html` list the new pages and counts, generated from the render manifest with `build_index.py`.
- [ ] `TodayOverviewTests`, `TranscriberListSelectionTests` and `ScreenshotReferenceRenderTests` pass, including the 068 compatibility and 059 Command-T cases.
- [ ] Every row of `acceptance-criteria.md` is `Met` or named not done by a recorded decision.
- [ ] 068 action rows, Stop warning, capture mode control and hit routing are unchanged; no finished row shows an action row or capture control.
- [ ] The catalog, keyboard catalog, playbook MUE-268 and pending app changelog line name the change.
- [ ] CHK-092 closing `/local-skilled-alignment` report-only ran on the landed commits and its report path is in `implementation-summary.md`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### 3.1 Pure grouping and state model

Add `today-finished-group.swift` with no SwiftUI view code, holding the pure rule beside the existing `TodayOverviewLogic` model (`meetings-today-overview.swift:71-196`). The exact names are the logic owner's choice, but the contract is fixed:

| Value or function | Meaning |
|-------------------|---------|
| Finished predicate | True only for `.recorded(status)` where status is `.completed` or `.noteOnly` (Q1); false for `.live`, `.upcoming`, `.recorded(.processing)`, `.recorded(.failed)` |
| Active and finished lists | Split `TodayOverview.cards` preserving each group's existing time order; active list first, finished list second |
| Disclosure label | "Finished (N)" where N is every finished meeting, not just the expanded rows |
| Expanded rows | `finished.suffix(expandedRowLimit)` in time order, default `expandedRowLimit = 5`; the remaining `max(0, count - limit)` drives the quiet overflow line "N more in the meetings list below" |
| Toggle label and state | Collapsed shows "Finished (N)"; expanded shows the same label with an expanded value; no disclosure when N is 0 |
| Command-T target | Live card first, else the next active card with `end > now` (upcoming, processing or failed remain active), else if finished exist the latest finished row with an `expandFinished` flag, else nil |

State lives in `MeetingsView` as one local Boolean, for example `@State private var isFinishedExpanded = false`, not in `@AppStorage`, `AppState` or the config. It resets to collapsed when the drawn day changes (`overview.day`), when the view is recreated, and on relaunch (Q2). It is passed to the band and to the selection-order builder; the pure logic stays stateless and testable.

### 3.2 Selection and keyboard order

`MeetingsListLogic.order` currently maps every Today card to `.today(id)` before the day-group rows (`meetings-list-layout.swift:30-38`). Extend the item identity so the order becomes:

1. active cards as `.today(card.id)` in time order;
2. one disclosure stop, for example `.todayFinishedToggle`, when finished is non-empty;
3. expanded finished row stops only while the group is open;
4. then the existing day-group meeting rows.

`effectiveSelection` (`meetings-list-layout.swift:40-43`) already reconciles a missing stored item to the first meeting row or first Today card; keep that rule and extend it so selection never points at a hidden finished row when the group collapses. Focus restoration is a view concern: if the focused stop was a finished row that disappeared, move focus to the disclosure stop. Return on a finished row keeps the existing meeting primary action "Open meeting" (`meetings-view.swift:1090-1093`); Return or Space on the disclosure toggles expansion and does not open a meeting. One click on the disclosure toggles; one click on a finished row selects; double click opens.

### 3.3 059 next-meeting integration

After the 059 patch lands, `nextMeetingItem(in:today:now:)` chooses live, else next not-ended card, else last card (`next-meeting.patch:62828-62839`), and Command-T calls it (`:62890-62895`). 082 keeps the live and next-not-ended branches and the header "next meeting" wording (`:62856-62863`) untouched. Only the fallback changes: when no live or not-ended card exists and finished meetings exist, the resolver returns the latest finished card with an expand flag, and the Command-T handler sets `isFinishedExpanded = true` before selecting that finished row. If a day has no finished cards, the fallback remains the previous last-card behavior. The 059 tests for live, upcoming and ended-day target are kept and the ended-day expectation is adapted to the expanded finished row.

### 3.4 View composition and 068 compatibility

`TodayOverviewBand` keeps a leading active grid of `TodayCardView` instances with their existing `rowAction` / `primaryLabel`, `captureMode`, `onSetCaptureMode`, `onSelect`, `onActivate`, `onStop` props and their 068 footer buttons. The grid column rule stays for active cards only; with finished collapsed, a day that has one upcoming card draws one active card in the existing grid (minimum five columns remains the quiet-day rule, `meetings-today-overview.swift:371-387`), while the disclosure sits as a full-width sibling below the grid. The planned structure:

- `activeCardStrip`: `LazyVGrid` of active `TodayCardView` cards as today, including live, upcoming, processing and failed; no structural change inside `TodayCardView` except passing only active cards.
- `FinishedDisclosure`: one full-width quiet row, chevron plus "Finished (N)", shared button style and focus ring, toggling the local state.
- `FinishedRow`: compact single-line row with time, title, short duration, neutral `TranscriberBadge`; `TranscriberSelectionPlate` for selection and hover; accessibility element per row; no card background, no border, no action row, no capture control. No `Button` wraps the whole band. Clicking a row only selects; double click or Return runs the existing meeting primary action.
- `TodayDayLine`: unchanged geometry and spans; finished span color moves from `onAccent` (`meetings-today-overview.swift:623-629`) to a quieter existing token selected by Opus medium within `TranscriberTheme`, so active and upcoming marks stand out; still hidden from VoiceOver (`:620`).

Because finished rows are new views and not `TodayCardView`, 068's action resolver and hit routing remain untouched and no finished meeting can reach Stop or a join action. The disclosure is its own control outside the card gestures, so 068's body-selects-only rule is preserved on every full card.

### 3.5 Visual tokens and motion

Opus medium designs the disclosure and compact rows using only existing tokens: `TranscriberTheme.font`, `rem`, `TranscriberTheme.textPrimary`, `textSecondary`, `textTertiary`, `listAsh`, `backgroundHover`, `surfaceSelected`, `listHairline`, `listBorder`, `cornerSmall`, `cornerMedium`; existing `TranscriberBadge` with `.neutral` and `TranscriberTheme.textSecondary`; `TranscriberSelectionPlate`; `TranscriberButtonStyle.quiet` for the disclosure; `TranscriberMotion` with Reduce Motion for the reveal. No new color role, no new font, no change to `transcriber-app/design-system/styles/raycast/DESIGN.md` or `mapping.md`, and no `TranscriberModeStyleTests` delta.

### 3.6 Fixture renders and screenshot library

`ScreenshotReferenceRenderTests` already seeds invented meetings, pins the Today moment with `meetingsTodayNow` and refuses the real home (`index.md:25-34`, `screenshot-reference-render-tests.swift:787-826`). Add fixture pages, all with invented titles and no real names or emails, under the existing `02` Today family:

| Page id | State shown |
|---------|-------------|
| `02e-meetings-today-finished` | Morning finished meetings plus the live recording and an upcoming event; Finished (N) collapsed, full cards on top |
| `02f-meetings-today-finished-expanded` | Same or related invented day with the disclosure expanded to compact single-line rows, one selected |
| `02g-meetings-today-finished-only` | Zero upcoming meetings, several finished meetings collapsed, header next line present when a later event exists |
| `02h-meetings-today-finished-many` | More than five finished meetings, expanded capped rows and the overflow line |
| `02i-meetings-today-finished-narrow` | Narrow window, collapsed disclosure and expanded-row truncation rules |

Existing pages `01`, `01d`, `02`, `02d` and `02c` share fixtures with recorded meetings of today (`screenshot-reference-render-tests.swift:1034-1077`); regenerate them and name each intentional delta. Renders run only through the command in `index.md:27-34` with `H=$(mktemp -d)` as `CFFIXED_USER_HOME`, `TRANSCRIBER_SCREENSHOT_RENDER=1`, and `TRANSCRIBER_SCREENSHOT_ROOT="$PWD/transcriber-app/assets/screenshots"`. Afterward move the manifest out, run `build_index.py` to regenerate `index.md` and `contact-sheet.html`, and verify with its sibling checker (`check_set.py`).
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Baseline, prerequisites and decisions (logic owner, DeepSeek)

Capture gate, checker and render baselines in `W/baseline.txt`. Confirm whether 059's next-meeting patch has landed; if not, the build starts by rebasing and landing it onto current main (it is queued for Wednesday) and records the new base. Confirm 068's state and ownership boundary. Record Q1 to Q8 answers or accepted defaults in `spec.md`. Save the before renders of the current Today pages from the fixture harness. No app code changes in this phase.

**Concrete first tasks**: T001 baseline, T002 prerequisite recheck, T003 Q1 to Q8 record, T004 before renders (detailed in `tasks.md`).

### Phase 1: Logic and state (logic owner, DeepSeek)

Add `today-finished-group.swift` with the finished predicate, active/finished split, disclosure count and label, five-row cap and overflow count, and the Command-T target with its expand flag. Add tests for every status and edge case in `TodayOverviewTests`. Extend `MeetingsListLogic` selection order with the disclosure and expanded row stops, and adapt 059's `nextMeetingItem` fallback. Wire local collapsed state into `meetings-view.swift`, pass it through `todayBand`, reset it on a day change, and handle Command-T expansion. Add accessibility labels, values, hints and focus restore. Verify 068's hit-routing tests still pass without edits to its action rows.

### Phase 2: Visual design (visual owner, Opus medium, visual UI only)

Design and build the disclosure row and the compact expanded rows in `meetings-today-overview.swift` within the existing tokens and shared styles; no logic, state, controller or test-logic edits. Active cards, typography and grid keep their current look. The disclosure is one quiet full-width line with chevron, count and interactive hover, pressed and focus feedback; expanded rows use the single-line list rhythm with time, title, short duration and neutral badge, the shared selection plate, and graceful truncation at narrow widths. Draw finished day-line spans quieter while keeping all spans and the coral now tick. Confirm Reduce Motion behavior. Record measurements and token choices in `W/visual-notes.md`.

### Phase 3: Fixture-only screenshot renders (visual owner, Opus medium; harness verification by logic owner)

Add invented fixture states and the five new render pages to `screenshot-reference-render-tests.swift`: collapsed with upcoming and live, expanded with selection, zero upcoming, many finished with overflow, and narrow. Update existing Today fixture pages where finished cards now collapse. Run `ScreenshotReferenceRenderTests` through the documented command with a synthetic `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_RENDER=1`, verify the log's `wrote N pictures` line and the refusal of the real home, and review the new pages beside the before renders. No real meeting, person or email may enter fixtures or images.

### Phase 4: Tests, accessibility and integration (logic owner, DeepSeek)

Expand `TodayOverviewTests` and `TranscriberListSelectionTests` for the grouping rule, the expanded cap and overflow line, zero-upcoming and all-finished states, the just-ended live to processing to completed path, selection reconciliation and focus return, the disclosure toggle actions, the 059 Command-T rule with live, upcoming and only-finished days, and 068 action rows untouched. Run the changed suites, then a manual keyboard and VoiceOver pass on a dev lane using disposable invented data: arrow through the band, toggle with Return and Space, play with selection, confirm collapsed rows are not read, check focus return and Command-T fallback. Do not touch the real library.

### Phase 5: Docs, screenshot library and app changelog line (logic owner, DeepSeek; visual review by Opus medium)

Update `today-overview.md` (groups, disclosure, expansion, zero upcoming, many finished, just ended, day line, source files), `meetings-list-keyboard.md` (selection stops, disclosure toggle, Command-T fallback matching 059 wording), `feature-catalog.md` only if its one-line Today row needs the finished group, and playbook MUE-268 with steps for collapsed, expanded, only-finished and Command-T. Move the new renders into `app/assets/screenshots/screens/dark/`, regenerate `index.md` and `contact-sheet.html` from the manifest with `build_index.py`, and verify counts and links. Add one pending app changelog line in the next version file (`app/changelog/v0.1.1.0.md`, unless the next pending file has moved). Run the three checkers and compare with the baseline.

### Phase 6: Gate, build and closing alignment (logic owner, DeepSeek)

Run the full gate twice from the final tree, run `bash scripts/fork.sh build`, record both logs and the delta against baseline, validate the packet with `validate.sh --strict`, and close every acceptance criterion. After the work lands and is committed by the landing owner, run `/local-skilled-alignment` report-only from the repository root on the landed commits (CHK-092 style, after 075's Swift support exists), fix or record every P0 and P1 finding, and keep the report path in `implementation-summary.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Extend the existing filtered suites; do not add a new suite unless a file has no home. `TodayOverviewTests` and `TranscriberListSelectionTests` are already in `scripts/fork.sh` `TEST_FILTERS` (`:312`, `:309`), and `ScreenshotReferenceRenderTests` is at `:308`.
- Pure grouping tests: each `MeetingStatus` maps to finished only for `.completed` and `.noteOnly`; live and upcoming are active; active and finished preserve time order; no disclosure when finished is empty; zero upcoming with finished yields the collapsed disclosure; seven finished gives collapsed count 7 and expanded five most recent rows plus two remaining; just-ended status progression.
- Selection tests: collapsed order active cards then disclosure then list rows; expanded order includes finished rows in time order between disclosure and list rows; hiding selected or focused row reconciles selection and focus; Return on disclosure toggles, Return on a finished row opens, one click selects.
- Command-T tests with 059 rule: live card selected; next not-ended card selected; only-finished day expands group and selects latest finished row; hidden band returns nil.
- Compatibility tests: 068 resolver and hit-routing tests stay green; finished rows expose no row action and no capture mode; active card props and capture control unchanged.
- Render checks: five new pages exist and are non-blank; changed existing pages have named diffs; index and contact sheet counts match actual files.
- Manual pass on a dev lane: keyboard and VoiceOver walkthrough with invented disposable data and no real library access; record each key and spoken result in `W/manual-after.md`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The 059 next-meeting patch `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scratch/next-meeting.patch`, rebased onto current main and landed first; its target rule and tests are the base for Q7.
- Packet 068-today-card-click-actions for the full-card action rows and hit routing; sequencing after 068 or a clean rebase with its tests green.
- Packet 062-capture-mode-switch read-only for the capture mode control on full cards.
- Packet 064-meeting-now-overlay read-only for scope boundaries and `TodayEventPrimary` rules shared with the Today band.
- `TranscriberTheme`, `TranscriberBadge`, `TranscriberSelectionPlate`, `TranscriberButtonStyle` and `TranscriberMotion` from the existing design system and control styles; no design-system file edits.
- `ScreenshotReferenceRenderTests` and the synthetic `CFFIXED_USER_HOME` command in `transcriber-app/assets/screenshots/screens/index.md:27-34`; `build_index.py` and `check_set.py` from the screenshot packet scratch folders (037/039).
- `scripts/fork.sh` `TEST_FILTERS` and build command; the three checkers in `transcriber-app/fork/conversion/`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No stored field, setting, schema, migration or data change is made. If the build lands and must be undone, revert the phase commits in reverse order. The visual views and the pure grouping rule are separable: reverting the view change while keeping the pure rule leaves the band drawing as today, and reverting both restores the original `TodayOverviewBand` and `MeetingsListLogic.order` without touching the store, the 068 action rows or the 059 next-meeting patch. Regenerated screenshots and the index return to their previous versions through the same revert; no user data exists only in the new images.
<!-- /ANCHOR:rollback -->
