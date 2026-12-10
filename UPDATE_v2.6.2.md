# WinDeck 2.6.2

Android `2.6.2+8` · Desktop `2.6.2` — both sides ship together. Builds from
2.6.x still connect to each other, because pairing is decided on
major.minor, not on the exact string.

## What changed for the user

### Notifications actually arrive now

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

### New "Files" tab in the bottom dock

Opens a dedicated File Transfer screen.

- **Send to PC**: pick files from your phone; they land in the PC's Downloads
  folder. Shows progress and transfer speed.
- **Receive from PC**: files sent from the PC arrive here with a tappable list
  ("Open" on each). Auto-accept is on by default for your trusted PC; turn it off
  in the screen to get an Accept/Decline prompt.
- **Settings on the screen**: auto-accept toggle and "file received" alert toggle
  (also in Settings → Notifications).

### Media Hub controls feel responsive

Play/pause/skip and volume buttons show a pressed state and use the app's haptic
engine (no more silent taps). Volume icons are larger tap targets.

### About & Credits rebuilt

A grouped link list instead of small chips:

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

- Transfer is local Wi-Fi only (no cloud, no account), per WinDeck's local-first
  design.
- No socket messages, payloads or pairing rules changed, so 2.6.x phone and PC
  builds stay compatible.
