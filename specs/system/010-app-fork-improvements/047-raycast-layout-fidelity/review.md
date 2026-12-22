---
title: "Raycast layout fidelity review of 31e36ad"
description: "Independent design review of the fidelity pass against the approved Raycast mockups and the Raycast Style Reference: per-screen verdicts, ranked gaps with values and fixes, regressions, and unconfirmed audit claims."
importance_tier: "normal"
contextType: "review"
---
# Raycast layout fidelity review of 31e36ad

Read-only review. Nothing was built, run, rendered or captured. Every app value below comes from the committed harness renders (`~/transcriber-recovery/047-work/after2/`, byte-identical to the screenshots committed in 31e36ad, checked with `cmp` for 01, 01b, 02, 04, 04b, 06, 14, 15, 46, 46b) or from the source at 31e36ad. Mockup values come from `~/transcriber-recovery/mockups/proposal/index.html` CSS and from pixels of the 2x mockup PNGs.

Method notes:

- Scale. Mockup PNGs are 980 x 640 pt at 2x. Harness renders are 1225 x 800 pt at 1x (sidebar rows step 29 px, action bar 38 px, search hairline at y 47). The `sbs-final` images scale all three panes to one height, which makes the app look smaller than it is. Every comparison here was redone at one point scale (crops in the reviewer's scratchpad).
- Skill routing. `sk-design` routed to `sk-design-md-generator` (compiled router, `action: route`). That mode measures surfaces; for an implementation check its `references/sk-code-handoff.md` rule applies: locked values stay exact, and where the build cannot honor one it raises the conflict. Procedure applied: none, baseline. The mockup is the acceptance bar per the designer brief. Where a mockup value is not a Style Reference token it is flagged, because DESIGN.md does not pin it.
- Real window. Harness renders show no title bar, a 1225 pt window and no player on 04. Those items are judged from code and marked "from code".

## 1. Verdict per screen

| Screen | Verdict | Why |
| --- | --- | --- |
| Meetings list with Today band | close | 48 pt search bar, 36 pt rows, 13 pt titles, 330 pt pane, 38 pt bar, one-row band and 4 pt day line all match. Held back by the broken live-card footer in the committed pictures, the brighter selection plate and the iCloud button. |
| Meetings action panel | close | 330 pt, 12 pt radius, filter on top, 32 pt rows, Return cap on the highlighted row, deep shadow all match. Fill, inset highlight and selection color differ. |
| Meeting detail (notes) | partly | Header line is right (48 pt, crumb, 14 pt title, meta, switch). The document, which is most of the screen, keeps a different vertical rhythm and no list indent. In a real window the titlebar band remains (from code) and edit mode snaps back to a centered column (from code). |
| Dictations | close | Statline, 56 pt time column, one tag per row, tip toast, Paste to front app all match. Gaps are the shared ones (selection, iCloud button, sidebar). |
| Timeline | partly | No dedicated mockup; judged against the Dictations mockup and option A. Two chips per row (app plus kind) and a control-heavy statline make it denser and brighter than the mockup language. |
| Global search panel | partly | Grouping, 48 pt field, scope chip and Close hint match. The panel is a fixed 780 x 580 window with most of it empty, dates are long, and subtitles repeat titles. |
| Sidebar (all screens) | partly | 28 pt rows, 13 pt labels, sentence-case headers, App order match. Width is 240 pt against 196, and the brand mark is a gray glyph against a coral diamond. |
| Real window chrome | partly (from code) | The gray title strip is gone, but content still respects the top safe area, so a blank titlebar-height band sits above the search bar and the detail header. |

## 2. Remaining gaps, most visible first

Colors are sampled pixels unless marked CSS. "File:line" is at 31e36ad under `transcriber-app/native/sources/native-app/`.

### 2.1 Live Today card footer wraps "Stop" (committed pictures)

- Mockup: footer row "● Recording" tag then "Stop ⌘." on one line (CSS `.mc .ft`, gap 6 px, 11 px text).
- App, committed pictures: "Sto / p" on two lines at 1225 pt (`02-meetings-today.png`), and a vertical "S t o p" column at 860 pt (`01d-meetings-narrow.png`).
- File: `meetings-today-overview.swift:448-489` (`footer`, `liveFooter`).
- Status: the `ViewThatFits` fallback and `.fixedSize()` on the label are in the committed code, but `compile-final.log` shows `meetings-today-overview.swift` was recompiled at 09:42, after the 09:35 render that produced every committed picture. The fix is unrendered and unproven; the repo's reference screenshots show the broken state.
- Fix: re-render 01b, 01d, 02, 02b, 02c from 31e36ad and recommit them. If the narrow card still overflows, drop the badge text to "● Live" before dropping the word "Stop", so the Stop key cap never sits alone.

### 2.2 Blank titlebar band above the search bar and detail header (from code)

- Mockup: the 48 pt search bar starts at the top edge of the content column; nothing above it.
- App: `window.titlebarAppearsTransparent = true` with `.fullSizeContentView`, but only the column backgrounds ignore the top safe area. The comment says "the controls stay below the titlebar". So the content column starts about 28 pt down, leaving an empty strip of `#07080a` across the whole main column above the search bar, and the hairline sits near y 76 instead of y 48.
- Files: `dashboard-root-view.swift:105-118` (backgrounds only take `.ignoresSafeArea(.container, edges: .top)`), `recent-history-window-controller.swift:209-210`.
- Fix: let the detail column itself ignore the top safe area so the 48 pt bar sits at y 0 and its center (y 24) lines up with the traffic lights; keep the sidebar content below the lights by giving the sidebar header a top inset equal to the titlebar height (or place the logo row to the right of the lights). Add a window drag area to the empty part of the search bar (`WindowDragGesture` or `NSWindow.isMovableByWindowBackground` scoped to the bar) so the window stays draggable.

### 2.3 iCloud sync button in the search bar

- Mockup: the bar holds the lens, the field and one scope chip (`.drop`: 12 px, `#111214` fill, 1 px `#2f3031`, radius 6). Nothing else.
- App: a 34 pt circle with a 20 pt semibold cloud glyph and a ring at the right end of the bar on Meetings, Dictations and Timeline. It is the largest and brightest control in the top row.
- Files: `meetings-view.swift:641`, `dictations-view.swift:186`, `timeline-view.swift:194`; size in `dashboard-icloud-sync-button.swift:70-86`.
- The audit lists it as kept on purpose. Fix: move "Sync with iCloud" and "Set up iCloud sync" into each screen's Command-K panel and show sync state as a toast in the action bar; if a visible control must stay, draw it as a bare 14 pt glyph in `textTertiary` with no ring, the same weight as the lens.

### 2.4 Global search panel size

- Mockup: `.float` 620 pt wide, height fits its content (about 370 pt for 6 rows), 14 pt radius, `#0b0c0e` fill, `#2f3031` edge, over the dimmed main window.
- App: a fixed 780 x 580 pt window (`46b`: three results, then about 330 pt of empty panel above the bar).
- File: `global-search-panel.swift:450-451`.
- Fix: width `rem(620)`; height from content, clamped between the field plus bar plus three rows (about 48 + 38 + 3 x 36 + headers) and the current 580 cap. Radius 14. The dim (audit S5) is a separate window-level decision; size is not.

### 2.5 Sidebar width

- Mockup: `.side` 196 pt (measured vline at x 196).
- App: 240 pt (measured vline at x 240). Every screen.
- File: `dashboard-root-view.swift:164` (`rem(240)`), default at `:85`.
- Fix: `rem(196)`. Row labels are 13 pt and counts sit right-aligned, so 196 holds "Client projects 2" with room; check the folder child indent and the "New" badges at 196.

### 2.6 Selection plate color, and a contrast regression it now causes

- Mockup: `.row.sel` `#26272a` with `inset 0 1px 0 rgba(255,255,255,.07)`, radius 7 (CSS; pixel `#26272a`).
- App: `#313234` (pixel), built from Obsidian plus a 15 percent Mist tint and a white lip, radius 7. Visibly brighter on list rows, panel rows and the Today row.
- File: `list-components.swift:186-195` (`TranscriberSelectionPlate`).
- Regression: this pass moved row text accessories (times, durations) to `textTertiary` `#8c8d8d` (`list-components.swift:302-307`). On `#313234` that is 3.86:1, below 4.5:1 (computed from sRGB luminance). Before the pass they were `textSecondary`.
- Fix: fill the selected plate with `surfaceSelected` `#252628` (an existing token, 1 step from the mockup's `#26272a`) plus a 1 pt top inset line of white at 0.07. `#8c8d8d` on `#26272a` is 4.49:1, still a hair short, so also set row accessories to Ash `#9c9c9d` (the mockup's `--ash`, a Style Reference token): 5.44:1 on `#26272a`, 7.3:1 on `#07080a`.

### 2.7 Meeting notes rhythm and list indent

- Mockup (CSS `.doc`): 13 px text at line-height 1.55 (about 20 pt), `h5` 14/600 with 14 pt top and 4 pt bottom margin, `ul` with the browser default 13 pt top and bottom margin and 40 pt left padding, `li` 2 pt margin. Measured at 1x: heading to its paragraph 25 pt, heading to its first bullet 33.5 pt, paragraph to the next heading 35 pt, bullet pitch 22 pt, bullet glyph about 31 pt in from the text edge.
- App (04, measured): heading to paragraph 20 pt, heading to first bullet 20 pt, paragraph to next heading 43 pt, bullet pitch 20 pt, bullet at 6 pt in, text at 22 pt in. Headings hug their content and sections drift apart, the opposite of the mockup. Checkboxes sit flush left with no bullet.
- Files: `meeting-notes-view.swift:27` (`LazyVStack` spacing 4), `:57-58` (blank line adds an 8 pt spacer), `:68-72` (`##` top padding 10), `:116-146` (`listRow`, bullet column 14 pt, no leading inset).
- Fix, page-edge mode only: blank-line spacer 0; `##` headings `.padding(.top, rem(14)).padding(.bottom, rem(4))`; a list block's first row `.padding(.top, rem(9))` and last row `.padding(.bottom, rem(9))` (with the 4 pt stack spacing that gives 13); list rows `.padding(.leading, rem(26))` so the text starts 40 pt in; row spacing 2 pt plus `lineSpacing` 3. Re-measure against the four numbers above.

### 2.8 Search result dates and duplicated subtitles

- Mockup: date accessory "9 Oct" (no year, no time); subtitle is an excerpt around the match ("...agreed to ship the Quillet beta on Friday...").
- App: "9 Oct 2025 at 10:53"; on meeting rows the subtitle repeats the title ("Vantor budget review  Vantor budget review"), and the dictation row's subtitle repeats its own title text.
- Files: `global-search-layout.swift:105-108` (date style), `:113` (subtitle is the raw excerpt).
- Fix: `Date.FormatStyle().day().month(.abbreviated)`, adding `.year()` only outside the current year. Drop the subtitle when the excerpt equals the title or the title is a prefix of it.

### 2.9 Brand mark color

- Mockup: a 10 pt coral `#ff6363` diamond (CSS `.logo i`, rotated square, radius 2). DESIGN.md reserves Coral Pulse for "the logo diamond".
- App: the Skilled Transcriber glyph in `accentText` (Mist family gray).
- File: `sidebar-view.swift:409`.
- The audit keeps the Skilled Transcriber logo on purpose. Keeping the glyph is reasonable; its color is not a brand-shape question. Fix: tint it `TranscriberTheme.recordingFill` (`#ff6363`). Note the Skilled Transcriber extension also uses coral for live state; the logo sits apart from any status, so the two readings do not collide. This one is a product decision for the operator.

### 2.10 Timeline row density

- Mockup language (Dictations mock, option A): one gray tag per row at most (`.tag.n`, 10.5 px, `#b4b4b5` on `#1b1c1e`).
- App (14): every row carries the source tag plus a "Meeting" or "Dictation" kind chip, so the right edge is a column of paired chips; the statline adds Apps, Privacy with a bright white switch, and a sort menu.
- File: `timeline-view.swift` (row accessories and statline; the kind is already shown by the row glyph, mic or people).
- Fix: drop the kind chip; the leading glyph already says the kind. Move Privacy into Command-K or draw the switch in the Style Reference's off-state gray (`#2f3031` track) rather than a white capsule.

### 2.11 Recording side-by-side and edit modes still use the old page frame (from code plus render 07)

- Mockup: no recording mockup; the detail mockup sets the language: 16 pt header inset, 28 pt document inset, full width, hairlines rather than boxes.
- App: the live notes sit in a box with a 1 pt white 19 percent border at about 41 pt from the column edge, under a header that now starts at 16 pt, so the two left edges no longer line up (07: header x 257, box x 281). Note editing and transcript editing still use `pageMaxWidth` 960 centered with the 32 pt `pageInset`, so on a wide real window entering edit mode jumps the text from a full-width 28 pt inset to a centered column.
- Files: `meeting-detail-view.swift:640-648` (bordered notes box), `:795-804` and `:815-824` (edit modes).
- Fix: in edit modes use the same `.padding(.horizontal, rem(28))` full-width frame as the read mode at `:890-895`; in the recording layout replace the bordered box with a `listHairline` column divider and align its text to the 28 pt document inset.

### 2.12 Action panel surface

- Mockup: `.panel` fill `#0d0e10`, `inset 0 1px 0 rgba(255,255,255,.07)` (pixels: `#2f3031` edge then `#1e1f20` highlight rows).
- App: fill `#111214`, no inset highlight.
- File: `list-components.swift:683-691`.
- `#0d0e10` is a mockup value, not a Style Reference token (between Ink and Obsidian). Fix: add the 1 pt white 0.07 top inset line (cheap, visible); keep `#111214` unless the operator wants a new token.

### 2.13 Column shades inverted

- Mockup: sidebar `#07080a`, content `#000000` (pixels).
- App: sidebar `#040506`, content `#07080a` (pixels).
- Files: `dashboard-root-view.swift:105`, `:110-115`.
- DESIGN.md: "Use #040506 as the only page background". The mockup's `#000` is not a token. Fix that honors both: content `backgroundDeep` `#040506`, sidebar `backgroundBase` `#07080a`. Low visibility (3 levels), but it flips which column reads as raised.

### 2.14 Smaller items

| Item | Mockup | App | File | Fix |
| --- | --- | --- | --- | --- |
| Pane agenda shows raw markdown | plain lines "Launch checklist / Store page copy / Screenshots" | "- Store page copy", "- Screenshots" with dashes | `meetings-list-layout.swift:328-336` | strip list markers or render with the notes view's list row |
| Pane key grid pitch | 12 px text, 6 px row gap, about 24.5 pt pitch | about 21 pt pitch | `meetings-list-layout.swift` `keyGrid` | vertical spacing 6 |
| Sidebar People count | "People 3" | none | `sidebar-order.swift:146-151` | the audit says no count exists in app state; confirm and add or drop from the mockup |
| Search section order | Meetings, Dictations, People, Recaps | by first result (Dictations first in 46b) | `global-search-layout.swift:133-142` | fixed kind order, results ranked within each kind |
| Muted ink | Ash `#9c9c9d` (section headers, times, placeholder) | `#8c8d8d` | `theme.swift:197` | see 2.6; at least list chrome to Ash |
| Key cap and section header type | 10.5 px | 11 pt | `list-components.swift:122`, `:331` | `size: 10.5`; negligible |
| Time column | "09:23" | "9:23" | locale short time | audit keeps locale; acceptable |
| Today band columns on a wide window | 5 | up to 8 (`maximumColumns`) | `meetings-today-overview.swift:365` | cap at 5 to keep card width near the mockup's 150 pt, or accept as data-driven |

## 3. Made worse or broken by the pass

1. Live Today card: "Stop" wraps to "Sto / p" at 1225 pt and breaks into a vertical letter column at 860 pt in the committed reference pictures (2.1). Before the pass the narrow card drew "Stop ⌘ ." on one line. The code fix is unrendered.
2. Contrast: row times and durations moved from `#b4b4b5` to `#8c8d8d`, which is 3.86:1 on the unchanged `#313234` selection plate (2.6).
3. Left-edge misalignment on the recording screen: the header moved to a 16 pt inset while the live notes box kept about 41 pt (2.11, render 07).
4. Edit-mode jump on wide windows: read mode now runs full width at 28 pt, edit modes stay a centered 960 column, so toggling edit moves the text (2.11, from code).
5. Committed screenshots no longer prove the committed code for the Today band (01b, 01d, 02, 02b, 02c), because the last render predates the last source change.

Nothing else regressed that I could see: the 04/06 detail header, list rows, action bar and search field are all strictly closer to the mockup than the 459bdae pictures.

## 4. Audit claims I could not confirm

| Claim (audit section 6) | Finding |
| --- | --- |
| "P1 to P5" fixed, including P5 panel box | Partly. Width, radius, edge and shadow match. The panel fill the audit itself listed (`#0d0e10`) is still `#111214`, and the inset highlight is absent (2.12). |
| "M8: the list opens on its first row with the selection plate" | The plate is there; its color `#313234` is not the mockup's `#26272a` (2.6). |
| "M9 and M10 ... 11 pt gray accessories" | Size yes; ink is `#8c8d8d` against the mockup's `#9c9c9d`, and it fails 4.5:1 on the selected row (2.6). |
| "G1: the title bar is transparent with no separator" | True in code, but the claim implies the mockup's top edge. Content still sits below the titlebar safe area, so the band remains as empty space (2.2). The audit marks it unproven; I agree, and the code predicts the band. |
| "G9: ... It is a design token of the whole app and DESIGN.md pins it" | Not confirmed. DESIGN.md pins `#040506` as "the only page background"; `design-system/styles/mapping.md:174-175` maps that to `backgroundDeep` and `#07080a` to cards. Nothing pins the content column to `#07080a` (2.13). |
| "D1, D4 and D3 ... full-width notes with 14 pt headings and 13 pt soft body at a 28 pt inset" | Sizes, ink `#b4b4b5` and inset confirmed. The claim leaves out the rhythm and indent, which do not match (2.7); edit modes do not share the full width (2.11). |
| "M2, M3 and M4 ... a faint coral live card with '● Recording' and 'Stop ⌘.'" | Not confirmed in any picture; every committed render shows the broken footer. The audit does say the fallback was added after the render. |
| "S1, S2 and S4" fixed | Confirmed for grouping, filters and bar. Section order differs from the mockup (2.14). |
| "B1 to B6 and B8 ... no greeting" | No "greeting" string remains in `sidebar-view.swift`; the real window could not be checked. Width (2.5) was not in the audit's list at all. |
| "68 of 105 pictures were redrawn and copied" | Confirmed: 68 PNG paths changed in 31e36ad. |
| "B5 in part: ... app state holds no people count" | Not checked against app state; left open. |

Process note: audit section 1 records a `screencapture -l` of the real window during phase 1. The designer brief says "No screencapture, CGWindowList or ScreenCaptureKit helpers". The audit also says the coordinator stopped capture runs afterwards. Flagged for the orchestrator; it does not change any finding here.

## 5. Suggested order

1. Re-render and recommit the Today band pictures (2.1).
2. Selection plate and accessory ink together (2.6), since one fixes the other's contrast.
3. Sidebar width (2.5) and iCloud button (2.3): every screen.
4. Titlebar band (2.2), then verify in a real window once capture is allowed again.
5. Notes rhythm (2.7) and edit-mode frame (2.11).
6. Search panel size, dates, subtitles (2.4, 2.8).
7. Timeline chips (2.10), panel highlight (2.12), shades (2.13), small items.
8. Brand mark color (2.9) after the operator decides.
