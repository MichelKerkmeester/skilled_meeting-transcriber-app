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

Head: 330d6f3a7917f223651a9f1cc0834d74c049e99d
tree: the working tree at that commit, drawn in the test host with the fixture harness
app: Skilled Transcriber 0.1.1.0 (the fork), drawn at 100 percent zoom, 1x pixels
pictures: 87 component galleries, grouped by tier and stored under `dark/`
font: Inter, bundled with the app; Phosphor icons for glyphs

Each picture is one dedicated gallery of a shared component: every variant, size and state the component takes, including the forced hover, pressed, focused, disabled and selected looks read through `MuesliForcedInteractionState`. Shared sheets that remain from earlier sets stay listed under Extra galleries.

The component manifest in `app/design-system/components.json` names each component, its tier, its variants, its component folder page under `app/design-system/components/<name>/README.md` and its dedicated gallery.

## Tier 1

| # | Gallery | Component | Folder | Source | Picture |
|---|---|---|---|---|---|
| 1 | buttons | Button | `app/design-system/components/button/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift` | [dark](./dark/buttons.png) |
| 2 | floating-glass-button | Floating glass button | `app/design-system/components/floating-glass-button/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-floating-glass-button-style.swift` | [dark](./dark/floating-glass-button.png) |
| 3 | text-button | Text button | `app/design-system/components/text-button/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-text-button.swift` | [dark](./dark/text-button.png) |
| 4 | badge | Badge | `app/design-system/components/badge/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-badge.swift` | [dark](./dark/badge.png) |
| 5 | update-badge | Update badge | `app/design-system/components/update-badge/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-update-badge.swift` | [dark](./dark/update-badge.png) |
| 6 | icon | Icon | `app/design-system/components/icon/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-icon.swift` | [dark](./dark/icon.png) |
| 7 | stored-icon | Stored icon | `app/design-system/components/stored-icon/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-icon.swift` | [dark](./dark/stored-icon.png) |
| 8 | key-cap | Key cap | `app/design-system/components/key-cap/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift` | [dark](./dark/key-cap.png) |
| 9 | shortcut-hint | Shortcut hint | `app/design-system/components/shortcut-hint/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift` | [dark](./dark/shortcut-hint.png) |
| 10 | selection-plate | Selection plate | `app/design-system/components/selection-plate/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | [dark](./dark/selection-plate.png) |
| 11 | list-row | List row | `app/design-system/components/list-row/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | [dark](./dark/list-row.png) |
| 12 | avatar | Avatar | `app/design-system/components/avatar/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-avatar.swift` | [dark](./dark/avatar.png) |
| 13 | section-header | List section header | `app/design-system/components/section-header/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-section-header.swift` | [dark](./dark/section-header.png) |
| 14 | scope-chip | Scope chip | `app/design-system/components/scope-chip/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-scope-chip.swift` | [dark](./dark/scope-chip.png) |
| 15 | action-bar | Action bar | `app/design-system/components/action-bar/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift` | [dark](./dark/action-bar.png) |
| 16 | form-section-header | Form section header | `app/design-system/components/form-section-header/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift` | [dark](./dark/form-section-header.png) |
| 17 | callout | Callout | `app/design-system/components/callout/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift` | [dark](./dark/callout.png) |
| 18 | tag-group | Tag group | `app/design-system/components/tag-group/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift` | [dark](./dark/tag-group.png) |
| 19 | popover-title | Popover title | `app/design-system/components/popover-title/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift` | [dark](./dark/popover-title.png) |
| 20 | segmented-switch | Segmented control | `app/design-system/components/segmented-control/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-segmented-control.swift` | [dark](./dark/segmented-switch.png) |
| 21 | underline-tabs | Underline tabs | `app/design-system/components/underline-tabs/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-underline-tabs.swift` | [dark](./dark/underline-tabs.png) |
| 22 | stepped-slider | Stepped slider | `app/design-system/components/stepped-slider/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stepped-slider.swift` | [dark](./dark/stepped-slider.png) |
| 23 | search-field | Search field | `app/design-system/components/search-field/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` | [dark](./dark/search-field.png) |
| 24 | search-bar | Search bar | `app/design-system/components/search-bar/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` | [dark](./dark/search-bar.png) |
| 25 | empty-state | Empty state | `app/design-system/components/empty-state/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-empty-state.swift` | [dark](./dark/empty-state.png) |
| 26 | creation-actions | Creation actions | `app/design-system/components/creation-actions/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-creation-actions.swift` | [dark](./dark/creation-actions.png) |
| 27 | switch | Switch | `app/design-system/components/switch/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-switch-style.swift` | [dark](./dark/switch.png) |
| 28 | setting-control | Setting control | `app/design-system/components/setting-control/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-setting-control.swift` | [dark](./dark/setting-control.png) |
| 29 | slider | Slider | `app/design-system/components/slider/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-slider.swift` | [dark](./dark/slider.png) |
| 30 | sort-chip | Sort chip | `app/design-system/components/sort-chip/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-sort-chip.swift` | [dark](./dark/sort-chip.png) |
| 31 | folder-tile | Folder tile | `app/design-system/components/folder-tile/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | [dark](./dark/folder-tile.png) |
| 32 | path-bar | Path bar | `app/design-system/components/path-bar/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | [dark](./dark/path-bar.png) |
| 33 | avatar-stack | Avatar stack | `app/design-system/components/avatar-stack/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-person-card.swift` | [dark](./dark/avatar-stack.png) |
| 34 | pop-up-button | Pop-up button | `app/design-system/components/pop-up-button/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | [dark](./dark/pop-up-button.png) |
| 35 | overlay-dismiss-layer | Overlay dismiss layer | `app/design-system/components/overlay-dismiss-layer/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-overlay-dismiss-layer.swift` | [dark](./dark/overlay-dismiss-layer.png) |
| 36 | editor | Text area | `app/design-system/components/text-area/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift` | [dark](./dark/editor.png) |
| 37 | panel-button | Panel button | `app/design-system/components/panel-button/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | [dark](./dark/panel-button.png) |
| 38 | settings-rows | Side panel | `app/design-system/components/side-panel/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-side-panel.swift` | [dark](./dark/settings-rows.png) |
| 39 | icon-button | Icon button | `app/design-system/components/icon-button/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-icon-button.swift` | [dark](./dark/icon-button.png) |
| 40 | icon-label | Icon label | `app/design-system/components/icon-label/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-icon-button.swift` | [dark](./dark/icon-label.png) |
| 41 | field | Field | `app/design-system/components/field/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift` | [dark](./dark/field.png) |
| 42 | divider | Divider | `app/design-system/components/divider/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-divider.swift` | [dark](./dark/divider.png) |
| 43 | pane-header | Pane header | `app/design-system/components/pane-header/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift` | [dark](./dark/pane-header.png) |
| 44 | notice | Notice | `app/design-system/components/notice/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift` | [dark](./dark/notice.png) |
| 45 | menu-label | Menu label | `app/design-system/components/menu-label/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-menu-label.swift` | [dark](./dark/menu-label.png) |
| 46 | card | Card | `app/design-system/components/card/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-card.swift` | [dark](./dark/card.png) |
| 47 | player-controls | Player controls | `app/design-system/components/player-controls/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-player-controls.swift` | [dark](./dark/player-controls.png) |
| 48 | list-screen | List screen | `app/design-system/components/list-screen/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-list-screen.swift` | [dark](./dark/list-screen.png) |
| 49 | search-highlight | Search highlight | `app/design-system/components/search-highlight/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` | [dark](./dark/search-highlight.png) |

## Tier 2

| # | Gallery | Component | Folder | Source | Picture |
|---|---|---|---|---|---|
| 1 | toolbar-tabs | Toolbar tabs | `app/design-system/components/toolbar-tabs/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-toolbar-tabs.swift` | [dark](./dark/toolbar-tabs.png) |
| 2 | action-panel | Action panel | `app/design-system/components/action-panel/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | [dark](./dark/action-panel.png) |
| 3 | pull-down-button | Pull-down button | `app/design-system/components/pull-down-button/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | [dark](./dark/pull-down-button.png) |
| 4 | menu-trigger | Menu trigger | `app/design-system/components/menu-trigger/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | [dark](./dark/menu-trigger.png) |
| 5 | context-menu | Context menu | `app/design-system/components/context-menu/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | [dark](./dark/context-menu.png) |
| 6 | inline-table-parts | Editable table | `app/design-system/components/editable-table/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift` | [dark](./dark/inline-table-parts.png) |
| 7 | tile-grid | Tile grid | `app/design-system/components/tile-grid/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-tile-grid.swift` | [dark](./dark/tile-grid.png) |
| 8 | columns-browser | Columns browser | `app/design-system/components/columns-browser/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | [dark](./dark/columns-browser.png) |
| 9 | people-parts | Person card | `app/design-system/components/person-card/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-person-card.swift` | [dark](./dark/people-parts.png) |
| 10 | date-field | Date field | `app/design-system/components/date-field/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-date-field.swift` | [dark](./dark/date-field.png) |
| 11 | calendar | Calendar | `app/design-system/components/calendar/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-date-field.swift` | [dark](./dark/calendar.png) |
| 12 | sidebar | Sidebar | `app/design-system/components/sidebar/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift` | [dark](./dark/sidebar.png) |
| 13 | sidebar-overlay | Sidebar overlay | `app/design-system/components/sidebar-overlay/README.md` | `app/muesli-native/sources/muesli-native-app/design-system/organisms/dashboard-sidebar-overlay.swift` | [dark](./dark/sidebar-overlay.png) |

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
| meeting-discard-sheet | [dark](./dark/meeting-discard-sheet.png) |
| meeting-discard-sheet-processing | [dark](./dark/meeting-discard-sheet-processing.png) |
| meeting-row | [dark](./dark/meeting-row.png) |
| new-feature-badges | [dark](./dark/new-feature-badges.png) |
| page-header | [dark](./dark/page-header.png) |
| phosphor-icons | [dark](./dark/phosphor-icons.png) |
| player | [dark](./dark/player.png) |
| preparation-banner | [dark](./dark/preparation-banner.png) |
| recording-controls | [dark](./dark/recording-controls.png) |
| small-parts | [dark](./dark/small-parts.png) |
| stats-line | [dark](./dark/stats-line.png) |
| today-card-action-rows-hover | [dark](./dark/today-card-action-rows-hover.png) |
| today-card-action-rows-pressed | [dark](./dark/today-card-action-rows-pressed.png) |
| today-card-action-rows-rest | [dark](./dark/today-card-action-rows-rest.png) |
| today-card-stop-warning | [dark](./dark/today-card-stop-warning.png) |
| transcript-bubbles | [dark](./dark/transcript-bubbles.png) |
