#!/usr/bin/env bash
# Builds the Play Store release of Storely.
#
#   scripts/build-release.sh            # app bundle for Play (default)
#   scripts/build-release.sh apk        # APK for side-loading on a test phone
#
# Needs:
# - android/key.properties with the upload key (the build refuses the debug key);
# - STORELY_API_URL (https only) and STORELY_GOOGLE_SERVER_CLIENT_ID, either in
#   dart_define.json (git-ignored) or as environment variables.
#
# Dart code is obfuscated. The symbols needed to read crash stack traces are
# written to symbols/<version>/ (git-ignored): keep that folder privately for
# every release you upload, then use `flutter symbolize`. See docs/release.md.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "build-release: $*" >&2; exit 1; }

target="${1:-appbundle}"
case "$target" in
  appbundle | apk) ;;
  *) fail "usage: scripts/build-release.sh [appbundle|apk]" ;;
esac

[ -f android/key.properties ] ||
  fail "android/key.properties is missing; release builds must use the upload key."

define() {
  # The value from the environment, else from dart_define.json.
  local name="$1"
  if [ -n "${!name:-}" ]; then
    printf '%s' "${!name}"
  elif [ -f dart_define.json ]; then
    python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""), end="")' \
      dart_define.json "$name"
  fi
}

api_url="$(define STORELY_API_URL)"
google_id="$(define STORELY_GOOGLE_SERVER_CLIENT_ID)"
dev_ca="$(define STORELY_DEV_CA_B64)"
ai="$(define STORELY_AI)"

# Everything to the API is encrypted in transit: refuse anything but https.
[[ "$api_url" =~ ^https://[^/:@[:space:]]+ ]] ||
  fail "STORELY_API_URL must be an https:// address (got '${api_url:-<empty>}')."
[ -n "$google_id" ] || fail "STORELY_GOOGLE_SERVER_CLIENT_ID is not set."
# The local development CA is for debug builds only.
[ -z "$dev_ca" ] || fail "STORELY_DEV_CA_B64 must not be set for a release build."

# Storely AI and its microphone permission stay out unless asked for by name.
case "${ai:=false}" in
  true | false) ;;
  *) fail "STORELY_AI must be true or false." ;;
esac
echo "Storely AI in this release: $ai"

version="$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | tr -d '[:space:]')"
[ -n "$version" ] || fail "could not read the version from pubspec.yaml."
symbols="symbols/$version"
mkdir -p "$symbols"

flutter build "$target" --release \
  --obfuscate --split-debug-info="$symbols" \
  --dart-define=STORELY_AI="$ai" \
  --dart-define=STORELY_API_URL="$api_url" \
  --dart-define=STORELY_GOOGLE_SERVER_CLIENT_ID="$google_id"

echo
echo "Built $target $version. Keep $symbols/ privately (not in git) to read crash reports."
