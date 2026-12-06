import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Centralized haptic / vibration feedback at reduced intensity.
class HapticFeedbackUtil {
  HapticFeedbackUtil._();

  /// Scales motor duration, amplitude, and iOS sharpness to 50% of prior values.
  static const double _intensityScale = 0.5;

  static const int _baseDurationMs = 15;
  static const int _maxAmplitude = 255;
  static const double _baseSharpness = 0.5;

  static int get _durationMs =>
      (_baseDurationMs * _intensityScale).round().clamp(1, _baseDurationMs);

  static int get _amplitude => (_maxAmplitude * _intensityScale).round();

  static double get _sharpness => _baseSharpness * _intensityScale;

  /// Subtle feedback when adjusting borders or similar drag interactions.
  static Future<void> triggerSubtle() async {
    try {
      if (await Vibration.hasVibrator()) {
        final hasAmplitude = await Vibration.hasAmplitudeControl();
        await Vibration.vibrate(
          duration: _durationMs,
          amplitude: hasAmplitude ? _amplitude : -1,
          sharpness: _sharpness,
        );
        return;
      }
    } catch (_) {
      // Fall through to platform haptics.
    }
    await _platformFallback();
  }

  static Future<void> _platformFallback() async {
    try {
      HapticFeedback.selectionClick();
    } catch (_) {
      try {
        HapticFeedback.lightImpact();
      } catch (e) {
        debugPrint('Haptic not available: $e');
      }
    }
  }
}
