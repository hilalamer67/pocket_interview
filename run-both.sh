#!/usr/bin/env bash
# Runs the app in Chrome and on Android together.   ./run-both.sh
# Chrome runs in the background (log: run-chrome.log); Android in this window.
# Pressing q (or Ctrl+C) stops both.
set -euo pipefail
cd "$(dirname "$0")"
./run-chrome.sh > run-chrome.log 2>&1 < /dev/null &
CHROME_PID=$!
trap 'kill $CHROME_PID 2>/dev/null || true; pkill -P $CHROME_PID 2>/dev/null || true' EXIT INT TERM
echo "== Chrome is starting in the background (log: run-chrome.log)"
./run-android.sh
