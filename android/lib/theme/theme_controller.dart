import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide appearance mode. Mirrors the desktop app's System / Dark / Light
/// chooser, persisted in `SharedPreferences` so it survives a restart.
class ThemeController extends ChangeNotifier {
  ThemeController() {
    _load();
  }

  static const String _key = 'windeck_theme_mode';

  /// 'system' | 'dark' | 'light'
  String _mode = 'system';
  String get mode => _mode;

  ThemeMode get themeMode => switch (_mode) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      };

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null && saved != _mode) {
      _mode = saved;
      notifyListeners();
    }
  }

  Future<void> setMode(String mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode);
  }

  /// Resolves the current mode against the platform brightness.
  Brightness resolve(Brightness platform) => switch (_mode) {
        'dark' => Brightness.dark,
        'light' => Brightness.light,
        _ => platform,
      };
}
