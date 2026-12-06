# AGENTS.md — WinDeck working rules

Read this before touching anything. It is the contract for every chat, every
agent and every human contributor. If a rule here conflicts with your instinct,
the rule wins; if a rule is genuinely wrong, say so and ask before changing it.

WinDeck is a **phone-as-deck** product:

| Part | Path | Stack | Version source |
|---|---|---|---|
| Desktop server | `server/` | Electron + Express, vanilla HTML/CSS UI | `server/package.json` `version` |
| Android app | `android/` | Flutter (Dart) | `android/pubspec.yaml` `version:` |
| Website | `website/` | Next.js | `website/package.json` |
| Docs / changelog | `docs/`, `UPDATE_*.md` | Markdown | — |
| Release artifacts | `release/` | gitignored | — |

Branch is `master`. Commit style is Conventional Commits, as already used:
`build(server): …`, `ci(release): …`, `fix(android): …`.

---

## 1. Theme tokens — one palette, zero exceptions

All colour lives in `android/lib/theme/windeck_theme.dart` (`class Wd`) and is
read through **runtime getters**, because the app flips between AMOLED dark and
soft light while running. Consequence: **a `Wd.*` value is never `const`.**

- Use `Wd.bg` for page ground, `Wd.surface` / `Wd.surfaceRaised` for sheets and
  panels, `Wd.fg` / `Wd.ink2` (`fgA(0.58)`) / `Wd.ink3` (`fgA(0.34)`) for text.
- Use `Wd.fgA(alpha)` for hairline borders and dimmed icons instead of
  `Colors.white.withValues(...)` — it already boosts alpha in light mode.
- Use `Wd.onAccent` (always white) for anything drawn on an accent fill. Never
  put `Wd.fg` on `Wd.accent`.
- Named hues are brightness-aware: `Wd.red`, `Wd.green`, `Wd.blue`, `Wd.orange`,
  `Wd.amber`, `Wd.yellow`, `Wd.pink`, `Wd.teal`, `Wd.grey`. Prefer these over a
  raw hex; light-mode variants are deliberately darker so they stay readable.
- Surfaces: `Wd.glass(...)` / `Wd.glassGradient(...)` for cards and pills,
  `Wd.frosted(...)` for dialogs and sheets, `Wd.hairline` for rims,
  `Wd.shadowA(a)` for shadows (already damped in light mode).
- **Banned:** `Color(0xFF…)` outside `windeck_theme.dart`, `Colors.white` /
  `Colors.black` as page background or body text, any `const` widget holding a
  `Wd.*` value (the analyzer will reject it anyway).

Wiring rules (do not redesign):

- `WinDeckApp.build` calls `Wd.apply(brightness)` once before building the tree
  and uses `Wd.themeFor(brightness)` for `ThemeData`.
- `ThemeController` (`android/lib/theme/theme_controller.dart`) owns
  `system | dark | light`, persisted under SharedPreferences key
  `windeck_theme_mode`, and is provided at the root `MultiProvider`.
- Every **top-level screen** does `context.watch<ThemeController>()` so an open
  route repaints on a theme switch. Do not "fix" this with a keyed `Navigator` —
  that resets the route stack.

New colour needed? Add it to `windeck_theme.dart` as a brightness-aware getter
with a comment saying where it is used. Never inline it at the call site.

## 2. Liquid-glass dock — design frozen

`android/lib/widgets/liquid_dock.dart` (`LiquidGlassDock`, `DockItem`) is a
deliberate design decision, not an accident: a floating translucent pill with a
`BackdropFilter` blur, gradient fill, hairline rim, specular top edge and one
highlighted item. It is stateless; the owning screen owns the selected index.

- Keep the glass look, the 30 px radius, the specular highlight and the
  selected-tab accent tint. Do **not** replace it with a flat bar, a Material
  `BottomNavigationBar`, or a white strip with a top divider.
- It stays **3–5 items** (currently Deck · Media · Settings · Full) and the
  selected item is the tinted, bold one. Icons come from the Material rounded
  family (`Icons.*_rounded`) — one icon family, no emoji as icons.
- It reads every colour from `Wd`, so light mode must look correct too.
- Hide the dock for clean-canvas modes (fullscreen deck) rather than dimming it.
- Dock item taps go through `Haptics.tap()` like every other control.

## 3. Haptics — every tap

`android/lib/services/haptics.dart` is the single entry point:

- `Haptics.tap()` — strong pulse for buttons, tiles, dock items, app launch.
- `Haptics.light()` — softer pulse for toggles, selections, secondary actions.

It fires `HapticFeedback.heavyImpact()` **and** a direct `Vibration` pulse (with
amplitude control when the device supports it), deduped for rapid taps, and it
swallows its own errors so vibration can never break an interaction.

No new haptic call sites outside this file — no raw `HapticFeedback.*`, no raw
`Vibration.*` in widgets. Every new interactive surface gets a haptic; a screen
that taps silently is not finished.

## 4. Light mode is part of "done"

Dark mode is the default look; light mode is a hard requirement. A screen is not
finished until:

- [ ] it renders in **Dark**, **Light** and **System** with nothing invisible
      (text on ground, icons on accent fills, borders, disabled states);
- [ ] `flutter analyze` reports **0 errors**;
- [ ] every colour comes from `Wd` (grep for `Color(0x` and `Colors.white`
      outside the theme file — expected: no hits);
- [ ] text on an accent fill uses `Wd.onAccent`, not the foreground token;
- [ ] the theme switch from Settings → Appearance repaints an already-open route.

Feedback follows the same "show, don't announce" rule as the theme: confirm a
save by updating the UI in place with a haptic, not by an alert that only says
"Success". Keep dialogs for errors and decisions. No "Coming soon" controls.

## 5. Build and verify

Android (`flutter` is at `/c/Users/Admin/flutter/bin`, Android SDK under
`C:\Users\Admin\AppData\Local\Android\Sdk`, build-tools 37.0.0):

```bash
export PATH="/c/Users/Admin/flutter/bin:$PATH"
cd android
flutter analyze                 # must be 0 errors (warnings are pre-existing, do not grow them)
flutter build apk --release     # ~205 s
```

Desktop server:

```bash
cd server
npm run build                   # tailwind css + electron-builder → dist-final/
```

**Known trap:** a running `WinDeck Server.exe` locks `server/dist-final/win-unpacked`
and `npm run build` fails with EBUSY. Build to an alternate output directory
instead and copy the installer afterwards:

```bash
cd server
npx electron-builder --win -p never -c.directories.output=dist-261
```

Never kill the user's running server to make a build pass.

Full release (both artifacts in one folder):

```bash
mkdir -p release
cp android/build/app/outputs/flutter-apk/app-release.apk "release/WinDeck-Android-<ver>.apk"
cp server/dist-261/WinDeck-Server-Setup-<ver>.exe      "release/WinDeck-Server-Setup-<ver>.exe"
cd release && sha256sum * > SHA256SUMS.txt
```

Verify the APK really is the release build before handing it over:

```bash
BT="/c/Users/Admin/AppData/Local/Android/Sdk/build-tools/37.0.0"
"$BT/aapt2.exe" dump badging app-release.apk | head -3      # versionName / versionCode
"$BT/apksigner.bat" verify --print-certs app-release.apk    # must show the WinDeck upload key
```

Neither tool is on `PATH`; always call them through `$BT`.

`release/`, `*.apk`, `*.exe` and `dist-final/` are gitignored — artifacts are
handed over as files, never committed.

## 6. Version bumps

One user-visible feature or fix ships a version bump; pure refactors do not.

- **Android:** `android/pubspec.yaml` → `version: <major>.<minor>.<patch>+<build>`.
  Both halves move together: a feature bumps patch *and* build number
  (e.g. `2.6.1+4`). Never reuse a `versionCode` — Play rejects it and sideload
  updates get confused.
- **Desktop:** `server/package.json` `version`, which drives the NSIS artifact
  name `WinDeck-Server-Setup-${version}.exe` and `latest.yml`. If the desktop
  version string is also printed in the UI, update it there too
  (`server/desktop_ui.html`).
- Both files change in the same commit as the feature, before the build.
- Keep the two parts of the product **protocol-compatible**: a phone build and a
  server build from adjacent versions must still connect. If you touch the
  socket message layer, bump both sides and say so explicitly.
- Record the change in the changelog (`UPDATE_*.md`, `docs/CHANGELOG.md`) with a
  short "what changed for the user" line — not a file list.

## 7. Signing and secrets

- Release signing uses `android/key.properties` + `upload-keystore.jks`, both
  **local/CI secrets** and both untracked. Never print, copy, commit or paste
  their values into a chat. When they are missing the build falls back to the
  debug key — that APK is for testing only and must not be released.
- The permanent release certificate fingerprint (SHA-256) is
  `fbe77af4fa4a56f8971daa82ff94beb19f585c581f8f61ebe40e6f90be4f60f8`.
  Every shipped APK must match it so installs upgrade in place.
- API keys, tokens and `.env` files never enter the repo or client code; `.env`
  stays in `.gitignore`. CI already refuses to publish a release that is not
  keystore-signed — do not weaken that workflow to get a build out.
- Do not commit `release/`, build output, `node_modules/`, `dist-*/` or
  `server/dist-final/`.

## 8. Product boundaries

WinDeck is **local-first**: phone and PC talk directly over Wi-Fi, no cloud, no
telemetry, no accounts, no ads. Do not add sign-in, analytics, crash reporting,
a database or a subscription layer. Do not add a feature the request did not
ask for — no extra screens, settings, sounds or animations "while we're here".

Before building, if the request is big or vague, ask up to a few questions and
propose the smallest plan that satisfies it, then build **one piece at a time**,
stating exactly what to click to check each piece.

---

## 9. The four playbooks, as project law

These four documents (`10k-app-playbook`, `vibe-coded-app-checklist`,
`ai-coding-roadmap`, `claude-code-setup-playbook`) are the working method here.
Their platform-specific mechanics are iOS/Claude-Code recipes; the rules below
are the ones that apply to this repo, and they are mandatory.

**From the app playbook — problem first, verify last.**
Start from a real complaint, not an idea. Write down what the change does, who
it is for and **what NOT to build** before writing code. Mock the screens before
building them when a change is visual. Finish by walking every flow and
reporting what passed and what is missing — "it compiles" is not verification.

**From the vibe-coded checklist — look native, not AI-generated.**
1. No fake chrome: our dock, headers and sheets keep the liquid-glass language;
   never a flat white bar with a hard divider.
2. One icon family, filled/bold for the selected state, weight matched to the
   label; no emoji as UI icons, no decorative sparkle.
3. Group related rows in one rounded section with hairline separators — not one
   bordered card per row, not a shadow per row.
4. Real back navigation that does not scroll away; no hand-drawn back button
   hiding the system gesture.
5. Sheets are sheets (`showModalBottomSheet` with a drag handle, detents), not
   centered popups with a dark scrim.
6. Show results in place with a haptic instead of a "Success!" alert; inline
   errors; no dead "Coming soon" buttons.
7. Dark **and** light come from semantic tokens (section 1). Check both, every
   screen, every time.
8. No fixed pixel widths from `MediaQuery.size`; use flex and constraints.
   Rows get a visible pressed state (`InkWell`/highlight), not a bare
   `GestureDetector` with no feedback.
9. Glass belongs to floating controls (the dock, sheets). Don't blur everything
   in the content layer.

**From the AI coding roadmap — build first, learn on demand.**
Ship the smallest working version, then learn exactly what the next feature
needs. Keep keys in `.env`. One real user trying it beats ten planned features.

**From the setup playbook — the working agreement.**
Explain every change in one plain sentence. Build one small piece, then stop and
tell the user exactly what to click to check it. Ask before installing anything
and say in one line what it is. Never delete a file without asking. When
something breaks, say in plain words what went wrong before fixing it. "Save my
progress" means commit with a short note and push. This file is that agreement.

---

## 10. Quick pre-flight checklist

- [ ] Change matches the request, nothing extra added.
- [ ] Colours only through `Wd`; light mode checked.
- [ ] Dock untouched unless the task was about the dock.
- [ ] Haptics on every new interactive element, via `Haptics`.
- [ ] `flutter analyze` 0 errors; release build succeeds for any shipped change.
- [ ] Version bumped in the right file(s) when the user sees a difference.
- [ ] Changelog line added; no secrets, no build output, no `release/` staged.
- [ ] Told the user what was verified and what could not be (no device, no
      emulator, not clicked through) — an honest gap, never a fake pass.

## 11. Known debt (fix when nearby, mention when touched)

- Several list rows use `GestureDetector` with no pressed state — should become
  `InkWell`/highlight where they are real list rows.
- The Android light/dark theme and the redesign have not been visually verified
  on a physical device yet.
