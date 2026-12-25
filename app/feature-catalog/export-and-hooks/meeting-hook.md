---
title: "Post-meeting hook"
description: "The post-meeting hook runs an executable the user chooses after each completed meeting and records the run in a log."
trigger_phrases:
  - "post-meeting hook"
  - "enable post-meeting hook"
  - "meeting hook script"
  - "meeting hook timeout"
version: 1.0.0.0
---

# Post-meeting hook

## 1. OVERVIEW

The post-meeting hook runs an executable the user chooses after each completed meeting and records the run in a log.

The user meets it in Settings, in the "Advanced" section, where "Enable post-meeting hook" turns it on, "Hook script" picks the file and "Timeout" sets the limit. In this fork, the log reports the real exit status and rotates into `meeting-hook.log.1`, the payload carries optional meeting details and a timeout signals the process group the hook leads.

---

## 2. HOW IT WORKS

### Payload

`MeetingHookRunner` builds a `MeetingHookEvent` in `dispatchCompletedMeetingHook`, with `schemaVersion` 1, the event "meeting.completed", the kind "meeting", the meeting id and the completion time. It then runs the hook away from the work that saved the meeting.

### Running the hook

`executeIfConfigured` needs `meetingHookEnabled` and an absolute `meetingHookPath` that names an existing runnable file. It starts the file directly, writes the JSON payload to standard input, discards standard output and keeps up to `maxLoggedStandardErrorBytes` of standard error. It closes standard input after the write. An empty path, a relative path, a missing file or a file that is not runnable each end the run with a log line.

### When the hook cannot run

A hook that is on and cannot run is not only a log line. The Meetings page shows the notice "Your post-meeting script needs attention" with the reason and **Open settings**. The notice goes when the script can run or the hook is off.

### The moved filing script

`MovedSkillPaths` follows one known move. The filing script `scripts/file_new_meeting.py` of the Skilled Transcriber skill went into the folder `sk-cli--skilled-transcriber/` of the same repository. When the file at the stored path is gone and the stored path still names the old script location, and the script is at the new place, the app runs it there and stores the new path. No other path is changed. When the repository still holds the earlier script, the app passes `--db` with its own library, so the meeting is filed in the library that holds it.

### Timeout and log

The runner waits up to `meetingHookTimeoutSeconds`, never less than 1. On timeout it sends `SIGTERM` to the process group the hook leads or to the hook alone when it does not lead a group. It waits up to one second and then sends `SIGKILL`, to a group in every case and to a lone hook only when it still runs. The log names each step. A successful run writes "started" and then "completed" with `exit=0`. A failed run writes "failed" with the exit status or the signal. A timeout writes "timed out". A failed or timed out run adds a bounded `stderr=` excerpt. The system log gets the same lines without the path of the script, the excerpt and the text of an error, because those can name the account or a meeting. Past `maxLogBytes` the log moves to `meeting-hook.log.1`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-hook-runner.swift` | Shared | line 64: MeetingHookRunner builds the payload, runs the executable and writes the log |
| `native/sources/native-app/controller.swift` | Handler | line 12418: persistCompletedMeetingResultAndDispatchHook dispatches the hook after the meeting is stored |
| `native/sources/native-app/settings-view.swift` | Handler | line 3997: meetingHookPathPicker chooses and clears the hook executable |
| `native/sources/native-app/moved-skill-paths.swift` | Shared | MovedSkillPaths follows the one known move of the filing script |
| `native/sources/native-app/meetings-view.swift` | Handler | Shows the notice when the hook cannot run |
| `native/sources/native-app/settings-definitions.swift` | Shared | Declares the `meeting_hook` switch |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-hook-runner-tests.swift` | Automated test | Covers the payload, the timeout kill and the log rotation, and checks the recorded exit status and signal. Also covers the moved filing script, the library argument and the reason a hook cannot run |
| `native/tests/transcriber-tests/meeting-hook-integration-tests.swift` | Automated test | Checks that one hook event follows a stored meeting and carries its id and end time, and that the new path of a moved script is stored |

---

## 4. SOURCE METADATA

- Group: Export and hooks
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `export-and-hooks/meeting-hook.md`
- Origin: fork-changed (harden-meeting-hook-runner)

Related references:
- [auto-export.md](auto-export.md) - Writes each finished meeting to a folder
- [meeting-export.md](meeting-export.md) - Writes one meeting from its Export menu
