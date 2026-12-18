---
title: "Implementation Summary"
description: "Xcode SwiftUI canvas previews for the sidebar, Meetings with the folder browser, Dictionary, People, Templates, Chat and the Settings window, drawn from one debug-only invented library shared with the screenshot render tests, with the preview build gate leg, the .swiftpm ignore rule, the user guide setup section and the changelog line. Closed on 2026-12-18 in the p096 lane, not pushed and not installed, with the operator's canvas check deferred to the operator."
trigger_phrases:
  - "xcode swiftui previews implementation summary"
  - "phase 96 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/096-xcode-swiftui-previews"
    last_updated_at: "2026-12-18T22:00:00Z"
    last_updated_by: "p096-worker"
    recent_action: "Closed the packet on branch p096"
    next_safe_action: "Operator runs the Xcode canvas check"
    blockers: []
    key_files:
      - "app/muesli-native/sources/muesli-native-app/sample-library.swift"
      - "scripts/fork.sh"
      - "references/user-guide.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "p096-2026-12-18"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 096-xcode-swiftui-previews |
| **Completed** | 2026-12-18 |
| **Level** | 2 |
| **Status** | Closed for implementation on 2026-12-18 in the p096 lane, not pushed and not installed. Manual checks in the running app deferred to the operator |
| **Commits** | Move `5452fd1f`, feature `5a0aedd5`, plus the records commit that carries this file |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline Before This Batch

- Start commit: `2a15bfa945c34fbc1fe05f324bf35fa2f6dd240f` (branch `p096`), with 087 to 095 already present in the tree.
- Gate: `Test run with 3179 tests in 290 suites passed` on the baseline run (`scratch/baseline-gate.log`).
- Screenshot reference: 219 PNGs on disk (180 screens, 39 components), rendered in full before the move into `scratch/renders-before/`.
- Convention check: sources `files=581 skipped=0 violations=52` and tests `files=426 skipped=0 violations=24` before the new file.
- Catalog anchors: `entries=281 anchors=1122 violations=148`. Playbook: `scenarios=281 entries=281 violations=0`. README images: `readme_images=15 missing=0 unlisted=0 moving=0 stale=1` at the start commit.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Shared debug sample library

`app/muesli-native/sources/muesli-native-app/sample-library.swift` holds one debug-only invented library behind `#if DEBUG` with the SPDX header. It carries the fixed `base` date, meeting titles, people, long and full markdown notes, dictation texts, invented calendars with no events, the two custom templates, dictionary words, transcripts, waveform peaks and chat questions. `SampleCredentialVault` keeps preview credentials in memory. `SampleLibrary.make(support:vault:empty:)` creates a fresh temporary store and config over the given support folder with the injected vault, builds the `MuesliController`, seeds the invented meetings, people voices and dictations, installs the dictionary words and returns the controller, store, support folder and seeded IDs. `SampleLibrary.preview()` builds a fresh library over a temporary support folder and the in-memory vault and synchronizes its state, and `installCustomTemplates(in:)` installs the two invented templates.

`Fixture` in `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` now builds on `SampleLibrary.make(support:vault:empty:)` with `TestCredentialVault.forDirectory(support)`. It keeps only its per-shot state, `reset` and single-shot helpers, and references the moved content through `SampleLibrary`.

### Seven previews

Each preview sits at the end of its view file under `// MARK: - XCODE PREVIEW` inside `#if DEBUG`, builds its own controller through `SampleLibrary.preview()` and uses fixed screenshot window sizes:

- `sidebar-view.swift`: Sidebar, 300 by 720.
- `meetings-view.swift`: Meetings with the folder browser in icon view over the invented Client projects folder and meetings, 1225 by 800.
- `dictionary-view.swift`: Dictionary with the six invented words and fields inline, 1225 by 800.
- `people-view.swift`: People with the invented people and voices, 1225 by 800.
- `meeting-templates-view.swift`: Templates with the two invented custom templates and the structured fixture template selected, 1225 by 800.
- `meeting-chat-view.swift`: Chat drawing `MeetingChatView` on the window surface over its own controller, 720 by 620.
- `settings-window.swift`: the Settings window on its General tab, 940 by 640, with `controller.settingsAvailabilityScan = { _ in SettingsModelAvailability() }` so the General pane appearance scan reads no model folders under the real home.

### Preview build gate leg, ignore rule and docs

`scripts/fork.sh` gains the `previews` command and usage row. It syncs the build source and runs `xcodebuild -scheme MuesliNativeAppCore -configuration Debug -destination 'platform=macOS,arch=arm64' -skipPackagePluginValidation -skipMacroValidation -derivedDataPath "${CACHE}/xcodebuild/previews" build`. `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` calls it once before the test run, logs `previews exit=<n> seconds=<n>`, and returns the preview exit when it is non-zero. `.gitignore` adds `app/muesli-native/.swiftpm/`. `references/user-guide.md` section 7 `PREVIEW A SCREEN IN XCODE` carries the six one-time setup steps. `app/changelog/v0.1.1.0.md` adds one line naming Xcode previews. The screenshot index and component index Head plus the contact sheet Head are moved from the rewritten old hash to the feature code commit so `check_readme_images.py` passes at the records commit.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

The work was delivered in three local commits on branch `p096` in `/Users/michelkerkmeester/muesli-recovery/lanes/p096/src`:

| Commit | Subject | Change |
|--------|---------|--------|
| `5452fd1f` | `refactor(app): share the debug sample library with the screenshot tests` | The new `sample-library.swift` and the `Fixture` rebase on it only |
| `5a0aedd5` | `feat(app): add Xcode SwiftUI previews and the preview build gate` | The seven preview blocks, the `fork.sh previews` command, the gate preview leg and log line, the `.gitignore` entry, the user guide section and the changelog line |
| records commit | `docs(specs): close the Xcode SwiftUI previews packet` | This packet's records, the regenerated derived metadata and the screenshot index Head moved to the feature commit |

The full reference render comparison proved zero fixture-caused differing pixels across the fixture move. 212 PNGs are pixel-identical and 7 differ only inside runtime-generated clock, streaming and temporary-home-path text regions, with zero differing pixels outside those regions. The shared recovery cache was overwritten by another lane during the first full before run, so the 11 shots that differed were re-rendered from a clean start-tree snapshot into `scratch/renders-start-11/` and those clean renders replace them in `scratch/renders-before/`. `scratch/build.log` and the gate logs are in the gitignored packet `scratch/` folder. All logs carry `head=<sha>` or the gate head line.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- One shared debug-only `SampleLibrary` in the app target replaces a second preview fixture copy. `Fixture` keeps only test state and single-shot helpers, and previews use the same invented content and builder with a fresh controller each.
- The previews sit per view file, each building its own controller and using the screenshot render-state hooks so they show the same contents as the reference renders.
- The Settings preview injects an empty `SettingsModelAvailability` scan because the default scan resolves model cache paths under the real home on appear. No previewed page calls `homeDirectoryForCurrentUser` on draw, and none requests Contacts or microphone permission on appear.
- The preview build leg runs the Debug `xcodebuild` of `MuesliNativeAppCore` with the same macro and plugin trust flags as the release build, once before the test run, and its exit is the gate's failure when non-zero.
- The operator's Xcode canvas check stays Deferred to the operator because the canvas renders only in Xcode's GUI.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Gate baseline at `2a15bfa9` | `Test run with 3179 tests in 290 suites passed`, zero failures, `gate exit=0` (`scratch/baseline-gate.log`) |
| Render before the move | 219 PNGs, `SCREENSHOT-RENDER wrote 219 pictures`, passing suite, `render exit=0 seconds=786` (`scratch/render-before.log`, `scratch/renders-before/`) |
| Render after the move | 219 PNGs (180 screens plus 39 components), passing suite after 678.782 seconds, `render exit=0 seconds=754` (`scratch/render-after.log`, `scratch/renders-after/`) |
| Pixel comparison of the move | `scratch/pixel-compare.log`: 212 identical PNGs, 7 dynamic-content PNGs (six chat windows with clock or streaming text and About with the temporary home path), zero fixture-caused differing pixels outside the runtime text regions. A clean start-tree re-render of the 11 previously differing shots in `scratch/renders-start-11/` matched 4 exactly and differed only in the dynamic regions on 7 |
| Move commit | `5452fd1f` changes only `sample-library.swift` and `screenshot-reference-render-tests.swift`, with `Signed-off-by` and the `Spec:` trailer |
| Build | `scratch/build.log` starts with `head=5a0aedd5`, ends with the signing, bundle ID, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata `ok` line, `build exit=0 seconds=767` |
| Preview command | `scratch/previews-cold.log` prints `** BUILD SUCCEEDED **`, `previews exit=0 seconds=100`. Warm runs `scratch/previews-warm1.log` and `scratch/previews-warm2.log` print `previews exit=0 seconds=7` and `previews exit=0 seconds=5` |
| Warm preview times | Cold 100 s, warm 7 s and 5 s (gate previews 11 s and 7 s), all under 60 s. The operator decision at over 60 s is not triggered |
| Gate with preview leg | `scratch/gate1.log`: `previews exit=0 seconds=11`, `Test run with 3179 tests in 290 suites passed`, `gate exit=0 seconds=164`. `scratch/gate2.log`: `previews exit=0 seconds=7`, `Test run with 3179 tests in 290 suites passed`, `gate exit=0 seconds=66` |
| Mandated gate runs | `scratch/q061-gate1.log` and `scratch/q061-gate2.log`: both pass at `3179` tests in `290` suites with zero failures and equal counts (`gate exit=0 seconds=151` and `gate exit=0 seconds=53`) |
| Broken preview gate | `scratch/gate-broken-preview.log`: `previews exit=65 seconds=21` and `gate exit=65 seconds=38` from the scratch clone, break reverted and clone clean |
| Checkers | Sources convention `files=582 skipped=0 violations=52`, tests convention `files=426 skipped=0 violations=24` (both equal baseline counts), catalog `entries=281 anchors=1122 violations=148` (equal baseline), playbook `scenarios=281 entries=281 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0 RESULT: PASS` after the index Head moved to `5a0aedd5` (start baseline had stale=1 because the index held the pre-rewrite hash) |
| Strict validation | `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/096-xcode-swiftui-previews --strict` prints `RESULT: PASSED` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Operator canvas check deferred.** Xcode draws SwiftUI previews only in its GUI process, so no headless command proves a preview draws. The operator check in `checklist.md` stays unticked and `acceptance-criteria.md` AC-009 reads Deferred to the operator until the operator records a dated result.
2. **No push or install.** The three local commits are not pushed to the public repository and the app was not installed. The operator's review and push go-ahead are still to do.
3. **Warm preview leg is under 60 seconds.** Cold 100 s, warm 7 s and 5 s (gate previews 11 s and 7 s). The operator decision to run the leg only at landing is not triggered, and the leg stays in every full gate run, as `spec.md` section 4.3 requires.
4. **Pre-existing screenshot set baseline.** Before this packet `check_set.py` already reported two unlinked screen PNGs (`26f-settings-search-shortcuts` and `27b-settings-dictation-provider-menu`) and a 217-image contact sheet against 180 screen files and 39 component files. This packet changes no screenshot appearance and does not alter that baseline. The README-image stale baseline was corrected when the index Head moved from the pre-rewrite hash to `5a0aedd5` in the records commit, and that checker now passes.
<!-- /ANCHOR:limitations -->
