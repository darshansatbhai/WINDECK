# WinDeck 2.6.1

Android `2.6.1+7` · Desktop `2.6.1` — still protocol-compatible with 2.6.x on
both sides, so a 2.6.0 phone and a 2.6.1 PC connect normally.

## Notifications actually arrive now

Until now the notification switches only stored a preference; no alert was ever
sent. Both apps now send real, local alerts, each gated by its own switch:

| Alert | Android (phone) | Desktop (Windows toast) |
|---|---|---|
| Device connected | "Connected to your PC" when pairing succeeds | "Phone connected" with the device name |
| Device disconnected | after the link stays down for 8 s | when the paired phone drops |
| File received | "File received" with the saved file name; tapping opens the file | when DropZone uploads a file from the phone |

- Android uses two channels — *Connection alerts* (default importance) and
  *File transfers* (high) — so sound and importance can be tuned per channel in
  the system settings. A row in Settings → Notifications opens those settings.
- Silent re-auth reconnects no longer count as a new pairing, and a short blip
  does not fire a disconnect alert.
- The notification screen now says exactly which alerts this phone sends, and
  that the Windows app has its own switches.

## About & Credits

Rebuilt as a grouped link list instead of small chips:

- **Developer:** name, website/portfolio, email, GitHub, LinkedIn, Instagram.
- **WinDeck:** source code, releases & changelog, report an issue, MIT license,
  and the PhoneDeck inspiration credit.
- Every row is tappable and opens outside the app. The old code checked
  `canLaunchUrl` first, which reports false for `https` on Android 11+ without a
  `<queries>` entry, so rows could look dead; the manifest now declares the
  http/https/mailto intents and the tap retries before showing an error.
- The empty "download the PC app" link on the discovery screen now opens the
  website too.

## Notes

- Rebuild both sides before publishing: Android needs the new APK for the
  notification channels, the desktop installer for the new toast wiring.
- No socket messages, payloads or pairing rules changed.
