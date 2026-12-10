# WinDeck 2.6.3

Android `2.6.3+9` · Desktop `2.6.3` — both sides ship together. Builds from
2.6.x still connect to each other, because pairing is decided on
major.minor, not on the exact string.

## What changed for the user

### Media screen redesigned

The phone Media screen now follows the album-art layout: a large cover fills the
background, the track title and artist sit over it, and the controls are white.

- The background image changes with the playing track. It is dimmed at the top
  and bottom so the text stays easy to read, in dark and light mode.
- A single thin volume line with a speaker at each end replaces the old bar.
  Drag it or tap a point on it; the phone keeps the last level you set.
- The star button saves the current track to your phone. It stays filled when
  the track is a favourite.
- Play/pause, previous and next buttons give a haptic pulse on every tap.
- The "Playing from" line shows the PC app that owns the session.

### PC side

The desktop window now shows the live track name, artist and album art from
Windows media sessions, and the play/pause button matches the real state.

## Notes

- Windows does not report the current system volume or audio quality to the
  app. The volume line starts at 62% (the last level you set), and the quality
  label says "PC audio".
- When no track plays, the screen shows a "Nothing playing" state.
- No socket messages, payloads or pairing rules changed, so 2.6.x phone and PC
  builds stay compatible.
