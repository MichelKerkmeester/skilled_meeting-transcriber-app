---
title: "Feature Specification: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click"
description: "Skilled Transcriber 0.8.6 shows a 'Meeting detected' pop-up for about 15 seconds, and a detected call records nothing until its button is clicked. Upstream declined an opt-in auto-record setting on issue #666, closed on 2026-10-24, over false positives in detection. A fork build adds the auto_record_detected_meeting_platforms config key, records a detected Slack call at once, and falls back to the pop-up when a start fails."
trigger_phrases:
  - "slack call auto record"
  - "fork Skilled Transcriber so a detected slack huddle starts"
  - "auto_record_detected_meeting_platforms"
  - "Skilled Transcriber huddle recording without a click"
  - "Skilled Transcriber fork auto-record-detected"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | UNKNOWN: the sources name no priority |
| **Status** | In Progress |
| **Created** | 2026-12-04 |
| **Branch** | `auto-record-detected` in `~/Developer/Skilled Transcriber` (fork clone); the Skilled Transcriber system folder has no branch |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Skilled Transcriber 0.8.6 detects a Slack call and shows a "Meeting detected" pop-up for about 15 seconds, and the recording starts only when the operator clicks the button. A huddle joined while typing therefore goes unrecorded. Nothing outside the app can start a recording either, because the app has no URL scheme and `transcriber-cli` has no command for it. `auto_record_meetings` covers calendar events only, so it does not close the gap.

### Purpose

A detected Slack call starts recording with no click, and stops when the call ends, from the fork build installed on the operator's Mac.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
N/A: no shell command shows the gap. The installed app at /Applications/Skilled Transcriber.app 0.8.6
ships no URL scheme and no transcriber-cli command that starts a recording, so the current
behavior is read from the public source at tag v0.8.6 (commit ecc2af26) instead. The only
visible step is one "Meeting detected" pop-up, shown for about 15 seconds, and a click on
its button starts the recording.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Patch `TranscriberController.swift` so a detected call on a listed platform starts recording at once, through the same start routine the pop-up button now calls.
- Add the `auto_record_detected_meeting_platforms` key to `AppConfig` in `Models.swift`, as a `[String]` with an empty default.
- Extend the four existing `AppConfigTests` in `ModelsTests.swift` to cover the new key.
- Build and sign the fork app, then install it on the operator's Mac behind the operator gate.
- Update the Skilled Transcriber system docs: the history timeline, `references/system-map.md` §2 and `USER-GUIDE.md` line 59.

### Out of Scope
- A public GitHub fork: none exists, and the clone's remote push URL is set to `DISABLED`.
- An in-app Settings toggle: the fork build takes the key from `config.json`, set by hand after install.
- An upstream pull request: upstream declined the same request on issue #666, and issue #801 is still open.
- Any platform besides Slack in the operator's config: the key holds `["slack"]` and nothing else.
- A change to the calendar auto-record path: `auto_record_meetings` and `calendar_meeting_links_only` filter calendar events only, and both stay as they are.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `native/TranscriberNative/Sources/TranscriberApp/Models.swift` | Modify | Adds `autoRecordDetectedMeetingPlatforms`, its snake_case JSON key and its decode line |
| `native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` | Modify | Auto-start on a listed platform, one attempt per detected session, one shared start routine |
| `ModelsTests.swift` (fork test target) | Modify | Four `AppConfigTests` cases for the new key |
| `/Applications/Skilled Transcriber.app` | Replace | Upstream 0.8.6 swapped for the fork build, behind the operator gate |
| `config.json` in the Skilled Transcriber support folder | Modify | Adds `"auto_record_detected_meeting_platforms": ["slack"]` |
| `~/Developer/backups/Skilled Transcriber-0.8.6-upstream-<date>.app` and `config-backup-<date>.json` | Create | The dated rollback copies |
| `references/history-and-open-items.md`, `references/system-map.md`, `USER-GUIDE.md` | Modify | A timeline line, the §2 detection note, the line 59 sentence |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A detected call whose platform is listed starts recording at once, with no pop-up, through the same start routine as the pop-up button, with the background recording pill and origin `.detectedPrompt` |
| REQ-002 | A detected session gets one automatic attempt, recorded in `autoRecordAttemptedSuppressionID`, and a failed start shows the normal pop-up instead of retrying on each detector refresh |
| REQ-003 | No auto-start happens while a calendar notification is showing, a recording is running, or a recording is starting |
| REQ-004 | A detected call on a platform not in the list, or with the key empty, shows the pop-up exactly as 0.8.6 does today |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | `swift test` passes on `AppConfigTests`, with four cases: empty default, round trip, snake_case JSON name, decode with missing fields |
| REQ-006 | A hand stop does not restart the same call, because the monitor marks the session consumed as it already does for the pop-up button |
| REQ-007 | The release build packages, `codesign --verify --deep --strict` passes on the staged app, and the LocalVQE runtime check passes on the staged bundle |
| REQ-008 | The installed app keeps bundle ID `com.skilled.transcriber` and support folder `Skilled Transcriber`, so the meeting database, `transcriber-cli` and the post-meeting filing hook keep working |
| REQ-009 | The install follows the gate, and the operator keeps Skilled Transcriber running until at least 13:40 on 2026-12-04, so nothing quits it before then: `bash scripts/status.sh`, Skilled Transcriber quit, a dated backup of the app and of `config.json`, the fork build copied into `/Applications`, the key added, relaunch, the setting read back, `status.sh` again |
| REQ-010 | The fork build is packaged with `TRANSCRIBER_SPARKLE_FEED_URL=""`, so `SUFeedURL` is empty and `AppDelegate.hasConfiguredSparkleFeed` is false, and the app never starts its updater, so the next upstream release cannot replace the fork. The proof is `SUFeedURL` read back empty from the staged app |
| REQ-011 | After install the Skilled Transcriber system docs name the fork build: the history timeline, `references/system-map.md` §2 and `USER-GUIDE.md` line 59 |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: In a live Slack huddle the recording starts with no click, and leaving the huddle stops it through `meeting_auto_stop_enabled`, which is on in the operator's config.
- **SC-002**: The recorded meeting shows in `transcriber-cli`, and the post-meeting filing hook files it.
- **SC-003**: `swift test` passes for `AppConfigTests`, and `codesign --verify --deep --strict` passes on the staged app.
- **SC-004**: The installed app is the fork build: bundle ID `com.skilled.transcriber`, support folder `Skilled Transcriber`, and `config.json` reads back `["slack"]` under the new key.
- **SC-005**: The dated app backup and `config-backup-<date>.json` exist after the install, and `bash scripts/status.sh` passes.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The fork clone at `~/Developer/Skilled Transcriber`, branch `auto-record-detected`, cut from tag `v0.8.6` | No branch means no change to ship | The remote is `upstream` with its push URL set to `DISABLED`; fetch the tag again and re-apply the patch in `scratch/fork-source.diff` |
| Dependency | The LocalVQE runtime built into `~/Developer/LocalVQE` by `scripts/build_localvqe.sh` | A signed package fails closed without it | Build the runtime before packaging, and let the LocalVQE check on the staged bundle confirm it |
| Dependency | Xcode 26.6 and Swift 6.3.3, with `cmake` present and `xcodegen` absent | The build takes the SwiftPM route with `TRANSCRIBER_USE_XCODE_BUILD=0`, which ships without App Intents metadata | Accept the missing Shortcuts metadata for a local build, or install `xcodegen` first |
| Risk | macOS ties permissions to the code signature, so the Microphone, Screen and System Audio Recording, Accessibility, Input Monitoring, Calendar and Automation prompts come back once for the new signature | Med | Grant each prompt on the first launch of the fork build, before the huddle test |
| Risk | An upstream Sparkle release replaces the fork | High | The build sets `TRANSCRIBER_SPARKLE_FEED_URL=""`, so `SUFeedURL` reads back empty from the staged app, `AppDelegate.hasConfiguredSparkleFeed` is false, and the app never starts its updater |
| Risk | Upstream ships auto-record on issue #801, and the fork becomes upkeep with no gain | Med | Watch issue #801 and drop the fork when it ships, going back to the signed upstream app |
| Risk | A false positive starts a recording from a Slack session that is not a call, the reason upstream gave on issue #666 | Med | The background recording pill shows the recording, a hand stop ends it, and the same call does not restart |
| Risk | Rebase drift on each upstream release | Med | On each release, fetch the new tag, rebase `auto-record-detected`, rerun the tests, rebuild and reinstall |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A: no service runs and the sources set no timing target. The change is one array lookup per detected candidate.
- **NFR-P02**: N/A: same reason. A desktop app with one detector has no throughput figure to hold.

### Security
- **NFR-S01**: The build signs through the packaging script's local-signing branch, `TRANSCRIBER_SKIP_SIGN=1` with `TRANSCRIBER_SIGN_IDENTITY` set to the Mac's "Apple Development" identity on team PYJLSWYJ2N, and `scripts/LocalOnly.entitlements`. It signs without hardened runtime and without notarization, and `codesign -dv` prints that team.
- **NFR-S02**: No meeting audio leaves the Mac through iCloud, because `icloud_sync_enabled` is false in the operator's config.

### Reliability
- **NFR-R01**: One automatic start attempt per detected session, and a failed start falls back to the pop-up rather than retrying on each detector refresh.
- **NFR-R02**: Auto-stop when the call ends uses the existing `meeting_auto_stop_enabled`, which is on in the operator's config.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a missing key or an empty list keeps the pop-up for every platform, because the default is empty.
- Maximum input: a list holding every platform raw value auto-starts every detected app call, while the guard still blocks a start during a calendar notification, a running recording or a starting recording.
- Failure path: a failed start returns false from `startRecordingFromDetectedMeeting`, the monitor refreshes, and the normal pop-up shows. A GUI app exits no code here, and the attempt leaves one stderr line, `meeting_auto_record_detected platform=<value>`.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 7/25 | Two Swift files in the fork, one config key, four test cases, a build and a gated install |
| Risk | 12/25 | The install replaces the signed upstream app, macOS asks for every permission again, and each upstream release needs a rebase |
| Research | 9/20 | Upstream issues #666 and #801, the SwiftPM build path without `xcodegen`, and the LocalVQE runtime build |
| **Total** | **28/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Whether the next upstream release brings auto-record: issue #666 was closed on 2026-10-24 and issue #801 is still open. Decision: watch issue #801 and drop the fork if it ships.
- Whether a false positive ever starts a recording outside a real call, since `TranscriberController` is not unit-testable in isolation and no controller test exists. Decision: the live Slack huddle test covers that path, and a hand stop ends the recording for that call.
- Whether the fork build ever gains an in-app Settings toggle. Decision: not in this packet, where the key is set in `config.json` after install.
<!-- /ANCHOR:questions -->

---
