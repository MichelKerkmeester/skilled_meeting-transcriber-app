#!/bin/bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: TEST CI METALLIB SCRATCH PATH
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d /tmp/transcriber-shard-path.XXXXXX)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts" "$tmp/bin" "$tmp/native" "$tmp/output"
cp "$repo/scripts/run_ci_test_shard.sh" "$tmp/scripts/"
cat > "$tmp/bin/swift" <<'MOCK'
#!/bin/bash
if [[ "$*" == *--show-bin-path* ]]; then echo "$PWD/output"; fi
if [[ "$1" == test ]]; then test -f "$TRANSCRIBER_MLX_EVAL_METALLIB"; fi
MOCK
cat > "$tmp/scripts/build_mlx_test_metallib.sh" <<'MOCK'
#!/bin/bash
set -eu
[[ "$1" == "$EXPECTED_CHECKOUT" ]]
touch "$2"
MOCK
chmod +x "$tmp/bin/swift"
cd "$tmp"
for mode in unset relative absolute; do
  case "$mode" in
    unset) unset TRANSCRIBER_SWIFTPM_SCRATCH_PATH; export EXPECTED_CHECKOUT="$tmp/native/.build/checkouts/mlx-swift" ;;
    relative) export TRANSCRIBER_SWIFTPM_SCRATCH_PATH='cache with spaces'; export EXPECTED_CHECKOUT="$tmp/native/cache with spaces/checkouts/mlx-swift" ;;
    absolute) export TRANSCRIBER_SWIFTPM_SCRATCH_PATH="$tmp/absolute cache"; export EXPECTED_CHECKOUT="$tmp/absolute cache/checkouts/mlx-swift" ;;
  esac
  PATH="$tmp/bin:$PATH" bash scripts/run_ci_test_shard.sh core >/dev/null
  echo "PASS: $mode scratch path"
done
