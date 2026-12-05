import 'package:flutter/services.dart';

/// Bridge to the native Android overlay that mirrors an iPhone-style
/// "dynamic island": while WinDeck is paired and the user leaves the app,
/// a small black pill stays on top of the home screen showing the live
/// connection. Tapping it brings WinDeck back to the front.
///
/// The overlay needs the "display over other apps" permission
/// (`SYSTEM_ALERT_WINDOW`); when it is missing every call is a silent no-op,
/// so the app keeps working exactly as before.
class DynamicIsland {
  DynamicIsland._();

  static const MethodChannel _channel = MethodChannel('windeck/island');

  /// Whether the overlay can be drawn right now (permission granted).
  static Future<bool> isSupported() async {
    try {
      return await _channel.invokeMethod<bool>('supported') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Starts the overlay host while the app is still in the foreground.
  /// Android 12+ blocks starting a service from the background, so this has to
  /// happen before the user leaves WinDeck.
  static Future<void> prepare() async {
    try {
      await _channel.invokeMethod('prepare');
    } catch (_) {
      // Ignore — the island simply stays unavailable.
    }
  }

  /// Shows or refreshes the pill.
  static Future<void> show({
    required String title,
    String subtitle = 'Connected',
    bool connected = true,
  }) async {
    try {
      await _channel.invokeMethod('show', {
        'title': title,
        'subtitle': subtitle,
        'connected': connected,
      });
    } catch (_) {
      // Not supported on this device / permission denied — ignore.
    }
  }

  /// Removes the pill.
  static Future<void> hide() async {
    try {
      await _channel.invokeMethod('hide');
    } catch (_) {
      // Ignore.
    }
  }
}
