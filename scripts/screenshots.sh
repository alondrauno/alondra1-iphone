#!/bin/bash
# Regenerates docs/screenshots/iphone/{light,dark}/ from the running app with XCUITest (testScreenshots) on a small and
# a large iPhone simulator, synthetic fixtures and a fixed clock (Monday 2026-11-23 10:00 Europe/Berlin).
# Needs Xcode with iOS simulators and XcodeGen. CI runs this on every push to main and commits the result.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodegen >/dev/null || { echo "Install XcodeGen (brew install xcodegen)"; exit 1; }
xcodegen generate >/dev/null
OUT="$PWD/docs/screenshots/iphone"
rm -rf "$OUT/light" "$OUT/dark"
for spec in "small:iPhone SE (3rd generation)" "large:iPhone 16 Pro Max"; do
  key="${spec%%:*}"; name="${spec#*:}"
  xcrun simctl boot "$name" 2>/dev/null || true
  # Fixed status bar: 09:41, full battery and signal (no debug overlays).
  xcrun simctl status_bar "$name" override --time "09:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
  TEST_RUNNER_SCREENSHOT_DIR="$OUT" TEST_RUNNER_SCREENSHOT_DEVICE="$key" \
    xcodebuild test -project Alondra1.xcodeproj -scheme Alondra1 -destination "platform=iOS Simulator,name=$name" \
      -only-testing:Alondra1UITests/Alondra1UITests/testScreenshots -retry-tests-on-failure -test-iterations 4 -derivedDataPath build/shots CODE_SIGNING_ALLOWED=NO \
      2>&1 | (if command -v xcbeautify >/dev/null; then xcbeautify ${GITHUB_ACTIONS:+--renderer github-actions}; else cat; fi)
done
scripts/screenshot-index.sh
