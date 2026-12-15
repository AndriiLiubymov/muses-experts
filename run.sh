#!/bin/bash
# Build Muses Experts and launch it in an iOS Simulator.
#
#   ./run.sh                          pick a simulator, build, launch from the splash
#   ./run.sh -route chat:ava          start on a given screen (see README)
#   ./run.sh -tuner                   show the effects tuner handle
#   SIMULATOR="iPhone Air" ./run.sh   use a particular simulator
#
# It changes nothing on the Mac: if a component is missing, it prints the
# command that installs it and stops.
set -euo pipefail
cd "$(dirname "$0")"

BUNDLE=app.muses.experts.prototype
DATA=build/DerivedData
APP=$DATA/Build/Products/Release-iphonesimulator/MusesExperts.app
LOG=build/build.log

stop() { printf '\n%s\n' "$@" >&2; exit 1; }

[ "$(uname)" = Darwin ] || stop "This needs a Mac: the iOS Simulator runs only on macOS."

VERSION=$(xcodebuild -version 2>/dev/null | awk 'NR==1 {print $2}') || true
[ -n "${VERSION:-}" ] || stop \
  "Xcode is not ready. Install it from the App Store and open it once." \
  "If it is already installed, point the tools at it:" \
  "  sudo xcode-select -s /Applications/Xcode.app"
[ "${VERSION%%.*}" -ge 26 ] || stop "Xcode $VERSION is too old: this project needs Xcode 26 or newer."

xcrun metal --version >/dev/null 2>&1 || stop \
  "The Metal Toolchain is missing (the effects are Metal shaders). Install it with:" \
  "  xcodebuild -downloadComponent MetalToolchain"

# A simulator that is already running wins, then a Pro-size iPhone, then any.
PICK=$(xcrun simctl list devices available -j | SIMULATOR="${SIMULATOR:-}" /usr/bin/python3 -c '
import json, os, re, sys
want = os.environ["SIMULATOR"]
order = ["iPhone 18 Pro", "iPhone 17 Pro", "iPhone 17", "iPhone 16 Pro"]
found = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    if not m or int(m[1]) < 26: continue
    for d in devices:
        name = d["name"]
        if want and name != want: continue
        if not want and (not name.startswith("iPhone") or "Duo" in name): continue
        rank = order.index(name) if name in order else len(order)
        found.append((d["state"] != "Booted", rank, -int(m[1]), -int(m[2]), name, d["udid"]))
if found: print(min(found)[5] + "|" + min(found)[4])
')
[ -n "$PICK" ] || stop \
  "No ${SIMULATOR:-iPhone} simulator with iOS 26 or newer. Install the iOS platform with:" \
  "  xcodebuild -downloadPlatform iOS" \
  "or add a device in Xcode: Window > Devices and Simulators."
ID=${PICK%%|*}
echo "Simulator: ${PICK#*|}"

mkdir -p build
echo "Building (the first build takes a few minutes)..."
# Release, not Debug: the effects are visibly slower in a debug build.
if ! xcodebuild -project MusesExperts.xcodeproj -scheme MusesExperts -configuration Release \
  -destination "platform=iOS Simulator,id=$ID" -derivedDataPath "$DATA" build >"$LOG" 2>&1; then
  grep -E "error:" "$LOG" | sort -u | head -20 >&2 || true
  stop "The build failed. Full log: $LOG"
fi

xcrun simctl bootstatus "$ID" -b >/dev/null
# The window that shows the simulator: Simulator.app, or DeviceHub in newer Xcodes.
XCODE=$(dirname "$(xcode-select -p)")
open "$XCODE/Developer/Applications/Simulator.app" 2>/dev/null \
  || open "$XCODE/Applications/DeviceHub.app" 2>/dev/null \
  || echo "Open the simulator window yourself: Xcode > Open Developer Tool."
xcrun simctl install "$ID" "$APP"
xcrun simctl launch --terminate-running-process "$ID" "$BUNDLE" "$@" >/dev/null
echo "Muses Experts is running."
