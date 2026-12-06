import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/connection_provider.dart';
import '../services/haptics.dart';
import '../theme/theme_controller.dart';
import '../theme/windeck_theme.dart';

class FileTransferScreen extends StatefulWidget {
  const FileTransferScreen({super.key});

  @override
  State<FileTransferScreen> createState() => _FileTransferScreenState();
}

class _FileTransferScreenState extends State<FileTransferScreen> {
  bool _autoAccept = true;
  bool _notifFile = false;
  bool _sending = false;
  double _sendProgress = 0;
  String _sendStatus = '';
  double _sendSpeedMbps = 0;
  List<Map<String, dynamic>> _received = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _autoAccept = prefs.getBool('file_auto_accept') ?? true;
      _notifFile = prefs.getBool('notif_file') ?? false;
      _received = _decodeReceived(prefs.getString('received_files'));
    });
  }

  List<Map<String, dynamic>> _decodeReceived(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _setAutoAccept(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('file_auto_accept', v);
    if (mounted) setState(() => _autoAccept = v);
    Haptics.light();
  }

  Future<void> _setNotifFile(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_file', v);
    if (mounted) setState(() => _notifFile = v);
    Haptics.light();
  }

  Future<void> _sendToPc() async {
    final conn = context.read<ConnectionProvider>();
    if (!conn.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Not connected to PC'), backgroundColor: Wd.red),
      );
      return;
    }
    FilePickerResult? result;
    try {
      result = await FilePicker.pickFiles(allowMultiple: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Picker error: $e'), backgroundColor: Wd.red),
        );
      }
      return;
    }
    if (result == null || result.files.isEmpty) return;

    final files = result.files.take(10).toList();
    setState(() {
      _sending = true;
      _sendProgress = 0;
      _sendStatus = 'Preparing…';
      _sendSpeedMbps = 0;
    });
    Haptics.tap();

    int success = 0;
    final total = files.length;
    for (int i = 0; i < files.length; i++) {
      if (!mounted) break;
      final f = files[i];
      if (f.path == null) continue;
      setState(() {
        _sendStatus = 'Sending ${i + 1}/$total: ${f.name}';
        _sendProgress = i / total;
      });
      final sw = Stopwatch()..start();
      try {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('http://${conn.serverIp}:3000/upload'),
        );
        request.headers['X-WinDeck-Auth'] = conn.otp;
        request.files.add(await http.MultipartFile.fromPath('file', f.path!));
        final streamed = await request.send();
        // Track upload progress via byte counter approximation
        await for (final _ in streamed.stream) {
          // consume
        }
        if (streamed.statusCode == 200) {
          success++;
          final elapsed = sw.elapsedMilliseconds / 1000.0;
          final sizeBytes = f.size.toDouble();
          if (elapsed > 0) {
            setState(() => _sendSpeedMbps = (sizeBytes * 8 / 1e6) / elapsed);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed ${f.name}: $e'), backgroundColor: Wd.red),
          );
        }
      }
      if (mounted) setState(() => _sendProgress = (i + 1) / total);
    }

    if (mounted) {
      setState(() {
        _sending = false;
        _sendStatus = success > 0
            ? 'Sent $success/$total file(s) to PC'
            : 'Upload failed';
        _sendProgress = 1;
      });
      if (success > 0) {
        Haptics.tap();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Transferred $success file(s) to PC!'), backgroundColor: Wd.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed.'), backgroundColor: Wd.red),
        );
      }
    }
  }

  Future<void> _openReceived(String path) async {
    try {
      await OpenFilex.open(path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open file')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeController>();
    final conn = context.watch<ConnectionProvider>();

    return Scaffold(
      backgroundColor: Wd.bg,
      appBar: AppBar(
        backgroundColor: Wd.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: Wd.fgA(0.70), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('File Transfer', style: TextStyle(color: Wd.fg, fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Connection status
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Wd.fgA(0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Wd.fgA(0.08)),
            ),
            child: Row(
              children: [
                Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    color: conn.isConnected ? Wd.green : Wd.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    conn.isConnected
                        ? 'Connected to ${conn.serverIp}'
                        : 'Not connected — pair with your PC first',
                    style: TextStyle(color: Wd.fg, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Settings
          Text('Settings', style: TextStyle(color: Wd.fgA(0.5), fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Wd.fgA(0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Wd.fgA(0.08)),
            ),
            child: Column(
              children: [
                _ToggleRow(
                  icon: Icons.download_rounded,
                  title: 'Auto-accept from PC',
                  subtitle: 'Download without prompt (trusted device)',
                  value: _autoAccept,
                  onChanged: _setAutoAccept,
                ),
                Divider(height: 1, color: Wd.fgA(0.06)),
                _ToggleRow(
                  icon: Icons.notifications_rounded,
                  title: 'File received alert',
                  subtitle: 'Notify when a file arrives',
                  value: _notifFile,
                  onChanged: _setNotifFile,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Send to PC
          Text('Send to PC', style: TextStyle(color: Wd.fgA(0.5), fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Wd.fgA(0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Wd.fgA(0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pick files from your phone — they land in PC Downloads.',
                    style: TextStyle(color: Wd.fgA(0.55), fontSize: 12, height: 1.4)),
                const SizedBox(height: 12),
                if (_sending) ...[
                  LinearProgressIndicator(
                    value: _sendProgress <= 0 ? null : _sendProgress,
                    backgroundColor: Wd.fgA(0.1),
                    color: Wd.accent,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(_sendStatus, style: TextStyle(color: Wd.fg, fontSize: 12)),
                      ),
                      if (_sendSpeedMbps > 0)
                        Text('${_sendSpeedMbps.toStringAsFixed(1)} Mbps',
                            style: TextStyle(color: Wd.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ] else if (_sendStatus.isNotEmpty) ...[
                  Text(_sendStatus, style: TextStyle(color: Wd.fgA(0.7), fontSize: 12)),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _sending ? null : _sendToPc,
                    icon: const Icon(Icons.upload_rounded),
                    label: const Text('Choose files to send'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Wd.accent,
                      foregroundColor: Wd.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Received from PC
          Text('Received from PC', style: TextStyle(color: Wd.fgA(0.5), fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          if (_received.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Wd.fgA(0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Wd.fgA(0.08)),
              ),
              child: Center(
                child: Text('No files received yet.',
                    style: TextStyle(color: Wd.fgA(0.4), fontSize: 13)),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Wd.fgA(0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Wd.fgA(0.08)),
              ),
              child: Column(
                children: _received.asMap().entries.map((e) {
                  final idx = e.key;
                  final item = e.value;
                  final name = item['name']?.toString() ?? 'File';
                  final path = item['path']?.toString() ?? '';
                  final time = item['time']?.toString() ?? '';
                  return Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.insert_drive_file_rounded, color: Wd.accent),
                        title: Text(name, style: TextStyle(color: Wd.fg, fontSize: 13, fontWeight: FontWeight.w600)),
                        subtitle: Text(time, style: TextStyle(color: Wd.fgA(0.4), fontSize: 11)),
                        trailing: IconButton(
                          icon: Icon(Icons.open_in_new_rounded, color: Wd.accent),
                          onPressed: () => _openReceived(path),
                        ),
                        onTap: () => _openReceived(path),
                      ),
                      if (idx < _received.length - 1)
                        Divider(height: 1, color: Wd.fgA(0.06)),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      secondary: Icon(icon, color: Wd.fgA(0.6)),
      title: Text(title, style: TextStyle(color: Wd.fg, fontSize: 13.5, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: TextStyle(color: Wd.fgA(0.45), fontSize: 11.5)),
      value: value,
      activeThumbColor: Wd.accent,
      onChanged: onChanged,
    );
  }
}
