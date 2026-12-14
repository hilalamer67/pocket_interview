#!/usr/bin/env bash
# Runs the app on Android.   ./run-android.sh
# Uses a connected phone or a running emulator; if there is none,
# starts the first Android emulator (create one in Android Studio > Device Manager).
set -euo pipefail
cd "$(dirname "$0")"
command -v flutter >/dev/null 2>&1 || {
  echo "Flutter was not found. Install it: https://docs.flutter.dev/get-started/install"
  exit 1
}

android_device() {
  flutter devices 2>/dev/null | grep -E "android-(arm|arm64|x64|x86)" | head -1 |
    awk -F'•' '{gsub(/^ +| +$/, "", $2); print $2}' || true
}

flutter pub get

ANDROID="$(android_device)"
if [ -z "$ANDROID" ]; then
  EMULATOR="$(flutter emulators 2>/dev/null | grep -E "• *android *$" | head -1 |
    awk -F'•' '{gsub(/^ +| +$/, "", $1); print $1}' || true)"
  if [ -z "$EMULATOR" ]; then
    echo "No Android phone or emulator found."
    echo "Connect a phone with USB debugging, or create an emulator in Android Studio > Device Manager."
    exit 1
  fi
  echo "== Starting the Android emulator: $EMULATOR (this can take a minute)"
  SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
  if [ "$(uname)" = "Linux" ] && [ -x "$SDK/emulator/emulator" ]; then
    # Software graphics: slower, but some Linux GPU drivers crash the emulator.
    nohup "$SDK/emulator/emulator" -avd "$EMULATOR" -gpu swiftshader_indirect \
      -no-boot-anim >/dev/null 2>&1 &
  else
    flutter emulators --launch "$EMULATOR" >/dev/null 2>&1 || true
  fi
  for _ in $(seq 1 90); do
    ANDROID="$(android_device)"
    if [ -n "$ANDROID" ]; then
      BOOTED="$("$SDK/platform-tools/adb" -s "$ANDROID" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
      [ "$BOOTED" = "1" ] || [ ! -x "$SDK/platform-tools/adb" ] && break
      ANDROID=""
    fi
    sleep 2
  done
  [ -n "$ANDROID" ] || { echo "The emulator did not start in time. Run the command again."; exit 1; }
fi

echo "== Running on Android: $ANDROID"
flutter run -d "$ANDROID" "$@"
