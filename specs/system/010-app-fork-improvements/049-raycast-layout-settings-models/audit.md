---
title: "Audit: Phase 49: raycast-layout-settings-models"
description: "The Settings and Models screens beside the approved mockup: matched numbers, remaining differences with their reasons and the comparison images."
trigger_phrases:
  - "raycast layout settings models audit"
importance_tier: "normal"
contextType: "general"
---
# Audit: Phase 49: raycast-layout-settings-models

Mockup: `~/transcriber-recovery/mockups/settings.png` (980 by 640 points at 2x) and the `#settings` CSS of `proposal/index.html`. Renders: `~/transcriber-recovery/049-work/before4391/` (clean 4391285) and `after12/` (final tree), 1225 by 800 points at 1x.

## Comparison images

Mockup, before and after at one height, in `~/transcriber-recovery/049-work/sbs/`: `settings-general.png`, `settings-dictation.png`, `settings-meetings.png`, `settings-appearance.png`, `settings-experimental.png`, `models-dictation.png`, `models-streaming.png`, `models-postprocessing.png`, `models-quill.png`, `models-cotypist.png`, `settings-general-narrow.png`, `settings-general-minimum.png`, `settings-meetings-narrow.png` (the three new shots show mockup and after only). The mockup has one settings picture, so every image shows it as the reference.

## Matched numbers (measured on the renders, in points)

| Item | Mockup | After |
|------|--------|-------|
| Search bar | 48, hairline under | 48, hairline at y 47 |
| Section list width | 190, hairline right | 190, hairline at x 387 (196 + 1 + 190) |
| Selected section plate | x 8, w 172, top 11, h 28 | x 8, w 174, top 10, h 28 |
| Section rows | 28, 13 point text | 28, 13 point text |
| Form inset | 22 left and right, 6 top | 22 and 6 |
| First heading | 14 below the form top, 11 gray | 14 for the first, 18 for the rest, 11 semibold tertiary (repo rule) |
| First row hairline | y 125.3 below the window top | y 135 (46 point rows) |
| Row pitch | 40, hairline in the row | 46 by the user's spacing request (135, 181; 352, 398, 444 ...) |
| Labels | 13 | 14 (repo rule, user decision B) |
| Subtitle | 11 gray | 11 helper; warnings and errors 12 medium |
| Granted | green dot and 12 point text | 8 point dot and 12 point text, `successText` |
| Buttons | 11.5 text, 25.5 high | 12 text, 26 high (Grant 52 by 26 against 50 by 25.5) |
| Set up sync | at its own width, right | at its own width, right |
| Local storage | one row, size right | one row, size right, breakdown on demand |

## Remaining differences and reasons

- Switch 36 by 16 with a white off thumb against 30 by 18 with a gray thumb: native switch sizes and colors.
- A 28 point slot left of "Granted" for the hover System Settings link: kept so the link stays reachable.
- A "Restart Skilled Transcriber…" row and a Data group show below the mockup's last row: real settings the mockup leaves out.
- Section icons are SF Symbols, not the mockup's placeholder squares, as in the sidebar.
- The Models group lists the app's categories (Dictation, Live meetings, Cleanup, Quill, Cotypist), not the mockup's placeholder names.
- Model groups keep several lines each; there is no Models mockup, and turning each model into one row would move its variant, language and progress controls.
- Content background stays #07080a, a token outside this step.
- Rows are 46 points and labels 14 points against the mockup's 40 and 13: the user chose the repo type rule and asked for looser rows.
- Search bar, sidebar and window chrome come from main (4391285); Settings reuses the Meetings search bar recipe unchanged.

## Live-data audit of the renders

- Calendars and their accounts: routed to a fixture `CalendarReader` ("Fixture account" with Work and Team, "Subscribed Calendars" with Holidays, no events). `28-settings-meetings-full.png` now shows only these.
- Region format (locale name in the Apple Speech menu, decimal comma in sizes, date and time style): pinned to English (Europe) for the run.
- Still live, not personal: the TCC permission states of the test process and the audio input list (its menu items are never drawn).
- Live only on a user action, never in a render: meeting attendees when a meeting starts, contacts pickers.
- Read but not drawn: the device name for iCloud sync, the Claude Code executable (availability only).
- Already synthetic: the home folder, agent folders, the auto-export path and the storage scan.
