#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf '::error::%s\n' "$*" >&2
  exit 1
}

editor() {
  godot_dir="$HOME/.cache/game1/godot"
  godot="$godot_dir/Godot_v$GODOT_VERSION-stable_linux.x86_64"
  downloads="https://github.com/godotengine/godot/releases/download/$GODOT_VERSION-stable"
  if [[ ! -x "$godot" ]]; then
    mkdir -p "$godot_dir"
    curl -fsSL --retry 3 "$downloads/$(basename "$godot").zip" -o "$RUNNER_TEMP/editor.zip"
    unzip -oq "$RUNNER_TEMP/editor.zip" -d "$godot_dir"
    rm -f "$RUNNER_TEMP/editor.zip"
  fi
}

godot_checked() {
  "$godot" --headless "$@" 2>&1 | tee "$RUNNER_TEMP/godot.log"
  if grep -Fq 'SCRIPT ERROR' "$RUNNER_TEMP/godot.log"; then
    fail 'Godot reported SCRIPT ERROR'
  fi
}

credentials() {
  local name
  local missing=()
  for name in ANDROID_KEYSTORE_BASE64 ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_ALIAS \
      ANDROID_KEY_PASSWORD ANDROID_CERT_SHA256; do
    [[ -n ${!name:-} ]] || missing+=("$name")
  done
  (( ${#missing[@]} == 0 )) || fail "Missing GitHub Actions secrets: ${missing[*]}"
  [[ $ANDROID_CERT_SHA256 =~ ^[0-9A-Fa-f]{64}$ ]] ||
    fail 'ANDROID_CERT_SHA256 must contain exactly 64 hexadecimal digits without colons'
}

release_number() {
  [[ $GITHUB_RUN_NUMBER =~ ^[1-9][0-9]{0,9}$ ]] || fail 'Invalid workflow run number'
  version_code=$((1000 + GITHUB_RUN_NUMBER))
  (( version_code <= 2100000000 )) || fail 'Android versionCode limit exceeded'
  release_tag="android-vc-$version_code"
}

check_version() {
  local tags tag previous
  release_number
  tags=$(gh api --paginate "repos/$GITHUB_REPOSITORY/tags?per_page=100" --jq '.[].name')
  while IFS= read -r tag; do
    [[ $tag =~ ^android-vc-([1-9][0-9]{0,9})$ ]] || continue
    previous=${BASH_REMATCH[1]}
    if (( previous >= version_code )); then
      fail "versionCode $version_code is stale or reserved by $tag. Start a new workflow run."
    fi
  done <<< "$tags"
}

android_tools() {
  sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
  [[ -n "$sdk" ]] || fail 'Android SDK path is missing'
  local signer
  signer=$(find "$sdk/build-tools" -type f -name apksigner | sort -V | tail -n 1)
  [[ -n "$signer" && -x "$signer" ]] || fail 'Android SDK apksigner is missing'
  build_tools=$(dirname "$signer")
  [[ -x "$build_tools/aapt" ]] || fail 'Android SDK aapt is missing'
}

export_apk() {
  release_number
  android_tools
  editor
  local templates="$HOME/.local/share/godot/export_templates/$GODOT_VERSION.stable"
  if [[ ! -s "$templates/android_release.apk" ]]; then
    mkdir -p "$templates"
    curl -fsSL --retry 3 "$downloads/Godot_v$GODOT_VERSION-stable_export_templates.tpz" \
      -o "$RUNNER_TEMP/templates.zip"
    unzip -oqj "$RUNNER_TEMP/templates.zip" 'templates/android*' -d "$templates"
    rm -f "$RUNNER_TEMP/templates.zip"
  fi
  local java_sdk
  java_sdk=$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")
  test -x "$java_sdk/bin/java"
  mkdir -p "$HOME/.config/godot"
  cat > "$HOME/.config/godot/editor_settings-4.4.tres" <<EOF
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/android_sdk_path = "$sdk"
export/android/java_sdk_path = "$java_sdk"
EOF
  sed -i -e 's/^package\/signed=true$/package\/signed=false/' \
    -e "s/^version\/code=.*/version\/code=$version_code/" export_presets.cfg
  godot_checked --import
  godot_checked --export-release Android "$RUNNER_TEMP/unsigned.apk"
  [[ -s "$RUNNER_TEMP/unsigned.apk" ]] || fail 'Godot did not create an APK'
}

sign_apk() {
  credentials
  release_number
  android_tools
  umask 077
  signing_dir=$(mktemp -d "$RUNNER_TEMP/game1-sign.XXXXXXXX")
  trap 'rm -rf -- "$signing_dir"' EXIT
  if ! printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 --decode > "$signing_dir/release.keystore"; then
    fail 'ANDROID_KEYSTORE_BASE64 is not valid base64'
  fi
  unset ANDROID_KEYSTORE_BASE64
  local apk="$RUNNER_TEMP/Game1.apk"
  if ! "$build_tools/apksigner" sign --ks "$signing_dir/release.keystore" \
      --ks-key-alias "$ANDROID_KEY_ALIAS" --ks-pass env:ANDROID_KEYSTORE_PASSWORD \
      --key-pass env:ANDROID_KEY_PASSWORD --out "$apk" "$RUNNER_TEMP/unsigned.apk" \
      > "$signing_dir/sign.log" 2>&1; then
    fail 'APK signing failed. Check the keystore, alias and passwords.'
  fi
  unset ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_PASSWORD ANDROID_KEY_ALIAS
  [[ -s "$apk" ]] || fail 'Signed APK is empty'
  unzip -tq "$apk"
  local cert manifest
  cert=$("$build_tools/apksigner" verify --print-certs "$apk")
  local fingerprints=()
  mapfile -t fingerprints < <(sed -nE 's/^Signer #[0-9]+ certificate SHA-256 digest: ([[:xdigit:]]{64})$/\1/p' <<< "$cert")
  (( ${#fingerprints[@]} == 1 )) || fail 'Expected exactly one APK signing certificate'
  [[ ${fingerprints[0],,} == ${ANDROID_CERT_SHA256,,} ]] ||
    fail 'APK certificate SHA-256 does not match ANDROID_CERT_SHA256'
  manifest=$("$build_tools/aapt" dump badging "$apk")
  grep -Eq "^package: name='org\.ilnur\.game1\.valley\.preview056' versionCode='$version_code'" <<< "$manifest" ||
    fail 'APK package ID or versionCode is incorrect'
  grep -Fxq "native-code: 'arm64-v8a'" <<< "$manifest" || fail 'Expected an ARM64-only APK'
  printf 'Verified APK signature, package ID, versionCode %s and ARM64\n' "$version_code"
}

publish() {
  check_version
  # Reserve the code before uploading. Keep the tag even if publishing fails.
  gh api --method POST "repos/$GITHUB_REPOSITORY/git/refs" \
    -f "ref=refs/tags/$release_tag" -f "sha=$GITHUB_SHA" >/dev/null
  local version_name
  version_name=$(sed -n 's/^version\/name="\([^"]*\)"$/\1/p' export_presets.cfg)
  gh release create "$release_tag" "$RUNNER_TEMP/Game1.apk" --repo "$GITHUB_REPOSITORY" \
    --verify-tag --prerelease --latest=false \
    --title "ДОЛИНА $version_name • Android $version_code" \
    --notes "Android ARM64 · versionCode $version_code · commit $GITHUB_SHA"
}

case "${1:-}" in
  check)
    editor
    godot_checked --import
    GODOT="$godot" bash tests/run.sh
    godot_checked --quit-after 4
    ;;
  credentials) credentials ;;
  version) check_version ;;
  export) export_apk ;;
  sign) sign_apk ;;
  publish) publish ;;
  *) fail 'Expected check, credentials, version, export, sign or publish' ;;
esac
