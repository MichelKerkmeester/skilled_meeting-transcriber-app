---
title: "Implementation Plan: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click"
description: "One config key and one controller path in a fork of Skilled Transcriber 0.8.6, so a call detected on Slack starts recording at once instead of showing a prompt that waits for a click. The fork is built, signed locally and installed over the upstream app in a gated step, then proven by unit tests, a signed build and one live huddle."
trigger_phrases:
  - "slack call auto record plan"
  - "fork Skilled Transcriber auto record detected meeting"
  - "auto_record_detected_meeting_platforms"
  - "Skilled Transcriber fork build and install"
  - "slack huddle recording without a click"
importance_tier: "normal"
contextType: "general"
status: "In Progress"
created: "2026-12-04"
level: 2
branch: "auto-record-detected in ~/Developer/Skilled Transcriber (fork clone); the Skilled Transcriber system folder has no branch"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6.3.3 on Xcode 26.6 for the app, with `bash` build scripts |
| **Framework** | Skilled Transcriber 0.8.6 native macOS app, SwiftPM build path, AppKit controller |
| **Storage** | `config.json` in the Skilled Transcriber support folder, plus Skilled Transcriber's meeting database |
| **Testing** | `swift test` on `AppConfigTests`, a signed release build, the LocalVQE runtime check, one live Slack huddle |

### Overview
A detected call today only opens a prompt that waits about 15 seconds for a click, and no URL scheme or CLI command can start a recording. The fork adds a config list of platforms, and a detected call on a listed platform starts the same recording routine that the prompt button uses, one attempt per session, with a fall back to the prompt when the start fails. Proof is `swift test`, a signed release build that passes the codesign and LocalVQE checks, and one live Slack huddle that records, stops and reaches `transcriber-cli`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `swift test` passes the `AppConfigTests` suite, and `codesign --verify --deep --strict` exits 0 on the staged app
- [ ] One live Slack huddle starts a recording with no click, and `transcriber-cli` lists the meeting afterwards
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Config-key gated auto-start.

### Key Components
- **`AppConfig` key** (`native/TranscriberNative/Sources/TranscriberApp/Models.swift`): holds `autoRecordDetectedMeetingPlatforms` as a `[String]` of `MeetingCandidate.Platform` raw values, empty by default, JSON name `auto_record_detected_meeting_platforms`. Without the key the app cannot know which platforms start on their own.
- **Controller path** (`native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift`): `autoRecordDetectedMeetingIfEnabled` decides whether to start, and `startRecordingFromDetectedMeeting` holds the one start routine that the prompt button now shares. Without it a detected call still waits for a click.
- **Detection monitor** (`syncMeetingDetectionMonitor` in the same controller): now runs when only the new key is set, so the detector is awake without the prompt setting. Without that line the key alone does nothing.
- **Build and install scripts** (`scripts/build_localvqe.sh`, `scripts/build_native_app.sh`, `scripts/status.sh`): build the speech runtime, package and sign the app into a staging folder, and read the install state back.

### Data Flow
Detector candidate, platform check against the configured list, shared start routine, background recording pill, auto stop source from the candidate. The call ends, `meeting_auto_stop_enabled` stops the recording, the meeting lands in Skilled Transcriber's database, and `transcriber-cli` and the post-meeting filing hook read it from there.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

The change touches the config schema and the shared detection path, so every surface it reaches is listed with its action.

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `AppConfig` schema (`Models.swift`) | Owns the stored settings and their snake_case JSON names | update: one key, four decode and encode tests | `swift test` on `AppConfigTests` covers default empty, round trip, JSON name and a decode with the field missing |
| Detection prompt path (`TranscriberController`) | Owns the pop-up and the click that starts a recording | update: the start body moved to `startRecordingFromDetectedMeeting` and the button calls it | read of `scratch/fork-source.diff`; no unit test is possible because the controller is not testable in isolation, so the live huddle covers it |
| Detection monitor (`syncMeetingDetectionMonitor`) | Owns whether the detector runs at all | update: the new key is one of the reasons it runs | read of the diff; the live huddle against a fresh `config.json` shows the detector awake with only the key set |
| `transcriber-cli`, meeting database and post-meeting filing hook | Observers that read meetings by bundle ID `com.skilled.transcriber` and support folder `Skilled Transcriber` | not a consumer of the change, both identities stay the same | `transcriber-cli` lists the new meeting after the huddle; the hook files it |
| Sparkle updater | Would replace the fork with the next upstream release | no code change: the build is packaged with `TRANSCRIBER_SPARKLE_FEED_URL=""`, so `SUFeedURL` stays empty and `AppDelegate.hasConfiguredSparkleFeed` is false, so the app never starts its updater | `SUFeedURL` read back empty from the staged or installed app |
| macOS permission grants | Tied to the code signature, not to the code | unchanged, re-granted once for the new signature | Microphone, Screen and System Audio Recording, Accessibility, Input Monitoring, Calendar and Automation prompt once on first launch |

Required inventories:
- Same-class producers: `rg -n 'autoRecordDetectedMeetingPlatforms|auto_record_detected_meeting_platforms' native`.
- Consumers of changed symbols: `rg -n 'onPromptCandidateChanged|presentMeetingDetection|startRecordingFromDetectedMeeting' native --glob '*.swift'`.
- Matrix axes: a listed platform and an unlisted platform; a recording already running, a start in flight, and an idle app; a calendar notification showing and none; a start that succeeds and one that fails; a first detector refresh and a later one for the same session; a stop by hand and an auto stop.
- Algorithm invariant: a detected session on a listed platform gets one automatic attempt through the same start routine as the prompt button, so a failed or repeated start cannot loop and cannot take a second recording. Adversarial cases are a call detected while a calendar notification shows, a call detected while a recording is starting, a manual stop on the same call, and a detector refresh after a failed start.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the phase checkboxes and task state. The work runs in six phases: 1 research, done; 2 patch and tests written, done; 3 build and test run, in progress; 4 gated install, which waits for the operator's yes and his timing; 5 live Slack huddle test by the operator; 6 Skilled Transcriber system docs and close-out.

Phase 1 read the 0.8.6 source at tag `v0.8.6`, commit `ecc2af26`, and found the prompt-only path and the upstream refusals. Phase 2 wrote the key, the controller path and the four config tests in the fork at `~/Developer/Skilled Transcriber` on branch `auto-record-detected`. Phase 3 runs `swift test`, `scripts/build_localvqe.sh`, `scripts/build_native_app.sh release` with `TRANSCRIBER_USE_XCODE_BUILD=0` and `TRANSCRIBER_INSTALL_DIR` at a staging folder, then `codesign --verify --deep --strict` and the LocalVQE runtime check on the staged app. The build signs through the packaging script's local-signing branch, `TRANSCRIBER_SKIP_SIGN=1` with `TRANSCRIBER_SIGN_IDENTITY` set to the Apple Development identity, team PYJLSWYJ2N, with no hardened runtime and no notarization. Phase 4 is the operator step. The operator keeps Skilled Transcriber running until at least 13:40 on 2026-12-04, so nothing quits it before then. The step is `bash scripts/status.sh`, quit Skilled Transcriber, move `/Applications/Skilled Transcriber.app` to `~/Developer/backups/Skilled Transcriber-0.8.6-upstream-<date>.app`, back up `config.json` as `config-backup-<date>.json`, copy the fork build in, add `"auto_record_detected_meeting_platforms": ["slack"]`, relaunch, read the setting back, rerun `status.sh`. Phase 5 is the operator's live huddle. Phase 6 updates the Skilled Transcriber system docs and closes the packet.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The gate command is `swift test`, and it must print a passing `AppConfigTests` suite with the four new key cases. The build gate is `scripts/build_native_app.sh release`, followed by `codesign --verify --deep --strict` on the staged app, which must exit 0, and the LocalVQE runtime check on the staged bundle, which must report the runtime present. The live gate is the operator starting a Slack huddle and leaving it: recording starts with no click, stops on the leave, and the meeting shows in `transcriber-cli` and is filed by the post-meeting hook.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | `AppConfig` default, round trip, JSON name and decode with the field missing, in `ModelsTests.swift` | `swift test` |
| Integration | Release package, signature and speech runtime on the staged app | `scripts/build_native_app.sh`, `codesign`, `scripts/build_localvqe.sh` |
| Manual | One live Slack huddle in the desktop app, start without a click, stop on leave, filing after | Slack, Skilled Transcriber, `transcriber-cli`, `scripts/status.sh` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Xcode 26.6 and Swift 6.3.3 | External | Green | Matches upstream CI; an older toolchain may not build the tag |
| `cmake` | External | Green | Present; the LocalVQE build needs it |
| LocalVQE runtime from `scripts/build_localvqe.sh` into `~/Developer/LocalVQE` | External | Green | Signed packages fail closed without it |
| Mac "Apple Development" signing identity, team PYJLSWYJ2N, with `scripts/LocalOnly.entitlements` | External | Green | No local signature, so no installable build |
| `xcodegen` | External | Yellow | Absent, so the build uses upstream's SwiftPM path and leaves Shortcuts and App Intents metadata out |
| Upstream tag `v0.8.6` and its source in `~/Developer/Skilled Transcriber` | External | Green | The branch is cut from it; a later tag needs a rebase |
| Upstream issue 801 | External | Yellow | If upstream ships automatic recording, the fork can be dropped for the signed app |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the fork build fails the live huddle test, a detected call starts a recording twice or starts one during a manual stop, or Sparkle or a permission problem leaves Skilled Transcriber unusable.
- **Procedure**: quit Skilled Transcriber, move `~/Developer/backups/Skilled Transcriber-0.8.6-upstream-<date>.app` back into `/Applications`, restore `config-backup-<date>.json` or delete the one new key, because upstream ignores it, relaunch, then run `bash scripts/status.sh` and read every line as ok. The signature change back re-grants the macOS permissions once. The fork clone stays at `~/Developer/Skilled Transcriber` untouched.
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
1 Research ──► 2 Patch and tests ──► 3 Build and test run ──► 4 Gated install ──► 5 Live huddle test ──► 6 Docs and close-out
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| 1 Research | Nothing; read at tag `v0.8.6` | Phase 2 |
| 2 Patch and tests | Phase 1 findings; the fork clone at `~/Developer/Skilled Transcriber` | Phase 3 |
| 3 Build and test run | Phase 2 code and tests; Xcode 26.6; the LocalVQE runtime | Phase 4 |
| 4 Gated install | Phase 3 green build; the operator's yes and his timing; a dated backup and a `config.json` backup | Phase 5 |
| 5 Live huddle test | Phase 4 install and the new key in `config.json` | Phase 6 |
| 6 Docs and close-out | Phase 5 result, from the fork build | Packet close, and each later upstream rebase |
<!-- /ANCHOR:phase-deps -->

---
