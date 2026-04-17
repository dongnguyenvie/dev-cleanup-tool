# DevCleanup

A macOS app to reclaim disk space by cleaning up developer tool caches and artifacts.

![DevCleanup screenshot](assets/screenshot.png)

## What it cleans

| Category | Items |
|----------|-------|
| **iOS/Xcode** | DerivedData, Archives, iOS Simulator data |
| **Node.js** | npm, Yarn, pnpm caches |
| **Docker** | Build cache, dangling images, unused images |
| **Browser** | Chrome cache, Playwright browsers, Cypress cache |
| **Python** | pip cache |
| **System** | Homebrew cache |

## Requirements

- macOS 13+
- Xcode Command Line Tools or Xcode (to build)

## Build

```bash
# Build and package into dist/DevCleanup.app
./scripts/build.sh

# With Apple Developer ID signing
./scripts/build.sh --sign "Developer ID Application: Your Name (TEAMID)"

# With signing + notarization
APPLE_ID=you@example.com TEAM_ID=XXXXXX APP_PASSWORD=xxxx \
  ./scripts/build.sh --sign "Developer ID Application: Your Name (TEAMID)" --notarize
```

The distributable zip is output to `dist/DevCleanup-v<version>.zip`.

## First launch (ad-hoc build)

Since the default build uses an ad-hoc signature, macOS Gatekeeper will block it on first run. Right-click the app → **Open** to bypass this.

## Development

```bash
# Run directly with Swift
swift run

# Open in Xcode
open .swiftpm/xcode/package.xcworkspace/contents.xcworkspacedata
```
