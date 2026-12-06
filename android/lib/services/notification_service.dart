import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local alerts for the events that happen while WinDeck runs on the phone:
/// the PC link comes up or drops, and a file arrives from the PC.
///
/// Every alert is gated by the switches on Settings → Notifications
/// (`notif_connect`, `notif_disconnect`, `notif_file`), so turning a switch off
/// really stops the notification instead of only changing the UI.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String connectPref = 'notif_connect';
  static const String disconnectPref = 'notif_disconnect';
  static const String filePref = 'notif_file';

  static const String _connectionChannelId = 'windeck_connection';
  static const String _connectionChannelName = 'Connection alerts';
  static const String _connectionChannelDescription =
      'Shown when your phone pairs with, or loses, your PC.';

  static const String _fileChannelId = 'windeck_files';
  static const String _fileChannelName = 'File transfers';
  static const String _fileChannelDescription =
      'Shown when a file from your PC arrives on your phone.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Safe to call more than once; does nothing off Android.
  Future<void> init() async {
    if (_ready || !Platform.isAndroid) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _onTap,
      );
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      // Create the channels up front so they are also listed in the system
      // notification settings before the first alert arrives.
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _connectionChannelId,
        _connectionChannelName,
        description: _connectionChannelDescription,
        importance: Importance.defaultImportance,
      ));
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _fileChannelId,
        _fileChannelName,
        description: _fileChannelDescription,
        importance: Importance.high,
      ));
      _ready = true;
    } catch (_) {
      // Notifications are a convenience - never let a platform quirk crash the app.
    }
  }

  Future<void> deviceConnected() async {
    if (!await _pref(connectPref, true)) return;
    await _show(
      1,
      'Connected to your PC',
      'WinDeck is linked over Wi-Fi. Your deck is ready.',
      const AndroidNotificationDetails(
        _connectionChannelId,
        _connectionChannelName,
        channelDescription: _connectionChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        icon: '@mipmap/ic_launcher',
      ),
    );
  }

  Future<void> deviceDisconnected() async {
    if (!await _pref(disconnectPref, true)) return;
    await _show(
      2,
      'Disconnected from your PC',
      'The link dropped. Open WinDeck to reconnect.',
      const AndroidNotificationDetails(
        _connectionChannelId,
        _connectionChannelName,
        channelDescription: _connectionChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        icon: '@mipmap/ic_launcher',
      ),
    );
  }

  /// [savedPath] becomes the tap target: tapping the alert opens the file.
  Future<void> fileReceived(String fileName, String savedPath) async {
    if (!await _pref(filePref, false)) return;
    await _show(
      3,
      'File received',
      '$fileName was saved on your phone.',
      const AndroidNotificationDetails(
        _fileChannelId,
        _fileChannelName,
        channelDescription: _fileChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      payload: savedPath,
    );
  }

  Future<bool> _pref(String key, bool fallback) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? fallback;
  }

  Future<void> _show(
    int id,
    String title,
    String body,
    AndroidNotificationDetails details, {
    String? payload,
  }) async {
    await init();
    if (!_ready) return;
    try {
      if (!await Permission.notification.isGranted) return;
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: details),
        payload: payload,
      );
    } catch (_) {
      // Ignore: the alert is best-effort.
    }
  }

  Future<void> _onTap(NotificationResponse response) async {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    try {
      await OpenFilex.open(payload);
    } catch (_) {
      // File may have been moved or deleted since it arrived.
    }
  }
}
