#!/usr/bin/env bash
# Builds or runs a debug build of Storely using dart_define.json (git-ignored)
# or environment variables.
#
#   scripts/build-debug.sh         # debug APK (build/app/outputs/flutter-apk/)
#   scripts/build-debug.sh run     # flutter run on connected device/emulator
#   scripts/build-debug.sh local   # flutter run against local Docker API stack
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "build-debug: $*" >&2; exit 1; }

mode="${1:-apk}"
shift || true

if [ "$mode" = "local" ]; then
  helper="../storelyapi/scripts/mobile-dev-defines.sh"
  [ -x "$helper" ] || fail "$helper not found."
  # shellcheck disable=SC2046
  exec flutter run $("$helper") "$@"
fi

define() {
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

[[ "$api_url" =~ ^https://[^/:@[:space:]]+ ]] ||
  fail "STORELY_API_URL must be an https:// address (set it in dart_define.json or env; see dart_define.example.json)."
[ -n "$google_id" ] ||
  fail "STORELY_GOOGLE_SERVER_CLIENT_ID is not set (set it in dart_define.json or env; see dart_define.example.json)."

defines=(
  "--dart-define=STORELY_API_URL=$api_url"
  "--dart-define=STORELY_GOOGLE_SERVER_CLIENT_ID=$google_id"
)

case "$mode" in
  apk)
    flutter build apk --debug "${defines[@]}" "$@"
    ;;
  run)
    exec flutter run "${defines[@]}" "$@"
    ;;
  *)
    fail "usage: scripts/build-debug.sh [apk|run|local] [extra flutter args...]"
    ;;
esac
