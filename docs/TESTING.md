# Testing

| Suite | Command | Where it runs |
| --- | --- | --- |
| Alondra1Kit unit tests (Swift Testing): contract fixtures, 32 discovery cases, rules, sync client rules, isolation, API client | `cd Alondra1Kit && swift test` | any Mac; CI `kit-tests` (macOS host) |
| Alondra1Kit on the iOS Simulator | `xcodebuild test -scheme Alondra1Kit-Package -destination 'platform=iOS Simulator,name=iPhone 16 Pro'` (in `Alondra1Kit`) | CI `kit-tests` |
| XCUITest, functional: four tabs and module switcher, quick add + complete + Undo, task detail (steps, file, tag), rich note in the shared editor, search, sign-in screen, Dynamic Type at Accessibility XL with Apple's accessibility audit | `xcodebuild test -project Alondra1.xcodeproj -scheme Alondra1 -destination 'platform=iOS Simulator,name=iPhone 16 Pro' -skip-testing:Alondra1UITests/Alondra1UITests/testScreenshots` | CI `build-and-test` |
| XCUITest, screenshots (small and large iPhone, light and dark) | `scripts/screenshots.sh` | CI `screenshots` (push to main) |
| Two devices against the real backend devserver | see alondra1-mac [TESTING.md](https://github.com/alondrauno/alondra1-mac/blob/main/docs/TESTING.md#end-to-end-against-the-real-backend) | local; passed 2026-11-28 |

The development Mac has no Xcode, so the iOS build, the simulator tests and the iPhone screenshots were run only in CI;
their results are in the Actions run of each commit (artifact `ios-dev-build` holds the simulator app and the
`.xcresult`). Unit test results: 35 passed, 0 failed (local run 2026-11-29, macOS host).

Not covered yet: cross-client sync with Android/Windows and with the DEV deployment (see DELIVERY-NOTES), device
builds (no provisioning), mail (not available on Apple).
