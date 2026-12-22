---
title: "Acceptance Criteria: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click"
description: "The checks a forked Skilled Transcriber build must pass before this packet may close: config tests, a signed staged build, a working LocalVQE runtime, the live Slack huddle test, an unchanged bundle ID and support folder, an empty Sparkle feed, and a written rollback."
trigger_phrases:
  - "slack huddle auto record acceptance criteria"
  - "fork Skilled Transcriber so a detected slack call starts recording"
  - "auto_record_detected_meeting_platforms checks"
  - "Skilled Transcriber fork install read back and rollback"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/006-slack-call-auto-record"
    last_updated_at: "2026-12-04T12:06:19Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Run the config tests, the staged build checks, the install read-back and the live Slack huddle test, then record the evidence for each criterion"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-006-slack-call-auto-record"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Fork Skilled Transcriber so a detected Slack huddle starts recording without a click

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/006-slack-call-auto-record
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-04
**Branch:** `auto-record-detected` in `~/Developer/Skilled Transcriber` (fork clone). The Skilled Transcriber system folder has no branch.
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-005 | Given the fork clone on branch `auto-record-detected`, cut from tag `v0.8.6`, When `swift test` runs the `AppConfigTests` cases, Then every case passes, including the new `auto_record_detected_meeting_platforms` key with an empty default, a round trip, its snake_case JSON name and a decode with the key missing | `swift test` on `AppConfigTests` in `ModelsTests.swift`, where four existing cases gained the key. No result recorded yet | Pending | - |
| AC-002 | REQ-007 | Given a release build directed at a staging folder, When `scripts/build_native_app.sh release` finishes and `codesign --verify --deep --strict` runs on the staged app, Then the app packages and the signature verifies | `TRANSCRIBER_INSTALL_DIR` points at the staging folder, so nothing lands in `/Applications`; `codesign --verify --deep --strict` runs on the staged app. No result recorded yet | Pending | - |
| AC-003 | REQ-007 | Given the staged bundle, When the LocalVQE runtime check runs against it, Then it passes, so the signed package does not fail closed | LocalVQE built from source with `scripts/build_localvqe.sh` into `~/Developer/LocalVQE`; runtime check on the staged bundle. No result recorded yet | Pending | - |
| AC-004 | REQ-001, REQ-006 | Given the fork installed with `auto_record_detected_meeting_platforms` set to `["slack"]`, When the operator starts a Slack huddle and later leaves it, Then recording starts with no click, stops when the call ends, the meeting appears in `transcriber-cli` and the post-meeting filing hook files it | The live Slack huddle test by the operator, read back through the `transcriber-cli` listing and the filed meeting. No result recorded yet | Pending | - |
| AC-005 | REQ-008 | Given the installed fork, When the app bundle and its support folder are read, Then the bundle ID is still `com.skilled.transcriber` and the support folder is still `Skilled Transcriber`, so the meeting database, `transcriber-cli` and the filing hook keep working | `defaults read /Applications/Skilled Transcriber.app/Contents/Info.plist CFBundleIdentifier` prints the bundle ID, and the support folder name is read beside it. No result recorded yet | Pending | - |
| AC-006 | REQ-010 | Given the installed fork, When the installed app's Sparkle feed is read, Then `SUFeedURL` is empty, so the app never starts its updater and the next upstream release cannot replace the fork | The fork build is packaged with `TRANSCRIBER_SPARKLE_FEED_URL=""`, so `SUFeedURL` is empty and `AppDelegate.hasConfiguredSparkleFeed` is false. The proof is `SUFeedURL` read back empty from the staged or installed app. No result recorded yet | Pending | - |
| AC-007 | REQ-009 | Given the install step, When the rollback text and the backup app are checked before the fork is copied into `/Applications`, Then both exist | A written rollback, and `ls ~/Developer/backups` listing `Skilled Transcriber-0.8.6-upstream-<date>.app`. Neither seen yet | Pending | - |
| AC-008 | REQ-002, REQ-003, REQ-004 | Given the fork diff in `scratch/fork-source.diff`, When `autoRecordDetectedMeetingIfEnabled` is read, Then its guard requires a listed platform, one automatic attempt per `suppressionID`, no calendar notification showing, no recording running and no recording starting, and When `presentMeetingDetection` is read, Then the pop-up path for a platform not in the list is unchanged | Read the two `TranscriberController.swift` hunks in `scratch/fork-source.diff`: the guard clause in `autoRecordDetectedMeetingIfEnabled` names those five conditions, and `presentMeetingDetection` keeps its own guard and prompt body. No result recorded yet | Pending | - |
| AC-009 | REQ-011 | Given the install is done, When the Skilled Transcriber system docs are read, Then the history timeline names the fork build, `references/system-map.md` section 2 names it and `USER-GUIDE.md` line 59 names it | Read `references/history-and-open-items.md`, `references/system-map.md` section 2 and `USER-GUIDE.md` line 59 in the Skilled Transcriber system folder. None written yet | Pending | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Pending` | Written, not yet run or observed. Blocks closure. |
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Pending`, `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

No criterion has an observed result yet, so the packet stays open until every row is met with evidence or waived by a decision record.
<!-- /ANCHOR:closure -->
