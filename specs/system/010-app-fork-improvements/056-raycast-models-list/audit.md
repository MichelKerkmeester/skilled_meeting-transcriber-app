---
title: "Audit: Phase 56: raycast-models-list"
description: "The Models screens beside decision 3A: matched numbers, remaining differences with their reasons and the comparison images."
trigger_phrases:
  - "raycast models list audit"
importance_tier: "normal"
contextType: "general"
---
# Audit: Phase 56: raycast-models-list

Mockup: decision 3A of `specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html` (section 3), its two A figures drawn with headless Chrome at 2x into `~/transcriber-recovery/056-work/mock/3a-update.png` and `3a-downloading.png`. The figure is medium fidelity at about 0.72 of app scale (12 pixel base type), so sizes are compared after scaling. Renders: `~/transcriber-recovery/056-work/before/` (clean 40385e5) and `after5/` (final tree after the review fixes, on d81a564), 1225 by 800 points at 1x.

## Comparison images

Mockup, before and after at one height, in `~/transcriber-recovery/056-work/sbs/`: `models-list-detail.png`, `models-streaming.png`, `models-cleanup.png`, `models-quill.png`, `models-cotypist.png`; mockup and after only for the new shots: `models-update.png`, `models-downloading.png`, `models-narrow.png`, `models-action-panel.png`, `models-minimum.png`.

## Matched numbers (measured on the renders, in points)

| Item | Mockup (scaled to app) | After |
|------|--------|-------|
| Search bar | 48, "Search models…", scope chip "All categories" right | 48, the shared bare field and `transcriberScopeChip` |
| Row height | 26 in the sketch, 36 at app scale | 36 (rows at y 97, 133, 169) |
| Row parts | glyph 16, name medium, size gray, chip right | glyph 16 (radius 4), name 13 medium, size 11 `listAsh`, chip 18 high |
| Chips | Active green with dot, Update blue, Download and Downloaded gray, percent white | the same inks on the chip gray, 6 point dot before Active |
| Group headings | 10.5 gray, by category | `TranscriberListSectionHeader`: Dictation, Live meetings, Cleanup, Quill, Cotypist |
| Selected row | the selected gray plate | `TranscriberSelectionPlate`, radius 7 |
| Pane | glyph 28, title 15 semibold, category line 11 gray | glyph 28, 15 semibold, 12 tertiary "Dictation · on device" |
| Facts | label column 90, two-tone | `PeoplePaneFacts`: 80 point Ash labels, secondary values |
| Update notice | info blue on a dark tint, hairline | Info Blue text on an 8 percent tint with a 25 percent edge |
| Buttons | primary Mist fill, secondary bordered, Delete coral bordered | `.primary`, `.secondary`, `.destructive`, 28 high |
| Progress | bar in the pane, percent in the row | bar and status line in the pane, percent chip in the row |
| Action bar | count left, Update ↵, Set active ⌘↵, Actions ⌘K | 38 high, count left, Set Active ⌘↵, Update… ↵, Actions ⌘K |
| Sidebar | one Models row under a Models heading | one Models row under the Models heading of the section list at the hand-off. Packet 093 later moved it into the separate Settings window as the Models tab and retired the narrow and minimum Models renders 31d and 31f |

## Remaining differences and reasons

- The bar puts Set Active before Update: `TranscriberActionBar` draws its second action before the primary, and it is shared.
- The bar reads "27 models · 9 downloaded" in place of "3.8 GB on disk": disk size needs a disk read the view may not make.
- No ↵ key cap inside the pane's main button: the bar names Return's action.
- Rows with no logo show two letters on the chip gray as the sketch does; in the app the bundle logos show. The render host has no bundle logos.
- Models families (Parakeet, Whisper, Bodhan Core and Flex) are one row each with the variant menu in the pane, rather than one row per variant: the pane carries the variant choice the brief names.
- The sketch moves Experimental below Models and adds Shortcuts to the section list; the repo rule fixes the Settings order and Shortcuts is decision 4.
- While downloading, the sketch's "Cancel ⌘." is Pause on Return: Command-period belongs to the Meeting menu's Stop, and the transfer resumes rather than restarts.
- At the 520 point minimum the search field is short beside two chips (scope and sections) in the hand-off state. Packet 093 retired the narrow and minimum settings and Models renders along with that layout.

## Closure update

Closed in the fixB lane on 2026-12-18 at head `c2dbdb47`. Packet 071 restated the Models row into the fixed 100 point status column before the glyph with setting chips after the name, and packet 093 made Models the Models tab of the separate Settings window, retiring 31d and 31f. The fixB lane aligned `references/user-guide.md` and the Models playbook to that row and navigation, removed the dead compact-search fields and recorded clean build and gate runs. The comparison images named above sit in `~/transcriber-recovery/056-work/sbs/` outside this repository and are left as an operator item in `implementation-summary.md`.
