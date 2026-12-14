#!/usr/bin/env bash
# Runs the app in Chrome.   ./run-chrome.sh
set -euo pipefail
cd "$(dirname "$0")"
command -v flutter >/dev/null 2>&1 || {
  echo "Flutter was not found. Install it: https://docs.flutter.dev/get-started/install"
  exit 1
}
flutter pub get
flutter run -d chrome "$@"
