import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection.dart';
import 'core/session/session_cubit.dart';
import 'core/session/session_state.dart';
import 'core/state/simple_cubits.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_feedback.dart';
import 'core/widgets/app_update_alert.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/subjects/presentation/cubit/subjects_cubit.dart';
import 'features/tasks/presentation/cubit/tasks_cubit.dart';

class CrownApp extends StatelessWidget {
  const CrownApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<SessionCubit>()),
        BlocProvider.value(value: sl<ThemeCubit>()),
        BlocProvider.value(value: sl<SubjectsCubit>()),
        BlocProvider.value(value: sl<FavoritesCubit>()),
        BlocProvider.value(value: sl<TasksCubit>()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, _) => BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) => MaterialApp.router(
            title: 'Crown Team',
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            scaffoldMessengerKey: AppFeedback.messengerKey,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) =>
                BlocListener<SessionCubit, SessionState>(
                  listenWhen: (previous, current) =>
                      current.notice != null &&
                      current.notice != previous.notice,
                  listener: (_, session) => AppFeedback.info(session.notice!),
                  // Keep text readable but stop huge system font sizes from breaking layouts.
                  child: AppUpdateAlert(
                    navigatorKey: router.routerDelegate.navigatorKey,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      child: child!,
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}
