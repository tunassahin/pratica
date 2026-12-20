#!/usr/bin/env bash
# Build Pratica for the simulator, open each screen with the demo student and save a screenshot.
# Used by .github/workflows/screenshots.yml; runs the same way on a Mac with Xcode.
set -euo pipefail
UDID=$(python3 scripts/pick_simulator.py "Pro Max")
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
xcodebuild build -project Pratica.xcodeproj -scheme Pratica -destination "id=$UDID" \
  -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl install "$UDID" build/Build/Products/Debug-iphonesimulator/Pratica.app
xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
mkdir -p shots
shoot() {   # screen, file name, appearance
  xcrun simctl ui "$UDID" appearance "$3"
  SIMCTL_CHILD_PRATICA_DEMO=1 SIMCTL_CHILD_PRATICA_SCREEN="$1" \
    xcrun simctl launch --terminate-running-process "$UDID" com.tunasahin.pratica.ios > /dev/null
  sleep 5
  xcrun simctl io "$UDID" screenshot "shots/$2.png" > /dev/null
  echo "shots/$2.png"
}
shoot plan 1-plan light
shoot step:permit-request 2-permit light
shoot step:residence 3-residence light
shoot onboarding 4-onboarding light
shoot about 5-about light
shoot plan 6-plan-dark dark
