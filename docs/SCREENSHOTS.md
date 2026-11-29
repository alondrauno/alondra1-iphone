# Screenshots (iPhone)

Real captures of the running app on the iOS Simulator, taken by the XCUITest `testScreenshots`
(`XCUIScreen.main.screenshot()`, lossless PNG), not mockups.

- **Devices:** iPhone SE (3rd generation) (`small-…`, 750 × 1334 px) and iPhone 16 Pro Max (`large-…`,
  1320 × 2868 px). Status bar fixed to 09:41 with full battery and signal (`simctl status_bar`).
- **Data:** synthetic fixtures only (`Alondra1Kit/Sources/Alondra1UI/Fixtures.swift`), fixed clock Monday 2026-11-23
  10:00 Europe/Berlin, Monday-first weeks, 24-hour time, English locale. No real data, credentials, debug overlays or
  error banners.
- **Files:** `docs/screenshots/iphone/{light,dark}/<device>-<screen>.png`; index with screen, theme, resolution,
  device, build commit and intended use: `docs/screenshots/iphone/INDEX.md`.
- **Screens:** My Day, Planned, Calendar, Lists, task detail with attachment and tags, notes list, notes editor with
  table and picture, contacts, Mail (not available state), search, Settings, Plan for me.

Regenerate with `scripts/screenshots.sh` (Xcode and XcodeGen needed). CI runs it on every push to `main` and commits
changed images with a `[skip ci]` commit by `github-actions[bot]`. The landing repository (alondra1-www) is not modified.
