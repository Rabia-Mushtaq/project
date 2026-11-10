# Android + iOS Only: Cleanup and Optimization Plan

## Objective
Remove all non-mobile platform support (web, Windows, Linux, macOS) and optimize the CogniVoice Flutter project for Android and iOS only.

## Current Findings
- Non-mobile scaffolding present: `web/`, `windows/`, `linux/`, `macos/`.
- `.metadata` declares all 7 platforms.
- `lib/core/constants/api_constants.dart` branches on `kIsWeb`, macOS, Windows, Linux.
- `README.md` documents Windows and Chrome run commands.
- iOS `ios/Runner/Info.plist` is missing `NSMicrophoneUsageDescription` (mic will fail on iOS).
- iOS has no App Transport Security exception (blocks `http://` backend calls).
- `ios/Podfile` is missing but required for `record` and `path_provider` plugins.
- `lib/main.dart` locks portrait, but iOS Info.plist still allows landscape.
- Android already has `RECORD_AUDIO`, `INTERNET`, `usesCleartextTraffic`.
- Dart `dart:io` usage is mobile-safe. No `dart:html` or conditional imports to remove.

## Step 1: Remove Non-Mobile Scaffolding
- Delete directories: `web/`, `windows/`, `linux/`, `macos/`.
- Edit `.metadata`: remove `linux`, `macos`, `web`, `windows` migration blocks; keep `root`, `android`, `ios`.
- No `pubspec.yaml` platform list exists, so no dependency changes required.
- Run `flutter clean` to purge stale build artifacts.

## Step 2: Simplify Platform Branching
- `lib/core/constants/api_constants.dart`: remove `kIsWeb` branch and macOS/Windows/Linux cases.
- Result: Android -> `http://10.0.2.2:8000`, iOS -> `http://localhost:8000`.
- Document that physical devices need the PC LAN IP.

## Step 3: Android Optimization
- `android/app/src/main/AndroidManifest.xml`: change label `cognivoice` to `CogniVoice`.
- Add `android:screenOrientation="portrait"` to `MainActivity`.
- Optional: replace blanket `usesCleartextTraffic="true"` with scoped `res/xml/network_security_config.xml`.
- Optional: change `applicationId` from `com.example.cognivoice` to a real ID.

## Step 4: iOS Optimization
- `ios/Runner/Info.plist`:
  - Add `NSMicrophoneUsageDescription`.
  - Add `NSAppTransportSecurity` with `NSAllowsLocalNetworking = true`.
  - Change `CFBundleDisplayName` to `CogniVoice`.
  - Restrict orientations to portrait only.
  - Optional: add `ITSAppUsesNonExemptEncryption = false`.
- Generate and commit `ios/Podfile` (requires macOS).
- Optional: change `PRODUCT_BUNDLE_IDENTIFIER` from `com.example.cognivoice`.

## Step 5: Update Documentation
- `README.md`: remove Windows and Web run sections; document Android/iOS run and build commands.
- `AGENTS.md`: append progress entry for platform trim and iOS fixes.

## Step 6: Verification
- `flutter pub get`
- `flutter analyze` (expect 0 issues)
- `flutter test` (expect pass)
- `flutter devices` (Android/iOS only)
- `flutter build apk --release`
- iOS build deferred to macOS: `flutter build ios --no-codesign` or `flutter build ipa`.

## Open Decisions
1. Package/bundle ID: keep `com.example.cognivoice` or switch to a real ID?
2. Orientation: portrait-only (recommended) or allow landscape?
3. Cleartext HTTP: keep blanket `usesCleartextTraffic` or harden to dev-only config?