import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:med_team2/core/di/injection.dart';
import 'package:med_team2/core/session/app_user.dart';
import 'package:med_team2/core/session/session_cubit.dart';
import 'package:med_team2/features/auth/data/auth_repository.dart';
import 'package:med_team2/features/auth/presentation/screens/otp_screen.dart';

class _Auth extends Mock implements AuthRepository {}

class _Session extends Mock implements SessionCubit {}

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      'OTP renders and signs in with the upgraded input on $platform',
      (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        final auth = _Auth();
        final session = _Session();
        const user = AppUser(id: 1, name: 'Review', phone: '+15555550123');
        when(() => auth.verify('+15555550123', '12345')).thenAnswer(
          (_) async => const AuthResult(token: 'test-token', user: user),
        );
        when(() => session.signedIn(token: 'test-token', user: user))
            .thenAnswer((_) async {});
        sl.registerSingleton<AuthRepository>(auth);
        sl.registerSingleton<SessionCubit>(session);
        try {
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                locale: const Locale('ar'),
                supportedLocales: const [Locale('ar')],
                home: const OtpScreen(
                  request: OtpRequest(phone: '+15555550123', smsSent: true),
                ),
              ),
            ),
          );
        await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull);
          await tester.enterText(find.byType(EditableText), '12345');
          await tester.pump();
          verify(() => auth.verify('+15555550123', '12345')).called(1);
          verify(() => session.signedIn(token: 'test-token', user: user))
              .called(1);
          await tester.pumpWidget(const SizedBox.shrink());
        } finally {
          await sl.reset();
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  }
}
