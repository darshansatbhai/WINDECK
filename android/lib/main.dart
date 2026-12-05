import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'providers/connection_provider.dart';
import 'providers/pages_provider.dart';
import 'screens/discovery_screen.dart';
import 'screens/home_screen.dart';
import 'screens/intro_screen.dart';
import 'screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'globals.dart';
import 'services/update_service.dart';
import 'services/dynamic_island_service.dart';
import 'theme/windeck_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ConnectionProvider(navigatorKey)),
        ChangeNotifierProvider(create: (_) => PagesProvider()),
      ],
      child: const WinDeckApp(),
    ),
  );
}

class WinDeckApp extends StatefulWidget {
  const WinDeckApp({super.key});

  @override
  State<WinDeckApp> createState() => _WinDeckAppState();
}

class _WinDeckAppState extends State<WinDeckApp> {
  bool _permissionsGranted = false;

  bool _showIntro = true;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final prefs = await SharedPreferences.getInstance();
    final introDone = prefs.getBool('windeck_intro_done') ?? false;

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      Globals.appVersion = packageInfo.version;
    } catch (e) {
      // fallback
    }

    setState(() {
      _permissionsGranted = true;
      _showIntro = !introDone;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _requestNotificationPermission();
      _checkForUpdate();
    });
  }

  Future<void> _checkForUpdate() async {
    final service = UpdateService();
    final update = await service.checkForUpdate();
    if (update != null && mounted) {
      final ctx = navigatorKey.currentContext;
      if (ctx != null) {
        _showUpdateDialog(ctx, update);
      }
    }
  }

  void _showUpdateDialog(BuildContext context, Map<String, dynamic> update) {
    bool isDownloading = false;
    double progress = 0.0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0B0B0C),
          title: Text('Update Available: v${update['version']}', style: const TextStyle(color: Colors.white)),
          content: isDownloading
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Downloading update...', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(value: progress, backgroundColor: Colors.white12, color: const Color(0xFF0A84FF)),
                  ],
                )
              : Text('A new version is available. Would you like to update now?\n\nChangelog:\n${update['changelog']}', style: const TextStyle(color: Colors.white70)),
          actions: [
            if (!isDownloading) TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Later', style: TextStyle(color: Colors.white54))),
            if (!isDownloading) ElevatedButton(
              onPressed: () async {
                setDialogState(() => isDownloading = true);
                try {
                  await UpdateService().downloadAndInstallUpdate(update['downloadUrl'], (p) {
                    setDialogState(() => progress = p);
                  });
                } catch (e) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Update failed.')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A84FF)),
              child: const Text('Update', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestNotificationPermission() async {
    final status = await Permission.notification.status;
    if (status.isGranted || status.isPermanentlyDenied) return;

    final ctx = navigatorKey.currentContext;
    if (ctx == null || !mounted) return;

    await showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) => Dialog(
        backgroundColor: const Color(0xFF0B0B0C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF0A84FF).withValues(alpha: 0.2), const Color(0xFF0A84FF).withValues(alpha: 0.05)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF0A84FF).withValues(alpha: 0.3)),
                ),
                child: const Icon(Icons.notifications_active_rounded, color: Color(0xFF0A84FF), size: 34),
              ),
              const SizedBox(height: 20),
              const Text('Stay Connected', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 10),
              Text(
                'WinDeck uses notifications to alert you when your phone pairs, disconnects, or receives a file.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 13.5, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(dialogCtx);
                    await Permission.notification.request();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0A84FF),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text('Enable Notifications', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text('Maybe Later', style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'WinDeck',
      theme: Wd.theme,
      // The dynamic-island watcher sits above the navigator so it can observe the
      // app lifecycle without touching any screen.
      initialRoute: '/',
      builder: (context, child) =>
          _IslandWatcher(child: child ?? const SizedBox.shrink()),
      routes: {
        '/': (context) => !_permissionsGranted
            ? const Scaffold(
                backgroundColor: Wd.black,
                body: Center(
                  child: CircularProgressIndicator(color: Wd.accent),
                ),
              )
            : (_showIntro ? IntroScreen() : const DiscoveryScreen()),
        '/intro': (context) => IntroScreen(),
        '/discovery': (context) => const DiscoveryScreen(),
        '/home': (context) => const HomeScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}

/// Keeps the floating "dynamic island" pill in sync with the app lifecycle:
/// while WinDeck is paired and the user leaves the app, the pill keeps the live
/// connection visible over the home screen; coming back hides it again.
class _IslandWatcher extends StatefulWidget {
  const _IslandWatcher({required this.child});

  final Widget child;

  @override
  State<_IslandWatcher> createState() => _IslandWatcherState();
}

class _IslandWatcherState extends State<_IslandWatcher>
    with WidgetsBindingObserver {
  bool _islandVisible = false;
  bool _askedThisSession = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Prime the overlay host while we are still in the foreground.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DynamicIsland.prepare();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DynamicIsland.hide();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _enterBackground();
    } else if (state == AppLifecycleState.resumed) {
      _enterForeground();
    }
  }

  Future<void> _enterBackground() async {
    if (!mounted) return;
    final conn = context.read<ConnectionProvider>();
    if (!conn.isConnected) return;

    if (!await DynamicIsland.isSupported()) {
      await _askForOverlayAccess();
      return;
    }

    final subtitle =
        conn.serverIp.isEmpty || conn.serverIp == 'localhost'
            ? 'Connected'
            : 'Connected \u00b7 ${conn.serverIp}';

    _islandVisible = true;
    await DynamicIsland.show(title: 'WinDeck', subtitle: subtitle);
  }

  Future<void> _enterForeground() async {
    if (!_islandVisible) return;
    _islandVisible = false;
    await DynamicIsland.hide();
  }

  /// Asks once per install for the "display over other apps" permission, which
  /// is what lets the pill float above the home screen.
  Future<void> _askForOverlayAccess() async {
    if (_askedThisSession) return;
    _askedThisSession = true;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('windeck_island_prompted') ?? false) return;
    await prefs.setBool('windeck_island_prompted', true);

    await Permission.systemAlertWindow.request();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
