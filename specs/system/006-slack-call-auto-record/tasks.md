---
title: "Tasks: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click"
description: "Task breakdown for the fork build that starts recording a detected Slack huddle with no click: one new config key, one controller path, four config tests, a signed release build, a gated install and the docs that follow."
status: "In Progress"
created: "2026-12-04"
level: 2
branch: "auto-record-detected in ~/Developer/Skilled Transcriber (fork clone); the Skilled Transcriber system folder has no branch"
trigger_phrases:
  - "slack call auto record tasks"
  - "auto_record_detected_meeting_platforms"
  - "fork Skilled Transcriber detected huddle recording"
  - "Skilled Transcriber fork build install rollback"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

Two shell variables hold the long paths.

- `FORK` is `~/Developer/Skilled Transcriber`, the clone of `github.com/the upstream project` on branch `auto-record-detected`, cut from tag `v0.8.6`. The clone sits outside this repository because the build output runs to several GB.
- `SYSTEM` is `AI Systems/Skilled Transcriber Meeting Transcriptions`, the Skilled Transcriber system folder in this repository.

Commands run from the repository root, where `$SYSTEM` resolves.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the fork to `$FORK` on branch `auto-record-detected`, cut from tag `v0.8.6`, then rename the remote to `upstream` and set its push URL to `DISABLED`, with no GitHub fork (`$FORK/.git/config`). Verify: `git -C $FORK rev-parse --abbrev-ref HEAD` prints `auto-record-detected` and `git -C $FORK remote get-url --push upstream` prints `DISABLED`.
- [x] T002 Read the 0.8.6 source at commit `ecc2af26` and record why nothing outside the app starts a recording: the 15 second pop-up lives in `presentMeetingDetection`, `auto_record_meetings` covers calendar events only, and no URL scheme and no `transcriber-cli` command starts one (`$FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift`). Verify: `git -C $FORK show v0.8.6:native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift | rg -n 'private func presentMeetingDetection'` prints one line.
- [ ] T003 [P] Build the LocalVQE runtime from source into `~/Developer/LocalVQE`, because signed packages fail closed without it (`$FORK/scripts/build_localvqe.sh`). Verify: the script exits 0 and `ls ~/Developer/LocalVQE` lists the runtime.
- [ ] T004 [P] Match the toolchain to upstream CI, Xcode 26.6 and Swift 6.3.3, with `cmake` present and `xcodegen` absent, so the build takes the upstream SwiftPM path under `TRANSCRIBER_USE_XCODE_BUILD=0` and ships without App Intents metadata. Verify: `swift --version` prints Swift 6.3.3, `xcodebuild -version` prints Xcode 26.6, and `command -v xcodegen` prints nothing.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T005 Add `autoRecordDetectedMeetingPlatforms` to `AppConfig` as `[String]` with an empty default, a `CodingKeys` case `auto_record_detected_meeting_platforms`, and a decode that falls back to the default (`$FORK/native/TranscriberNative/Sources/TranscriberApp/Models.swift`). Verify: `rg -n 'auto_record_detected_meeting_platforms' $FORK/native/TranscriberNative/Sources/TranscriberApp/Models.swift` prints one line.
- [x] T006 Start recording straight from the detector when the candidate platform is listed, with `autoRecordDetectedMeetingIfEnabled` called first in `onPromptCandidateChanged`, so no pop-up is shown (`$FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift`). Verify: `rg -n 'autoRecordDetectedMeetingIfEnabled' $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints two lines.
- [x] T007 Hold one automatic attempt per detected session with `autoRecordAttemptedSuppressionID`, and skip the attempt while a calendar notification is showing, a recording is running or a start is in flight, so a failed start falls back to the pop-up instead of retrying (`$FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift`). Verify: `rg -n 'autoRecordAttemptedSuppressionID' $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints three lines.
- [x] T008 Extract `startRecordingFromDetectedMeeting` so the pop-up button and the automatic path share one start routine, with `MeetingAutoStopSource(candidate:)`, `presentation: .backgroundPill`, `startOrigin: .detectedPrompt` and `markRecordingStarted(candidate)` to consume the session (`$FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift`). Verify: `rg -n 'startRecordingFromDetectedMeeting' $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints three lines.
- [x] T009 Keep the detection monitor running when only the new key is set, in the `detectionEnabledProvider` closure and in `syncMeetingDetectionMonitor` (`$FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift`). Verify: `rg -n 'autoRecordDetectedMeetingPlatforms.isEmpty' $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints two lines.
- [x] T010 Add the new key to the four existing `AppConfigTests`: empty default, round-trip, snake_case JSON name, decode with missing fields (`$FORK`, `ModelsTests.swift`). Verify: `rg -n 'autoRecordDetectedMeetingPlatforms' $FORK -g ModelsTests.swift` prints four lines.
- [ ] T011 Package a release build with `scripts/build_native_app.sh release`, keeping bundle ID `com.skilled.transcriber` and support folder `Skilled Transcriber` so the meeting database, `transcriber-cli` and the post-meeting filing hook keep working, and point `TRANSCRIBER_INSTALL_DIR` at a staging folder because the script installs into `/Applications` by default (`$FORK/scripts/build_native_app.sh`). Verify: the staged app appears and `codesign --verify --deep --strict` on it exits 0.
- [ ] T012 Sign the staged app through the packaging script's local-signing branch, with `TRANSCRIBER_SKIP_SIGN=1` and `TRANSCRIBER_SIGN_IDENTITY` set to the Mac's "Apple Development" identity, team PYJLSWYJ2N, so every binary and the bundle carry that certificate without hardened runtime or notarization, and set `TRANSCRIBER_SPARKLE_FEED_URL=""` so `SUFeedURL` is empty and `AppDelegate.hasConfiguredSparkleFeed` is false, which leaves the updater stopped and keeps the next upstream release from replacing the fork build (`$FORK/scripts/LocalOnly.entitlements`). Verify: `codesign -dv --verbose=2` on the staged app names team PYJLSWYJ2N and no hardened runtime, and `defaults read` on the staged `Info.plist` prints an empty value for `SUFeedURL`.
- [ ] T013 Install on the operator's go: `bash scripts/status.sh`, quit Skilled Transcriber, move `/Applications/Skilled Transcriber.app` to a dated backup under `~/Developer/backups/` named `Skilled Transcriber-0.8.6-upstream` plus the date, copy `config.json` to a dated `config-backup` file, then copy the fork build into `/Applications`. Expect one new prompt for each of the six permissions after the signature changes. The rollback is the reverse: quit Skilled Transcriber, move the backup app back, restore the config backup, or delete the one new key, which upstream ignores (`$SYSTEM`, `config.json`). Verify: `ls ~/Developer/backups` lists the dated app and the config backup, and `/Applications/Skilled Transcriber.app` carries the fork signature.
- [ ] T014 Set `"auto_record_detected_meeting_platforms": ["slack"]` in the operator's config, relaunch, read the setting back and rerun `bash scripts/status.sh` (`$SYSTEM`, `config.json`). Verify: the read-back shows `["slack"]` and `status.sh` exits 0 with every line `ok`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T015 Run the config tests (`$FORK`, `swift test`). Verify: `swift test --filter AppConfigTests` exits 0 and the four new tests pass.
- [ ] T016 Check the staged bundle before the swap (`$FORK`). Verify: `codesign --verify --deep --strict` exits 0 and the LocalVQE runtime check passes on the staged app.
- [ ] T017 Live test by the operator: start a Slack huddle, watch recording start with no click, leave the huddle, watch recording stop, then confirm the meeting shows in `transcriber-cli` and the post-meeting filing hook files it. Verify: `transcriber-cli` lists the meeting and the filed note sits in the filing tree.
- [ ] T018 Update `$SYSTEM/references/history-and-open-items.md` with a timeline line and the per-release upkeep: fetch the new upstream tag, rebase `auto-record-detected`, rerun the tests and the build, reinstall, and watch upstream issue #801 so the fork can be dropped once it ships (`$SYSTEM/references/history-and-open-items.md`). Verify: `rg -n 'auto_record_detected_meeting_platforms' $SYSTEM/references/history-and-open-items.md` prints one line.
- [ ] T019 Update `$SYSTEM/references/system-map.md` section 2 and `$SYSTEM/USER-GUIDE.md` line 59 to say that recording also starts on detected Slack calls, from the fork build (`$SYSTEM/references/system-map.md`, `$SYSTEM/USER-GUIDE.md`). Verify: `rg -n 'detected Slack' $SYSTEM/references/system-map.md $SYSTEM/USER-GUIDE.md` prints one line in each.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
- [ ] `implementation-summary.md` records the installed build, the passing config tests and the live huddle result.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A task marked `[B]` names its blocker and the condition that clears it in the task line, and no completion claim leaves one open.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-001 [P0] The fork clone sits on `auto-record-detected`, cut from tag `v0.8.6`. Verify: `git -C $FORK merge-base --is-ancestor v0.8.6 HEAD` exits 0.
- [ ] CHK-002 [P0] The `upstream` remote cannot take a push. Verify: `git -C $FORK remote get-url --push upstream` prints `DISABLED`.
- [ ] CHK-003 [P0] The installed app is the upstream 0.8.6 build before the swap. Verify: `defaults read /Applications/Skilled Transcriber.app/Contents/Info.plist CFBundleShortVersionString` prints 0.8.6.
- [ ] CHK-004 [P1] The toolchain matches upstream CI. Verify: `swift --version` prints Swift 6.3.3 and `xcodebuild -version` prints Xcode 26.6.
- [ ] CHK-005 [P1] The LocalVQE runtime is built from source and sits outside this repository. Verify: `ls ~/Developer/LocalVQE` lists the runtime.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] The fork diff touches three files only, `Models.swift`, `TranscriberController.swift` and `ModelsTests.swift`. Verify: `git -C $FORK diff --name-only v0.8.6` prints three paths.
- [ ] CHK-011 [P0] The release build reports no warning from those three files. Verify: the `scripts/build_native_app.sh release` output holds no `warning:` line naming `Models.swift`, `TranscriberController.swift` or `ModelsTests.swift`.
- [ ] CHK-012 [P0] A failed automatic start falls back to the pop-up and does not retry on every detector refresh. Verify: `rg -n 'autoRecordAttemptedSuppressionID' $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints three lines.
- [ ] CHK-013 [P1] Comments keep the why, with no requirement, check or task id, and no spec path. Verify: `rg -n 'REQ-|CHK-|T0[0-9][0-9]|specs/' $FORK/native/TranscriberNative/Sources/TranscriberApp/Models.swift $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints no line.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] `AppConfigTests` covers the empty default, the round-trip, the snake_case name and the decode with missing fields. Verify: `swift test --filter AppConfigTests` in `$FORK` exits 0.
- [ ] CHK-021 [P0] The live huddle test passes: no click to start, stop on leaving, the meeting listed by `transcriber-cli`, the filing hook files it. Verify: `transcriber-cli` lists the meeting and the filed note sits in the filing tree.
- [ ] CHK-022 [P1] The three edge cases hold the pop-up: a calendar notification is showing, a recording is running, a start is in flight. Verify: no second recording starts and the log shows no automatic attempt for that session.
- [ ] CHK-023 [P1] The error path is seen once: a start that fails shows the pop-up, and the app log holds one `meeting_auto_record_detected` line for that session. Verify: the pop-up appears on the failed start and no second automatic attempt follows.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [ ] CHK-FIX-001 [P0] No reported finding drove this packet. The class that applies is `cross-consumer`: one new setting gates two monitor sites and both start paths share one routine.
- [ ] CHK-FIX-002 [P0] Same-class producer inventory covers both monitor gates, the `detectionEnabledProvider` closure and `syncMeetingDetectionMonitor`. Verify: `rg -n 'autoRecordDetectedMeetingPlatforms.isEmpty' $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints two lines.
- [ ] CHK-FIX-003 [P0] Consumer inventory covers the `AppConfig` declaration, `CodingKeys` and decode, the pop-up button, the shared start routine, the auto-stop source, the config tests and the two system docs named in T018 and T019.
- [ ] CHK-FIX-004 [P0] N/A, no security, path, parser or redaction code changed. Verify: `git -C $FORK diff --name-only v0.8.6` names no such file.
- [ ] CHK-FIX-005 [P1] Matrix axes and row count: UNKNOWN, this packet records none.
- [ ] CHK-FIX-006 [P1] The hostile process-state variant is the decode test with missing fields, run with CHK-020. Verify: `swift test --filter AppConfigTests` exits 0 with the config file absent.
- [ ] CHK-FIX-007 [P1] Evidence is the packet copy at `scratch/fork-source.diff`. A fork commit SHA is UNKNOWN, so the diff file is the pinned range.
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No secret, key or password sits in the fork diff or this packet. Verify: `rg -n 'PRIVATE KEY|api[_-]?key|password' scratch/fork-source.diff` prints no line.
- [ ] CHK-031 [P0] A value of the wrong type decodes to the empty default, so no platform starts recording by accident. Verify: `rg -n 'try\? c.decode\(\[String\].self, forKey: .autoRecordDetectedMeetingPlatforms' $FORK/native/TranscriberNative/Sources/TranscriberApp/Models.swift` prints one line.
- [ ] CHK-032 [P1] No new permission class. The fork starts the same recording path, so macOS asks for the same six permissions once after the signature change. Verify: the prompt list after the swap matches the 0.8.6 list.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] The packet docs agree on the key name and the `["slack"]` value. Verify: `rg -n 'auto_record_detected_meeting_platforms' spec.md plan.md tasks.md acceptance-criteria.md` prints a line in each.
- [ ] CHK-041 [P1] The comment above the new key and the comment above `autoRecordDetectedMeetingIfEnabled` say why, not what. Verify: `rg -n 'Empty keeps the prompt|one automatic attempt' $FORK/native/TranscriberNative/Sources/TranscriberApp/Models.swift $FORK/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints two lines.
- [ ] CHK-042 [P2] N/A, the fork adds no user-facing command, so `README.md` does not change. Verify: `git -C $FORK diff --name-only v0.8.6` prints no README path.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] The fork clone, the LocalVQE runtime and the app backups live outside this repository. Verify: `ls ~/Developer/Skilled Transcriber ~/Developer/LocalVQE ~/Developer/backups` lists all three and `git status --short` in `$SYSTEM` shows no build output.
- [ ] CHK-051 [P1] The packet scratch folder holds evidence only. Verify: `ls scratch` in this packet prints `fact-sheet.md` and `fork-source.diff`.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 14 | 0/14 |
| P1 Items | 13 | 0/13 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-04
<!-- /ANCHOR:summary -->
