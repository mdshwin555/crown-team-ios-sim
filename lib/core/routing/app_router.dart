import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/archive/presentation/screens/archive_screen.dart';
import '../../features/archive/presentation/screens/archive_subject_screen.dart';
import '../../features/archive/presentation/screens/my_notes_screen.dart';
import '../../features/archive/presentation/widgets/archive_folder.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/signed_in_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/chat/presentation/chat_screen.dart';
import '../../features/exams/data/exam_models.dart';
import '../../features/exams/presentation/screens/quiz_screen.dart';
import '../../features/favorites/presentation/screens/favorite_question_screen.dart';
import '../../features/favorites/presentation/screens/favorites_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/home/presentation/main_shell.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/lecture_viewer/presentation/lecture_viewer_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/reviews/data/review_sheet.dart';
import '../../features/reviews/presentation/review_sheet_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/settings/presentation/screens/legal_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/subjects/data/models/subject.dart';
import '../../features/subjects/presentation/screens/my_lectures_screen.dart';
import '../../features/subjects/presentation/screens/qr_scan_screen.dart';
import '../../features/subjects/presentation/screens/subject_details_screen.dart';
import '../../features/tasks/data/task.dart';
import '../../features/tasks/presentation/screens/task_form_screen.dart';
import '../../features/tasks/presentation/screens/tasks_screen.dart';
import '../session/session_cubit.dart';
import '../config/platform_features.dart';
import '../session/session_state.dart';
import 'no_back_gesture_page.dart';
import 'routes.dart';

GoRouter buildRouter(SessionCubit session) {
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: _StreamListenable(session.stream),
    redirect: (context, state) => _redirect(session.state, state.matchedLocation),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: Routes.otp,
        builder: (_, state) => OtpScreen(request: state.extra! as OtpRequest),
      ),
      GoRoute(path: Routes.signedIn, builder: (_, _) => const SignedInScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.myLectures, builder: (_, _) => const MyLecturesScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.favorites, builder: (_, _) => const FavoritesScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.tasks, builder: (_, _) => const TasksScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())],
          ),
        ],
      ),
      GoRoute(
        path: Routes.subject,
        builder: (_, state) => SubjectDetailsScreen(subject: state.extra! as Subject),
      ),
      GoRoute(
        path: Routes.lecture,
        pageBuilder: (_, state) => NoBackGesturePage(
          key: state.pageKey,
          name: state.name,
          arguments: state.extra,
          child: LectureViewerScreen(args: state.extra! as LectureViewerArgs),
        ),
      ),
      GoRoute(path: Routes.archive, builder: (_, _) => const ArchiveScreen()),
      GoRoute(
        path: Routes.archiveSubject,
        builder: (_, state) => ArchiveSubjectScreen(args: state.extra! as ArchiveFolderArgs),
      ),
      GoRoute(path: Routes.myNotes, builder: (_, _) => const MyNotesScreen()),
      GoRoute(
        path: Routes.exam,
        builder: (_, state) => QuizScreen(args: state.extra! as QuizArgs),
      ),
      GoRoute(
        path: Routes.favoriteQuestion,
        builder: (_, state) => FavoriteQuestionScreen(question: state.extra! as Question),
      ),
      GoRoute(
        path: Routes.taskForm,
        builder: (_, state) => TaskFormScreen(existing: state.extra as StudyTask?),
      ),
      GoRoute(path: Routes.chat, builder: (_, _) => const ChatScreen()),
      GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsScreen()),
      GoRoute(
        path: Routes.review,
        builder: (_, state) => ReviewSheetScreen(sheet: state.extra! as ReviewSheet),
      ),
      if (PlatformFeatures.courseActivation) GoRoute(path: Routes.scan, builder: (_, _) => const QrScanScreen()),
      GoRoute(path: Routes.privacy, builder: (_, _) => const LegalScreen.privacy()),
      GoRoute(path: Routes.terms, builder: (_, _) => const LegalScreen.terms()),
      GoRoute(path: Routes.about, builder: (_, _) => const AboutScreen()),
    ],
  );
}

String? _redirect(SessionState session, String location) {
  switch (session.status) {
    case SessionStatus.unknown:
      return location == Routes.splash ? null : Routes.splash;
    case SessionStatus.onboarding:
      return location == Routes.onboarding ? null : Routes.onboarding;
    case SessionStatus.unauthenticated:
      return Routes.public.contains(location) ? null : Routes.welcome;
    case SessionStatus.guest:
      if (location == Routes.splash || location == Routes.onboarding || location == Routes.welcome) {
        return Routes.home;
      }
      return null;
    case SessionStatus.authenticated:
      // Just signed in from the welcome/login/register/OTP pages (the OTP page
      // is pushed, so the matched location can be any page of the flow).
      if (Routes.authFlow.contains(location)) return Routes.signedIn;
      if (location == Routes.splash || location == Routes.onboarding) {
        return Routes.home;
      }
      return null;
  }
}

/// Re-runs the redirect whenever the session changes.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
