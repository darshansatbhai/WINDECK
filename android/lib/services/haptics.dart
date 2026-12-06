import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// One place for every tap in the app.
///
/// Android's own [HapticFeedback] follows the system intensity setting and can
/// be turned down to nothing, so a tap also asks the vibration motor directly
/// for a short, full-amplitude pulse. Devices without intensity control fall
/// back to a plain duration buzz, and devices without a motor fall back to the
/// platform haptic only.
class Haptics {
  Haptics._();

  /// Rapid repeated taps (double tap, fast tile presses) share one pulse.
  static const int _dedupeMs = 30;

  static DateTime _lastPulse = DateTime.fromMillisecondsSinceEpoch(0);
  static bool? _hasVibrator;
  static bool? _hasAmplitudeControl;

  /// Strong pulse used for every button, tile, control and app launch.
  static Future<void> tap({int durationMs = 22, int amplitude = 255}) async {
    final now = DateTime.now();
    if (now.difference(_lastPulse).inMilliseconds < _dedupeMs) return;
    _lastPulse = now;

    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {
      // No platform haptic: the vibration motor below still covers it.
    }

    try {
      _hasVibrator ??= await Vibration.hasVibrator();
      if (_hasVibrator != true) return;

      _hasAmplitudeControl ??= await Vibration.hasAmplitudeControl();
      if (_hasAmplitudeControl == true) {
        await Vibration.vibrate(duration: durationMs, amplitude: amplitude);
      } else {
        await Vibration.vibrate(duration: durationMs);
      }
    } catch (_) {
      // Vibration is a nicety - never let it break the interaction.
    }
  }

  /// Softer pulse for secondary feedback (toggles, selections).
  static Future<void> light() => tap(durationMs: 12, amplitude: 170);
}
