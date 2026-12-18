---
title: "Design review: 053 raycast-background-tint"
description: "Read-only design review of the warm surface ladder patch: verdict land after fixes, with must-fix and should-fix items, readability, contrast and coverage notes, and the fixB closure resolution at HEAD."
trigger_phrases:
  - "raycast background tint review"
importance_tier: "normal"
contextType: "general"
---
# Design review: 053 raycast-background-tint

Reviewer: Opus design review, read only. Code read in the original hand-off clone (HEAD `40385e5` plus the working tree). `git apply --check --reverse scratch/053.patch` on that tree exits 0, and both sides list 114 files, so the review covers exactly what the patch carries. File references below are relative to that clone's `muesli-app/` layout at review time.

Routing note: `sk-design` was loaded as asked. Its `SKILL.md` section 1 says "Deciding a value or reviewing a screen ... belong to `sk-code`", so no `sk-design` mode applies to this review. The contrast numbers below come from my own script, which uses the same formula as `MuesliContrast` (`native/muesli-native/sources/muesli-native-app/muesli-accent-palette.swift:9`).

## Verdict

**Land after fixes. Resolved at HEAD in the fixB lane on 2026-12-18.** The ladder matches the brief exactly. The surfaces render at their exact hex values in all six after images. Every contrast number in `mapping.md` and `DESIGN.md` reproduces under the method the old ledger used. The ladder is the user's preview option A (`#141110` page) moved about three steps darker on every surface, which is what "slightly darker" asked for. Three items need fixing first. One floating panel still paints a neutral near-black, and the token's own doc comment and a `mapping.md` ledger row both state things that are no longer true.

## Resolution at HEAD

The must-fix items are fixed at HEAD. `computer-use-question.swift` switches its surface on `notch` and the floating card takes `MuesliTheme.backgroundRaised`, the `backgroundRaised` comment no longer claims popovers or sheets and the `mapping.md` ledger card row records the raised fill with `surfaceBorder`. The operator later asked for every surface step a tad darker and the ladder moved two levels per channel. The primitives now live in `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift:15-27` and `MuesliTheme` maps the roles in `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:203-237`. The fixB lane closed the two remaining visual nits: the recording-indicator style preview at rest now paints `MuesliTheme.surfacePrimary` (`app/muesli-native/sources/muesli-native-app/recording-indicator-style-picker.swift:146`), and the onboarding name field now uses the design system `muesliField` instead of `.roundedBezel` (`app/muesli-native/sources/muesli-native-app/onboarding-view.swift:651`). The other should-fix items were resolved by the later landing, the headless evidence or the 071 and 093 rebuilds. This review record stays as the original read-only review.

## Must-fix

1. **The floating computer-use question panel is still neutral `#0E0E0E`.** `native/muesli-native/sources/muesli-native-app/computer-use-question.swift:136` paints `.background(Color(white: 0.055))` whatever the `notch` flag says. The flag only switches the corner radii (lines 144 and 145). `floating-indicator-controller.swift:912` shows this view in a floating panel with `notch` left at `false`, so a full question card with a text field and buttons sits on the desktop in cool-neutral black next to the warm floating indicator. Fix: `.background(notch ? Color(white: 0.055) : MuesliTheme.backgroundRaised)`. The notch keeps its black so it still merges with the hardware cutout, and the floating card takes the raised step that the other floating cards in this patch use.
2. **The `backgroundRaised` doc comment claims popovers.** `native/muesli-native/sources/muesli-native-app/muesli-theme.swift:167` reads "Raised surfaces: the action bar, panels, sheets, popovers and the floating composer." None of the 17 `.popover(` sites paints `backgroundRaised`. They all draw the macOS popover material, and the implementation summary says so itself. Fix: drop "popovers" from the comment. Also drop "sheets" unless the should-fix sheet item below is done.
3. **`mapping.md` still has a stale hairline value in the ledger.** `design-system/styles/mapping.md:232` reads "`muesliCard`: Obsidian fill, `#363739` hairline". The card is `backgroundRaised` with `surfaceBorder` (`muesli-control-styles.swift:661` and `:664`). White at 0.19 over the warm raised step composites to `#464341`. The same claim was updated at line 184 but not here. Fix: "`muesliCard`: warm Obsidian `#1A1715` fill, `surfaceBorder` hairline (`#464341` over the fill), 16 point radius".

## Should-fix

- **The feedback capture pill is pure black in floating mode.** `feedback-capture-pill-view.swift:62` paints `.background(.black, in: Capsule())`, and `floating-indicator-controller.swift:617` hosts it in a floating capture panel as well as in the notch. The summary's out-of-scope reason covers the capture *renderer*, which draws exported images. The pill is a live control, so that reason does not apply to it. Either pass a notch flag the way the question view does, or record why the pill stays black.
- **Some sheets and windows paint no theme background, so the system sheet gray shows through.** Examples: the screen source picker sheet (`visual-memory-controller.swift:308`, `meeting-screen-source-picker.swift` has no root background), `MeetingChatScopePicker` (`meeting-chat-view.swift:175`), `TimeTurnerSetupView` (`time-turner-settings-view.swift:197`), the Time Turner settings sheet (`time-turner-view.swift:178`), and the Vidshot captures window (`feedback-capture-window-controller.swift:46`). This was already the case before the patch. It still contradicts the summary's line "sheets paint `backgroundBase` or `backgroundRaised`". Either add `.background(MuesliTheme.backgroundBase)` at each root or correct that sentence.
- **Popovers stay on the system material.** These are 17 sites, for example `meeting-detail-view.swift:1886` and `dictionary-view.swift:733`. The material is translucent and picks up the warm window behind it, so the clash may be small. That is unconfirmed until it is seen on a real screen. If it reads cool, `.presentationBackground(MuesliTheme.backgroundRaised)` on the popover content would make it follow the ladder.
- **`mapping.md` says selection is a Mist tint, but the code uses `surfaceSelected`.** Lines 114 and 233 say selected rows are a 15 to 27 percent Mist tint. The list rows paint `surfaceSelected` (`muesli-list-components.swift:194`, `settings-section-list.swift:408`, `sidebar-view.swift:1122`). The renders show `#282421` under the selected row, and the new `DESIGN.md` ladder row also calls it "the selected row's plate (`surfaceSelected`)". The two documents this patch edits now disagree. Fix `mapping.md` to match the code. This mismatch predates the patch, but the patch makes it visible.
- **The test does not tie `listHairline` to its documented value.** It now has its own value, `#262220`, which `mapping.md` prose and the `DESIGN.md` table both cite. But the role map between the markers has no `listHairline`, `listBorder` or `listIron` row, so `MuesliModeStyleTests` cannot catch drift. `warmSurfaceLadder` only checks order and warmth. Add the three rows and add them to `mappedRoles`.
- **`muesli-app/AGENTS.md:187` is stale.** It still says "Edges are hairlines (`surfaceBorder`, `#363739`)". Over the warm page that hairline is now `#3E3D3B`. This file is outside the packet's scope list, but it is the bootstrap later work reads first.
- **`mapping.md` overstates where some contrast values were measured.** Line 115 says Mist "reads 6.53:1 on every surface and tint", and section 7 says coral reads 4.90 "on the six surfaces and red tints". Both were measured only over deep, base and raised tints, as the old ledger was. Over the hover, chip and selected tints, Mist on a 27% tint reads 5.66, and coral on a 16% red tint over the selected row reads 4.20 (it was 4.14 before). Narrow the wording to the surfaces actually measured. The other option is to confirm that no red-tinted destructive control ever sits on a selected row.
- **The recording indicator style preview capsule is still neutral.** `recording-indicator-style-picker.swift:145` uses `Color(white: 0.07)` for the at-rest pill, while the real idle pill now carries the chip-fill tint. This is minor because the preview sits on a light mock desktop.
- **The onboarding name field renders neutral.** `onboarding-view.swift:2629` uses `.roundedBezel`, which draws the system field fill. In `36-onboarding-welcome.png` it renders `#161616` on the warm `#110F0D` page. This predates the patch and is minor.

Not a fix, noted for completeness: `IdleShortcutPillView` (`floating-indicator-controller.swift:218`) still fills `NSColor.black` at 0.97. Every assignment of it sets `isHidden = true` (lines 2200, 2220 and 2312), so no user sees it today.

## Readability and hierarchy

- **Canvas.** The page moves from OKLCH L 0.134 to 0.170 and the sidebar from 0.114 to 0.152. The user's proposal `#141110` sits at 0.181. White on the page drops from 20.04:1 to 19.13:1, so the extreme bright-on-void contrast eases slightly, in the direction the user asked for. "Reads easier" is a perceptual claim that only the user can confirm on their own display. The renders do show a visibly softer, warmer canvas.
- **Sidebar, page, raised.** These keep their separation. Sidebar to page is 1.027:1 (was 1.018) and page to raised is 1.072:1 (was 1.069). The floating composer and action bar stand off the page as before.
- **Selected row.** It is still clearly visible in every render, but softer. Page to selected falls from 1.32:1 to 1.24:1 (OKLCH dL 0.134 to 0.094). Hover to selected falls from 1.18:1 to 1.11:1 (dL 0.064 to 0.039). The cause is the tertiary 4.5:1 floor, which caps how light the selected step can go, so this follows from the chosen ladder rather than from an implementation error. Lowering the hover step barely helps: `#1C1917` gives only 1.14:1 and weakens hover against the page. Recommendation: no value change now. Watch for hover being mistaken for selection in the Settings section list and the sidebar.
- **Hairlines.** These are visible but quiet. `surfaceBorder` over the page reads 1.76:1 (was 1.68). `listHairline` reads 1.21:1 on the page and 1.13:1 on raised (was 1.18 and 1.10). The render draws `#252220` instead of `#262220`. One red step is not visible.

## Slate and Iron on warm surfaces

There is no visible clash. Slate `#2F3031` and Iron `#454647` have OKLCH chroma of about 0.002 at a cool hue, against about 0.006 to 0.008 warm chroma on the surfaces. The difference is under one just-noticeable step at this lightness. In the enlarged action bar crop of `1-meetings-list.png`, the key caps read as quiet neutral rims. Slate against raised is now 1.35:1 (was 1.42), so the key caps lose a little edge but stay legible. In the after halves, the only pixels where blue exceeds red are Slate-edge antialiasing: 274 pixels at most, around the scope chip and the key caps.

## Warm tint coverage (code search)

The search covered `Color.black`, `NSColor.black`, `.black`, hex integers and strings with every channel at or below `0x3F`, and `Color(white:)` and RGB literals under 0.3. These are all justified, as notch surfaces, scrims and dims, shadows, dark ink on amber, or exported images: the notch views, `quill-assistant-view.swift:92` (notch-owned), the feature tour dims, the `time-turner-focus-presenter` dim, `insights-share-view` (exported card), `meeting-exporter` (PDF text), `feedback-capture-picker`, ink overlay, the `0x1A140D` ink on the amber notice, and the brand stages in the swatch page. The leftovers are the must-fix and should-fix items above. In the six after images, every surface pixel is an exact ladder value: `0D0B0A`, `110F0D`, `1A1715`, `221E1B` and `282421`.

## Contrast table, recomputed

These are the lowest values across the six opaque surfaces (deep, base, raised, hover, chip, selected). The new values all match `mapping.md` section 7, `DESIGN.md` and `053-work/contrast.txt`. The old values reproduce the old ledger.

| Role | Old min | New min | Lowest surface |
| --- | --- | --- | --- |
| textPrimary `#FFFFFF` | 15.15 | 15.39 | selected |
| textSecondary `#B4B4B5` | 7.31 | 7.43 | selected |
| Ash `#9C9C9D` (listAsh, switch) | 5.52 | 5.61 | selected |
| textTertiary `#8C8D8D` | 4.55 | 4.62 | selected |
| Mist / accentText, opaque surfaces | 12.14 | 12.33 | selected |
| Mist on Mist tints, deep/base/raised | 6.97 | 6.53 | raised at 27% |
| Mist on Mist tints, all six | 5.54 | 5.66 | selected at 27% |
| Coral, opaque surfaces | 5.20 | 5.29 | selected |
| Coral on red tints, deep/base/raised | 5.23 | 4.90 | raised at 16% |
| Coral on red tints, all six | 4.14 | 4.20 | selected at 16% |
| Amber | 9.58 | 9.73 | selected |
| Success Green, opaque | 8.15 | 8.28 | selected |
| Green on green tints, deep/base/raised | 7.60 | 7.17 | raised at 15% |
| Info Blue | 7.61 | 7.74 | selected |
| borderStrong (raised, base, chip) | 3.23 | 3.30 | base |

Secondary is 1.61 times tertiary. Every text role clears 4.5:1 on every opaque surface. The only value under 4.5 is coral on a red tint over the selected row, which was already under 4.5 before this patch (see should-fix).

## Docs and tests

- The `mapping.md` role map, the "where each value comes from" table, the ledger lines 176, 177 and 184, the section 2 and section 7 numbers, the `DESIGN.md` extension table, the swatch page and the playbook wording all agree with `muesli-theme.swift`, except for the items listed above (line 232, lines 114 and 233, and the "every surface and tint" wording).
- The `DESIGN.md` hunk only appends to the end of the file, as the spec says.
- `MuesliModeStyleTests` ties the six surfaces through the role map, and the new `warmSurfaceLadder` test checks order and warmth. All seven values satisfy `R > G > B` and rise in luminance in the listed order.
- The comments contain no packet or spec labels.

## Fixture data

The six side-by-side images and the spot-checked repo screenshots (`17-dictionary`, `23-about`, `36-onboarding-welcome`, `51-recording-indicator-styles`) show only invented names and data: Halvik, Zorvane, Vantor, Quillet, Brennix Labs, Telodo, Fen-Karu, Sliparth, Orvel, Avery Quinn, Jordan Vale, "Avery", 9 October 2025 and 4 KB. I did not open the other 97 changed screenshots.

## Unconfirmed claims

- That the new ladder "reads easier" than the old one. The measurements point that way, but only the user can confirm it on a real display.
- That popovers on the system material look consistent with the warm surfaces. This needs a real-screen capture, as the summary says.
- The cause of the `#252220` hairline render. The summary's guess of color-conversion rounding is plausible but untested.
- The gate, build and checker results in the implementation summary. I did not rerun any of them, as this review was read only. The patch-to-clone match is the one thing I verified by running a command.
- Whether any red-tinted destructive control can sit on a selected row. If one can, it reads 4.20:1 there.
- That the summary's "sheets paint `backgroundBase` or `backgroundRaised`" holds. It is contradicted for the sheets listed under should-fix, and I did not check every one of the 17 `.sheet(` sites.
