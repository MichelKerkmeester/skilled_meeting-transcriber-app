#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: SKILLED TRANSCRIBER STATUS CHECK
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Read-only health check of the operator's Skilled Transcriber library: app, CLI,
# database, recordings, folders, templates, vocabulary, privacy, hook and export settings.
# Opens the database read-only and never prints a config value that is a key.
#
# Usage: status.sh
#
# Exit Codes:
#   0 - Every check is ok
#   1 - At least one check failed

set -euo pipefail

# ───────────────────────────────────────────────────────────────
# 1. CONFIGURATION
# ───────────────────────────────────────────────────────────────

readonly APP="/Applications/Skilled Transcriber.app"
readonly CLI="${APP}/Contents/MacOS/transcriber-cli"
readonly SUPPORT="${HOME}/Library/Application Support/Skilled Transcriber"
readonly DB="${SUPPORT}/transcriber.db"
readonly CONFIG="${SUPPORT}/config.json"
# The two places the operator approved on 2026-12-01: the filing hook inside
# this skill's own folder and the notes export folder at the repository root.
SKILL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly SKILL_ROOT
REPO_ROOT="$(cd "${SKILL_ROOT}/.." && pwd)"
readonly REPO_ROOT
readonly HOOK="${SKILL_ROOT}/scripts/file_new_meeting.py"
readonly EXPORT_DIR="${REPO_ROOT}/meeting-notes"

failures=0

# ───────────────────────────────────────────────────────────────
# 2. UTILITY FUNCTIONS
# ───────────────────────────────────────────────────────────────

ok() { printf 'ok    %s\n' "$1"; }
bad() { printf 'FAIL  %s\n' "$1"; failures=$((failures + 1)); }
query() { sqlite3 -readonly "file:${DB}?mode=ro" "$1"; }

# ───────────────────────────────────────────────────────────────
# 3. CHECKS
# ───────────────────────────────────────────────────────────────

if [[ -d "${APP}" ]]; then
    version="$(defaults read "${APP}/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo unknown)"
    if pgrep -f "${APP}/Contents/MacOS/Transcriber" >/dev/null; then state="running"; else state="closed"; fi
    ok "app: Skilled Transcriber ${version}, ${state}"
else
    bad "app: ${APP} is missing"
fi

# Capture first: grep -q exiting early under pipefail would fail the pipe on SIGPIPE.
cli_info="$([[ -x "${CLI}" ]] && "${CLI}" info 2>/dev/null || true)"
if [[ "${cli_info}" == *'"databaseExists" : true'* ]]; then
    ok "cli: transcriber-cli info reports the database"
else
    bad "cli: transcriber-cli missing or cannot see the database"
fi

if [[ -f "${DB}" ]] && [[ "$(query 'PRAGMA quick_check;')" == "ok" ]]; then
    total="$(query 'SELECT count(*) FROM meetings WHERE deleted_at IS NULL;')"
    unfiled="$(query 'SELECT count(*) FROM meetings WHERE deleted_at IS NULL AND folder_id IS NULL;')"
    ok "database: ${total} meetings, ${unfiled} unfiled, quick_check ok"
else
    bad "database: ${DB} missing or quick_check failed"
fi

if [[ -f "${DB}" ]]; then
    missing=0
    with_audio=0
    while IFS= read -r path; do
        [[ -z "${path}" ]] && continue
        with_audio=$((with_audio + 1))
        [[ -f "${path}" ]] || missing=$((missing + 1))
    done < <(query "SELECT saved_recording_path FROM meetings WHERE deleted_at IS NULL AND saved_recording_path IS NOT NULL;")
    if [[ "${missing}" -eq 0 ]]; then
        ok "recordings: ${with_audio} meetings with audio, none missing"
    else
        bad "recordings: ${missing} of ${with_audio} audio files are missing"
    fi

    printf 'ok    folders:\n'
    # Folders nest to any depth. A folder whose parent is gone still prints, as a top-level one.
    query "WITH RECURSIVE tree(id, path, place) AS (
             SELECT id, name, printf('%010d', id) FROM meeting_folders
             WHERE parent_id IS NULL OR parent_id NOT IN (SELECT id FROM meeting_folders)
             UNION ALL
             SELECT f.id, t.path || ' / ' || f.name, t.place || printf('/%010d.%010d', f.sort_order, f.id)
             FROM meeting_folders f JOIN tree t ON f.parent_id = t.id)
           SELECT '        ' || path || ' (' ||
             (SELECT count(*) FROM meetings m WHERE m.folder_id = tree.id AND m.deleted_at IS NULL) || ')'
           FROM tree ORDER BY place;"
fi

if [[ -f "${CONFIG}" ]]; then
    # Only named, non-secret keys are read. The app keeps API keys in the login Keychain
    # and strips them from the config.json it writes, but a config an older app wrote can
    # still carry them until the app loads once.
    summary="$(python3 -I - "${CONFIG}" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
names = [t.get("name") for t in cfg.get("custom_meeting_templates") or []]
default = cfg.get("default_meeting_template_id")
default_name = next((t.get("name") for t in cfg.get("custom_meeting_templates") or [] if t.get("id") == default), default)
print("|".join([
    ",".join(names),
    str(default_name),
    str(len(cfg.get("custom_words") or [])),
    str(cfg.get("icloud_sync_enabled")),
    str(cfg.get("meeting_summary_backend")),
    str(cfg.get("meeting_hook_enabled")),
    str(cfg.get("meeting_hook_path") or ""),
    str(cfg.get("auto_export_markdown_enabled")),
    str(cfg.get("auto_export_markdown_folder_path") or ""),
    str(cfg.get("auto_export_markdown_content") if cfg.get("auto_export_markdown_content") in ("notes", "transcript", "full_meeting") else "notes"),
    str(cfg.get("auto_export_file_format") if cfg.get("auto_export_file_format") in ("markdown", "pdf", "markdown_and_pdf") else "markdown"),
]))
PY
)"
    IFS='|' read -r templates default words icloud backend hook hook_path export_on export_path export_content export_format <<<"${summary}"
    if [[ ",${templates}," == *",Meeting,"* && ",${templates}," == *",Daily,"* ]]; then
        ok "templates: ${templates}; default ${default}; summaries via ${backend}"
    else
        bad "templates: meeting templates missing (found: ${templates:-none}); restore from assets/"
    fi
    ok "vocabulary: ${words} custom words"
    if [[ "${icloud}" == "False" ]]; then
        ok "privacy: iCloud sync is off"
    else
        bad "privacy: iCloud sync ${icloud}; it stays off unless the operator said yes"
    fi
    if [[ "${hook}" == "False" ]]; then
        ok "hook: off"
    elif [[ "${hook_path}" == "${HOOK}" && -x "${HOOK}" ]]; then
        ok "hook: on, files new meetings with sk-cli--skilled-transcriber/scripts/file_new_meeting.py"
    else
        bad "hook: on with ${hook_path:-no path}; only sk-cli--skilled-transcriber/scripts/file_new_meeting.py, executable, is approved"
    fi
    if [[ "${export_on}" == "False" ]]; then
        ok "export: off"
    elif [[ "${export_path}" != "${EXPORT_DIR}" ]]; then
        bad "export: on to ${export_path:-no folder}, only the repository-root meeting-notes/ is approved"
    elif [[ "${export_format}" == "pdf" ]]; then
        bad "export: on, ${export_content} as pdf to meeting-notes/, but no Markdown is written"
    else
        ok "export: on, ${export_content} as ${export_format} to meeting-notes/"
    fi
else
    bad "config: ${CONFIG} is missing"
fi

if [[ "${failures}" -eq 0 ]]; then exit 0; fi
exit 1
