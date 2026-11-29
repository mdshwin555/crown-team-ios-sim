import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Vibrations the app makes on purpose.
abstract final class Haptics {
  static const _channel = MethodChannel('crown_team/vibrate');

  /// A short double buzz for a wrong answer. On Android it drives the
  /// vibrator itself (MainActivity), so it works even with touch feedback
  /// off; elsewhere, or if that fails, the system haptics.
  static Future<void> wrongAnswer() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        if (await _channel.invokeMethod<bool>('wrongAnswer') == true) return;
      } on PlatformException catch (_) {
        // Falls back below.
      } on MissingPluginException catch (_) {
        // Falls back below.
      }
    }
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 130));
    await HapticFeedback.heavyImpact();
  }
}
