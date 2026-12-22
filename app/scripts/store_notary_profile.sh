#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: STORE NOTARY PROFILE
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

# The stored Keychain profile keeps the name it was created with, or notarization asks for a new sign-in.
if [[ "${1:-}" == "--name" ]]; then
  printf '%s\n' "${TRANSCRIBER_NOTARY_PROFILE:-$(printf 'TXVlc2xpTm90YXJ5' | base64 -D)}"
  exit 0
fi
PROFILE_NAME="${1:-${TRANSCRIBER_NOTARY_PROFILE:-$(printf 'TXVlc2xpTm90YXJ5' | base64 -D)}}"
APPLE_ID="${APPLE_ID:-${TRANSCRIBER_APPLE_ID:-}}"
TEAM_ID="${APPLE_TEAM_ID:-${TRANSCRIBER_TEAM_ID:-PYJLSWYJ2N}}"
APP_PASSWORD="${APPLE_APP_SPECIFIC_PASSWORD:-${TRANSCRIBER_APP_SPECIFIC_PASSWORD:-}}"

if [[ -z "$APPLE_ID" ]]; then
  echo "Set APPLE_ID or TRANSCRIBER_APPLE_ID before storing a notary profile." >&2
  exit 1
fi

ARGS=(
  store-credentials
  "$PROFILE_NAME"
  --apple-id "$APPLE_ID"
  --team-id "$TEAM_ID"
)

if [[ -n "$APP_PASSWORD" ]]; then
  ARGS+=(--password "$APP_PASSWORD")
else
  echo "No app-specific password provided; notarytool will prompt securely." >&2
fi

echo "Storing notarytool keychain profile: $PROFILE_NAME"
xcrun notarytool "${ARGS[@]}"

