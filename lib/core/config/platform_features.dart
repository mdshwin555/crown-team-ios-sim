import 'package:flutter/foundation.dart';

/// Set [_iosFreeContentOnly] to true to ship iOS without paid course access or
/// external course activation.
abstract final class PlatformFeatures {
  static const _iosFreeContentOnly = false;

  static bool get freeContentOnly =>
      _iosFreeContentOnly &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS;

  static bool get courseActivation => !freeContentOnly;
}
