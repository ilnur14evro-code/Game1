#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
export XDG_DATA_HOME="$tmp" XDG_CONFIG_HOME="$tmp" XDG_CACHE_HOME="$tmp" GAME1_TEST=isolated
"${GODOT:-godot}" --headless --fixed-fps 60 --quit-after 800 --script res://tests/cycle.gd 2>&1 | tee "$tmp/log"
grep -q 'PASS: village cycle' "$tmp/log"
! grep -q 'ERROR:' "$tmp/log"
