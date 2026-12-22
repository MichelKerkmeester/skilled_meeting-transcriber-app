#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: VERIFY LOCAL ONLY ENTITLEMENTS
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

# The app keeps every recording and transcript on this Mac. A signed bundle that carries an
# iCloud container, a CloudKit service or an iCloud environment is refused before it ships.

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <app>" >&2
  exit 2
fi

APP_PATH="$1"
if [[ ! -d "$APP_PATH" ]]; then
  echo "ERROR: app bundle not found: $APP_PATH" >&2
  exit 1
fi

codesign --verify --deep --strict --verbose=2 "$APP_PATH"

if ! ENTITLEMENTS="$(codesign -d --entitlements :- "$APP_PATH" 2>/dev/null)"; then
  echo "ERROR: unable to extract signed app entitlements" >&2
  exit 1
fi
if grep -qi 'icloud' <<<"$ENTITLEMENTS"; then
  echo "ERROR: $APP_PATH carries an iCloud entitlement. Remove it from the entitlements file or the profile." >&2
  exit 1
fi
echo "Entitlements are local-only: $APP_PATH"
