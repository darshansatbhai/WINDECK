// Single source for the released version shown on the website and used in
// download links. Keep it equal to android/pubspec.yaml and server/package.json.
export const APP_VERSION = "2.6.2";
export const ANDROID_BUILD = 8;

export const ANDROID_FILE = `WinDeck-Android-${APP_VERSION}.apk`;
export const WINDOWS_FILE = `WinDeck-Server-Setup-${APP_VERSION}.exe`;

export const RELEASE_TAG = `v${APP_VERSION}`;
export const RELEASE_BASE = `https://github.com/darshansatbhai/WINDECK/releases/download/${RELEASE_TAG}`;
