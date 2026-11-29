<p align="center"><img src="docs/images/alondra1-logo-512.png" alt="Alondra1 logo" width="128"></p>

# Alondra1 for iPhone (DEV)

[![ci](https://github.com/alondrauno/alondra1-iphone/actions/workflows/ci.yml/badge.svg)](https://github.com/alondrauno/alondra1-iphone/actions/workflows/ci.yml)

Native iPhone client of Alondra1 with the layout of the Android app: My Day, Planned (list and calendar), Lists and
Notes tabs, a module switcher for Mail, Calendar and Contacts, Search, Tags, Settings and Plan for me; local first with
optional Cloud Sync. **Development and test version only**: no production deployment, no App Store or TestFlight.

Screenshots: [docs/screenshots/iphone/INDEX.md](docs/screenshots/iphone/INDEX.md) (generated from the running app by
the UI tests in CI).

## Status

See [docs/FEATURE-MAP.md](docs/FEATURE-MAP.md) (parity with Android and Windows) and
[docs/DELIVERY-NOTES.md](docs/DELIVERY-NOTES.md) (evidence, gaps and blockers). Mail and provider accounts are not
available on Apple yet (owner decision required).

## Quick start

Requirements: Xcode 16 or later with an iOS 17+ simulator, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate                      # creates Alondra1.xcodeproj (not committed)
open Alondra1.xcodeproj                # run the Alondra1 scheme on a simulator
xcodebuild test -project Alondra1.xcodeproj -scheme Alondra1 -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
cd Alondra1Kit && swift test           # core unit tests (also runs on a Mac without Xcode)
```

Details: [docs/DEV-SETUP.md](docs/DEV-SETUP.md).

## Documentation

[Architecture](docs/ARCHITECTURE.md) · [Feature map](docs/FEATURE-MAP.md) · [UI design](docs/UI-DESIGN.md) ·
[Development setup](docs/DEV-SETUP.md) · [Testing](docs/TESTING.md) · [Delivery notes](docs/DELIVERY-NOTES.md) ·
[Screenshots](docs/SCREENSHOTS.md) · [Client requirements](docs/CLIENT-REQUIREMENTS.md)

## Shared code

`Alondra1Kit/` is a mirror of [alondra1-mac](https://github.com/alondrauno/alondra1-mac)'s canonical copy; CI fails
when they differ. Change it there and run `scripts/sync-kit.sh`.

## Related repositories

[alondra1-mac](https://github.com/alondrauno/alondra1-mac) · [alondra1-android](https://github.com/alondrauno/alondra1-android) (reference client) ·
[alondra1-windows](https://github.com/alondrauno/alondra1-windows) · [alondra1-backend](https://github.com/alondrauno/alondra1-backend) (API and contract) ·
[alondra1-www](https://github.com/alondrauno/alondra1-www)

## License

[MIT](LICENSE)
