import 'package:flutter/cupertino.dart' as legacy_cupertino;
import 'package:flutter/material.dart' as legacy_material;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upgrader/upgrader.dart';
import 'package:version/version.dart';
import 'package:med_team2/core/widgets/app_update_alert.dart';

class _Store extends UpgraderStore {
  _Store(this.available);
  final String? available;

  @override
  Future<UpgraderVersionInfo> getVersionInfo({
    required UpgraderState state,
    required Version installedVersion,
    required String? country,
    required String? language,
  }) async => UpgraderVersionInfo(
    installedVersion: installedVersion,
    appStoreVersion: available == null ? null : Version.parse(available!),
    appStoreListingURL: 'https://apps.apple.com/app/id6754526516',
  );
}

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final available in ['1.3.0', '1.2.1', null]) {
      testWidgets('$platform store version $available preserves app access', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        SharedPreferences.setMockInitialValues({});
        PackageInfo.setMockInitialValues(
          appName: 'Crown Team',
          packageName: platform == TargetPlatform.iOS
              ? 'com.crownteam.app'
              : 'com.crownteam.android',
          version: '1.2.1',
          buildNumber: '143',
          buildSignature: '',
        );
        final store = _Store(available);
        final upgrader = Upgrader(
          messages: UpgraderMessages(code: 'ar'),
          upgraderOS: MockUpgraderOS(
            ios: platform == TargetPlatform.iOS,
            android: platform == TargetPlatform.android,
          ),
          storeController: UpgraderStoreController(
            oniOS: () => store,
            onAndroid: () => store,
          ),
        );
        final key = GlobalKey<NavigatorState>();
        try {
          await tester.runAsync(() => upgrader.initialize());
          await tester.pumpWidget(
            MaterialApp(
              navigatorKey: key,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) => AppUpdateAlert(
                navigatorKey: key,
                upgrader: upgrader,
                child: child!,
              ),
              home: const Scaffold(body: Text('Free lectures')),
            ),
          );
          await tester.pumpAndSettle();
          await tester.pump();
          await tester.pumpAndSettle();
          final dialog = platform == TargetPlatform.iOS
              ? find.byType(legacy_cupertino.CupertinoAlertDialog)
              : find.byType(legacy_material.AlertDialog);
          if (available == '1.3.0') {
            expect(dialog, findsOneWidget);
            final messages = UpgraderMessages(code: 'ar');
            expect(find.text(messages.buttonTitleUpdate), findsOneWidget);
            await tester.tap(find.text(messages.buttonTitleLater));
            await tester.pumpAndSettle();
            expect(dialog, findsNothing);
          } else {
            expect(dialog, findsNothing);
          }
          expect(find.text('Free lectures'), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
        } finally {
          upgrader.dispose();
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  }
}
