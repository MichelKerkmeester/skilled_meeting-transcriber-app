---
title: "Skilled Transcriber component reference"
description: "Every shared component of the Skilled Transcriber main window, grouped by tier, each with its component folder, its Swift source, its states and its dedicated gallery picture, in the one Dark appearance."
trigger_phrases:
  - "Skilled Transcriber components"
  - "Skilled Transcriber design system pictures"
importance_tier: normal
contextType: reference
version: 1.2.0.0
---

# Component reference

Head: c92d2609c5c6179f68ccc7fab1a1d923c1df5db6
tree: the working tree at e757bf2e for the earlier sets, at aa698627 for the twelve folded chat galleries, and at ad90355a for the markdown response, tool and activity row galleries re-taken after the convention token fix, at d08a30c3 for the page header gallery, and at 1359a8c8 for the sidebar and donut chart galleries, at c4b5f4d1 for the chart, stat strip, list row, notice, action bar and achievement galleries, and at f04ba73a and 251253b6 for the notice, bar chart, calendar heatmap, stat strip and sparkline galleries, and at e5ad959c for the achievement, bar chart, sparkline, stat strip, creation actions, action panel and pop-up button galleries, and at a756756b for the three Today card galleries, then at 0cc609ef for the same three, all drawn in the test host with the fixture harness. On 2026-12-22 all galleries were drawn once more at e46c5208 and compared with the drawing before them: only two moving galleries differ, so none was replaced, and up to ff2447b5 the app sources changed only in the text of a system alert, which no picture shows. Up to 5ac22c32 they changed in the cleanup model list, a licence row and the first launch, which no gallery shows. The settings rows gallery was drawn there again and matches. Up to fce1bf70 they changed in how a downloaded cleanup model is chosen, and the settings rows gallery drawn there differs only in faint shading, and at 9228a3c8 for the page actions gallery
app: Skilled Transcriber 0.1.1.0 (the fork), drawn at 100 percent zoom, 1x pixels
pictures: 129 component galleries, grouped by tier and stored under `dark/`
font: Inter, bundled with the app; Phosphor icons for glyphs

Each picture is one dedicated gallery of a shared component: every variant, size and state the component takes, including the forced hover, pressed, focused, disabled and selected looks read through `TranscriberForcedInteractionState`. Shared sheets that remain from earlier sets stay listed under Extra galleries.

The component manifest in `app/design-system/components.json` names each component, its tier, its variants, its component folder page under `app/design-system/components/<name>/README.md` and its dedicated gallery.

## Tier 1

| # | Gallery | Component | Folder | Source | Picture |
|---|---|---|---|---|---|
| 1 | buttons | Button | `app/design-system/components/button/README.md` | `app/native/sources/native-app/design-system/atoms/button-style.swift` | [dark](./dark/buttons.png) |
| 2 | floating-glass-button | Floating glass button | `app/design-system/components/floating-glass-button/README.md` | `app/native/sources/native-app/design-system/atoms/floating-glass-button-style.swift` | [dark](./dark/floating-glass-button.png) |
| 3 | text-button | Text button | `app/design-system/components/text-button/README.md` | `app/native/sources/native-app/design-system/atoms/text-button.swift` | [dark](./dark/text-button.png) |
| 4 | badge | Badge | `app/design-system/components/badge/README.md` | `app/native/sources/native-app/design-system/atoms/badge.swift` | [dark](./dark/badge.png) |
| 5 | icon | Icon | `app/design-system/components/icon/README.md` | `app/native/sources/native-app/design-system/atoms/icon.swift` | [dark](./dark/icon.png) |
| 6 | stored-icon | Stored icon | `app/design-system/components/stored-icon/README.md` | `app/native/sources/native-app/design-system/atoms/icon.swift` | [dark](./dark/stored-icon.png) |
| 7 | key-cap | Key cap | `app/design-system/components/key-cap/README.md` | `app/native/sources/native-app/design-system/atoms/key-cap.swift` | [dark](./dark/key-cap.png) |
| 8 | shortcut-hint | Shortcut hint | `app/design-system/components/shortcut-hint/README.md` | `app/native/sources/native-app/design-system/atoms/key-cap.swift` | [dark](./dark/shortcut-hint.png) |
| 9 | selection-plate | Selection plate | `app/design-system/components/selection-plate/README.md` | `app/native/sources/native-app/design-system/molecules/list-row.swift` | [dark](./dark/selection-plate.png) |
| 10 | list-row | List row | `app/design-system/components/list-row/README.md` | `app/native/sources/native-app/design-system/molecules/list-row.swift` | [dark](./dark/list-row.png) |
| 11 | avatar | Avatar | `app/design-system/components/avatar/README.md` | `app/native/sources/native-app/design-system/atoms/avatar.swift` | [dark](./dark/avatar.png) |
| 12 | section-header | List section header | `app/design-system/components/section-header/README.md` | `app/native/sources/native-app/design-system/molecules/section-header.swift` | [dark](./dark/section-header.png) |
| 13 | scope-chip | Scope chip | `app/design-system/components/scope-chip/README.md` | `app/native/sources/native-app/design-system/molecules/scope-chip.swift` | [dark](./dark/scope-chip.png) |
| 14 | action-bar | Action bar | `app/design-system/components/action-bar/README.md` | `app/native/sources/native-app/design-system/organisms/action-bar.swift` | [dark](./dark/action-bar.png) |
| 15 | form-section-header | Form section header | `app/design-system/components/form-section-header/README.md` | `app/native/sources/native-app/design-system/molecules/form-parts.swift` | [dark](./dark/form-section-header.png) |
| 16 | callout | Callout | `app/design-system/components/callout/README.md` | `app/native/sources/native-app/design-system/molecules/form-parts.swift` | [dark](./dark/callout.png) |
| 17 | tag-group | Tag group | `app/design-system/components/tag-group/README.md` | `app/native/sources/native-app/design-system/molecules/form-parts.swift` | [dark](./dark/tag-group.png) |
| 18 | popover-title | Popover title | `app/design-system/components/popover-title/README.md` | `app/native/sources/native-app/design-system/molecules/form-parts.swift` | [dark](./dark/popover-title.png) |
| 19 | segmented-switch | Segmented control | `app/design-system/components/segmented-control/README.md` | `app/native/sources/native-app/design-system/molecules/segmented-control.swift` | [dark](./dark/segmented-switch.png) |
| 20 | underline-tabs | Underline tabs | `app/design-system/components/underline-tabs/README.md` | `app/native/sources/native-app/design-system/molecules/underline-tabs.swift` | [dark](./dark/underline-tabs.png) |
| 21 | stepped-slider | Stepped slider | `app/design-system/components/stepped-slider/README.md` | `app/native/sources/native-app/design-system/molecules/stepped-slider.swift` | [dark](./dark/stepped-slider.png) |
| 22 | search-field | Search field | `app/design-system/components/search-field/README.md` | `app/native/sources/native-app/design-system/molecules/search-bar.swift` | [dark](./dark/search-field.png) |
| 23 | search-bar | Search bar | `app/design-system/components/search-bar/README.md` | `app/native/sources/native-app/design-system/molecules/search-bar.swift` | [dark](./dark/search-bar.png) |
| 24 | empty-state | Empty state | `app/design-system/components/empty-state/README.md` | `app/native/sources/native-app/design-system/molecules/empty-state.swift` | [dark](./dark/empty-state.png) |
| 25 | switch | Switch | `app/design-system/components/switch/README.md` | `app/native/sources/native-app/design-system/atoms/switch-style.swift` | [dark](./dark/switch.png) |
| 26 | setting-control | Setting control | `app/design-system/components/setting-control/README.md` | `app/native/sources/native-app/design-system/organisms/setting-control.swift` | [dark](./dark/setting-control.png) |
| 27 | slider | Slider | `app/design-system/components/slider/README.md` | `app/native/sources/native-app/design-system/molecules/slider.swift` | [dark](./dark/slider.png) |
| 28 | sort-chip | Sort chip | `app/design-system/components/sort-chip/README.md` | `app/native/sources/native-app/design-system/organisms/sort-chip.swift` | [dark](./dark/sort-chip.png) |
| 29 | folder-tile | Folder tile | `app/design-system/components/folder-tile/README.md` | `app/native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` | [dark](./dark/folder-tile.png) |
| 30 | path-bar | Path bar | `app/design-system/components/path-bar/README.md` | `app/native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` | [dark](./dark/path-bar.png) |
| 31 | avatar-stack | Avatar stack | `app/design-system/components/avatar-stack/README.md` | `app/native/sources/native-app/design-system/organisms/person-card.swift` | [dark](./dark/avatar-stack.png) |
| 32 | pop-up-button | Pop-up button | `app/design-system/components/pop-up-button/README.md` | `app/native/sources/native-app/design-system/organisms/menu-panel.swift` | [dark](./dark/pop-up-button.png) |
| 33 | overlay-dismiss-layer | Overlay dismiss layer | `app/design-system/components/overlay-dismiss-layer/README.md` | `app/native/sources/native-app/design-system/molecules/overlay-dismiss-layer.swift` | [dark](./dark/overlay-dismiss-layer.png) |
| 34 | editor | Text area | `app/design-system/components/text-area/README.md` | `app/native/sources/native-app/design-system/molecules/form-parts.swift` | [dark](./dark/editor.png) |
| 35 | panel-button | Panel button | `app/design-system/components/panel-button/README.md` | `app/native/sources/native-app/design-system/organisms/item-context-menu.swift` | [dark](./dark/panel-button.png) |
| 36 | settings-rows | Side panel | `app/design-system/components/side-panel/README.md` | `app/native/sources/native-app/design-system/organisms/side-panel.swift` | [dark](./dark/settings-rows.png) |
| 37 | icon-button | Icon button | `app/design-system/components/icon-button/README.md` | `app/native/sources/native-app/design-system/atoms/icon-button.swift` | [dark](./dark/icon-button.png) |
| 38 | icon-label | Icon label | `app/design-system/components/icon-label/README.md` | `app/native/sources/native-app/design-system/atoms/icon-button.swift` | [dark](./dark/icon-label.png) |
| 39 | field | Field | `app/design-system/components/field/README.md` | `app/native/sources/native-app/design-system/atoms/field-style.swift` | [dark](./dark/field.png) |
| 40 | divider | Divider | `app/design-system/components/divider/README.md` | `app/native/sources/native-app/design-system/atoms/divider.swift` | [dark](./dark/divider.png) |
| 41 | pane-header | Pane header | `app/design-system/components/pane-header/README.md` | `app/native/sources/native-app/design-system/molecules/pane-header.swift` | [dark](./dark/pane-header.png) |
| 42 | notice | Notice | `app/design-system/components/notice/README.md` | `app/native/sources/native-app/design-system/molecules/notice.swift` | [dark](./dark/notice.png) |
| 43 | menu-label | Menu label | `app/design-system/components/menu-label/README.md` | `app/native/sources/native-app/design-system/molecules/menu-label.swift` | [dark](./dark/menu-label.png) |
| 44 | card | Card | `app/design-system/components/card/README.md` | `app/native/sources/native-app/design-system/organisms/card.swift` | [dark](./dark/card.png) |
| 45 | player-controls | Player controls | `app/design-system/components/player-controls/README.md` | `app/native/sources/native-app/design-system/organisms/player-controls.swift` | [dark](./dark/player-controls.png) |
| 46 | list-screen | List screen | `app/design-system/components/list-screen/README.md` | `app/native/sources/native-app/design-system/organisms/list-screen.swift` | [dark](./dark/list-screen.png) |
| 47 | search-highlight | Search highlight | `app/design-system/components/search-highlight/README.md` | `app/native/sources/native-app/design-system/molecules/search-highlight.swift` | [dark](./dark/search-highlight.png) |
| 48 | time-link | Time link | `app/design-system/components/time-link/README.md` | `app/native/sources/native-app/design-system/atoms/time-link.swift` | [dark](./dark/time-link.png) |
| 49 | decision-row | Decision row | `app/design-system/components/decision-row/README.md` | `app/native/sources/native-app/design-system/molecules/decision-row.swift` | [dark](./dark/decision-row.png) |
| 50 | action-item-row | Action item row | `app/design-system/components/action-item-row/README.md` | `app/native/sources/native-app/design-system/molecules/action-item-row.swift` | [dark](./dark/action-item-row.png) |
| 51 | transcript-turn | Transcript turn | `app/design-system/components/transcript-turn/README.md` | `app/native/sources/native-app/design-system/molecules/transcript-turn.swift` | [dark](./dark/transcript-turn.png) |
| 52 | recording-bar | Recording bar | `app/design-system/components/recording-bar/README.md` | `app/native/sources/native-app/design-system/organisms/recording-bar.swift` | [dark](./dark/recording-bar.png) |
| 53 | block-handle | Block handle | `app/design-system/components/block-handle/README.md` | `app/native/sources/native-app/design-system/molecules/block-handle.swift` | [dark](./dark/block-handle.png) |
| 54 | page-actions | Page actions | `app/design-system/components/page-actions/README.md` | `app/native/sources/native-app/design-system/molecules/page-actions.swift` | [dark](./dark/page-actions.png) |
| 55 | stat-strip | Stat strip | `app/design-system/components/stat-strip/README.md` | `app/native/sources/native-app/design-system/molecules/stat-strip.swift` | [dark](./dark/stat-strip.png) |
| 56 | line-numbered-editor | Line-numbered editor | `app/design-system/components/line-numbered-editor/README.md` | `app/native/sources/native-app/design-system/molecules/line-numbered-editor.swift` | [dark](./dark/line-numbered-editor.png) |
| 57 | sample-notes-preview | Sample notes preview | `app/design-system/components/sample-notes-preview/README.md` | `app/native/sources/native-app/design-system/molecules/sample-notes-preview.swift` | [dark](./dark/sample-notes-preview.png) |
| 58 | sheet-footer | Sheet footer | `app/design-system/components/sheet-footer/README.md` | `app/native/sources/native-app/design-system/molecules/sheet-footer.swift` | [dark](./dark/sheet-footer.png) |
| 59 | capture-mode-switch | Capture mode switch | `app/design-system/components/capture-mode-switch/README.md` | `app/native/sources/native-app/design-system/molecules/capture-mode-switch.swift` | [dark](./dark/capture-mode-switch.png) |
| 60 | update-badge | Update badge | `app/design-system/components/update-badge/README.md` | `app/native/sources/native-app/design-system/atoms/update-badge.swift` | [dark](./dark/update-badge.png) |
| 61 | creation-actions | Creation actions | `app/design-system/components/creation-actions/README.md` | `app/native/sources/native-app/design-system/molecules/creation-actions.swift` | [dark](./dark/creation-actions.png) |
| 62 | stats-line | Stats line | `app/design-system/components/stats-line/README.md` | `app/native/sources/native-app/design-system/molecules/stats-line.swift` | [dark](./dark/stats-line.png) |
| 63 | model-picker-header | Model picker header | `app/design-system/components/model-picker-header/README.md` | `app/native/sources/native-app/design-system/molecules/model-picker-header.swift` | [dark](./dark/model-picker-header.png) |
| 64 | model-uses | Model uses | `app/design-system/components/model-uses/README.md` | `app/native/sources/native-app/design-system/molecules/model-use-list.swift` | [dark](./dark/model-uses.png) |
| 65 | phosphor-icon | Phosphor icon | `app/design-system/components/phosphor-icon/README.md` | `app/native/sources/native-app/design-system/atoms/phosphor-icon.swift` | [dark](./dark/phosphor-icon.png) |
| 66 | shimmer | Shimmer | `app/design-system/components/shimmer/README.md` | `app/native/sources/native-app/design-system/atoms/shimmer.swift` | [dark](./dark/shimmer.png) |
| 67 | disclosure | Disclosure | `app/design-system/components/disclosure/README.md` | `app/native/sources/native-app/design-system/molecules/disclosure.swift` | [dark](./dark/disclosure.png) |
| 68 | activity-row | Activity row | `app/design-system/components/activity-row/README.md` | `app/native/sources/native-app/design-system/molecules/activity-row.swift` | [dark](./dark/activity-row.png) |
| 69 | reasoning | Reasoning | `app/design-system/components/reasoning/README.md` | `app/native/sources/native-app/design-system/organisms/reasoning.swift` | [dark](./dark/reasoning.png) |
| 70 | source-passage | Source passage | `app/design-system/components/source-passage/README.md` | `app/native/sources/native-app/design-system/molecules/source-passage.swift` | [dark](./dark/source-passage.png) |
| 71 | message | Message | `app/design-system/components/message/README.md` | `app/native/sources/native-app/design-system/molecules/message.swift` | [dark](./dark/message.png) |
| 72 | attachment | Attachment | `app/design-system/components/attachment/README.md` | `app/native/sources/native-app/design-system/molecules/attachment.swift` | [dark](./dark/attachment.png) |
| 73 | attachment-preview | Attachment preview | `app/design-system/components/attachment-preview/README.md` | `app/native/sources/native-app/design-system/molecules/attachment-preview.swift` | [dark](./dark/attachment-preview.png) |
| 74 | tool | Tool | `app/design-system/components/tool/README.md` | `app/native/sources/native-app/design-system/molecules/tool.swift` | [dark](./dark/tool.png) |
| 75 | markdown-box | Markdown box | `app/design-system/components/markdown-box/README.md` | `app/native/sources/native-app/design-system/organisms/markdown-layout.swift` | [dark](./dark/markdown-box.png) |
| 76 | markdown-response | Markdown response | `app/design-system/components/markdown-response/README.md` | `app/native/sources/native-app/design-system/organisms/markdown-response.swift` | [dark](./dark/markdown-response.png) |
| 77 | sparkline | Sparkline | `app/design-system/components/sparkline/README.md` | `app/native/sources/native-app/design-system/molecules/sparkline.swift` | [dark](./dark/sparkline.png) |
| 78 | achievement-badge | Achievement badge | `app/design-system/components/achievement-badge/README.md` | `app/native/sources/native-app/design-system/organisms/achievement-card.swift` | [dark](./dark/achievement-badge.png) |
| 79 | achievement-card | Achievement card | `app/design-system/components/achievement-card/README.md` | `app/native/sources/native-app/design-system/organisms/achievement-card.swift` | [dark](./dark/achievement-card.png) |
| 80 | achievement-gallery | Achievement gallery | `app/design-system/components/achievement-gallery/README.md` | `app/native/sources/native-app/design-system/organisms/achievement-card.swift` | [dark](./dark/achievement-gallery.png) |
| 81 | settings-form-skeleton | Settings form skeleton | `app/design-system/components/settings-form-skeleton/README.md` | `app/native/sources/native-app/design-system/organisms/setting-row.swift` | [dark](./dark/settings-form-skeleton.png) |

## Tier 2

| # | Gallery | Component | Folder | Source | Picture |
|---|---|---|---|---|---|
| 1 | toolbar-tabs | Toolbar tabs | `app/design-system/components/toolbar-tabs/README.md` | `app/native/sources/native-app/design-system/molecules/toolbar-tabs.swift` | [dark](./dark/toolbar-tabs.png) |
| 2 | action-panel | Action panel | `app/design-system/components/action-panel/README.md` | `app/native/sources/native-app/design-system/organisms/action-panel.swift` | [dark](./dark/action-panel.png) |
| 3 | pull-down-button | Pull-down button | `app/design-system/components/pull-down-button/README.md` | `app/native/sources/native-app/design-system/organisms/item-context-menu.swift` | [dark](./dark/pull-down-button.png) |
| 4 | menu-trigger | Menu trigger | `app/design-system/components/menu-trigger/README.md` | `app/native/sources/native-app/design-system/organisms/item-context-menu.swift` | [dark](./dark/menu-trigger.png) |
| 5 | context-menu | Context menu | `app/design-system/components/context-menu/README.md` | `app/native/sources/native-app/design-system/organisms/item-context-menu.swift` | [dark](./dark/context-menu.png) |
| 6 | inline-table-parts | Editable table | `app/design-system/components/editable-table/README.md` | `app/native/sources/native-app/design-system/organisms/editable-table.swift` | [dark](./dark/inline-table-parts.png) |
| 7 | tile-grid | Tile grid | `app/design-system/components/tile-grid/README.md` | `app/native/sources/native-app/design-system/organisms/tile-grid.swift` | [dark](./dark/tile-grid.png) |
| 8 | columns-browser | Columns browser | `app/design-system/components/columns-browser/README.md` | `app/native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` | [dark](./dark/columns-browser.png) |
| 9 | people-parts | Person card | `app/design-system/components/person-card/README.md` | `app/native/sources/native-app/design-system/organisms/person-card.swift` | [dark](./dark/people-parts.png) |
| 10 | date-field | Date field | `app/design-system/components/date-field/README.md` | `app/native/sources/native-app/design-system/organisms/date-field.swift` | [dark](./dark/date-field.png) |
| 11 | calendar | Calendar | `app/design-system/components/calendar/README.md` | `app/native/sources/native-app/design-system/organisms/date-field.swift` | [dark](./dark/calendar.png) |
| 12 | sidebar | Sidebar | `app/design-system/components/sidebar/README.md` | `app/native/sources/native-app/design-system/organisms/sidebar-view.swift` | [dark](./dark/sidebar.png) |
| 13 | sidebar-overlay | Sidebar overlay | `app/design-system/components/sidebar-overlay/README.md` | `app/native/sources/native-app/design-system/organisms/dashboard-sidebar-overlay.swift` | [dark](./dark/sidebar-overlay.png) |
| 14 | setup-steps | Setup steps | `app/design-system/components/setup-steps/README.md` | `app/native/sources/native-app/design-system/molecules/setup-steps.swift` | [dark](./dark/setup-steps.png) |
| 15 | context-rail | Context rail | `app/design-system/components/context-rail/README.md` | `app/native/sources/native-app/design-system/organisms/context-rail.swift` | [dark](./dark/context-rail.png) |
| 16 | notes-toolbar | Notes toolbar | `app/design-system/components/notes-toolbar/README.md` | `app/native/sources/native-app/design-system/organisms/notes-toolbar.swift` | [dark](./dark/notes-toolbar.png) |
| 17 | selection-bubble | Selection bubble | `app/design-system/components/selection-bubble/README.md` | `app/native/sources/native-app/design-system/organisms/selection-bubble.swift` | [dark](./dark/selection-bubble.png) |
| 18 | bar-chart | Bar chart | `app/design-system/components/bar-chart/README.md` | `app/native/sources/native-app/design-system/organisms/bar-chart.swift` | [dark](./dark/bar-chart.png) |
| 19 | calendar-heatmap | Calendar heatmap | `app/design-system/components/calendar-heatmap/README.md` | `app/native/sources/native-app/design-system/organisms/calendar-heatmap.swift` | [dark](./dark/calendar-heatmap.png) |
| 20 | call-notice | Call notice | `app/design-system/components/call-notice/README.md` | `app/native/sources/native-app/design-system/organisms/call-notice.swift` | [dark](./dark/call-notice.png) |
| 21 | meeting-now-overlay | Meeting now overlay | `app/design-system/components/meeting-now-overlay/README.md` | `app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift` | [dark](./dark/meeting-now-overlay.png) |
| 22 | notch-instruction | Notch instruction | `app/design-system/components/notch-instruction/README.md` | `app/native/sources/native-app/design-system/organisms/notch-instruction.swift` | [dark](./dark/notch-instruction.png) |
| 23 | quill-answer-panel | Quill answer panel | `app/design-system/components/quill-answer-panel/README.md` | `app/native/sources/native-app/design-system/organisms/quill-answer-panel.swift` | [dark](./dark/quill-answer-panel.png) |
| 24 | recording-indicator-style-picker | Recording indicator style picker | `app/design-system/components/recording-indicator-style-picker/README.md` | `app/native/sources/native-app/design-system/organisms/recording-indicator-picker.swift` | [dark](./dark/recording-indicator-style-picker.png) |
| 25 | donut-chart | Donut chart | `app/design-system/components/donut-chart/README.md` | `app/native/sources/native-app/design-system/organisms/donut-chart.swift` | [dark](./dark/donut-chart.png) |
| 26 | meeting-model-control | Meeting model control | `app/design-system/components/meeting-model-control/README.md` | `app/native/sources/native-app/design-system/organisms/meeting-model-control.swift` | [dark](./dark/meeting-model-control.png) |
| 27 | bluetooth-audio-panel | Bluetooth audio panel | `app/design-system/components/bluetooth-audio-panel/README.md` | `app/native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift` | [dark](./dark/bluetooth-audio-panel.png) |

## Extra galleries

Shared sheets and earlier renders kept as extras.

| Gallery | Picture |
|---|---|
| button-shapes | [dark](./dark/button-shapes.png) |
| capture-mode-control | [dark](./dark/capture-mode-control.png) |
| chip | [dark](./dark/chip.png) |
| dictation-row | [dark](./dark/dictation-row.png) |
| dictionary-parts | [dark](./dark/dictionary-parts.png) |
| folder-browser-parts | [dark](./dark/folder-browser-parts.png) |
| form-parts | [dark](./dark/form-parts.png) |
| keyed-segments | [dark](./dark/keyed-segments.png) |
| live-transcript-bubbles | [dark](./dark/live-transcript-bubbles.png) |
| meeting-row | [dark](./dark/meeting-row.png) |
| new-feature-badges | [dark](./dark/new-feature-badges.png) |
| page-header | [dark](./dark/page-header.png) |
| phosphor-icons | [dark](./dark/phosphor-icons.png) |
| player | [dark](./dark/player.png) |
| preparation-banner | [dark](./dark/preparation-banner.png) |
| recording-controls | [dark](./dark/recording-controls.png) |
| small-parts | [dark](./dark/small-parts.png) |
| today-card-action-rows-hover | [dark](./dark/today-card-action-rows-hover.png) |
| today-card-action-rows-pressed | [dark](./dark/today-card-action-rows-pressed.png) |
| today-card-action-rows-rest | [dark](./dark/today-card-action-rows-rest.png) |
| transcript-bubbles | [dark](./dark/transcript-bubbles.png) |
