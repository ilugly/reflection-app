#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || ! -f "$1" ]]; then
  printf 'Укажите путь к APK: %s ~/Downloads/reflection-app.apk\n' "$0" >&2
  exit 2
fi

apk=$1
[[ "$apk" == /* ]] || apk="$PWD/$apk"

adb=$(command -v adb || true)
if [[ -z "$adb" ]]; then
  project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
  sdk_dir=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
  if [[ -z "$sdk_dir" && -r "$project_dir/android/local.properties" ]]; then
    sdk_dir=$(sed -n 's/^sdk\.dir=//p' "$project_dir/android/local.properties")
  fi
  if [[ -z "$sdk_dir" || ! -x "$sdk_dir/platform-tools/adb" ]]; then
    printf 'ADB не найден. Добавьте platform-tools в PATH или укажите ANDROID_HOME.\n' >&2
    exit 1
  fi
  adb="$sdk_dir/platform-tools/adb"
fi

if [[ -n "${ANDROID_SERIAL:-}" ]]; then
  exec "$adb" -s "$ANDROID_SERIAL" install -r "$apk"
fi
exec "$adb" -d install -r "$apk"
