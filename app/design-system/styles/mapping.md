---
title: "Raycast style mapping"
description: "How the Raycast Style Reference maps onto Skilled Transcriber's one Dark appearance and how the Veil port maps onto our tokens: the TranscriberTheme color roles, the text hierarchy, the neutral accent, the rationed color ledger, the Inter type scale, the shape and depth rules, the Veil token rows, the motion and artwork tokens, and a ledger of every Raycast rule as applied, adapted or not applied."
trigger_phrases:
  - "raycast style mapping"
  - "Skilled Transcriber style reference"
  - "dark theme role values"
  - "raycast rule ledger"
  - "Skilled Transcriber color ledger"
  - "veil token mapping"
importance_tier: "important"
contextType: "reference"
version: 3.1.0.0
---

# Raycast style mapping

Skilled Transcriber has one appearance, Dark, and it takes its look from one measured Style Reference:

| Style Reference | Folder | Refero page |
| --- | --- | --- |
| Raycast, "midnight command center" | [`raycast/`](./raycast/DESIGN.md) | https://styles.refero.design/style/3b6a17f0-3bdf-418c-a95e-0b89e5a8b2f8 |

The folder holds the style's `DESIGN.md` and its `source.md`, with the original site, the preview picture and the capture date. Both are copies of the sk-design style library bundle; the edits are that each em dash became a colon, as this repository's writing rule asks, and a marked **Skilled Transcriber extension** section at the end of `DESIGN.md` that records the colors Skilled Transcriber adds and the roles it gives Raycast's supporting washes.

Future UI work reads this file first. A new role takes its value from the Raycast reference, as its neighbours did, and a changed value changes this file in the same commit.

---

## 1. ROLE MAP

`TranscriberModeStyleTests` reads the table between the two markers below and resolves every role, so a value that drifts from it fails the gate. A value is an opaque sRGB hex, or `ink @ alpha` for a role drawn as a translucent ink.

<!-- role-map:start -->
| Role | Dark |
| --- | --- |
| backgroundDeep | #0B0908 |
| backgroundBase | #0F0D0B |
| backgroundRaised | #181513 |
| backgroundHover | #1C1916 |
| surfacePrimary | #201C19 |
| surfaceSelected | #26221F |
| surfaceBorder | #FFFFFF @ 0.19 |
| borderStrong | #FFFFFF @ 0.36 |
| listHairline | #24201E |
| listBorder | #2F3031 |
| listIron | #454647 |
| textPrimary | #FFFFFF |
| textSecondary | #B4B4B5 |
| textTertiary | #8C8D8D |
| defaultAccent | #E6E6E6 |
| onAccent | #454647 |
| toggleAccent | #59D499 |
| joinAction | #E6E6E6 |
| joinActionSecondary | #CDCDCE |
| recording | #FF6363 |
| transcribing | #FFC531 |
| success | #59D499 |
| info | #56C2FF |
| destructiveText | #FF6363 |
| warningText | #FFC531 |
<!-- role-map:end -->

### Veil port mapping

The 086 Veil port research mapped Veil's UI and UX onto our tokens and components in its section Q2. The table below keeps every row so a later port phase reads one mapping. The row of the notes board left with the Board. The new tokens live on `TranscriberTheme.MotionTokens`, `TranscriberTheme.EasingTokens` and `TranscriberTheme.ArtworkTokens`. `DesignTokenRoleTests` resolves the token table below against their Swift values, and `styles/veil-provenance.md` holds the licence basis and the provenance line every ported file carries.

<!-- veil-map:start -->
| Veil concept | Veil source | Our token or component | Verdict |
| --- | --- | --- | --- |
| Popup row height 28, radius 7 | `Veil/Sources/Veil/Popups/UITokens.swift:8-9` | `TranscriberTheme.controlHeight` (28), `TranscriberTheme.cornerSmall` (6) or `TranscriberTheme.cornerMedium` (8) | Map, radius 7 becomes 6 or 8 |
| List inset 5, header 24, divider 9, gap 6, screen inset 12 | `Veil/Sources/Veil/Popups/UITokens.swift:11-13,23-24` | `TranscriberTheme.spacing4`, `spacing6`, `spacing8`, `spacing12`, `spacing16` | Map to the 4-point scale |
| Text opacities hover 0.1, hairline 0.12, secondary 0.55, track 0.15 | `Veil/Sources/Veil/Popups/UITokens.swift:16-19` | `TranscriberTheme.backgroundHover`, `surfaceBorder`, `textSecondary`, `surfacePrimary` and `listHairline` | Map to named roles, never raw opacities |
| Popup radius 12 or 5 by button shape, pop scale 0.965, pop in 0.2 s | `Veil/Sources/Veil/Popups/UITokens.swift:30-36` | `TranscriberTheme.cornerLarge` or `cornerSmall`, `TranscriberTheme.MotionTokens.popIn` and `popScale` | Radii map. Pop motion is new |
| Menu surface glass, frosted blur behind popups | `Veil/Sources/Veil/Theme.swift:11`, `Veil/Sources/Veil/Popups/UITokens.swift:43-63` | `TranscriberTheme.ArtworkTokens.glassTintOpacity`, `glassFillOpacity` and `glassBorderOpacity` | New artwork tokens, overlay artwork only. Chrome stays opaque |
| Fourteen overlay layouts and per-theme composition | `Veil/Sources/Veil/Theme.swift:25-69` | `MeetingNowOverlayView` and the new overlay layout system | New layout system inside the overlay, phase 100 |
| Theme palettes with multiple accents and light themes | `Veil/Sources/Veil/Theme.swift:5`, `Veil/Sources/Veil/ThemeSharing.swift:363` | `TranscriberTheme.defaultAccent` and the Dark role map, with the new theme engine | Conflict, the app stays Dark only. Theme engine new, phase 099 |
| Bundled display fonts, six OFL families | `Veil/Resources/Fonts/` | `AppFonts` with Inter, plus the new per-theme bundled faces | New bundled fonts, only faces a ported theme uses with their OFL texts, phase 099 |
| VeilPicker, VeilMenuButton, VeilSlider, ThemedSwitchRow, filtered PopupList | `Veil/Sources/Veil/Popups/VeilControls.swift:36,124,263,340`, `Veil/Sources/Veil/Popups/PopupList.swift:168` | `TranscriberActionPanel`, `TranscriberMenuButton`, `TranscriberPopUpButton`, `TranscriberSlider`, `TranscriberSteppedSlider`, `TranscriberSwitchStyle`, `TranscriberSearchField` | Map to our shared components. No native menus and no popup kit |
| Countdown ring and join button | `Veil/Sources/Veil/OverlayView.swift:450`, `Veil/Sources/Veil/Compositions/CardParts.swift:101` | Our overlay countdown and split join button, `TranscriberTheme.joinAction` and `TranscriberTheme.ArtworkTokens.glowRestOpacity` | Map inside the existing overlay |
| Urgency glow, entrance effects, staged reveals | `Veil/Sources/Veil/Urgency.swift:130,206,225-233` | `TranscriberTheme.MotionTokens.riseDuration`, `bloomDuration`, `driftDuration`, `dropDuration`, `typewriterDuration`, `TranscriberTheme.EasingTokens.standard`, `soft`, `linear` and `TranscriberTheme.ArtworkTokens.glowRestOpacity`, `glowBoost`, `glowRadius` | New motion and glow tokens, rationed like colour |
| Click ripples and CRT layer | `Veil/Sources/Veil/ClickRipples.swift:13,105` | `TranscriberTheme.ArtworkTokens.shaderScaleFloor`, `shaderScaleStandard` and `shaderScaleFull` with the Canvas fallback | Overlay artwork only, off by default. Shader quality tiers are new |
| Widget cards in theme colours | `Veil/Sources/Veil/WidgetKinds.swift:7` | `TranscriberTileGrid`, `TranscriberBadge`, `TranscriberListRow`, `TranscriberActionBar` | Map the card chrome. Widget system new, phase 101 |
| Menu bar icon drawn in code | `Veil/Sources/Veil/MenuBarIcon.swift:5` | `MenuBarIconRenderer` | Present, restyle only |
<!-- veil-map:end -->

### Motion and artwork tokens

These tokens extend the semantic tier for the ported overlay artwork only. Chrome keeps the colour roles, `TranscriberMotion` and the opaque surfaces. Durations are seconds and never follow the zoom, glow and glass strengths are opacities from 0 to 1, and the shader quality tiers are fractions of the screen's Retina pixels. `DesignTokenRoleTests` reads the table below and fails when a documented value and its Swift value differ, when a declared token lacks a row, or when a token row names no `TranscriberTheme` value.

<!-- veil-tokens:start -->
| Token | Value | Role |
| --- | --- | --- |
| `TranscriberTheme.MotionTokens.popIn` | 0.2 | Pop-up entrance duration in seconds, from `Veil/Sources/Veil/Popups/UITokens.swift:30` |
| `TranscriberTheme.MotionTokens.popScale` | 0.965 | Scale step when a pop-up opens, from `Veil/Sources/Veil/Popups/UITokens.swift:32` |
| `TranscriberTheme.MotionTokens.riseDuration` | 0.7 | Rise entrance spring duration in seconds, from `Veil/Sources/Veil/Urgency.swift:227` |
| `TranscriberTheme.MotionTokens.bloomDuration` | 1.1 | Bloom entrance spring duration in seconds, from `Veil/Sources/Veil/Urgency.swift:228` |
| `TranscriberTheme.MotionTokens.driftDuration` | 1.6 | Drift entrance duration in seconds, from `Veil/Sources/Veil/Urgency.swift:229` |
| `TranscriberTheme.MotionTokens.dropDuration` | 0.8 | Drop entrance spring duration in seconds, from `Veil/Sources/Veil/Urgency.swift:230` |
| `TranscriberTheme.MotionTokens.typewriterDuration` | 0.12 | Typewriter step duration in seconds, from `Veil/Sources/Veil/Urgency.swift:231` |
| `TranscriberTheme.MotionTokens.entranceDelay` | 0.05 | Rise, bloom and drop entrance delay in seconds, from `Veil/Sources/Veil/Urgency.swift:227-230` |
| `TranscriberTheme.MotionTokens.driftDelay` | 0.1 | Drift entrance delay in seconds, from `Veil/Sources/Veil/Urgency.swift:229` |
| `TranscriberTheme.MotionTokens.riseBounce` | 0.25 | Rise spring bounce, from `Veil/Sources/Veil/Urgency.swift:227` |
| `TranscriberTheme.MotionTokens.bloomBounce` | 0.1 | Bloom spring bounce, from `Veil/Sources/Veil/Urgency.swift:228` |
| `TranscriberTheme.MotionTokens.dropBounce` | 0.45 | Drop spring bounce, from `Veil/Sources/Veil/Urgency.swift:230` |
| `TranscriberTheme.MotionTokens.urgencyWindow` | 60 | Seconds before the start when the build-up begins, from `Veil/Sources/Veil/Urgency.swift:9` |
| `TranscriberTheme.MotionTokens.goMoment` | 1.6 | Go moment length in seconds, from `Veil/Sources/Veil/Urgency.swift:83` |
| `TranscriberTheme.MotionTokens.urgencySweep` | 1.6 | Start sweep duration in seconds, from `Veil/Sources/Veil/Urgency.swift:174` |
| `TranscriberTheme.MotionTokens.settleAfterStart` | 8 | Seconds after the start before urgency settles, from `Veil/Sources/Veil/Urgency.swift:24` |
| `TranscriberTheme.EasingTokens.standard` | 0, 0, 0.58, 1 | Ease-out cubic bezier for entrance drift and feedback, matching SwiftUI easeOut |
| `TranscriberTheme.EasingTokens.soft` | 0.42, 0, 0.58, 1 | Ease-in-out cubic bezier matching SwiftUI easeInOut |
| `TranscriberTheme.EasingTokens.linear` | 0, 0, 1, 1 | Linear cubic bezier for the typewriter entrance |
| `TranscriberTheme.ArtworkTokens.glassTintOpacity` | 0.28 | Tint strength of the glass overlay surface, from `Veil/Sources/Veil/Popups/UITokens.swift:58` |
| `TranscriberTheme.ArtworkTokens.glassFillOpacity` | 0.05 | White fill over the glass overlay surface, from `Veil/Sources/Veil/Popups/UITokens.swift:59` |
| `TranscriberTheme.ArtworkTokens.glassBorderOpacity` | 0.2 | Border of the glass overlay surface, from `Veil/Sources/Veil/Popups/UITokens.swift:61` |
| `TranscriberTheme.ArtworkTokens.desktopDimFloor` | 0.55 | The least the veil darkens the blurred desktop behind the Meeting now notice, set in the app |
| `TranscriberTheme.ArtworkTokens.desktopDimReducedTransparency` | 0.75 | The plain dark layer over the sharp desktop behind the Meeting now notice when Reduce transparency is on, set in the app |
| `TranscriberTheme.ArtworkTokens.glowRestOpacity` | 0.55 | Urgency glow at rest, from `Veil/Sources/Veil/OverlayView.swift:430` |
| `TranscriberTheme.ArtworkTokens.glowBoost` | 0.5 | Build-up glow boost, from `Veil/Sources/Veil/Urgency.swift:135` |
| `TranscriberTheme.ArtworkTokens.glowRadius` | 22 | Glow radius in points, from `Veil/Sources/Veil/OverlayView.swift:430` |
| `TranscriberTheme.ArtworkTokens.glowRadiusGrowth` | 0.4 | Glow radius growth through the build-up, from `Veil/Sources/Veil/Urgency.swift:143` |
| `TranscriberTheme.ArtworkTokens.sunGlowRadius` | 60 | Synthwave sun glow radius at rest in points, from the synthwave background in `Veil/Sources/Veil/AnimatedBackgrounds.swift` |
| `TranscriberTheme.ArtworkTokens.sunGlowBuildUpGrowth` | 50 | Points the synthwave sun glow widens through the build-up, from the same background |
| `TranscriberTheme.ArtworkTokens.sunGlowFlareGrowth` | 120 | Points the synthwave sun glow widens at a flare, from the same background |
| `TranscriberTheme.ArtworkTokens.gridGlowRadius` | 6 | Glow radius on the synthwave horizon grid lines in points, from the same background |
| `TranscriberTheme.ArtworkTokens.shaderScaleFloor` | 0.25 | Lowest shader scale tier, from `Veil/Sources/Veil/ShaderBackground.swift:801` |
| `TranscriberTheme.ArtworkTokens.shaderScaleStandard` | 0.5 | Usual shader scale ceiling, from `Veil/Sources/Veil/ShaderBackground.swift:801` |
| `TranscriberTheme.ArtworkTokens.shaderScaleFull` | 1 | Full Retina shader ceiling, from `Veil/Sources/Veil/CustomEffects.swift:23` |
| `TranscriberTheme.ArtworkTokens.shaderSlowFrameMs` | 2.2 | GPU frame time in milliseconds above which the renderer steps down, from `Veil/Sources/Veil/ShaderBackground.swift:982` |
| `TranscriberTheme.ArtworkTokens.shaderCheapFrameMs` | 0.9 | GPU frame time in milliseconds under which the renderer steps up, from `Veil/Sources/Veil/ShaderBackground.swift:984` |
<!-- veil-tokens:end -->

### Theme role resolutions

The theme engine stores a theme's colours as `#rrggbb` values. Chrome never reads them: every theme colour role resolves to the design system role below, while overlay artwork and its thumbnails may use the theme's own value behind the theme's `artworkUsesThemeColours` flag. `OverlayThemeConformanceTests` reads this table and checks every chrome role resolves to the named `TranscriberTheme` value for every built-in theme.

<!-- theme-roles:start -->
| Theme colour role | Chrome role | Artwork role |
| --- | --- | --- |
| `background` | `TranscriberTheme.backgroundBase` | theme `color1` while `artworkUsesThemeColours` is on, else the chrome role |
| `backgroundSecondary` | `TranscriberTheme.backgroundRaised` | theme `color2` while `artworkUsesThemeColours` is on, else the chrome role |
| `tint` | `TranscriberTheme.backgroundHover` | theme `tint` at `tintAmount` while `artworkUsesThemeColours` is on, else the chrome role |
| `text` | `TranscriberTheme.textPrimary` | theme `text` while `artworkUsesThemeColours` is on, else the chrome role |
| `accent` | `TranscriberTheme.defaultAccent` | theme `accent` while `artworkUsesThemeColours` is on, else the chrome role |
| `accentText` | `TranscriberTheme.onAccent` | theme `accentText` while `artworkUsesThemeColours` is on, else the chrome role |
| `card` | `TranscriberTheme.surfacePrimary` | theme `cardColor` at `cardOpacity` while `artworkUsesThemeColours` is on, else the chrome role |
<!-- theme-roles:end -->

### Where each value comes from

The six surfaces are Raycast's ladder tinted warm. Raycast's Void Black `#040506` read as too deep and hard to read in the app, so the operator chose a warm off-black a little darker than `#141110` and every surface moved with it, keeping its place in the ladder. The operator later asked for every step a tad darker, so each moved down two levels per channel, keeping its warm hue and its gap to the next. The sidebar column sits on the page step, separated from the page only by the list hairline: on the deep step its warmth fell below what the eye sees at that darkness, so it read as the old cold black beside the warm page. The ladder is recorded in the Skilled Transcriber extension of [`raycast/DESIGN.md`](./raycast/DESIGN.md). The list hairline is `#24201E`, one step above the chip fill, and the key cap edge Slate `#2F3031` and the icon fill Iron `#454647` stay neutral. No text gray moved: every text role still reads 4.5:1 on the selected surface (section 7).

| Role | Raycast source |
| --- | --- |
| backgroundDeep | Void Black, tinted warm to `#0B0908`: the window behind the columns and the recessed wells set into a page |
| backgroundBase | Ink, tinted warm to `#0F0D0B`: the page, and the sidebar column beside it |
| backgroundRaised | Obsidian, tinted warm to `#181513`: the action bar, panels and input wells, the composer's input well among them |
| backgroundHover | Derived: halfway between the warm Obsidian and Graphite |
| surfacePrimary | Graphite, tinted warm to `#201C19`: the chip, form and badge fill |
| surfaceSelected | Graphite lifted for the selected row, tinted warm to `#26221F` |
| surfaceBorder | Raycast's hairline border, white at 0.19: over the warm page it gives `#3D3B39` |
| borderStrong | No Raycast value; Skilled Transcriber's field edge, kept because it holds 3:1 |
| listHairline | Derived: one step above the chip fill, `#24201E`, the rule under a search bar, between columns and under the page header |
| listBorder | Slate, kept neutral: a disabled control edge and a non-control track. Enabled buttons, triggers, key caps, chips and cards take `surfaceBorder`, and fields and check boxes take `borderStrong` |
| listIron | Iron, kept neutral: the fill of initials and a meeting's icon square |
| textPrimary | Pure White, the "text primary" of the style's color reference |
| textSecondary | Ash `#9C9C9D`, lifted to `#B4B4B5` so the three steps stay apart (section 2) |
| textTertiary | Smoke `#6A6B6C`, lifted 34 steps toward white to `#8C8D8D`, which reads 4.5:1 on the selected surface |
| defaultAccent | Mist, Raycast's one filled action color (section 3) |
| onAccent | Iron, the label on a Mist fill |
| toggleAccent | Success Green, given the switch role by the Skilled Transcriber extension (section 4): a switch that is on reads as a state, and the off track stays gray |
| joinAction | Mist: the join button is a primary action like any other |
| joinActionSecondary | Derived: Mist ten percent toward Iron, so the menu half of the split button reads as a second segment |
| recording | Coral Pulse, the brand accent, used for the live state |
| transcribing | Skilled Transcriber extension: Signal Amber (section 4) |
| success | Success Green, given a status role by the Skilled Transcriber extension (section 4) |
| info | Info Blue, given a status role by the Skilled Transcriber extension (section 4) |
| destructiveText | Coral Pulse: Raycast's own app draws destructive actions in this red |
| warningText | Skilled Transcriber extension: Signal Amber (section 4) |

---

## 2. TEXT HIERARCHY

Raycast's text ladder is Pure White, Ash and Smoke. Smoke reads only 3.82:1 on the canvas and 2.84:1 on the selected surface, so the earlier restyle lifted it to `#8C8D8D`, the lowest gray at 4.5:1 on every Skilled Transcriber surface. That left Ash and the lifted Smoke only 1.21 times apart, so secondary and tertiary text read as one level.

The tertiary step cannot go lower, so the other two moved up. Primary becomes Pure White, as the style names it, and secondary sits between the two:

| Step | Before | After | Lowest on the six surfaces | Against the next step |
| --- | --- | --- | --- | --- |
| textPrimary | `#E6E6E6` | `#FFFFFF` | 15.78:1 | 2.07 times secondary (was 2.20) |
| textSecondary | `#9C9C9D` | `#B4B4B5` | 7.62:1 | 1.61 times tertiary (was 1.21) |
| textTertiary | `#8C8D8D` | `#8C8D8D` | 4.74:1 | |

The six surfaces are deep, base, raised, hover, primary and selected. A typed field value reads 3.33 times its placeholder. The app's own WCAG formula is the source of every number.

---

## 3. THE NEUTRAL ACCENT

Skilled Transcriber has no chromatic accent. Raycast draws every filled action as a neutral Mist `#E6E6E6` fill with an Iron `#454647` label and says so twice: "the system has no chromatic CTA" and "most interactive surfaces are neutral light-gray buttons on dark". The accent role is therefore Mist, and everything drawn from it is gray or white:

| Drawn from the accent | What it looks like now |
| --- | --- |
| Primary buttons, the join split button, the new meeting button, the recording player's play button | Mist fill, Iron label |
| Tinted segmented control selection, tinted buttons, search matches and the selection in older lists such as the screen source picker | A Mist tint at 15, 21 and 27 percent over the surface, white text. The Raycast list rows select on the `surfaceSelected` plate instead |
| Links, folder chips, sort and filter menus, "in 2 h" countdowns | `accentText`, which derives to Mist itself: it reads 12.64:1 or more on the six surfaces and 6.71:1 or more on its tints over deep, base and raised, where tinted controls sit |
| Keyboard focus | In the Raycast screens a text field shows only its caret, as Raycast draws it: the shared search bar of every list, the Dictionary's among them, and the Dictionary's edit fields. The boxed `transcriberField` chrome elsewhere still draws a 2 point Mist ring until its owner drops it. A focused button or row keeps its own plate. Custom button, tab, switch, slider and row rings follow `TranscriberFocusModality`, so they show only after keyboard navigation and a mouse click leaves none. |
| Badge fills such as "New" | Mist darkened until white reads 4.74:1, a `#737373` gray |
| Switches that are on | Not drawn from the accent: Success Green `#59D499` (section 4), because on is a state. Mist would leave a white knob at 1.25:1 |

The six accent presets and the Accent color row in Settings are gone. A saved config that still names a preset, or the old adaptive value, loads, keeps every other setting and is saved back without the `recording_color_hex` key; `TranscriberNeutralAccentTests` proves it for all seven stored values.

The cue the old blue carried for state now comes from luminance and shape, as it does in Raycast: a selected row is lighter than its neighbours and keeps its rounded selection plate, a switch that is on turns green and its knob moves, and a focused text field in the Raycast screens is marked by its caret alone.

---

## 4. COLOR LEDGER

The interface is achromatic. Color marks meaning and nothing else: live and recording state, a status, a destructive action, agent activity on screen, or a category tag. No other plain control carries a hue. Every color the app draws:

| Color | Value | Source | Role in Skilled Transcriber | Never used for |
| --- | --- | --- | --- | --- |
| Coral Pulse | `#FF6363` | Raycast | Recording and live state: the recording dot, waveform, badge and stop button (dark ink label), the notch and floating indicator while live, the top word of the Insights word cloud. Destructive labels and error text, and the open ring of a failed meeting in the meetings column, drawn as a ring so it never reads as the live dot | Links, focus, selection, plain buttons |
| Signal Amber | `#FFC531` | Skilled Transcriber extension | Transcribing and processing, warnings and "needs input" notices | Decoration |
| Success Green | `#59D499` | Raycast wash, status role by the Skilled Transcriber extension | Done, connected, installed and granted states, their badges and dots, the screen capture menu bar dot, the track of a switch that is on (`TranscriberSwitchStyle`) | Any action button: the old green Join and support buttons are neutral now |
| Info Blue | `#56C2FF` | Raycast wash, status role by the Skilled Transcriber extension | The computer-use cursor highlight and the edge of its pill, the "Computer use" notch title, the "Update" chip and update notice of the Models page | Links, selection, focus, any button, the recording player |
| Mist | `#E6E6E6` | Raycast | Primary fills, accent text, focus, the recording player's play button, played waveform and playhead | |
| Iron | `#454647` | Raycast | Labels on Mist | |
| Ash | `#9C9C9D` | Raycast | Detail pane labels (`listAsh`), the knob of the compact switch while off | |
| Smoke | `#6A6B6C` | Raycast | A storage category tag | Text (it fails 4.5:1) |

The storage usage bar on Settings is the one place that needs more than one category hue. It uses Info Blue, Success Green, Signal Amber and Coral for its first four categories and Mist, Ash and Smoke for the other three, so the bar stays mostly gray.

Ember Hush `#452324`, Electric Sky, Cobalt Edge and Deep Space are not used: Skilled Transcriber has no hero artwork and no coral-anchored content block.

---

## 5. TYPE

Text is Inter, bundled with the app (the six static faces of the Inter 4.1 release, OFL). `AppFonts` registers them and turns on tabular figures, so counters and timers keep their width. SwiftUI builds its fonts from the same AppKit faces.

| Token | Size | Weight | Raycast basis |
| --- | --- | --- | --- |
| title1 (page title) | 24 | 500 | heading-sm 24; "regular weight at large size is a signature" |
| title2 | 20 | 500 | subheading 20 |
| title3 | 18 | 500 | body-lg 18 |
| headline | 14 | 600 | card labels 13 to 14 |
| reading | 16 | 400 | body 16/400 |
| body | 14 | 400 | labels 14 |
| callout | 13 | 400 | nav labels 13 |
| caption | 12 | 400 | 12 |
| captionMedium | 12 | 500 | 12 |
| sectionHeading | 11 | 600 | eyebrow 11 |
| metadata | 11 | 500 | 11 |
| paneTitle | 15 | 600 | derived: the pane header title, 15 point at the nine call sites the audit found |
| inlineCode | 14 | 400 | system monospaced face for inline code in rendered answers, so commands and identifiers read apart from the reading text |
| largeTitle | 32 | 600 | heading 32, never 700 |

---

## 6. RAYCAST RULE LEDGER

Each rule of the Raycast `DESIGN.md` that could touch an app screen, with what Skilled Transcriber did. Applied means taken as written; adapted means taken with a change, and why; not applied means left out, and why.

### Color

| Raycast rule | Decision | Skilled Transcriber |
| --- | --- | --- |
| Void Black `#040506` is the only page background | Adapted | The ladder is tinted warm: `backgroundDeep` `#0B0908` under the window and `backgroundBase` `#0F0D0B` under the page and the sidebar, because the near-black read as too deep |
| Ink `#07080A` for cards, Obsidian `#111214` for input wells, Graphite `#1B1C1E` for badge and form fills | Adapted | The same steps tinted warm: `backgroundBase` `#0F0D0B`, `backgroundRaised` `#181513` (fields), `surfacePrimary` `#201C19` (badges, secondary buttons) |
| The interface is about 98 percent achromatic | Applied | No plain control carries a hue; color marks meaning only (section 4), and a switch that is on takes Success Green because on is a state |
| Primary actions are neutral Mist fills with Iron labels; no chromatic CTA | Applied | `accent` is Mist and `onAccent` is Iron; the green join and support buttons are neutral (section 3) |
| Coral Pulse is the one brand accent, used sparingly | Adapted | Coral marks the live state and destructive actions, never a plain control; its other Raycast uses (logo, hero) do not exist in the app |
| Don't use multiple accent colors in the same surface | Adapted | The operator allowed a small rationed set: amber, green and blue mark status only, recorded in the Skilled Transcriber extension of `DESIGN.md` |
| Electric Sky appears only in hero artwork | Applied | Not used |
| Text primary Pure White, secondary Ash, muted Smoke | Adapted | White, `#B4B4B5` and `#8C8D8D`: Smoke fails 4.5:1 and Ash sat 1.21 times from the lifted Smoke (section 2) |
| Hairline borders `#363739` define edges instead of shadows | Applied | `surfaceBorder` is white at 0.19, which is `#3D3B39` over the warm page; the sidebar shares the page step and is separated from it by the list hairline, not a split view divider |
| Ember Hush `#452324` coral-tinted surface | Not applied | Skilled Transcriber has no brand-anchored content block |
| Info Blue and Success Green are washes, never status colors | Adapted | The Skilled Transcriber extension gives both a status role (section 4); they stay off every control except a switch that is on, whose track is Success Green, as the user asked for a colored on state. The recording player is neutral: a Mist play button with an Iron glyph and a Mist played waveform |
| Placeholder text in Ash | Adapted | The placeholder is the tertiary step, so an empty field reads clearly dimmer than a typed value while keeping 4.5:1 |

### Shape and spacing

| Raycast rule | Decision | Skilled Transcriber |
| --- | --- | --- |
| 8 px radius for buttons and inputs | Applied | `cornerMedium` is 8; buttons and fields default to it |
| 6 px radius for badges | Applied | `TranscriberBadge` is a 6 point rounded tag on `cornerSmall` |
| 16 to 20 px radius for cards | Applied | `cornerLarge` is 16 and `transcriberCard` uses it; `cornerXL` stays 20 |
| 9999 px pills and circular icon containers | Applied as before | Capsule and circle control shapes already exist |
| 8 px spacing grid snapping to 8, 12, 16, 24, 40 | Not applied | Skilled Transcriber's 4 point grid (4, 6, 8, 12, 16, 20, 24, 32) serves dense app rows and 28 point targets; Raycast's grid is measured on a marketing page with 80 to 120 px section gaps |
| Card padding 24 px | Not applied | `transcriberCard` leaves the inset to the page that knows its density |
| Page max width 1200 px | Not applied | Skilled Transcriber's page columns (720 reading, 760 editor, 960 and 1240) are set for windows and zoom |

### Depth

| Raycast rule | Decision | Skilled Transcriber |
| --- | --- | --- |
| No drop shadows on cards or panels | Adapted | Cards keep no shadow. Floating menus and the action panel (the Menu panel family, its pop-up and pull-down triggers, the context menu, the status panel, the custom picker surface and the date panel) draw the `overlay` step of `TranscriberElevation`, one black 80 percent shadow, radius 25, y 18, so a floating list separates from the page under it |
| The "keyboard key" stack: white 5 percent inset top highlight, white 25 percent outer ring, black 20 percent inset bottom | Adapted | Secondary and raised buttons draw a 1 point white highlight at 10 percent (16 percent with Increase Contrast) along their top edge, Raycast's `rgba(255,255,255,0.1) 0 1px 0 inset`; cards keep their single hairline ring. The full three-layer stack was left out under the restrained-depth rule |
| Download buttons take a soft lift shadow | Adapted | Primary and recording buttons keep their 1 point darker lip and inset rim, the same lift without a blurred shadow |
| Glass navigation bar with a 48 px backdrop blur | Not applied | The sidebar is a plain column, and the design rules forbid ornamental blur for its rendering cost |
| Hero gradient geometry | Not applied | It is the one place Raycast breaks its own system; an app screen has no hero |

### Type

| Raycast rule | Decision | Skilled Transcriber |
| --- | --- | --- |
| Inter for all text | Applied | Inter 4.1 is bundled and registered by `AppFonts`; Nunito Sans is gone (section 5) |
| Weights 400 to 600, headings never shout with 700 | Applied | Titles are 500, headlines and section headings 600, `largeTitle` 600 (was 700) |
| Type sizes 11 to 24 for an interface | Applied | The scale in section 5 uses only Raycast sizes |
| Slightly positive letter spacing at large sizes | Not applied | The positive tracking is measured at 56 px hero sizes; app titles stop at 24 |
| OpenType features `calt`, `kern`, `liga`, `ss03` | Adapted | Inter's defaults keep `calt`, `kern` and `liga`; Skilled Transcriber adds tabular figures for counters and leaves the `ss03` stylistic set off |
| Geist Mono for technical micro-labels and version strings | Not applied | Code and identifiers keep the system monospaced font, as the design rules say |
| SF Pro Text only for icon glyphs and numeric callouts | Adapted | Text and numerics use Inter; glyphs are Phosphor vectors at 1.2 times the old SF frame, Bold line, Fill state and Regular display, so no SF Symbol font is drawn outside system-owned marks |
| Icons in Mist on dark surfaces | Not applied | Icons follow the text step of the row they sit in, so a disabled or secondary row dims its icon too |

### Components

| Raycast rule | Decision | Skilled Transcriber |
| --- | --- | --- |
| Neutral filled button: Mist fill, Iron label, 8 px radius | Applied | `.transcriber(.primary)`, and the round play button of the recording player (`MeetingPlayButtonStyle`) in the same Mist and Iron |
| Inset input field: dark well, 8 px radius, white text | Applied | `transcriberField`: Obsidian fill, 8 point radius, white value and Skilled Transcriber's 3:1 edge. A search bar uses the bare field with no well at all. The Dictionary draws its fields bare inside `dictionaryFieldWell()`, the same focused or not. The boxed chrome still strokes a 2 point ring on focus, for example in Find in transcript and the template name field |
| Badge tag: Graphite fill, white text, 6 px radius, tight padding | Applied | The neutral `TranscriberBadge` is Graphite with white text in a 6 point tag; status badges keep their status hue tints |
| Ghost link: Ash text that turns white on hover | Adapted | Links and sort menus are Mist, one step below white, and keep Skilled Transcriber's fill feedback and 28 point targets. A link in meeting notes is Mist with an underline on the page and in the list pane alike, so it reads as a link beside the gray body text without a hue |
| Edge-highlight card defined by a 1 px border | Applied | `transcriberCard`: warm Obsidian `#181513` fill, `surfaceBorder` hairline (`#444140` over the fill), 16 point radius |
| Edge-highlight card, for Markdown code blocks and tables | Adapted | In meeting notes they sit on Obsidian with an 8 point corner and the list hairline (`#24201E`, tinted warm) as their 1 point edge, the line that divides list rows, so a box reads as part of the document. Chat answers draw the same boxes with the 0.5 point `surfaceBorder` edge every other Chat surface takes, so code and tables share one edge within each surface |
| Section header, as a pinned table group | Adapted | An editable table pins a group that waits on the reader above its sort (`TranscriberTableGroupHeader`), the list section header in 11 semibold capitals with its count, in the Amber `warningText` with a dot for a group that needs input, as the old People hero eyebrow did. No new color: the line reuses `warningText`, `textTertiary` and `listHairline` |
| Inset input field, as a table cell | Adapted | An editable table (`design-system/organisms/editable-table.swift`) draws each cell as plain text at rest, a 1 point Slate (`listBorder`) hairline on a hovered row and the Obsidian well with the strong edge while it holds the caret, so a page of fields stays as quiet as a list. No new color: the cell reuses `backgroundRaised`, `listBorder` and `borderStrong` |
| Badge tag, as an insert chip | Adapted | A guided form's placeholder chips (`TranscriberInsertTag`) keep the neutral badge's Graphite fill and 6 point tag with a 1 point `surfaceBorder` edge, so a chip reads as pressable beside a static badge. No new color: the chip reuses `surfacePrimary`, `surfaceBorder` and `backgroundHover` |
| Edge-highlight card, as an inline callout | Adapted | `TranscriberCallout` is the card's Obsidian fill and `surfaceBorder` edge at the 8 point field corner, smaller than a card because it sits inside a form. No new color and no status hue |
| Command menu, as a model picker | Adapted | The model picker is the Menu panel with its field (`TranscriberActionPanel`), grouped by provider like Raycast's command groups, with neutral `TranscriberBadge` tags for capabilities and a secondary-ink footer that names available keys inside the panel height limit. No new color: the rows keep the selection plate and the chosen check |
| Badge tag, as a capability badge | Adapted | A model row's Thinking, Tools, Vision, On this Mac and context tags are neutral badges with a glyph each, so a capability never rests on a hue. At most two show on a row, so the name always reads |
| Slider, as a stepped slider | Adapted | `TranscriberSteppedSlider` draws a 24 point target with a 4 point `surfacePrimary` track, a `textSecondary` fill and marks, and a 14 point `textPrimary` thumb with a `borderStrong` edge. The fill is neutral, like the table meter, and focus draws the thumb's edge in `accentText` |
| Command menu, as a described list | Adapted | The skills menu is the Menu panel with its field, grouped by source like Raycast's command groups, with a description line per row, a quieter note after each group title, a first-run notice on `surfacePrimary` and a preview footer on `backgroundHover`. No new color: the rows keep the selection plate, and a hidden row is marked by a neutral badge with a glyph. Its reorderable sheet rows are `TranscriberReorderableRow`, after React Aria's GridList drag and drop, and an empty filter draws `TranscriberActionPanelEmpty` |
| Settings page, as section navigation tabs | Adapted | Settings is a regular main window page with an in-page `backgroundDeep` section navigation row of icon-over-label tabs on the `surfaceSelected` plate when open and the `backgroundHover` fill under the pointer, a search field on `surfacePrimary`, count badges on `surfacePrimary` with a `surfaceBorder` edge and an `accent` dot for a pending update. After Untitled UI Tabs (button-gray), React Aria Tabs and Radix Tabs. No new color |
| Destructive confirmation, as stop and discard | Adapted | `TranscriberRecordingConfirmation` builds the Stop warning and both discard sheets as one AppKit `NSAlert`, after Untitled UI's destructive modal, with Cancel first on Return and focus and the destructive button last on Command-Delete. In the panels the row leads a Delete group in `destructiveText`, apart from Stop. No new color |
| Edge-highlight card, as a folder tile | Adapted | The folder browser's timeline tile (`FolderTile`) is the card's raised plate at the tier's radius (`cornerSmall`, `cornerMedium`, `cornerLarge`), with a white hairline at `opacitySubtle` at rest, `surfaceBorder` on hover and `borderStrong` when selected on `surfaceSelected`. Its timeline draws in white at `opacityMedium` with the newest bar in `accent`, over an axis at `opacitySubtle`. the selected name pill is `listIron`. Empty and Unfiled use a dashed edge. No new color: every value is an existing role |
| Icons, as Phosphor glyphs | Adapted | Every changeable glyph draws a Phosphor vector at 1.2 times its old SF frame: Bold for line glyphs, Fill for state glyphs and Regular for display sizes of 24 points and up. A weak match composes a small badge glyph. Colour is the surrounding text role, never a new colour |
| Slider, as the icon-size slider | Adapted | `TranscriberSlider` keeps the stepped slider's 4 point `surfacePrimary` track, `textSecondary` fill, `textTertiary` marks and 14 point `textPrimary` thumb for a generic list of steps, with an `accentText` focus ring. No new color |
| Inspector, as a side panel | Adapted | The shared `TranscriberSidePanel` docks on `backgroundBase` behind a `surfaceBorder` hairline in a wide window and overlays on `backgroundRaised` with the panel shadow elsewhere, with a 44 point header that holds the title and a close button |
| Sidebar, as a compact overlay | Adapted | Below the 760 point compact breakpoint the sidebar starts as the 68 point rail. Opening it draws the full 196 point sidebar at the leading edge on `backgroundRaised` with a 1pt `listBorder` trailing edge, the list top highlight and the floating panel shadow (black at `opacityHeavy` 0.80, radius 25, y 18), over a full-window scrim of black at `opacityStrong` 0.60. The detail keeps the rail width and does not reflow. No new color: every value is an existing role or opacity token |
| Selected row: a single coral highlight | Not applied | Coral means live here; a selected row sits on the `surfaceSelected` plate `#26221F`, one lighter step of the ladder, as in Raycast's list rows |
| Focus | Raycast draws no focus ring | Caret only is the rule for every text field in the Raycast screens, popover fields included. Bare fields and the Dictionary meet it; boxed fields elsewhere still ring |
| Settings form switch: 30 by 18, gray knob when off, Ash track when on | Adapted | `TranscriberSwitchStyle`: the native switch at its mini size, about 36 by 16, the size nearest the mockup; the knob stays white in both states because the native switch has no knob color, and the on track is the `toggleAccent` tint, Success Green rather than Ash, by the operator's choice (Skilled Transcriber extension) |

---

## 7. CONTRAST

Every pair was computed with the app's own WCAG formula. Text needs 4.5:1, a field edge and a non-text control 3:1, and accent text 6:1.

| Pair | Lowest |
| --- | --- |
| textPrimary on the six surfaces | 15.78 |
| textSecondary on the six surfaces | 7.62 |
| textTertiary on the six surfaces | 4.74 |
| borderStrong on raised, base and primary | 3.28 |
| Iron on Mist, at rest, hover and pressed | 5.89 |
| Iron on the join menu segment | 5.95 |
| accentText (Mist) on the six surfaces, and on accent tints over deep, base and raised | 6.71 |
| White on the badge fill | 4.74 |
| Success Green switch track on the six surfaces | 8.49 |
| Success Green track against the compact switch's Slate off track | 7.12 |
| White knob on the Success Green track | 1.86 (the system's own green switch: 2.02) |
| Ash knob on the compact switch's Slate off track | 4.82 |
| Dark ink on coral, at rest and pressed | 5.22 |
| Coral destructive text on the six surfaces, and on red tints over deep, base and raised | 5.02 |
| Success Green text on the six surfaces, and on green tints over deep, base and raised | 7.28 |
| Signal Amber text on the six surfaces | 9.98 |
| Info Blue on the six surfaces | 7.93 |
| Played waveform (Mist) on the raised well | 14.56 |
| Played waveform (Mist) against the unplayed bars, and against the previewed bars | 4.38, 2.75 |
| Unplayed waveform (white at 0.36) on the raised well | 3.33 |
| Field value against its placeholder | 3.33 times |

No pair fails. The knob is a shape on a moving control, not text, and it also carries the system's own shadow. The state also reads from the track hue against the gray off track and from the knob's side.

---

## 8. TOKEN TIERS

The theme is split into three tiers, and a screen reads only the middle one.

| Tier | Holds | Swift |
| --- | --- | --- |
| Primitive | The raw values: the warm surface ladder, Slate, Iron, Ash, the lifted Smoke, White, the secondary gray, Mist, the join segment, the four hues and the dark ink | `TranscriberPalette`, in `design-system/tokens/palette.swift` |
| Semantic | What a value means: backgrounds, surfaces, text inks, the accent and its derivations, status colors, the type ramp, spacing, radii, control heights and icon sizes | `TranscriberTheme`, in `design-system/tokens/theme.swift` |
| Component | One component's own decisions, such as a list row's height or a switch's metrics | a `Tokens` or `Metrics` enum in the component's file |

Two rules keep the tiers apart:

- A screen reads semantic roles, never `TranscriberPalette`. The primitive tier is read by `TranscriberTheme` and by the tests that prove a role resolved to it.
- A raw hex value is written once, in `TranscriberPalette`; `rg -n 'Hex = 0x' sources/native-app` names only that file. One primitive can serve more than one role where one ink carries two meanings, such as Iron for `listIron` and `onAccent`.

The roles the audit found missing are now named, and they carry the values the screens already draw, so nothing moved on screen:

| Role | Value | Use |
| --- | --- | --- |
| `paneTitle()` | 15 point semibold | The pane header title, at nine main-window sites, four of them pane headers |
| `controlHeight` | 28 | A field, a regular control and the hit target a dense row keeps |
| `compactControlHeight` | 22 | The statline switch and other compact controls |
| `hairline` | 1 | A one point rule; it does not follow the zoom |
| `glyphSmall`, `glyphMedium`, `glyphLarge`, `glyphDisplay` | 14, 16, 20, 32 | Phosphor glyph frames at 1.2 times the SF size they replace: rows and menus, sidebar and fields, headers, empty states |
| `glyphWeightLine`, `glyphWeightState`, `glyphWeightDisplay` | Bold, Fill, Regular | The default line glyph, an active or selected state glyph, and the display weight for 24 points and up |

The Menu panel family reads its component sizes from `TranscriberListMetrics` and `TranscriberMenuPanelLayout` and its trigger sizes from `TranscriberMenuTriggerLayout`: panel width 330 (220 to 330 fitted for the List variant), 260 for List with field, row height 32 (46 with a description line), scroll cap 340, panel padding 6, search height 34, back row 28, mark column 14 with 6 gap, icon slot 15, corner 12, shadow opacity 0.8 radius 25 y 18, trigger height 28 corner 7, pop-up indicator 9 and pull-down indicator 8. Every value is a component tier number or a `TranscriberTheme` role, never a raw hex.

Call sites move onto these roles screen by screen in later phases, where each move is a reviewed render diff. The off-scale radii and one-off sizes stay as they are until their screen's turn; that is the operator's "add few roles, snap rest" decision.

---

## 9. CHART, WARNING AND FOCUS ROLES

Four roles stand beside the table above. `textReading` is `#CDCDCE` for long text, `textRow` is `#E6E6E6` for the words of a row under its title, `textSelection` is `#454647` as the plate behind selected text and `chartTrack` is `#454647` as the empty length of a meter. With the macOS Increase Contrast setting on, `surfaceBorder` and `listBorder` resolve to `borderStrong` and `listHairline` to `surfaceBorder`. The table and `tokens.json` hold the values with the setting off.

The chart roles `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries`, the five-step sequential scale `chartSequential1` to `chartSequential5` (warm graphite, deep teal, mid teal, meadow, lime) and the categorical set `chartCategory1` to `chartCategory7` with `chartCategoryRest` are roles drawn from palette primitives only, never a third-party chart hue. The deep teal, mid teal, meadow, teal, lime, violet and rose primitives exist for these chart roles, and neighbouring steps of the sequential scale are at least 1.6:1 apart. `TranscriberStatusTone` gives every status one fill, `statusFill` 0.12, and one edge, `statusBorder` 0.30, in its own hue. `warningTintRest` and `warningBorder` are the amber pair by its older names. The shared focus ring, `transcriberFocusRing`, uses `focusRingWidth` 2 and `focusRingGap` 2 on `accentText` outside a dark gap, or stands inside a full-width row, a table cell or a field, and `searchHighlight` is Mist at the hover tint over the palette replacing the earlier search match pair. `scrim` is black at `scrimOpacity` 0.30 behind a sheet or panel. `chatScrim` uses `backgroundDeep` at `chatScrimOpacity` 0.28 behind an overlaid chat inspector, and the chat layout lengths (268 sidebar, 420 reading minimum, 300 inspector, 988 dock minimum, 42 search row, 36 footer, 44 composer and header) are exported under the chat metrics group. The Markdown answer rhythm roles (heading top spacing 16, 14, 12, 10, 8 and 6 by level, 6 block spacing and 4 blank height) are exported under the markdown metrics group and passed to the answer renderer through `TranscriberChatTheme`. All of them are exported in `tokens.json`.
