---
title: "Skilled Transcriber Settings and Finite Settings"
description: "The Finite Settings rules: definitions in settings-definitions.swift, TranscriberSettingControl, SettingsPresentationCatalog, voice restrictions, public discovery and mutation ownership."
trigger_phrases:
  - "skilled transcriber settings rules"
  - "Skilled Transcriber settings definition"
  - "TranscriberSettingControl"
  - "SettingsPresentationCatalog and voice restriction"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Settings and Finite Settings

Open this when adding or changing a setting, a settings row, a model choice or a voice-accessible control.

---

## 1. OVERVIEW

### Purpose

Hold the Finite Settings contract: one canonical definition per persistent setting, one control renderer, one mutation path, explicit voice restrictions and bounded planner discovery.

### When to Use

- Adding a persistent toggle, menu, text menu, preset or choice row.
- Changing Settings rendering, availability, voice or CUA discovery.
- Touching `settings-definitions.swift`, `TranscriberSettingControl` or `SettingsPresentationCatalog`.

### Source

Distilled from `app/AGENTS.md` lines 229-283 before the app contract became a pointer.

---

## 2. DEFINITIONS AND RENDERING

- Settings rendering must use `AppState.settingsModelAvailability` and the surface-owned `SettingsPresentationCatalog`. Do not probe model files or executable paths from view bodies or presentation availability closures.
- Refresh disk-backed facts off the main actor at launch, model-file mutation completion and executable-path changes. On a return to the app, recheck only when the Settings page shows its Models section or a model folder moved since the last scan. `recheckSettingsModelAvailabilityOnReturn` in `app/native/sources/native-app/controller.swift` holds that gate. The Models and Settings panes ask for a fresh scan when they open.
- Keep live validation in the shared mutation executor. Publish controller config through `publishConfig()` so equal values do not invalidate the observation graph.
- Tour scrolling must be cancellable and scoped to the active target and destination pane. Do not enqueue animated scrolling from repeated appearance callbacks.
- Define persistent toggles and selection menus once in `settings-definitions.swift`. Use `toggle`, `menu`, `textMenu`, `presets` or `add` with stable option IDs, readback, availability checks and the existing controller setter.
- Render them with `TranscriberSettingControl(controller:id:)` or the `settingsControl` helper in SettingsView. Settings surfaces share definitions through `transcriberSettingDefinitions`. Individual controls must not construct the full catalog on each render.
- Derive model choices from the model catalog or enum so new models are discovered automatically.
- Custom visual controls must use `setSettingFromUI` or `applySetting` for mutations. These share validation and save verification with voice commands.
- Freeform text, credentials, file pickers and transient view filters are separate interactions and must not be exposed as arbitrary config writes.

---

## 3. VOICE AND MANUAL-ONLY PROMPTS

- CUA automatically consumes every voice-eligible definition. Do not add a separate voice mapping or command parser.
- System or AI instruction prompt changes are manual-only, including cleanup prompt preset selection. Set `voiceRestriction` on the canonical definition for any prompt control.
- Voice catalogs exclude restricted definitions. The shared executor defaults to `.voice` and rejects restricted definitions even with forged snapshots.
- Only local app UI code supplies `.manualUI` through `controller.applySetting` and `controller.setSettingFromUI` (the Settings views, `TranscriberSettingControl`, shortcuts-view, models-view and the status bar cleanup menu). Never take the mutation source from model arguments.
- A refused prompt request must terminate with the manual-only result. It must not request voice approval or fall back to desktop clicking.
- A router's settings classification is not permission to mutate a setting.

---

## 4. DISCOVERY, PLANNER AND PREREQUISITES

- The planner initially receives only public setting IDs and labels. Detailed choices and current values are supplied by `inspect_transcriber_setting` only for the relevant setting.
- Dynamic settings with private names or IDs must declare a static `publicDiscovery` group, such as calendars. Do not restore the full catalog to every CUA prompt.
- `ask_user_question` keeps the current command alive and must revalidate choices after the answer.
- Permission callbacks are manual UI affordances. Voice mutations must pass their prerequisites before invoking the setter.
- `ComputerUseSettingsTests` checks discovery of previously unknown settings and prevents independent toggle or menu bindings from returning to settings surfaces.
- CUA execution timeout excludes model thinking. Settings routing has a separate 180-second cumulative planning deadline. Clarification answer waits are excluded.
- Timeout or cancellation must not fall through to desktop execution or apply a late reply.
- Per-choice voice prerequisites belong on the canonical definition and are rechecked at mutation time.
- `activation` declares compatible model-setting dependencies and opens the shared scope and model questions before writes. `voiceUnavailable` declares other hard prerequisites.
- Only the local activation workflow may use `.confirmedPreference`, after an explicit activation or save-for-later answer. Never derive the mutation source from model arguments.
- Manual model cards may configure inactive models. Voice must distinguish saved-for-later preferences from effective model activation and report partial writes accurately.

---

## 5. WIDGET, CALENDAR AND MEETINGS PANE CHECKS

For Widgets, exercise pointer and keyboard placement, the narrow inspector anchor and weekly Dictation in WidgetLayoutTests. Keep saved Weather tiles readable. Calendar event forms share the same validation for inline editing and popovers. Check provider refresh separately from Mac access in the Meetings pane.
