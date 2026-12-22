#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: SIGN CLEANUP MODEL CATALOG
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
# Sign docs/models/cleanup-models.json with the Sparkle EdDSA key (the same key
# that signs app updates) and verify the result against the app's public key.
# The app ignores the catalog unless cleanup-models.json.sig verifies.
#
# Usage: scripts/sign_cleanup_model_catalog.sh
#   TRANSCRIBER_SPARKLE_SIGN_UPDATE  path to Sparkle's sign_update (auto-detected from SwiftPM artifacts)
#   TRANSCRIBER_SPARKLE_KEY_FILE     private key file, when the key is not in the login keychain
#   TRANSCRIBER_SPARKLE_EDKEY        public key to verify against (defaults to the production key)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CATALOG="$ROOT/docs/models/cleanup-models.json"
SIGNATURE="$CATALOG.sig"
PUBLIC_KEY="${TRANSCRIBER_SPARKLE_EDKEY:-qzeP+ieopcASU1dNM8MRqMFtv0YHRJ6Hg3bTj7qa/cw=}"

python3 -I "$ROOT/scripts/cleanup_model_catalog.py" check

SIGN_UPDATE="${TRANSCRIBER_SPARKLE_SIGN_UPDATE:-}"
if [[ -z "$SIGN_UPDATE" ]]; then
  for candidate in \
    "$ROOT/native/.build/artifacts/sparkle/Sparkle/bin/sign_update" \
    /Volumes/TranscriberBuildCache/transcriber-spm/*/artifacts/sparkle/Sparkle/bin/sign_update \
    "$HOME"/Library/Caches/transcriber-spm/*/artifacts/sparkle/Sparkle/bin/sign_update \
    "$HOME"/Library/Caches/transcriber-spm/worktrees/*/*/artifacts/sparkle/Sparkle/bin/sign_update; do
    if [[ -x "$candidate" ]]; then SIGN_UPDATE="$candidate"; break; fi
  done
fi
if [[ -z "$SIGN_UPDATE" || ! -x "$SIGN_UPDATE" ]]; then
  echo "ERROR: Sparkle sign_update not found. Build the app once or set TRANSCRIBER_SPARKLE_SIGN_UPDATE." >&2
  exit 1
fi

# -p prints only the base64 Ed25519 signature of the file's exact bytes.
KEY_ARGUMENTS=()
[[ -z "${TRANSCRIBER_SPARKLE_KEY_FILE:-}" ]] || KEY_ARGUMENTS=(--ed-key-file "$TRANSCRIBER_SPARKLE_KEY_FILE")
"$SIGN_UPDATE" -p --disable-signing-warning ${KEY_ARGUMENTS[@]+"${KEY_ARGUMENTS[@]}"} "$CATALOG" | tr -d '[:space:]' > "$SIGNATURE"
printf '\n' >> "$SIGNATURE"

VERIFY_DIR="$(mktemp -d)"
trap 'rm -rf "$VERIFY_DIR"' EXIT
cat > "$VERIFY_DIR/verify.swift" <<'SWIFT'
import CryptoKit
import Foundation
let args = CommandLine.arguments
let data = try Data(contentsOf: URL(fileURLWithPath: args[1]))
let signature = Data(base64Encoded: try String(contentsOfFile: args[2], encoding: .utf8)
    .trimmingCharacters(in: .whitespacesAndNewlines))!
let key = try Curve25519.Signing.PublicKey(rawRepresentation: Data(base64Encoded: args[3])!)
guard key.isValidSignature(signature, for: data) else {
    FileHandle.standardError.write("ERROR: signature does not verify against the app public key\n".data(using: .utf8)!)
    exit(1)
}
print("Signature verifies against \(args[3])")
SWIFT
xcrun swift "$VERIFY_DIR/verify.swift" "$CATALOG" "$SIGNATURE" "$PUBLIC_KEY"
echo "Signed ${CATALOG#$ROOT/}. Upload both files to the mirror release. Its asset names carry each file position in the catalog."
