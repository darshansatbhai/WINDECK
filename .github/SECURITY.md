# Security Policy

## Supported Versions

We provide security fixes for the current `2.6.x` line. Older versions are not
patched; update to the latest [release](https://github.com/darshansatbhai/WINDECK/releases/latest).

| Version | Supported          |
| ------- | ------------------ |
| 2.6.x   | :white_check_mark: |
| < 2.6.0 | :x:                |

## Reporting a Vulnerability

Please **DO NOT** report security vulnerabilities via public GitHub issues.

Instead, please send an email or contact the repository owner privately.
We will try to acknowledge your report within 48 hours and work with you to
patch the vulnerability.

We take security seriously, especially since WinDeck is a remote control tool
for PC automation. Thank you for helping us keep our community safe!

## Security model — what WinDeck does and does not protect

WinDeck is a local-first tool. The phone and the PC talk directly over your
LAN; there is no cloud relay and no account.

**What is in place**

- **Pairing code gate.** The PC shows a 6-digit code. No command is accepted
  until a client presents it, and the code is generated with a CSPRNG
  (`crypto.randomInt`).
- **Brute-force lockout.** Five consecutive wrong codes lock the PC and suspend
  authentication for five minutes. The counter is server-wide, so reconnecting
  does not reset it, and it clears when a new code is generated or a client
  authenticates successfully.
- **Constant-time comparison** for the pairing code and the upload auth header.
- **Per-message encryption.** Socket.IO payloads are encrypted with AES-256-CBC.
  The key is `SHA-256(pairing code + static salt)` and a fresh random IV is
  sent with every message. This hides commands, clipboard text and file names
  from a casual packet capture on the LAN.
- **Bounded file endpoints.** `/download-file` is single-use, expires after
  10 minutes, and can only serve the file the desktop user picked.

**What it does not do (be honest with yourself about this)**

- **It is not authenticated encryption.** There is no MAC, so CBC is malleable:
  someone who can inject packets on the LAN can corrupt or splice ciphertext.
  They cannot read it, but tampering is detected only by the JSON parse failing.
- **The pairing code is the whole secret.** It travels in plain HTTP headers for
  uploads and is derived into the traffic key. Anyone who captures it can both
  read and forge traffic for the life of that code.
- **The pairing code is not time-limited.** It stays valid until the PC user
  regenerates it or restarts the room. Treat "Create a Room" as opening a door:
  regenerate the code when you are done pairing.
- **Pair on a network you trust.** Use a home or office LAN you control, not
  public Wi-Fi or a shared hotspot.
- **Unauthenticated LAN endpoints remain reachable.** Discovery (`/`, mDNS,
  UDP broadcast) and `/camera-view` are reachable by any host on the LAN; they
  do not control the PC, but they do reveal that WinDeck is running.

**Planned hardening** (tracked here so claims stay ahead of nothing)

- Move payload encryption to AES-256-GCM (authenticated) and bump both the
  Android and the desktop sides together, since it changes the wire format.
- Give the pairing code an expiry with a visible countdown in the desktop UI.
- Rate-limit `/upload` separately from Socket.IO authentication.
