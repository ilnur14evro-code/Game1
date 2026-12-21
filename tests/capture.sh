#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
export XDG_DATA_HOME="$tmp" XDG_CACHE_HOME="$tmp" XDG_CONFIG_HOME="$tmp"
export GAME1_TEST=isolated FRAMES="${1:?Укажите папку для кадров}"
mkdir -p "$FRAMES"
"${GODOT:-godot}" --audio-driver Dummy --resolution 1280x720 --fixed-fps 60 --script tests/frames.gd
