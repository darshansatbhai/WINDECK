import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/connection_provider.dart';
import '../services/haptics.dart';
import '../theme/windeck_theme.dart';
import '../theme/theme_controller.dart';

/// Now-playing screen. Layout follows ui/media-screen.html:
/// drag handle, "Playing from [app name]", album art as the background, track block
/// with a round star button, queue line, progress line with times, three white
/// controls and a single-line volume slider.
class MediaHubScreen extends StatefulWidget {
  const MediaHubScreen({super.key});

  @override
  State<MediaHubScreen> createState() => _MediaHubScreenState();
}

class _MediaHubScreenState extends State<MediaHubScreen> {
  /// Set right after a tap so the icon flips without waiting for the PC.
  bool? _optimisticPlaying;
  Timer? _optimisticTimer;

  /// Local position of the volume thumb (0..1). Windows does not report its
  /// volume level, so this is the last level set from this screen.
  double _volume = 0.62;
  bool _volumeDragging = false;
  double _accumulation = 0;

  /// Favourite marks are local to the phone, keyed by track name.
  final Set<String> _favourites = {};
  static const String _favPref = 'media_favourites';

  @override
  void initState() {
    super.initState();
    _loadFavourites();
  }

  Future<void> _loadFavourites() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_favPref) ?? const [];
    if (!mounted) return;
    setState(() => _favourites.addAll(saved));
  }

  Future<void> _toggleFavourite(String track) async {
    Haptics.light();
    setState(() {
      if (!_favourites.remove(track)) _favourites.add(track);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favPref, _favourites.toList());
  }

  @override
  void dispose() {
    _optimisticTimer?.cancel();
    super.dispose();
  }

  void _togglePlayPause(ConnectionProvider conn, bool playing) {
    Haptics.tap();
    setState(() => _optimisticPlaying = !playing);
    conn.executeAction('system', 'media-play-pause');
    _optimisticTimer?.cancel();
    _optimisticTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _optimisticPlaying = null);
    });
  }

  void _stepVolume(ConnectionProvider conn, int direction) {
    Haptics.light();
    conn.executeAction('system', direction > 0 ? 'volume-up' : 'volume-down');
    setState(() => _volume = (_volume + direction * 0.02).clamp(0.0, 1.0));
  }

  void _onVolumeDrag(ConnectionProvider conn, DragUpdateDetails details, double width) {
    _accumulation += details.delta.dx / width;
    while (_accumulation.abs() >= 0.02) {
      final direction = _accumulation > 0 ? 1 : -1;
      _accumulation -= direction * 0.02;
      _stepVolume(conn, direction);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Repaint this route when the theme flips.
    context.watch<ThemeController>();
    final conn = context.watch<ConnectionProvider>();
    final media = conn.mediaData;

    final title = (media['title'] as String?)?.trim();
    final hasTrack = title != null && title.isNotEmpty && title != 'Unknown Title';
    final connectionPlaying = media['isPlaying'] == true || media['playbackStatus'] == 4;
    final playing = hasTrack && (_optimisticPlaying ?? connectionPlaying);
    final artist = (media['artist'] as String?)?.trim();
    final album = (media['albumTitle'] as String?)?.trim();
    final appName = _cleanApp(media['sourceApp']?.toString());
    final thumbnail = media['thumbnail'] as String?;

    final durationMs = (media['durationMs'] as num?)?.toInt() ?? 0;
    final positionMs = (media['positionMs'] as num?)?.toInt() ?? 0;
    final hasTimeline = durationMs > 0;

    final queueLine = (album != null && album.isNotEmpty)
        ? album
        : (appName.isNotEmpty ? 'Playing from $appName' : '');
    final isFavourite = hasTrack && _favourites.contains(title);

    return Scaffold(
      backgroundColor: Wd.mediaCanvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _artwork(thumbnail, hasTrack),
          // Scrim: keeps the white text readable on any artwork.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Wd.mediaScrimTop,
                  Wd.mediaScrimHigh,
                  Wd.mediaScrimMid,
                  Wd.mediaScrimLow,
                  Wd.mediaCanvas,
                ],
                stops: const [0.0, 0.24, 0.52, 0.72, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle + "Playing from <app>"
                  Stack(
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Wd.onAccent.withValues(alpha: 0.30),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 4,
                        top: 6,
                        child: IconButton(
                          icon: Icon(Icons.keyboard_arrow_down_rounded,
                              color: Wd.onAccent.withValues(alpha: 0.80), size: 26),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Row(
                          children: [
                            const SizedBox(width: 48),
                            Expanded(
                              child: Text(
                                hasTrack && appName.isNotEmpty
                                    ? 'Playing from $appName'
                                    : 'Playing from your PC',
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Wd.onAccent.withValues(alpha: 0.72),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 48),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const Spacer(flex: 3),

                  // Track block: title, artist, star
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hasTrack ? title : 'Nothing playing',
                                style: TextStyle(
                                  color: Wd.onAccent,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  height: 1.1,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hasTrack
                                    ? ((artist != null && artist.isNotEmpty && artist != 'Unknown Artist')
                                        ? artist
                                        : 'Playing on your PC')
                                    : (conn.isConnected
                                        ? 'Start playback on your PC'
                                        : 'Connect to your PC to control media'),
                                style: TextStyle(
                                  color: Wd.onAccent.withValues(alpha: 0.62),
                                  fontSize: 19,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (hasTrack) ...[
                          const SizedBox(width: 12),
                          _CircleButton(
                            onTap: () => _toggleFavourite(title),
                            active: isFavourite,
                            child: Icon(
                              isFavourite ? Icons.star_rounded : Icons.star_border_rounded,
                              size: 21,
                              color: Wd.onAccent.withValues(alpha: isFavourite ? 1.0 : 0.85),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Queue / album line
                  if (hasTrack && queueLine.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              queueLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Wd.onAccent.withValues(alpha: 0.95),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              size: 18, color: Wd.onAccent.withValues(alpha: 0.75)),
                        ],
                      ),
                    ),

                  // Progress
                  if (hasTimeline)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: durationMs > 0
                                  ? (positionMs / durationMs).clamp(0.0, 1.0)
                                  : 0.0,
                              minHeight: 4,
                              backgroundColor: Wd.onAccent.withValues(alpha: 0.26),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Wd.onAccent.withValues(alpha: 0.92)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(_time(positionMs),
                                  style: TextStyle(
                                    color: Wd.onAccent.withValues(alpha: 0.62),
                                    fontSize: 12,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  )),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.graphic_eq_rounded,
                                        size: 13,
                                        color: Wd.onAccent.withValues(alpha: 0.40)),
                                    const SizedBox(width: 5),
                                    Text('PC audio',
                                        style: TextStyle(
                                          color: Wd.onAccent.withValues(alpha: 0.40),
                                          fontSize: 12,
                                        )),
                                  ],
                                ),
                              ),
                              Text('-${_time(durationMs - positionMs)}',
                                  style: TextStyle(
                                    color: Wd.onAccent.withValues(alpha: 0.62),
                                    fontSize: 12,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  )),
                            ],
                          ),
                        ],
                      ),
                    ),

                  // Controls
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _PlaybackButton(
                          icon: Icons.skip_previous_rounded,
                          size: 38,
                          onTap: () {
                            Haptics.tap();
                            conn.executeAction('system', 'media-prev');
                          },
                        ),
                        const SizedBox(width: 54),
                        _PlaybackButton(
                          key: ValueKey('play-$playing'),
                          icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          size: 52,
                          onTap: () => _togglePlayPause(conn, playing),
                        ),
                        const SizedBox(width: 54),
                        _PlaybackButton(
                          icon: Icons.skip_next_rounded,
                          size: 38,
                          onTap: () {
                            Haptics.tap();
                            conn.executeAction('system', 'media-next');
                          },
                        ),
                      ],
                    ),
                  ),

                  // Volume line
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => _stepVolume(conn, -1),
                          behavior: HitTestBehavior.opaque,
                          child: Icon(Icons.volume_mute_rounded,
                              size: 16, color: Wd.onAccent.withValues(alpha: 0.40)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onHorizontalDragStart: (_) {
                                  setState(() => _volumeDragging = true);
                                  _accumulation = 0;
                                },
                                onHorizontalDragUpdate: (d) => _onVolumeDrag(conn, d, width),
                                onHorizontalDragEnd: (_) =>
                                    setState(() => _volumeDragging = false),
                                onHorizontalDragCancel: () =>
                                    setState(() => _volumeDragging = false),
                                child: SizedBox(
                                  height: 26,
                                  child: Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [
                                      Container(
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: Wd.onAccent.withValues(alpha: 0.22),
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                      FractionallySizedBox(
                                        widthFactor: _volume,
                                        child: Container(
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: Wd.onAccent.withValues(alpha: 0.95),
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                        ),
                                      ),
                                      Align(
                                        alignment: Alignment(_volume * 2 - 1, 0),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 120),
                                          width: _volumeDragging ? 13 : 11,
                                          height: _volumeDragging ? 13 : 11,
                                          decoration: BoxDecoration(
                                            color: Wd.onAccent,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Wd.onAccent.withValues(alpha: 0.35),
                                                blurRadius: 6,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () => _stepVolume(conn, 1),
                          behavior: HitTestBehavior.opaque,
                          child: Icon(Icons.volume_up_rounded,
                              size: 18, color: Wd.onAccent.withValues(alpha: 0.40)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      conn.isConnected && conn.serverIp.isNotEmpty ? conn.serverIp : 'WinDeck',
                      style: TextStyle(
                        color: Wd.onAccent.withValues(alpha: 0.42),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _artwork(String? thumbnail, bool hasTrack) {
    if (hasTrack && thumbnail != null && thumbnail.isNotEmpty) {
      try {
        final comma = thumbnail.indexOf(',');
        final bytes = base64Decode(comma >= 0 ? thumbnail.substring(comma + 1) : thumbnail);
        return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
      } catch (_) {
        // Fall through to the placeholder.
      }
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Wd.accent.withValues(alpha: 0.55), Wd.mediaCanvas],
        ),
      ),
      child: Center(
        child: Icon(
          hasTrack ? Icons.music_note_rounded : Icons.music_off_rounded,
          size: 96,
          color: Wd.onAccent.withValues(alpha: 0.25),
        ),
      ),
    );
  }

  String _time(int ms) {
    final total = ms < 0 ? 0 : (ms / 1000).round();
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }

  String _cleanApp(String? source) {
    if (source == null || source.isEmpty) return '';
    final tail = source.split('!').last;
    return tail.replaceAll(RegExp(r'\.exe$', caseSensitive: false), '');
  }
}

class _CircleButton extends StatefulWidget {
  final Widget child;
  final bool active;
  final VoidCallback onTap;

  const _CircleButton({required this.child, required this.active, required this.onTap});

  @override
  State<_CircleButton> createState() => _CircleButtonState();
}

class _CircleButtonState extends State<_CircleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Wd.onAccent.withValues(alpha: _pressed ? 0.22 : 0.14),
            shape: BoxShape.circle,
            border: Border.all(color: Wd.onAccent.withValues(alpha: 0.14)),
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}

class _PlaybackButton extends StatefulWidget {
  final IconData icon;
  final double size;
  final VoidCallback onTap;

  const _PlaybackButton({
    super.key,
    required this.icon,
    required this.size,
    required this.onTap,
  });

  @override
  State<_PlaybackButton> createState() => _PlaybackButtonState();
}

class _PlaybackButtonState extends State<_PlaybackButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedOpacity(
          opacity: _pressed ? 0.75 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: SizedBox(
            width: widget.size + 8,
            height: widget.size + 8,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: Icon(
                widget.icon,
                key: ValueKey(widget.icon),
                size: widget.size,
                color: Wd.onAccent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
