import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/connection_provider.dart';
import '../providers/pages_provider.dart';
import '../widgets/tile_grid.dart';
import '../widgets/tile_widget.dart'; // For IconMapper
import '../widgets/liquid_dock.dart';
import 'media_hub_screen.dart';
import 'file_transfer_screen.dart';
import '../theme/windeck_theme.dart';
import '../theme/theme_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late PageController _pageController;
  bool _isFullscreen = false;
  bool _isLandscape = false;
  Timer? _fadeTimer;
  bool _isFabVisible = true;

  void _resetFadeTimer() {
    if (!_isFullscreen) return;
    setState(() {
      _isFabVisible = true;
    });
    _fadeTimer?.cancel();
    _fadeTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isFabVisible = false;
        });
      }
    });
  }

  void _toggleFullscreen() {
    setState(() {
      _isFullscreen = !_isFullscreen;
      SystemChrome.setEnabledSystemUIMode(
        _isFullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
      if (_isFullscreen) {
        _resetFadeTimer();
      } else {
        _fadeTimer?.cancel();
        _isFabVisible = true;
      }
    });
  }

  void _toggleLandscape() {
    setState(() {
      _isLandscape = !_isLandscape;
    });
    
    if (_isLandscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  @override
  void initState() {
    super.initState();
    final conn = context.read<ConnectionProvider>();
    final pages = context.read<PagesProvider>();

    _pageController = PageController(initialPage: pages.currentPageIndex);

    conn.setLayoutCallback((pagesData) {
      pages.syncFromServer(pagesData);
    });

    // Request layout immediately if already connected
    if (conn.isConnected) {
      conn.requestLayout();
    }

    conn.addListener(() {
      if (conn.autoSwitchEnabled) {
        pages.handleAutoSwitch(conn.activeWindow, conn.activeWindowTitle);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowWhatsNew();
    });
  }

  Future<void> _checkAndShowWhatsNew() async {
    final prefs = await SharedPreferences.getInstance();
    final hasShown = prefs.getBool('shown_v2_5_0_whatsnew') ?? false;
    if (!hasShown && mounted) {
      _showWhatsNewDialog();
      await prefs.setBool('shown_v2_5_0_whatsnew', true);
    }
  }

  void _showWhatsNewDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Wd.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.new_releases_rounded, color: Wd.accent),
            SizedBox(width: 8),
            Text("What's New in v2.5.0", style: TextStyle(color: Wd.fg, fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("🔵 New Look", style: TextStyle(color: Wd.accent, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              _buildFeatureRow('alert', 'AMOLED Black', 'True-black background with one blue accent. Easier on the eyes and on the battery.'),
              _buildFeatureRow('dropzone', 'Liquid Glass Tiles', 'Every tile now has a glass fill, a blue bloom and a hairline rim.'),
              const SizedBox(height: 16),
              const Text("🟢 New Features", style: TextStyle(color: Wd.success, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              _buildFeatureRow('alert', 'Dynamic Island', 'Leave WinDeck while paired and a small pill keeps the connection on screen. Tap it to come back.'),
              _buildFeatureRow('airmouse', 'Landscape Mode', 'Toggle landscape rotation from the 3-dot menu!'),
              _buildFeatureRow('timer', 'Clipboard to PC', 'Use the paste icon in the top bar to send phone clipboard to PC.'),
              const SizedBox(height: 20),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Awesome!', style: TextStyle(color: Wd.accent, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(String iconType, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(IconMapper.get(iconType, ''), size: 24, color: Wd.fgA(0.70)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: Wd.fg, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 2),
              Text(desc, style: TextStyle(color: Wd.fgA(0.54), fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Wd.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Disconnect?', style: TextStyle(color: Wd.fg)),
        content: Text('Do you want to disconnect from your PC and exit?', style: TextStyle(color: Wd.fgA(0.70))),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text('No', style: TextStyle(color: Wd.accent))),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text('Yes', style: TextStyle(color: Wd.red))),
        ],
      ),
    ) ?? false;
  }



  @override
  Widget build(BuildContext context) {
    // Repaint this route when the theme flips.
    context.watch<ThemeController>();
    final conn = context.watch<ConnectionProvider>();
    final pages = context.watch<PagesProvider>();

    // Gap 3: Auto-navigate to discovery screen when silent re-auth fails
    if (conn.connectionPhase == ConnectionPhase.pairingRequired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          conn.disconnectExplicitly();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Session expired. Please pair again.'),
              backgroundColor: Wd.red,
            ),
          );
          Navigator.pushReplacementNamed(context, '/');
        }
      });
    }

    // Listen to external page changes (e.g. from AutoSwitch) and sync PageController
    if (_pageController.hasClients && _pageController.page?.round() != pages.currentPageIndex) {
      _pageController.animateToPage(
        pages.currentPageIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Wd.bg,
        appBar: _isFullscreen ? null : AppBar(
          backgroundColor: Wd.bg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          title: Row(
            children: [
              // WinDeck Logo
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Wd.accent, Wd.accentSoft],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text('W', style: TextStyle(
                    color: Wd.onAccent, 
                    fontSize: 14, 
                    fontWeight: FontWeight.w900,
                  )),
                ),
              ),
              const SizedBox(width: 10),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(text: 'win', style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: Wd.fg,
                    )),
                    TextSpan(text: 'deck', style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: Wd.accent,
                    )),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Connection indicator dot
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: conn.isConnected ? Wd.green : Wd.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (conn.isConnected ? Wd.green : Wd.red).withValues(alpha: 0.5),
                      blurRadius: 6, spreadRadius: 1,
                    )
                  ],
                ),
              ),
            ],
          ),
          actions: [
            // Sync clipboard to PC button
            IconButton(
              icon: Icon(Icons.paste_rounded, color: Wd.accent),
              tooltip: 'Paste Phone Clipboard to PC',
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                final text = data?.text;
                if (text != null && text.isNotEmpty) {
                  conn.syncPhoneClipboardToPc(text);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Pasted to PC!'), backgroundColor: Wd.green),
                    );
                  }
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Phone clipboard is empty!'), backgroundColor: Wd.red),
                    );
                  }
                }
              },
            ),
            // Hamburger Menu (3-dot)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: Wd.fgA(0.54)),
              color: Wd.panel,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              onSelected: (value) async {
                switch (value) {
                  case 'sync':
                    conn.requestLayout();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Syncing layout...')),
                    );
                    break;
                  case 'settings':
                    Navigator.pushNamed(context, '/settings');
                    break;
                  case 'fullscreen':
                    _toggleFullscreen();
                    break;
                  case 'landscape':
                    _toggleLandscape();
                    break;
                  case 'disconnect':
                    final confirm = await _onWillPop();
                    if (confirm) {
                      conn.disconnectExplicitly();
                      if (mounted) {
                        Navigator.pushReplacementNamed(context, '/');
                      }
                    }
                    break;
                }
              },
              itemBuilder: (context) => [
                _buildMenuItem(Icons.sync_rounded, 'Sync Layout', 'sync', Wd.accent),
                _buildMenuItem(
                  _isLandscape ? Icons.screen_lock_portrait_rounded : Icons.screen_lock_landscape_rounded,
                  _isLandscape ? 'Portrait Mode' : 'Landscape Mode',
                  'landscape',
                  Wd.green,
                ),
                _buildMenuItem(Icons.fullscreen_rounded, 'Fullscreen', 'fullscreen', Wd.accent),
                _buildMenuItem(Icons.settings_rounded, 'Settings', 'settings', Wd.fgA(0.54)),
                const PopupMenuDivider(),
                _buildMenuItem(Icons.power_settings_new_rounded, 'Disconnect', 'disconnect', Wd.red),
              ],
            ),
          ],
        ),
        body: Stack(
          children: [
            Column(
              children: [
            const SizedBox(height: 4),


            // Page Tabs (pill-shaped)
            if (!_isFullscreen)
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: pages.pages.length,
                itemBuilder: (context, index) {
                  final isSelected = index == pages.currentPageIndex;
                  return GestureDetector(
                    onTap: () {
                      pages.setPageIndex(index);
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? Wd.accent.withValues(alpha: 0.15) : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? Wd.accent.withValues(alpha: 0.4) : Wd.fgA(0.06),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        pages.pages[index].name,
                        style: TextStyle(
                          color: isSelected ? Wd.accent : Wd.fgA(0.38),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 4),

            // Main swipeable view containing pages
            Expanded(
              child: Listener(
                onPointerDown: (_) => _resetFadeTimer(),
                child: pages.pages.isEmpty
                    ? Center(
                      child: Text(
                        'No decks found.',
                        style: TextStyle(color: Wd.fgA(0.25)),
                      ),
                    )
                  : PageView.builder(
                      controller: _pageController,
                      itemCount: pages.pages.length,
                      onPageChanged: (index) {
                        pages.setPageIndex(index);
                      },
                      itemBuilder: (context, index) {
                        return TileGrid(page: pages.pages[index]);
                      },
                    ),
              ),
            ),

            // Page Indicator Dots
            if (!_isFullscreen && pages.pages.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 86.0, top: 6.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    pages.pages.length,
                    (index) {
                      final isSelected = index == pages.currentPageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isSelected ? 20 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isSelected ? Wd.accent : Wd.fgA(0.15),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
        if (_isFullscreen)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 16,
            child: AnimatedOpacity(
              opacity: _isFabVisible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Wd.shadowA(0.54),
                onPressed: _isFabVisible ? _toggleFullscreen : null,
                child: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ),
        if (conn.connectionPhase == ConnectionPhase.retrying || conn.connectionPhase == ConnectionPhase.rediscovering)
          Container(
            color: Wd.bg.withValues(alpha: 0.92),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Wd.accent),
                  const SizedBox(height: 24),
                  Text(
                    conn.connectionPhase == ConnectionPhase.rediscovering
                        ? 'Searching for your PC...'
                        : 'Reconnecting...',
                    style: TextStyle(color: Wd.fg, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    conn.connectionPhase == ConnectionPhase.rediscovering
                        ? 'IP may have changed. Looking on the network...'
                        : 'Waiting for PC...',
                    style: TextStyle(color: Wd.fgA(0.54), fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () {
                      conn.disconnectExplicitly();
                      Navigator.pushReplacementNamed(context, '/');
                    },
                    child: Text('Cancel & Return', style: TextStyle(color: Wd.red)),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
        extendBody: true,
        bottomNavigationBar: _isFullscreen ? null : _buildDock(),
      ),
    );
  }

  Widget _buildDock() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: LiquidGlassDock(
          index: 0,
          items: const [
            DockItem(icon: Icons.grid_view_rounded, label: 'Deck'),
            DockItem(icon: Icons.music_note_rounded, label: 'Media'),
            DockItem(icon: Icons.folder_rounded, label: 'Files'),
            DockItem(icon: Icons.tune_rounded, label: 'Settings'),
            DockItem(icon: Icons.fullscreen_rounded, label: 'Full'),
          ],
          onSelected: (i) {
            switch (i) {
              case 1:
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MediaHubScreen()),
                );
                break;
              case 2:
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FileTransferScreen()),
                );
                break;
              case 3:
                Navigator.pushNamed(context, '/settings');
                break;
              case 4:
                _toggleFullscreen();
                break;
              default:
                _resetFadeTimer();
            }
          },
        ),
      ),
    );
  }

  PopupMenuItem<String> _buildMenuItem(IconData icon, String label, String value, Color color) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: color == Wd.red ? Wd.red : Wd.fgA(0.70), fontSize: 14)),
        ],
      ),
    );
  }
}
