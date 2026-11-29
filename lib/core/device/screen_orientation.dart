import 'package:flutter/services.dart';

/// The app is portrait only. The lecture viewer is the one screen that may
/// turn sideways, so a page can be read wider; it unlocks rotation while it
/// is open and locks portrait again when it closes.
abstract final class ScreenOrientation {
  static const _portrait = [DeviceOrientation.portraitUp];
  static const _withLandscape = [
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static Future<void> portraitOnly() => _apply(_portrait);

  static Future<void> allowLandscape() => _apply(_withLandscape);

  static Future<void> _apply(List<DeviceOrientation> orientations) async {
    try {
      await SystemChrome.setPreferredOrientations(orientations);
    } on PlatformException {
      // Platforms without orientation control (desktop browsers) keep theirs.
    }
  }
}
