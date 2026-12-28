#!/bin/sh
# Runs the sign-in test on open emulators and simulators. Start it with
# `make device_test`. It leaves real phones alone.
#
# One at a time: they share the build folder, and the first to finish deletes a
# file that the other still needs.
cd "$(dirname "$0")/.." || exit 1

devices=$*
if [ -z "$devices" ]; then
  devices=$("$FLUTTER" devices --machine | python3 -c '
import json, sys
for device in json.load(sys.stdin):
    if device["emulator"]: print(device["id"])') || exit 1
fi
if [ -z "$devices" ]; then
  echo "Open an Android emulator or an iPhone simulator first." >&2
  exit 1
fi

# The test leaves its own temporary file set as the app to build, and pressing
# Run in Xcode then fails. This sets the real app again, also after a failure.
restore_xcode() {
  "$FLUTTER" build ios --config-only --debug --simulator --flavor staging \
    > /dev/null || echo "Couldn't set Xcode back to the app." >&2
}
if [ "$(uname)" = Darwin ]; then
  trap restore_xcode EXIT
  trap 'exit 130' INT TERM
fi

failed=
for device in $devices; do
  echo "== $device"
  "$FLUTTER" test integration_test/sign_in_test.dart --flavor local \
    -d "$device" || failed="$failed $device"
done
if [ -n "$failed" ]; then
  echo "Failed on:$failed" >&2
  exit 1
fi
