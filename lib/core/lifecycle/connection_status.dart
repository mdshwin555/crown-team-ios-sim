import 'package:flutter/foundation.dart';

/// Whether the phone has no network, kept up to date by [AppRefresher]
/// (the home greeting says it is reconnecting instead of greeting).
abstract final class ConnectionStatus {
  static final offline = ValueNotifier<bool>(false);
}
