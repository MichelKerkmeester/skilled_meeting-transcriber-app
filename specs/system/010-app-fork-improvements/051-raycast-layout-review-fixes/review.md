---
title: "Raycast layout review fixes: independent review of 051.patch"
description: "Independent design review of the 051 review-fixes pass against the approved Raycast mockups, the Raycast Style Reference and the 047 gap list: verdict, per-gap status, new gaps and regressions ranked by visibility, and the designer claims that could not be confirmed."
importance_tier: "normal"
contextType: "review"
---
# Raycast layout review fixes: independent review of 051.patch

Read-only review. Nothing was built, run, rendered or captured, and Skilled Transcriber was not touched.

What was read:

- Code: `scratch/051.patch` (sha1 `c701a616`) applied with `git apply` to a throwaway clone of `~/transcriber-recovery/051` checked out at `31e36ad`, in the reviewer's scratchpad. `git apply --check` exited 0. All file:line references below are in that patched tree, under `transcriber-app/native/sources/native-app/` unless a path says otherwise.
- The live clone `~/transcriber-recovery/051` was mid-rebase while I read it: HEAD detached at `f9fe32b` (People), the 051 changes partly unstaged, one catalog file briefly in conflict. I did not review the rebased result; see 4.6.
- Pictures: the harness renders in `~/transcriber-recovery/051-work/after/screens/dark/` are byte-identical (`cmp`) to the PNGs the patch carries for 01, 01d, 02, 04, 07, 14, 15, 26, 46b and 46c. Pixel values below are sampled from those 1x renders (1225 x 800) with a small PNG decoder; contrast ratios are computed from sRGB luminance.
- Mockups: `~/transcriber-recovery/mockups/` PNGs and the nine side-by-sides in `~/transcriber-recovery/051-work/sbs/`.
- Style Reference: `transcriber-app/design-system/styles/raycast/DESIGN.md` (Ash `#9c9c9d`, Slate `#2f3031`, Graphite `#1b1c1e`, Coral Pulse `#ff6363` reserved for the logo diamond). Skill routing: `sk-design` compiled router returned `route` to `sk-design-md-generator`; procedure applied: none, baseline. That mode measures surfaces; I used DESIGN.md as measured truth and the mockup as the acceptance bar.

One structural fact drives the top-edge findings: the screenshot harness renders into a `.borderless` window (`tests/transcriber-tests/screenshot-reference-render-tests.swift:535`), so it has no titlebar and no top safe area. No harness picture, before or after, can show what the titlebar change does. Everything about the top edge below is from code and from the new layout test.

## 1. Verdict

**Land after fixes.**

The pass is good work. Nine of the ten top gaps are closed at the mockup's numbers, and I confirmed the numbers myself in the renders rather than from the summary: the live card footer is one line at both widths, the selection plate is `#252628` with a `#343537` top line, Ash accessories hold 5.52:1 on it, the notes rhythm measures 25 / 34 / 35 / 22 against the mockup's 25 / 33.5 / 35 / 22, the sidebar hairline sits at x 196, and the search panel is 620 wide and fits its rows.

It should not land as is, for two reasons. First, the top-edge change moves every screen's content up under the titlebar, including the ten screens that do not start with a 48 point bar, so Settings, Models, Dictionary, Shortcuts, About, Insights, Chat, Time Turner, Vidshots and the search results page start 8 points from the window's top edge in the real window. No picture shows this. Second, the fitted search panel collapses to its minimum on every keystroke, because the model clears its results on each debounced query. Both have small fixes. The rebase onto `f9fe32b` also needs a fresh gate and People pictures before it lands.

## 2. The earlier top ten gaps

| Gap (047 review) | Status | Evidence |
| --- | --- | --- |
| 2.1 Live Today card footer | **Closed** | 02 render: "● Recording  Stop ⌘." on one line at 1225. 01d render at 860: "● Live  Stop ⌘.", word kept. The pictures come from the final code: they are the patch's own bytes and the gate ran after the last source change. `meetings-today-overview.swift:445-460` |
| 2.2 Titlebar band | **Closed for bar screens, with a regression** | `dashboard-root-view.swift:100-131`: the detail ignores the top safe area beside a sidebar; the sidebar pads by the titlebar height. The new test `detailReachesTopEdge` (`window-appearance-tests.swift:445`) passed in both gates and does prove the layout geometry in a titled, full-size-content window: detail at y 0, sidebar at the titlebar height, detail at x 197. It does not prove clicks or drag (4.4), and the same change hits the non-bar screens (4.1). |
| 2.3 iCloud button | **Closed, one loss** | The button is gone from all three bars; `DashboardICloudSyncAction` (`dashboard-icloud-sync-button.swift:35-75`) is in the Meetings, Dictations and Timeline panels, with a test. Sync progress and sync errors are no longer visible anywhere on those screens (4.5). |
| 2.4 Search panel size | **Closed, with a new behavior problem** | 46b render: 620 x 256, three rows, two section headers; 620 width and the fitted height match. The 14 point radius is not possible on a system sheet (stated by the designer; agreed). The height now pumps while typing (4.2). |
| 2.5 Sidebar width | **Closed** | Graphite hairline `#1b1c1e` at x 196 in 02; "Client projects 2", "Time Turner New" fit; folder label at x 58 as in the mockup. |
| 2.6 Selection plate and accessory ink | **Closed** | Plate `#252628` (mockup `#26272a`, one step), top line `#343537` (white 7 percent over the plate, exact). Accessories, times and section headers in `listAccessory` `#9c9c9d` = Ash, a Style Reference token. Ash on `#252628` 5.52:1, on `#07080a` 7.30:1, on the live card's `#251c1c` 6.07:1. |
| 2.7 Notes rhythm and list indent | **Closed (read mode)** | 04 render, cap tops: heading to paragraph 25, paragraph to next heading 35, heading to first bullet 34, bullet pitch 22, checkbox pitch 22. Bullet glyph 27 to 30 in from the text edge (mockup about 31), text 41 in (mockup 40). `meeting-notes-view.swift:223-290` |
| 2.8 Search dates and subtitles | **Closed** | 46b: "9 Oct", "8 Oct"; repeated subtitles gone; sections Meetings then Dictations as in the mockup. Small comment and code mismatch in 4.11. |
| 2.9 Brand mark | **Closed (product call taken)** | `sidebar-view.swift:399-404`: 10 point coral diamond, 2 point corners, 45 degrees, `#ff6363`. The 047 review left this to the operator; the designer decided it. It also drops the user's menu bar icon choice from the sidebar (4.8). |
| 2.10 Timeline density | **Closed** | 14 render: one tag per row, kind carried by the glyph (`activity-list-layout.swift`, `dictationSymbol`). The Privacy switch is a Slate track with an Ash knob (`timeline-view.swift:853-891`), no longer a white capsule. |

The rest of the 047 list:

| Gap | Status |
| --- | --- |
| 2.11 Recording and edit frames | Mostly closed. 07: box gone, Graphite column hairline at x 711, notes text at x 226 (28 in, same as the read page), header at 16 as on the read page. Edit modes are full width at 28 (`meeting-detail-view.swift:817`, `:838`), but the `TextEditor` keeps its 5 point line fragment padding, so edit text starts about 33 in, a 5 point jump on toggle (4.9). |
| 2.12 Action panel surface | Closed as the 047 review allowed: 1 point `#222325` highlight inside the Slate edge (01b, y 382); fill stays Obsidian `#111214` rather than the non-token `#0d0e10`. |
| 2.13 Column shades | Not done. Reason (twenty screens paint `backgroundBase`, several owned by other designers) is fair for this pass; it should be tracked, not dropped. |
| 2.14 Agenda markdown | Closed: plain lines in 02. |
| 2.14 Pane fact pitch | Closed: Date, People, Folder at y 281, 306, 330, a 24.5 step. |
| 2.14 Search section order | Closed: fixed Meetings, Dictations, Recaps order, tested. |
| 2.14 Muted ink | Closed for list chrome (Ash). |
| 2.14 People count | Not done, "app state holds no count". People landed in `f9fe32b` as a list with its own model; re-check after the rebase whether the count is now derivable. Not confirmed either way. |
| 2.14 Key caps 10.5, zero-padded times, band cap of 5 | Not done; the reasons (negligible, locale, a busy day wraps) are acceptable. |

## 3. Are the "not done" items justified

Yes, with two caveats. Column shades (2.13) is a cross-screen change that belongs with the designers who own those screens; record it as an open item in the parent so it does not vanish. The People count was deferred on a claim that predates the People rewrite; it needs a fresh look after the rebase. The system sheet's radius and missing dim are a platform limit of `.sheet` and were already split out as a window-level decision in 047.

## 4. New gaps and regressions, most visible first

### 4.1 Pages without a search bar now start 8 points from the window's top edge (real window, from code)

- Expected: either the page keeps clear of the titlebar as before, or it gets a top bar like the list screens (the Settings mockup `settings.png` opens on a 48 point "Search settings..." bar, with the first content row below the hairline).
- App: `DashboardContentLayout` lifts every detail screen to y 0 beside a sidebar (`dashboard-root-view.swift:117`, `:121`). Screens that begin with a page title or a picker use `pageTop` = 8 points (`theme.swift:70`): `.transcriberPage()` in Dictionary, About, Shortcuts, Insights; `settings-view.swift:447` and `models-view.swift:171` pad by `pageTop`; the Chat mode switch pads 8 (`chat-terminal-page.swift:45`); Time Turner pads 32 (`time-turner-page.swift:63`); the search results tab header has no top padding. Before this pass those sat 8 points below a roughly 28 point titlebar; now "Settings" and the Models category picker sit 8 points from the top edge, level with the traffic lights in the next column, with no drag area on them.
- Why it was missed: the harness window is borderless, so the 26 to 35 pictures look the same before and after apart from the sidebar. The summary's line "The People, Settings, Models and Chat pictures changed only through the sidebar width and logo" is true of the pictures and not of the app.
- Fix: make the top lift opt-in. Pass the titlebar height down as an environment value (for example `\.dashboardTitlebarInset`) instead of zeroing it, apply it as top padding by default, and have `transcriberListSearchBar()` and the meeting detail header opt out (for example a `.dashboardReachesTopEdge()` preference the layout reads). Then the four bar screens and meeting detail keep y 0 and every other page keeps its old clearance until its own Raycast pass gives it a bar. Extend `detailReachesTopEdge` with a page that does not opt in.

### 4.2 The search panel collapses and regrows on every keystroke (from code)

- Expected: Raycast's floating panel holds its size while you type and only settles when results change.
- App: height is fitted to `model.results` (`global-search-panel.swift:336-348`, frame at `:466-468`), and a debounced query clears the results first (`global-search-panel.swift:198`: `if debounce { results = []; ... }`). Each keystroke drops the sheet to the three-row minimum (229 points) and then grows it when results arrive. Opening Command-K jumps it to the 580 cap (`:345`), although the four-row action panel needs only about 277 points (46c: panel 184 tall, 7 above the 38 point bar, under the 48 point search line).
- Fix: keep a `@State var settledHeight` and update it only when `!model.isLoading`; use it for the frame. For the action panel, size to `max(fittedHeight, searchLine + actionPanelHeight + 7 + bar)` instead of `fillsCap`, so a short list grows about 20 points rather than 324. Check the sheet animation in a real window; the spec already lists the resize as a risk.

### 4.3 Collapsed sidebar at zoom below 100 percent puts the traffic lights over the search bar (from code)

- Expected: the lights always sit over the sidebar.
- App: the collapsed sidebar is `rem(68)` (`dashboard-root-view.swift:178`), so 61 at 90 percent, 54 at 80, 46 at 67, while the lights do not scale and end around x 60 or later. With the detail now at y 0, at 80 and 67 percent the zoom light sits on the lens at the left of the search bar. Before this pass the detail sat below the titlebar, so this could not happen.
- Fix: in that layout, fall back to the titlebar clearance for the detail when the sidebar is narrower than the light block (read `window.standardWindowButton(.zoomButton)?.frame.maxX` plus 8), or floor the collapsed width at that value.

### 4.4 Clicks and drags in the top strip are unproven

- Code: the drag area is a `WindowDragGesture` in the bar's background (`list-components.swift:361`, `:367-378`), and on the meeting header (`meeting-detail-view.swift:2462`). It is macOS 15 only; the package floor is macOS 14.2 (`Package.swift:14`), where the bars give no drag. The text field fills most of the bar, so the draggable part is the 16 point side paddings and the gap around the scope chip.
- What the test proves: layout geometry only. Nothing checks that a click at y < 28 reaches the search field or the chip rather than the titlebar, that a drag on the bar's edge moves the window, or that a window on macOS 14 can still be moved from the sidebar strip (the summary says it can; that depends on whether the hosting view lets a press there move the window, which I could not confirm from code).
- Fix: before landing, a real-window check on the operator's machine: click into the search field near its top edge, open the scope chip, drag from the bar's left padding, double-click the bar's empty end, and drag from the sidebar strip. If anything fails on macOS 14, add `window.isMovableByWindowBackground = true` scoped by a custom `NSView` drag strip over the sidebar's titlebar area.

### 4.5 iCloud sync progress and errors are invisible on the list screens

- Expected (047 suggestion): command in Command-K and the state shown as a toast in the action bar.
- App: the command moved; the state did not. The old button spun while syncing and turned to `icloud.slash` on error; now an error shows only if the person opens Command-K or Settings. `DashboardICloudSyncButton` and `DashboardPageHeader` have no callers left (`dashboard-icloud-sync-button.swift:7`, `:72`).
- Fix: show a one-line action-bar notice on `iCloudBridgeState == .error` ("iCloud sync failed. Retry ⌘K"), the same slot `15c-dictations-sync-notice` already uses; delete the two dead views (keep `RotatingSyncIcon`, the iPhone bridge card uses it).

### 4.6 The rebase onto f9fe32b needs its own gate and pictures

- The patch rewrites `12-people.png`, `12-people-full.png` and `13-people-empty.png` from the old People screen; `f9fe32b` deleted `12-people-full.png`, replaced the other two and added `12b-people-action-panel.png`. Taking the patch's People pictures would resurrect the old screen.
- The gate and build logs are from the `31e36ad` base. People now uses `transcriberListSearchBar()` and the shared plate, so it inherits the top edge, drag area, Ash and the 196 sidebar untested.
- Fix: keep `f9fe32b`'s People pictures, re-render 12, 12b and 13 with the 051 code, do not restore `12-people-full.png`, and rerun the gate twice and `fork.sh build` on the rebased tree.

### 4.7 Feature tour dim misses the top strip (low)

The tour overlay hangs on the root `GeometryReader`, which still respects the safe area (`dashboard-root-view.swift:209-240`), while the detail now draws above it. During a tour the top 28 points of the detail (search bar, Models picker, the `modelLibrary` target) stay undimmed. Fix: let the overlay ignore the top safe area too and offset target frames by the same origin.

### 4.8 The sidebar logo no longer follows the user's menu bar icon (product)

Before, the sidebar mark rendered `appState.config.menuBarIcon`. Now it is always the coral diamond (`sidebar-view.swift:399`). Matches the mockup and DESIGN.md; it removes a small personalization. Operator decision; flagging because the 047 review left it open and the pass closed it silently.

### 4.9 Edit-mode text starts 5 points right of read mode (low)

`TextEditor` in the notes and transcript edit modes (`meeting-detail-view.swift:805-821`, `:826-842`) keeps AppKit's 5 point line fragment padding, so text sits about 33 in against 28 (ink at 29) in read mode. The pass already solved this for `MarkdownRichTextEditor` with `horizontalInset(forTextAt:)`; use `.padding(.horizontal, rem(23))` for the two `TextEditor`s. Live notes while recording still use the editor's 16 point body against the 13 point document; that predates this pass.

### 4.10 Timeline switch on-state knob (low)

On: white knob on an Ash track, 2.74:1, below the 3:1 non-text guideline for the knob itself. State still reads from track brightness and knob side, so this is minor. If wanted, use Mist `#e6e6e6` track with an Iron `#454647` knob, or keep as is.

### 4.11 Subtitle rule does not match its comment (low)

`global-search-layout.swift:131-138`: the comment says a subtitle is dropped when the excerpt "starts with [the title] and adds nothing past it"; the code drops it when the excerpt is a prefix of the title. An excerpt that begins with the full title and continues keeps repeating the title. Fix: when `flat` starts with the title, show the remainder after it, trimmed of punctuation, or nothing when the remainder is empty. Add the case to `subtitleRepeatsTitle`.

## 5. Contrast claims

| Claim | Result |
| --- | --- |
| Ash 5.5:1 on the plate | Confirmed: `#9c9c9d` on `#252628` = 5.52:1 (on `#07080a` 7.30, on `#040506` 7.44, on `#111214` 6.83, on the live card `#251c1c` 6.07). |
| The old plate held tertiary below 4.5 | Confirmed: `#8c8d8d` on `#313234` = 3.86:1. |
| "Ash is list chrome only; the text hierarchy keeps three steps" | Confirmed in code, with a note: `listAccessoryHex` `0x9C9C9D` duplicates `toggleAccentHex` (`theme.swift:206`, `:218`). Two names for Ash is fine, but the comment on `textPlaceholder` ("adds no fourth text gray") is now stale: there are four text grays. |
| Test `listAccessoryContrast` | Sound: it checks Ash and secondary on the plate and both page shades. |

## 6. Claims I could not confirm

| Claim | Finding |
| --- | --- |
| "Beside a sidebar the detail column now runs to the window's top edge" | Confirmed by the layout test for geometry. Click routing and drag are not tested (4.4). |
| "From macOS 15 the empty parts of those bars move the window" | From code, plausible; not observed. |
| "Before macOS 15 ... the window moves only from the titlebar strip over the sidebar" | Unconfirmed; depends on AppKit hit testing over the hosting view. |
| "The People, Settings, Models and Chat pictures changed only through the sidebar width and logo" | True of the pictures; false of the real window (4.1). |
| "Editing notes or the transcript keeps the read mode's full-width frame at 28 points, so ... leaves the text where it was" | Frame yes; text moves 5 points (4.9). |
| "Search sheet grows when Command-K opens ... Its action panel needs the room" | Partly. In 46c the action panel is 184 points tall (y 352 to 535) and ends 7 above the 38 point bar, so it needs about 48 + 184 + 7 + 38 = 277 points, more than the fitted 256. It does not need 580 (4.2). |
| AC-003 "gate and build pass" | Confirmed from `051-work/gate1.log`, `gate2.log` (2064 tests, exit 0) and `build.log` (`ok` line), on the `31e36ad` base only. |
| "The notes document sits 3 points higher than the mockup" | Not measured against the mockup's absolute position; every gap I measured matches. |
| People count "app state holds no count" | Not checked against the new People model. |

## 7. Must fix before landing

1. 4.1: keep the titlebar clearance on pages without a top bar; lift only the bar screens and meeting detail.
2. 4.2: hold the search panel height while a query loads, and size the Command-K case to fit instead of the cap.
3. 4.6: on the rebased tree, keep `f9fe32b`'s People pictures, re-render 12, 12b and 13, rerun the gate twice and the build.
4. 4.4: a real-window check of clicks and drag in the top strip on the operator's machine before the land is called done.

Should fix in the same pass (cheap): 4.3 collapsed sidebar floor, 4.5 sync error notice and dead views, 4.9 editor padding. The rest can follow.
