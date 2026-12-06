# Contributing to WinDeck

First off, thank you for considering contributing to WinDeck! It's people like you that make WinDeck such a great tool.

## Repository layout

```
server/    Desktop server (Electron + Express + vanilla HTML/CSS UI)
android/   Android app (Flutter)
website/   Marketing site (Next.js)
docs/      Guides, API reference and changelog
promo/     Promo video composition (HyperFrames)
ui/        Design reference renders for the desktop UI
```

## How Can You Contribute?

### Reporting Bugs
If you find a bug, please create a new issue using the **Bug Report** template. Ensure you provide:
- Your PC and Android OS versions
- The exact steps to reproduce the issue
- The WinDeck app version you are using

### Suggesting Enhancements
If you have an idea for a new feature, please submit an issue using the **Feature Request** template.

### Pull Requests
1. Fork the repo and create your branch from `master`.
2. Keep the change to what the issue asks for; no drive-by refactors.
3. If you've added code that should be tested, add tests.
4. If you've changed APIs, update the documentation.
5. Make sure the same checks CI runs pass locally (see below).
6. Issue that pull request!

Every pull request runs `.github/workflows/ci.yml`: server install + syntax
check + Tailwind build, and Flutter `analyze`, `test` and a debug APK build.

## Local Development Setup

### PC Server (Electron)
1. Navigate to the `server` directory
2. Run `npm ci` (installs exactly what `package-lock.json` pins; use `npm install`
   only when you are deliberately changing dependencies)
3. Run `npm start` to run in development mode

Checks before opening a PR:

```bash
cd server
npm ci
node --check server.js && node --check main.js && node --check preload.js
npm run build:css
```

### Android App (Flutter)
1. Install the Flutter SDK (stable channel, 3.29.0+)
2. Navigate to the `android` directory
3. Run `flutter pub get`
4. Connect an Android device and run `flutter run`

Checks before opening a PR:

```bash
cd android
flutter pub get
flutter analyze      # must report 0 errors
flutter test
flutter build apk --debug
```

Release builds (`flutter build apk --release`) need `android/key.properties`
and `upload-keystore.jks`. Those are maintainer secrets and never committed;
without them the build falls back to the debug key and must not be released.

## Versioning

- Desktop: `server/package.json` `version` (drives the installer name and `latest.yml`).
- Android: `android/pubspec.yaml` `version: <major>.<minor>.<patch>+<build>`.
  Never reuse a build number.
- A phone build and a server build from adjacent versions must still pair; if you
  touch the socket message layer, bump both sides and say so in the PR.
