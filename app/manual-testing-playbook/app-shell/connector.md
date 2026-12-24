---
title: "MUE-264 -- Local theme connector"
description: "This scenario checks the local MCP connector for themes: JSON-RPC over stdio, the eight theme tools, built-in copy, default apply, delete, sample-data previews, refusal of calendar scopes, sync off and no network call."
trigger_phrases:
  - "local theme connector scenario"
  - "mcp connector manual test"
version: 1.0.0.0
---

# MUE-264 -- Local theme connector

---

## 1. OVERVIEW

This scenario checks the `transcriber-cli connector` command, a local MCP server over stdio that makes and changes meeting overlay themes. It confirms the JSON-RPC replies, the eight theme tools, the create, update, copy, apply and delete rules, the sample-data preview, the refusal of a calendar scope, the default sync state and the theme library the Appearance page reads.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished.
- Settings, Appearance shows Midnight as the theme in use.
- The `transcriber-cli` tool inside the app is available as `transcriber-cli`.

- Feature ID: MUE-264
- Feature Name: Local theme connector
- Feature Title: Local MCP connector for themes
- Scenario Objective: Confirm that `transcriber-cli connector` answers JSON-RPC over stdio, exposes the eight theme tools on Veil's shape, creates, copies, updates, applies and deletes themes in the app's own library, previews from sample data only, refuses calendar scopes, keeps sync off and makes no network call.
- Exact Prompt: `I want a local connector that lets Claude make and change my meeting overlay themes on this Mac without touching my calendar or sending anything off it.`

### Exact Command Sequence

1. Run `printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}' | transcriber-cli connector` and read the single reply line.
2. Send the line `{"jsonrpc":"2.0","id":2,"method":"tools/list"}` to `transcriber-cli connector` on stdin and read the reply line.
3. Send `{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"list_themes","arguments":{}}}` to `transcriber-cli connector` and read the JSON in the text content.
4. Send `{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"get_theme_format","arguments":{}}}` and read the format guide.
5. Send `{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"create_theme","arguments":{"name":"Fixture Fog","based_on":"zen","style":{"accent":"#9FC6D8","titleSize":999,"bogus":1}}}}` and read the reply.
6. Send `{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"get_theme","arguments":{"id":"ID_FROM_STEP_5"}}}` with the id from step 5 and read the style.
7. Send `{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"update_theme","arguments":{"id":"ID_FROM_STEP_5","name":"Fixture Dawn","style":{"glow":0.4}}}}` and read the reply.
8. Send `{"jsonrpc":"2.0","id":8,"method":"tools/call","params":{"name":"apply_theme","arguments":{"theme_id":"ID_FROM_STEP_5"}}}` and read the reply.
9. Quit and reopen Skilled Transcriber, open Settings then Appearance, and confirm Fixture Dawn is listed under Mine and marked In use.
10. Send `{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"preview_theme","arguments":{"id":"ID_FROM_STEP_5"}}}` and read the text and image content.
11. Send `{"jsonrpc":"2.0","id":10,"method":"tools/call","params":{"name":"update_theme","arguments":{"id":"aurora","style":{"titleSize":40}}}}` and read the reply, then send `get_theme` for `aurora` and for the new copy id.
12. Send `{"jsonrpc":"2.0","id":11,"method":"tools/call","params":{"name":"apply_theme","arguments":{"theme_id":"ID_FROM_STEP_5","scope":"calendar"}}}` and read the reply.
13. Send `delete_theme` for the two created ids, then `list_themes` again, and read both replies.

### Expected Signals

- Step 1: one JSON-RPC reply line with id 1, protocolVersion 2025-06-18, the tools capability with listChanged false, serverInfo name skilled-transcriber and title Skilled Transcriber, and instructions that say the connector is local only and makes no network call.
- Step 2: one reply line with eight tools named get_theme_format, list_themes, get_theme, create_theme, update_theme, apply_theme, delete_theme and preview_theme, each with an object input schema.
- Step 3: in_use is midnight, sync is off, the themes list holds the designed, minimal and user themes, and there is no calendars key.
- Step 4: the format guide lists every theme setting, its meaning and allowed values or range, including every effect, font, weight, layout, entrance and sound.
- Step 5: the text JSON has an id starting with my-, name Fixture Fog, applied false and notes that ignored bogus and adjusted titleSize. The content also holds a PNG image.
- Step 6: the style shows accent #9FC6D8, titleSize 110, effect none and bundledImage zen, so hostile or out-of-range values were cleaned.
- Step 7: the reply keeps the same id and reads name Fixture Dawn with an empty notes list, and a follow-up get_theme shows glow 0.4.
- Step 8: the reply text reads Now using Fixture Dawn for meetings.
- Step 9: Settings, Appearance lists Fixture Dawn under Mine and marks it In use.
- Step 10: the text says the preview uses a sample meeting and invented sample data only and reads no calendar or meeting data. The content also holds a 640 by 400 PNG image.
- Step 11: the aurora update returns a new id starting with my-, a copied note that says Aurora is built in and names the copy, and the copy has titleSize 40 while the built-in Aurora still has titleSize 96.
- Step 12: the reply is an error that says scope calendar is not supported, the connector is local and themes only and has no calendar access, and the selected theme does not change.
- Step 13: each delete reads Deleted followed by the theme name, the list no longer holds the created themes, in_use is midnight and sync stays off.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when every reply is one valid JSON-RPC line on stdout, the eight theme tools match Veil's shape, create, update, copy, apply and delete follow the rules, the preview uses sample data only, a calendar scope is refused, sync is off and no network call is made, and the Appearance page shows the created theme after a relaunch.
- FAIL when a reply line is not valid JSON-RPC, a tool outside the eight theme tools appears, a built-in theme changes in place, a created theme is missing from Mine, the preview reads a live meeting or the clock, a calendar scope is accepted, sync is on, or any network call is made.

### Failure Triage

1. Check the packet suites ConnectorProtocolTests and ConnectorToolTests for the same failure, because they cover the protocol, the tool schemas, the copy and refusal rules, the preview guard, the format guide and the sync-off no-network proof.
2. Run `transcriber-cli connector --help` and `transcriber-cli spec` to confirm the command is registered in this build.
3. Confirm the build is from this branch, because the connector source files, the preview renderer and the `connector` subcommand come from the fork, and run `bash scripts/app.sh build` again if not.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker.
- Undo: quit and reopen Skilled Transcriber, select Midnight under Settings, Appearance if it is not selected, and delete any Fixture Fog, Fixture Dawn or Aurora (mine) theme under Mine.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/connector.md`](../../feature-catalog/app-shell/connector.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-264
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/connector.md`
