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

1. Keep this pipeline as a separate initialize-only check. Run `printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}' | transcriber-cli connector` and read the single reply line.
2. Run the following Python 3 harness. It starts `transcriber-cli connector` once, keeps stdin open, writes each complete JSON-RPC request and reads its reply before the next request. It extracts the created and copied ids from the JSON text content and substitutes them into later requests.

```python3
import base64
import json
import struct
import subprocess

process = subprocess.Popen(
    ["transcriber-cli", "connector"],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    text=True,
    bufsize=1,
)


def printable(value):
    if isinstance(value, list):
        return [printable(item) for item in value]
    if not isinstance(value, dict):
        return value
    if value.get("type") == "image" and "data" in value:
        raw = base64.b64decode(value["data"])
        if raw[:8] != b"\x89PNG\r\n\x1a\n":
            raise RuntimeError("Tool returned a non-PNG image")
        width, height = struct.unpack(">II", raw[16:24])
        return {
            "type": "image",
            "mimeType": value.get("mimeType"),
            "bytes": len(raw),
            "width": width,
            "height": height,
        }
    return {key: printable(item) for key, item in value.items()}


def show(label, reply):
    print("\n=== " + label + " ===")
    print(json.dumps(printable(reply), indent=2, ensure_ascii=False))


def rpc(request_id, method, params=None, label=None):
    request = {"jsonrpc": "2.0", "id": request_id, "method": method}
    if params is not None:
        request["params"] = params
    process.stdin.write(json.dumps(request, separators=(",", ":")) + "\n")
    process.stdin.flush()
    line = process.stdout.readline()
    if not line:
        raise RuntimeError("Connector closed stdout: " + process.stderr.read())
    reply = json.loads(line)
    if reply.get("id") != request_id:
        raise RuntimeError("Reply id does not match request id")
    show(label or method, reply)
    return reply


def tool(request_id, name, arguments):
    return rpc(
        request_id,
        "tools/call",
        {"name": name, "arguments": arguments},
        label=name + " request " + str(request_id),
    )


def text_payload(reply):
    content = reply["result"]["content"]
    text = next(item["text"] for item in content if item["type"] == "text")
    return json.loads(text)


try:
    rpc(1, "initialize", {"protocolVersion": "2025-06-18"})
    rpc(2, "tools/list")
    tool(3, "list_themes", {})
    tool(4, "get_theme_format", {})

    created_reply = tool(5, "create_theme", {
        "name": "Fixture Fog",
        "based_on": "zen",
        "style": {"accent": "#9FC6D8", "titleSize": 999, "bogus": 1},
    })
    created_id = text_payload(created_reply)["id"]

    tool(6, "get_theme", {"id": created_id})
    tool(7, "update_theme", {
        "id": created_id,
        "name": "Fixture Dawn",
        "style": {"glow": 0.4},
    })
    tool(8, "get_theme", {"id": created_id})
    tool(9, "apply_theme", {"theme_id": created_id})

    input("\nQuit and reopen Skilled Transcriber. Confirm Fixture Dawn under Settings, Appearance, then press Return: ")

    tool(10, "preview_theme", {"id": created_id})
    copied_reply = tool(11, "update_theme", {
        "id": "aurora",
        "style": {"titleSize": 40},
    })
    copied_id = text_payload(copied_reply)["id"]
    tool(12, "get_theme", {"id": "aurora"})
    tool(13, "get_theme", {"id": copied_id})
    tool(14, "apply_theme", {"theme_id": created_id, "scope": "calendar"})

    tool(15, "delete_theme", {"id": created_id})
    tool(16, "delete_theme", {"id": copied_id})
    tool(17, "list_themes", {})
finally:
    process.stdin.close()
    process.wait(timeout=10)
```

### Expected Signals

- Initialize, in both the separate pipeline and the harness: one JSON-RPC reply line with id 1 and protocolVersion 2025-06-18. The tools capability has listChanged false. serverInfo has name skilled-transcriber and title Skilled Transcriber. Instructions say the connector is local only and makes no network call.
- Tools list: one reply line with eight tools named get_theme_format, list_themes, get_theme, create_theme, update_theme, apply_theme, delete_theme and preview_theme, each with an object input schema.
- Initial list: in_use is midnight, sync is off, the themes list holds the designed, minimal and user themes, and there is no calendars key.
- Format guide: it lists every theme setting, its meaning and allowed values or range, including every effect, font, weight, layout, entrance and sound.
- Create: the text JSON has an id starting with my-, name Fixture Fog, applied false and notes that ignored bogus and adjusted titleSize. The content also holds a PNG image.
- Get created theme: the style shows accent #9FC6D8, titleSize 110, effect fog and bundledImage zen, so hostile or out-of-range values were cleaned and the zen effect survived the patch.
- Update created theme: the reply keeps the same id and reads name Fixture Dawn with an empty notes list. The follow-up get_theme reply shows glow 0.4, and later requests use that same id.
- Apply: the reply text reads Now using Fixture Dawn for meetings.
- Appearance after the harness pause: Settings, Appearance lists Fixture Dawn under Mine and marks it In use.
- Preview: the text says the preview uses a sample meeting and invented sample data only and reads no calendar or meeting data. The image summary reports a 640 by 400 PNG image.
- Built-in copy: the aurora update returns a new id starting with my- and a copied note that says Aurora is built in and names the copy. The follow-up replies show titleSize 40 in the copy and titleSize 96 in the built-in Aurora.
- Calendar refusal: the reply is an error that says scope calendar is not supported, the connector is local and themes only and has no calendar access, and the selected theme does not change.
- Deletes and final list: both full delete_theme requests read Deleted followed by the theme name. The final list no longer holds the created themes, in_use is midnight and sync stays off. The harness then closes stdin and the connector exits.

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
