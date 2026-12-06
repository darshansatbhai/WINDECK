# WinDeck v2.6.0 — Update Notes

Release build: **2.6.0** · Android `2.6.1 (versionCode 4)` · Desktop NSIS installer `2.6.0`
Base: v2.5.0 (AMOLED black + `#0A84FF` theme, dynamic island)

---

## 1. Fixed: PC → Phone file transfer ("File not found")

**Cause:** Electron 32 removed `File.path`. The dashboard's *Send to Phone* box read
`file.path`, got `undefined`, and the server correctly answered *"File not found"*.

**Fix:**
- `server/preload.js` now exposes `getPathForFile(file)` using Electron's supported
  `webUtils.getPathForFile()`, with a legacy `file.path` fallback.
- `desktop_ui.html` uses that helper for the file picker **and** for drag-and-drop.
- If a path still cannot be resolved, the card shows *"Could not read file path"*
  instead of failing silently.

Files: `server/preload.js`, `server/desktop_ui.html`

---

## 2. Desktop app — layout rebuild

| Ask | Done |
|---|---|
| Two QR codes → one | The right-hand blue "Scan QR to Connect" card is gone. Only the white QR inside *Pairing Info* remains. |
| Left sidebar → bottom navigation | Sidebar removed. Dashboard / Editor / Settings (plus theme toggle) now live in a floating glass dock at the bottom. The dock hides itself on the *Create Room* screen. |
| Too much white space | Dashboard is a packed two-column grid (pairing · send · device on the left, now-playing · quick actions on the right) with a max width of ~1020 px; header is a single compact row. Settings is centred and capped at 820 px. |
| Editor library too large | The right-hand library is now a fixed-height panel (`min-h-0`) with its own scrollbar; tiles are compact (`p-1.5`, 4 columns on wide windows) so they read at the same size as the phone grid. The phone column fits inside a 1000×700 window. |
| Phone mockup should look like a real phone | New device frame: titanium gradient band, inner black body, Dynamic Island with camera, volume/power buttons, status bar and home indicator. Height is `clamp(320px, 100vh-250px, 470px)` with a 9:19.5 aspect ratio, so it scales with the window. |
| Missing app icons | Every icon `<img>` now falls back to a deterministic **letter avatar** (initial + stable colour) instead of a broken image / generic gear — in the phone grid, the PC-apps list and website pickers. |
| Controls: OBS + music | New **OBS** tab in the editor (Mic Mute, Camera, Stream, Record, Replay, Next Scene). New **Now Playing** card on the dashboard with previous / play-pause / next wired to the Windows media keys, showing track, artist and source app (from `windows-media-sessions`). |
| Settings should feel professional | Reorganised into a compact header + cards: Appearance, OBS Studio, Pages Management, About, Network, Data & Privacy, Notifications, Help, Legal, About. Purple accent removed in favour of the single blue accent. |
| Light / dark theme | Three-way chooser (System / Dark / Light) in Settings, a quick toggle in the dock, persisted in `localStorage`. Scope: desktop app only for this build (see *Still open*). |

---

## 3. Android app — bottom navigation

- New `android/lib/widgets/liquid_dock.dart`: translucent, blurred (`BackdropFilter`)
  pill with hairline rim, blue-tinted active item and animated selection.
- Home screen shows it as `bottomNavigationBar` with **Deck · Media · Settings · Full**.
- It disappears automatically in fullscreen deck mode (`bottomNavigationBar` is `null`
  while `_isFullscreen`), and the page-indicator dots were moved up so nothing overlaps.
- **Media** now actually opens `MediaHubScreen` — that screen existed but was unreachable.

Files: `android/lib/widgets/liquid_dock.dart`, `android/lib/screens/home_screen.dart`

---

## 3b. Android app — strong haptics on every tap

- New `android/lib/services/haptics.dart`: one pulse = `HapticFeedback.heavyImpact()`
  **plus** a direct motor burst (`Vibration.vibrate(duration: 22, amplitude: 255)`),
  so the buzz stays strong even when the system haptic intensity is low. Falls back to a
  plain duration buzz on devices without amplitude control, and to the platform haptic
  when there is no motor. Repeated taps within 30 ms share one pulse.
- `main.dart`: `_TapHaptics` wraps the whole app inside `MaterialApp.builder` and fires on
  any tap that travels < 16 px and lasts < 600 ms — so tiles, dock, app bar icons, page
  tabs, dialogs, list rows and app launches all buzz without editing every widget.
  Scrolls, drags and long presses stay silent.
- It respects the existing **Settings → Haptics** switch (`hapticsEnabled`).
- `AndroidManifest.xml`: explicit `android.permission.VIBRATE`.

## 3c. Android 2.6.1 — real light / dark theme + Settings redesign (new)

- **Runtime palette.** `theme/windeck_theme.dart` is no longer a set of `const` colours.
  Every token (`bg`, `surface`, `fg`, `fgA()`, `hairline`, `shadowA()`, `glass`,
  `accent`, named hues) is a getter resolving from `Wd.apply(brightness)`, so the same
  widgets render AMOLED black or soft light paper. All ~260 hardcoded
  `Colors.white/black` and hex values across `lib/` were routed through these tokens;
  `const` was dropped wherever a runtime colour is used.
- **System / Dark / Light.** New `theme/theme_controller.dart` persists the choice in
  `SharedPreferences` (`windeck_theme_mode`); the phone's own light/dark switch is
  followed when `System` is selected. Every screen watches the controller, so toggling
  repaints open routes immediately.
- **Nothing disappears in light mode.** Foregrounds map to ink instead of white,
  separators/shadows soften, glass surfaces become frosted white, and text drawn on the
  accent fill is pinned to white (`Wd.onAccent`) so buttons, badges and the pin boxes
  stay readable in both themes.
- **Liquid-glass dock kept, now theme-aware.** Same blurred pill, rim and animated
  selection — white glass with a soft shadow in light mode, dark glass in dark mode.
  Still hidden in fullscreen deck mode.
- **Settings redesign.** Custom header, device card with live status pill, grouped
  glass cards with icon chips and dividers, an **Appearance** selector
  (System / Light / Dark), plus restyled Preferences, Pages, Data & Privacy,
  Notifications, Help, Legal and About sub-screens. Orange accents removed in favour of
  the single blue accent.

## 3d. Android 2.6.0 — light-mode colour cleanup (new)

- Data & Privacy cards use the theme's own green and accent tokens instead of
  four hard-coded hex values, so their icons keep contrast when the app flips to
  light mode.
- `_Group` lost an unused `padding` parameter; grouped cards render unchanged.
- Version `2.6.0+6`: desktop and app now share the same version string, so the
  release reads 2.6.0 on both sides. No protocol change — still compatible with
  the 2.6.0 desktop build.

## 4. OBS control plumbing

- `server/modules/obsClient.js`: minimal obs-websocket **v5** client (no new dependency —
  uses the `ws` already present). Actions: `obs-mic-toggle`, `obs-cam-toggle`,
  `obs-stream-toggle`, `obs-record-toggle`, `obs-replay-save`, `obs-scene-next`.
- `systemControls.executeAction()` routes any `obs-*` action to it; failures are logged
  and never crash the shell.
- Settings → **OBS Studio** stores host / port / password / mic source / camera source in
  `%USERPROFILE%\.windeck\obs.json`.
- Setup in OBS: *Tools → WebSocket Server Settings → Enable WebSocket server* (default port
  4455). Nothing is sent anywhere except `127.0.0.1` by default.

---

## 5. Repository cleanup

All one-off scripts, old presentations, stray images and server scratch files moved to:

```
unused/          add_particles.py, bump.py, fix_*.py, update_*.py, patch.js,
                 create_release.js, upload_*.js, presentations, logos, temp.txt …
unused/server/   test.js, tailwind.js, convert_icon.js, wa_test.png, winrar_*.png
```

Kept in place: anything the build or runtime actually uses (`icon_extractor.exe`,
`input.css`, `public/output.css`, `dist-final/`, reports and docs).

---

## 6. Build / release

- `server/package.json` → `2.6.0`, installer `dist-final/WinDeck-Server-Setup-2.6.0.exe`,
  `latest.yml` matches the file name exactly (auto-update URL will not 404).
- `android/pubspec.yaml` → `2.6.0+3`.
- Both apps bumped together so the release tag produces matching artifacts.

### Verification performed
- `node --check` on every touched server file, and on the extracted inline script of
  `desktop_ui.html` — no syntax errors.
- `flutter analyze` — **0 errors** (36 infos/warnings, same set as 2.5.0).
- Desktop UI rendered in a browser at 1000×700 and 1100×760, dark and light, dashboard +
  editor + settings: dock, single QR, two-column dashboard and the resized device all lay
  out correctly.
- Not verified: the real Electron shell, an actual phone (dock/fullscreen behaviour and
  how strong the new haptics feel on real hardware), and a live OBS connection (no OBS
  running on this machine).

---

## Still open (not in this build)

- OBS "Next Scene" and camera toggles assume the source names from settings; they need one
  real OBS session to confirm.

---

## How to test

1. **Desktop:** run `dist-final/WinDeck-Server-Setup-2.6.0.exe`, open Dashboard →
   *Send to Phone* → pick any file → phone should receive it (this was the bug).
2. Check the dock at the bottom, the single white QR, Editor → OBS tab, Editor → drag tiles
   into the phone frame, Settings → Appearance → Light.
3. **Android:** install `android/build/app/outputs/flutter-apk/app-release.apk`
   (uninstall any 2.5.0 build first — different signing key), pair, then check the glass dock
   at the bottom and press **Full** — the dock should disappear.
4. **Haptics:** tap tiles, dock items, app-bar icons, dialog buttons and list rows — each
   should give a strong pulse. Toggle *Settings → Haptics* off and confirm the app goes silent.
