import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../globals.dart';
import '../providers/connection_provider.dart';
import '../providers/pages_provider.dart';
import '../services/update_service.dart';
import '../theme/windeck_theme.dart';
import '../theme/theme_controller.dart';

// ─── Shared chrome ────────────────────────────────────────────────────────────

/// Grouped card used by every settings section: one glass surface, dividers
/// between rows, no nested boxes. Reads correctly in both themes.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i != children.length - 1) {
        rows.add(Padding(
          padding: const EdgeInsets.only(left: 64),
          child: Divider(height: 1, thickness: 1, color: Wd.fgA(0.07)),
        ));
      }
    }
    return Container(
      decoration: Wd.glass(radius: 20, bloom: 0.08),
      child: Column(children: rows),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 22, 0, 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Wd.accent,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

/// One tappable settings row.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: Wd.isLight ? 0.14 : 0.12),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: iconColor.withValues(alpha: Wd.isLight ? 0.22 : 0.10),
                ),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Wd.fg,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: Wd.fgA(0.45),
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (trailing == null && showChevron)
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Wd.fgA(0.28),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    final color = connected ? Wd.green : Wd.fgA(0.4);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            connected ? 'Connected' : 'Offline',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Main Settings Screen ─────────────────────────────────────────────────────
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';
  bool _isCheckingForUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) setState(() => _version = info.version);
  }

  Future<void> _checkForUpdate() async {
    setState(() => _isCheckingForUpdate = true);
    final service = UpdateService();
    final update = await service.checkForUpdate();
    if (mounted) setState(() => _isCheckingForUpdate = false);

    if (update != null && mounted) {
      _showUpdateDialog(update);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You are on the latest version!')),
      );
    }
  }

  void _showUpdateDialog(Map<String, dynamic> update) {
    bool isDownloading = false;
    double progress = 0.0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Wd.surface,
          title: Text(
            'Update Available: v${update['version']}',
            style: TextStyle(color: Wd.fg, fontSize: 18, fontWeight: FontWeight.w700),
          ),
          content: isDownloading
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Downloading update...',
                        style: TextStyle(color: Wd.fgA(0.7))),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Wd.fgA(0.12),
                      color: Wd.accent,
                    ),
                  ],
                )
              : Text(
                  'A new version is available. Would you like to update now?\n\nChangelog:\n${update['changelog']}',
                  style: TextStyle(color: Wd.fgA(0.7), height: 1.5),
                ),
          actions: [
            if (!isDownloading)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Later', style: TextStyle(color: Wd.fgA(0.54))),
              ),
            if (!isDownloading)
              ElevatedButton(
                onPressed: () async {
                  setDialogState(() => isDownloading = true);
                  try {
                    await UpdateService().downloadAndInstallUpdate(
                        update['downloadUrl'], (p) {
                      setDialogState(() => progress = p);
                    });
                  } catch (e) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Update failed.')),
                    );
                  }
                },
                child: const Text('Update'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conn = context.watch<ConnectionProvider>();
    final pages = context.watch<PagesProvider>();

    return Scaffold(
      backgroundColor: Wd.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            // Header
            Row(
              children: [
                _CircleIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 14),
                Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Wd.fg,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Device card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Wd.accent.withValues(alpha: Wd.isLight ? 0.12 : 0.20),
                    Wd.accentSoft.withValues(alpha: Wd.isLight ? 0.03 : 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Wd.accent.withValues(alpha: Wd.isLight ? 0.25 : 0.22),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Wd.accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Wd.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Icon(Icons.phone_android_rounded,
                        color: Wd.accent, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                conn.deviceName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Wd.fg,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _StatusPill(connected: conn.isConnected),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'WinDeck v${_version.isEmpty ? Globals.appVersion : _version}'
                          '${conn.serverIp.isEmpty ? '' : ' · ${conn.serverIp}'}',
                          style: TextStyle(
                            color: Wd.fgA(0.45),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.edit_rounded, color: Wd.fgA(0.4), size: 18),
                    onPressed: () => _editDeviceName(context, conn),
                  ),
                ],
              ),
            ),

            const _SectionLabel('Appearance'),
            const _AppearanceCard(),

            if (conn.isConnected) ...[
              const _SectionLabel('Controls'),
              _Group(children: [
                _Row(
                  icon: Icons.tune_rounded,
                  iconColor: Wd.orange,
                  title: 'Preferences',
                  subtitle: 'Haptics, sound, clipboard, auto-switch',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SettingsPreferencesScreen()),
                  ),
                ),
                _Row(
                  icon: Icons.layers_rounded,
                  iconColor: Wd.blue,
                  title: 'Manage Pages',
                  subtitle: 'Rename, delete or rearrange deck pages',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SettingsPagesScreen(pages: pages)),
                  ),
                ),
              ]),
            ],

            const _SectionLabel('Privacy & info'),
            _Group(children: [
              _Row(
                icon: Icons.shield_rounded,
                iconColor: Wd.green,
                title: 'Data & Privacy',
                subtitle: '100% local — nothing leaves your network',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SettingsDataPrivacyScreen()),
                ),
              ),
              _Row(
                icon: Icons.notifications_rounded,
                iconColor: Wd.accent,
                title: 'Notifications',
                subtitle: 'Connection and file alerts',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SettingsNotificationsScreen()),
                ),
              ),
            ]),

            const _SectionLabel('Help & legal'),
            _Group(children: [
              _Row(
                icon: Icons.help_rounded,
                iconColor: Wd.accent,
                title: 'How to Use',
                subtitle: 'Step-by-step guide to WinDeck',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsHelpScreen()),
                ),
              ),
              _Row(
                icon: Icons.gavel_rounded,
                iconColor: Wd.fgA(0.5),
                title: 'Legal & Privacy Policy',
                subtitle: 'Terms, licenses and policies',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SettingsLegalScreen()),
                ),
              ),
            ]),

            const _SectionLabel('About'),
            _Group(children: [
              _Row(
                icon: Icons.info_rounded,
                iconColor: Wd.accent,
                title: 'About & Credits',
                subtitle: 'Developer, inspiration, tech used',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SettingsAboutScreen()),
                ),
              ),
              _Row(
                icon: Icons.system_update_rounded,
                iconColor: Wd.accent,
                title: 'Check for Updates',
                subtitle: _isCheckingForUpdate
                    ? 'Checking...'
                    : 'See if a newer version is available',
                showChevron: false,
                trailing: _isCheckingForUpdate
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Wd.accent,
                        ),
                      )
                    : null,
                onTap: _isCheckingForUpdate ? null : _checkForUpdate,
              ),
            ]),

            const SizedBox(height: 26),
            Center(
              child: Text(
                'WinDeck v${_version.isEmpty ? Globals.appVersion : _version}\nMade with ❤️ for Windows',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Wd.fgA(0.25),
                  fontSize: 11,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editDeviceName(BuildContext context, ConnectionProvider conn) {
    final ctrl = TextEditingController(text: conn.deviceName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Wd.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Device Name',
          style: TextStyle(color: Wd.fg, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: TextStyle(color: Wd.fg),
          decoration: _inputDecoration('e.g. My OnePlus'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: Wd.fgA(0.54))),
          ),
          TextButton(
            onPressed: () {
              conn.setDeviceName(ctrl.text.trim());
              Navigator.pop(ctx);
            },
            child: Text(
              'Save',
              style: TextStyle(color: Wd.accent, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Wd.fgA(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Wd.fgA(0.08)),
        ),
        child: Icon(icon, size: 16, color: Wd.fgA(0.7)),
      ),
    );
  }
}

InputDecoration _inputDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Wd.fgA(0.38)),
      filled: true,
      fillColor: Wd.fgA(0.05),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );

// ─── Appearance card ─────────────────────────────────────────────────────────
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeController>();
    const options = [
      ('system', 'System', Icons.brightness_auto_rounded),
      ('light', 'Light', Icons.light_mode_rounded),
      ('dark', 'Dark', Icons.dark_mode_rounded),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: Wd.glass(radius: 20, bloom: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Theme',
            style: TextStyle(
              color: Wd.fg,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Follows your phone, or pin it to light or dark.',
            style: TextStyle(color: Wd.fgA(0.42), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (value, label, icon) in options) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => controller.setMode(value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: controller.mode == value
                            ? Wd.accent.withValues(alpha: Wd.isLight ? 0.14 : 0.18)
                            : Wd.fgA(0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: controller.mode == value
                              ? Wd.accent.withValues(alpha: 0.55)
                              : Wd.fgA(0.07),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            icon,
                            size: 20,
                            color: controller.mode == value
                                ? Wd.accent
                                : Wd.fgA(0.5),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: controller.mode == value
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: controller.mode == value
                                  ? Wd.accent
                                  : Wd.fgA(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (value != 'dark') const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Preferences Sub-Screen ───────────────────────────────────────────────────
class SettingsPreferencesScreen extends StatelessWidget {
  const SettingsPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final conn = context.watch<ConnectionProvider>();
    return _SubScreen(
      title: 'Preferences',
      children: [
        const _SectionLabel('Feedback'),
        _Group(children: [
          _SwitchRow(
            title: 'Haptic Feedback',
            subtitle: 'Vibrate on every tap',
            value: conn.hapticsEnabled,
            onChanged: conn.setHaptics,
          ),
          _SwitchRow(
            title: 'Sound Effects',
            subtitle: 'Play tap sounds',
            value: conn.soundsEnabled,
            onChanged: conn.setSounds,
          ),
        ]),
        const _SectionLabel('Sync'),
        _Group(children: [
          _SwitchRow(
            title: 'Clipboard Auto-Sync',
            subtitle: 'Sync clipboard between phone and PC',
            value: conn.clipboardSyncEnabled,
            onChanged: conn.setClipboardSync,
          ),
          _SwitchRow(
            title: 'Context Auto-Switch',
            subtitle: 'Switch pages based on the active PC app',
            value: conn.autoSwitchEnabled,
            onChanged: conn.setAutoSwitch,
          ),
        ]),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      activeThumbColor: Wd.onAccent,
      activeTrackColor: Wd.accent,
      inactiveThumbColor: Wd.fgA(0.55),
      inactiveTrackColor: Wd.fgA(0.10),
      title: Text(
        title,
        style: TextStyle(
          color: Wd.fg,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Wd.fgA(0.42), fontSize: 12),
      ),
    );
  }
}

// ─── Pages Sub-Screen ─────────────────────────────────────────────────────────
class SettingsPagesScreen extends StatefulWidget {
  final PagesProvider pages;
  const SettingsPagesScreen({super.key, required this.pages});

  @override
  State<SettingsPagesScreen> createState() => _SettingsPagesScreenState();
}

class _SettingsPagesScreenState extends State<SettingsPagesScreen> {
  @override
  Widget build(BuildContext context) {
    final pages = context.watch<PagesProvider>();
    return _SubScreen(
      title: 'Manage Pages',
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 12),
          child: Text(
            'Drag the handle to reorder. Tap the pencil to rename. Custom pages can be deleted.',
            style: TextStyle(color: Wd.fgA(0.42), fontSize: 12, height: 1.5),
          ),
        ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: pages.pages.length,
          onReorder: pages.reorderPage,
          itemBuilder: (context, index) {
            final page = pages.pages[index];
            final isCustom = page.type == 'custom';
            return Container(
              key: ValueKey(page.name + index.toString()),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: Wd.glass(radius: 16, bloom: 0.05),
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: Icon(Icons.drag_indicator_rounded,
                        color: Wd.fgA(0.3), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isCustom ? Wd.accentSoft : Wd.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          page.name,
                          style: TextStyle(
                            color: Wd.fg,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          page.type.toUpperCase(),
                          style: TextStyle(
                            color: Wd.fgA(0.3),
                            fontSize: 10,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCustom) ...[
                    IconButton(
                      icon: Icon(Icons.edit_rounded,
                          color: Wd.fgA(0.4), size: 18),
                      onPressed: () => _renamePage(context, pages, index),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: Icon(Icons.delete_rounded, color: Wd.red, size: 18),
                      onPressed: () => _deletePage(context, pages, index),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ] else
                    Icon(Icons.lock_rounded, size: 14, color: Wd.fgA(0.22)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  void _renamePage(BuildContext context, PagesProvider pages, int index) {
    final ctrl = TextEditingController(text: pages.pages[index].name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Wd.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Rename Page',
          style: TextStyle(color: Wd.fg, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: TextStyle(color: Wd.fg),
          decoration: _inputDecoration('New page name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: Wd.fgA(0.54))),
          ),
          TextButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                pages.renamePage(index, ctrl.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: Text(
              'Save',
              style: TextStyle(color: Wd.accent, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _deletePage(BuildContext context, PagesProvider pages, int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Wd.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Delete Page',
          style: TextStyle(color: Wd.fg, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Delete "${pages.pages[index].name}"? This cannot be undone.',
          style: TextStyle(color: Wd.fgA(0.7), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: Wd.fgA(0.54))),
          ),
          TextButton(
            onPressed: () {
              pages.deletePage(index);
              Navigator.pop(ctx);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Wd.red, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Data & Privacy Sub-Screen ────────────────────────────────────────────────
class SettingsDataPrivacyScreen extends StatelessWidget {
  const SettingsDataPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SubScreen(
      title: 'Data & Privacy',
      children: [
        _InfoCard(
          icon: Icons.wifi_rounded,
          color: Wd.green,
          title: '100% Local & Offline',
          body:
              'All communication happens directly between your PC and phone over your local Wi-Fi. WinDeck never uses the internet.',
        ),
        _InfoCard(
          icon: Icons.analytics_outlined,
          color: Wd.green,
          title: 'No Data Collection',
          body:
              'WinDeck collects zero analytics, usage data, crash reports or personal information. Your layout and settings stay only on your device.',
        ),
        _InfoCard(
          icon: Icons.share_outlined,
          color: Wd.green,
          title: 'No Third-Party Sharing',
          body:
              'Your data is never shared with third parties. There are no ads, no tracking and no telemetry services.',
        ),
        _InfoCard(
          icon: Icons.folder_zip_outlined,
          color: Wd.accent,
          title: 'File Transfers Stay Local',
          body:
              'Files sent via DropZone go directly over Wi-Fi — never through a cloud or external server.',
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: Wd.isLight ? 0.06 : 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Wd.fg,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: Wd.fgA(0.52),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Notifications Sub-Screen ─────────────────────────────────────────────────
class SettingsNotificationsScreen extends StatefulWidget {
  const SettingsNotificationsScreen({super.key});

  @override
  State<SettingsNotificationsScreen> createState() =>
      _SettingsNotificationsScreenState();
}

class _SettingsNotificationsScreenState
    extends State<SettingsNotificationsScreen> {
  bool _onConnect = true;
  bool _onDisconnect = true;
  bool _onFile = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _onConnect = prefs.getBool('notif_connect') ?? true;
        _onDisconnect = prefs.getBool('notif_disconnect') ?? true;
        _onFile = prefs.getBool('notif_file') ?? false;
      });
    }
  }

  Future<void> _save(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _handleToggle(
    String key,
    bool currentValue,
    Function(bool) updateState,
  ) async {
    if (currentValue) {
      var status = await Permission.notification.status;
      if (!status.isGranted) {
        status = await Permission.notification.request();
      }
      if (status.isGranted) {
        updateState(true);
        _save(key, true);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Notification permission is required.'),
            ),
          );
        }
        updateState(false);
        _save(key, false);
      }
    } else {
      updateState(false);
      _save(key, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SubScreen(
      title: 'Notifications',
      children: [
        const _SectionLabel('Device events'),
        _Group(children: [
          _SwitchRow(
            title: 'Device Connected',
            subtitle: 'Alert when a phone pairs successfully',
            value: _onConnect,
            onChanged: (v) => _handleToggle(
                'notif_connect', v, (n) => setState(() => _onConnect = n)),
          ),
          _SwitchRow(
            title: 'Device Disconnected',
            subtitle: 'Alert when a paired phone disconnects',
            value: _onDisconnect,
            onChanged: (v) => _handleToggle(
                'notif_disconnect', v, (n) => setState(() => _onDisconnect = n)),
          ),
        ]),
        const _SectionLabel('File events'),
        _Group(children: [
          _SwitchRow(
            title: 'File Received',
            subtitle: 'Alert when a file arrives from your phone',
            value: _onFile,
            onChanged: (v) =>
                _handleToggle('notif_file', v, (n) => setState(() => _onFile = n)),
          ),
        ]),
      ],
    );
  }
}

// ─── Help Sub-Screen ──────────────────────────────────────────────────────────
class SettingsHelpScreen extends StatelessWidget {
  const SettingsHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SubScreen(
      title: 'How to Use',
      children: const [
        _HelpStep(
          n: 1,
          title: 'Start the Server',
          body:
              'Open WinDeck on your PC. Enter a room name and click "Start Server". A 6-digit Pairing Code will appear on the dashboard.',
        ),
        _HelpStep(
          n: 2,
          title: 'Connect Your Phone',
          body:
              'Open WinDeck on your Android phone. Both devices must be on the same Wi-Fi. The app will auto-discover your PC, or enter the Pairing Code manually.',
        ),
        _HelpStep(
          n: 3,
          title: 'Build Your Layout',
          body:
              'On the PC app, go to the Editor tab. Drag tiles (PC Apps, System Controls, Websites) onto the phone preview. Click "Save & Sync" — tiles appear on your phone instantly.',
        ),
        _HelpStep(
          n: 4,
          title: 'Transfer Files (DropZone)',
          body:
              'Phone → PC: Tap the DropZone tile, select a file — it lands in your PC\'s Downloads folder.\nPC → Phone: Click "Send to Phone" on the Dashboard, choose a file, and it opens on your phone.',
        ),
        _HelpStep(
          n: 5,
          title: 'Use AirMouse',
          body:
              'Tap the AirMouse tile on your phone. Drag anywhere on the touchpad to move the mouse. Tap to left-click, long press to right-click. Use the right strip to scroll.',
        ),
        _HelpStep(
          n: 6,
          title: 'Rename Device',
          body:
              'On the PC Dashboard, click the ✏️ icon next to your device name to give it a custom label. On the phone, go to Settings to change your phone\'s name.',
        ),
        _HelpStep(
          n: 7,
          title: 'Features & Limitations',
          body:
              '• File Sharing: Supports all file types. Max size is virtually unlimited but relies on your local Wi-Fi speed and device RAM.\n• Connectivity: Requires a local network. Will not work on public Wi-Fi networks that block P2P connections.\n• Compatibility: PC app requires Windows 10/11. Phone app requires Android 5.0+.',
        ),
      ],
    );
  }
}

class _HelpStep extends StatelessWidget {
  final int n;
  final String title;
  final String body;
  const _HelpStep({required this.n, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: Wd.glass(radius: 16, bloom: 0.05),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Wd.accent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Text(
                '$n',
                style: TextStyle(
                  color: Wd.onAccent,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Wd.fg,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: Wd.fgA(0.52),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Legal Sub-Screen ─────────────────────────────────────────────────────────
class SettingsLegalScreen extends StatelessWidget {
  const SettingsLegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SubScreen(
      title: 'Legal & Privacy',
      children: const [
        _LegalSection(
          title: 'Terms of Use',
          body:
              'WinDeck is provided as-is for personal, non-commercial use. You agree not to reverse-engineer, redistribute, or use the software for any unlawful purpose. The developers are not liable for any damage, data loss, or security issues arising from use of this software.',
        ),
        _LegalSection(
          title: 'Privacy Policy',
          body:
              'WinDeck does not collect, store, or transmit any personal data to external parties. All data — including your device name, layout configuration, and transferred files — remains strictly on your local devices. WinDeck has no backend server, no database, and no user accounts.',
        ),
        _LegalSection(
          title: 'Open Source Licenses',
          body:
              'WinDeck is built using open-source technologies including Node.js, Electron, Flutter, Socket.IO, Express, and Tailwind CSS. Each carries its own respective open-source license. This product is not affiliated with or endorsed by any of these projects.',
        ),
        _LegalSection(
          title: 'No Warranty',
          body:
              'This software is provided without warranty of any kind, express or implied. Use at your own risk. Features may change, break, or be removed in future versions without notice.',
        ),
      ],
    );
  }
}

class _LegalSection extends StatelessWidget {
  final String title;
  final String body;
  const _LegalSection({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: Wd.glass(radius: 16, bloom: 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Wd.fg,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(color: Wd.fgA(0.52), fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ─── About & Credits Sub-Screen ───────────────────────────────────────────────
class SettingsAboutScreen extends StatelessWidget {
  const SettingsAboutScreen({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SubScreen(
      title: 'About & Credits',
      children: [
        // Developer card
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Wd.accent.withValues(alpha: Wd.isLight ? 0.12 : 0.15),
                Colors.transparent,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Wd.accent.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DEVELOPER',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Wd.accent,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Wd.accent, Wd.accentSoft],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        'DS',
                        style: TextStyle(
                          color: Wd.onAccent,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Darshan Satbhai',
                          style: TextStyle(
                            color: Wd.fg,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Flutter & React Developer\nPrompt Engineer & AI Specialist',
                          style: TextStyle(
                            color: Wd.fgA(0.5),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SocialBtn(
                    icon: Icons.language_rounded,
                    label: 'Portfolio',
                    color: Wd.accent,
                    onTap: () => _openUrl('https://www.daarshannexaa.in/'),
                  ),
                  _SocialBtn(
                    icon: Icons.code_rounded,
                    label: 'GitHub',
                    color: Wd.fgA(0.7),
                    onTap: () => _openUrl('https://github.com/satbhai444'),
                  ),
                  _SocialBtn(
                    icon: Icons.camera_alt_rounded,
                    label: 'Instagram',
                    color: Wd.pink,
                    onTap: () =>
                        _openUrl('https://www.instagram.com/darshannn.0801'),
                  ),
                  _SocialBtn(
                    icon: Icons.work_rounded,
                    label: 'LinkedIn',
                    color: Wd.blue,
                    onTap: () =>
                        _openUrl('https://linkedin.com/in/darshan-satbhai'),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Inspiration
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: Wd.glass(radius: 16, bloom: 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'INSPIRATION',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Wd.fgA(0.38),
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'WinDeck draws inspiration from PhoneDeck — a fantastic web-based tool that lets you use your phone as a stream deck. We love what they built.\n\nWinDeck takes a different approach: it runs fully offline, is open for customization, and targets Windows-native control rather than a browser-based experience.',
                style: TextStyle(
                  color: Wd.fgA(0.55),
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => _openUrl('https://phonedeck.io'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.open_in_new_rounded, color: Wd.accent, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Visit phonedeck.io',
                      style: TextStyle(
                        color: Wd.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Built with
        Container(
          padding: const EdgeInsets.all(14),
          decoration: Wd.glass(radius: 16, bloom: 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BUILT WITH',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Wd.fgA(0.38),
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _TechChip(
                      label: 'Flutter',
                      icon: Icons.phone_android_rounded,
                      color: Wd.accent),
                  _TechChip(
                      label: 'Electron',
                      icon: Icons.desktop_windows_rounded,
                      color: Wd.blue),
                  _TechChip(
                      label: 'Socket.IO',
                      icon: Icons.bolt_rounded,
                      color: Wd.amber),
                  _TechChip(
                      label: 'Express.js',
                      icon: Icons.cloud_rounded,
                      color: Wd.green),
                  _TechChip(
                      label: 'Tailwind CSS',
                      icon: Icons.style_rounded,
                      color: Wd.teal),
                  _TechChip(
                      label: 'Multer',
                      icon: Icons.upload_rounded,
                      color: Wd.orange),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        Center(
          child: Text(
            'WinDeck v${Globals.appVersion} · © 2026 Darshan Satbhai',
            style: TextStyle(color: Wd.fgA(0.25), fontSize: 11),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _SocialBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SocialBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TechChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _TechChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Reusable Sub-Screen Shell ────────────────────────────────────────────────
class _SubScreen extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SubScreen({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Wd.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            Row(
              children: [
                _CircleIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Wd.fg,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}
