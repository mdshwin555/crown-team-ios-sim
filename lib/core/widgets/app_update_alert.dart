import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:upgrader/upgrader.dart';

/// Store updates stay available on both mobile platforms, including the
/// free-content-only iOS release. An unpublished listing or an offline device
/// does not prevent anyone from using the app.
class AppUpdateAlert extends StatefulWidget {
  const AppUpdateAlert({
    super.key,
    required this.navigatorKey,
    required this.child,
    this.upgrader,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  final Upgrader? upgrader;

  @override
  State<AppUpdateAlert> createState() => _AppUpdateAlertState();
}

class _AppUpdateAlertState extends State<AppUpdateAlert> {
  bool _navigatorReady = false;

  @override
  void initState() {
    super.initState();
    // MaterialApp.builder runs before its router's Navigator is mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _navigatorReady = true);
    });
  }

  late final _upgrader =
      widget.upgrader ??
      Upgrader(
        messages: UpgraderMessages(code: 'ar'),
        languageCode: 'ar',
        durationUntilAlertAgain: const Duration(days: 1),
      );

  @override
  void dispose() {
    if (widget.upgrader == null) _upgrader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb ||
        !{
          TargetPlatform.iOS,
          TargetPlatform.android,
        }.contains(defaultTargetPlatform)) {
      return widget.child;
    }
    if (!_navigatorReady) return widget.child;
    // Upgrader still renders SDK Material/Cupertino dialogs. Flutter's bridge
    // supplies their localizations while the app uses the standalone libraries.
    // ignore: deprecated_member_use
    return MaterialUiCompatibilityBridge(
      child: UpgradeAlert(
        upgrader: _upgrader,
        navigatorKey: widget.navigatorKey,
        dialogStyle: defaultTargetPlatform == TargetPlatform.iOS
            ? UpgradeDialogStyle.cupertino
            : UpgradeDialogStyle.material,
        showIgnore: false,
        showReleaseNotes: false,
        barrierDismissible: true,
        child: widget.child,
      ),
    );
  }
}
