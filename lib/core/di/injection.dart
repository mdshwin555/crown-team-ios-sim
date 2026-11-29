import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/archive/data/volunteer_notes_repository.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/chat/data/chat_unread.dart';
import '../../features/notifications/data/notifications_repository.dart';
import '../../features/exams/data/exams_repository.dart';
import '../../features/favorites/data/favorites_repository.dart';
import '../../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../../features/lecture_viewer/data/lecture_file_repository.dart';
import '../../features/lecture_viewer/data/lecture_ink.dart';
import '../../features/reviews/data/reviews_repository.dart';
import '../../features/subjects/data/subjects_repository.dart';
import '../../features/subjects/presentation/cubit/subjects_cubit.dart';
import '../../features/tasks/data/tasks_repository.dart';
import '../../features/tasks/presentation/cubit/tasks_cubit.dart';
import '../device/device_id_service.dart';
import '../network/api_client.dart';
import '../notifications/reminder_service.dart';
import '../session/session_cubit.dart';
import '../state/simple_cubits.dart';
import '../sync/offline_prefetch.dart';
import '../sync/outbox.dart';
import '../storage/app_prefs.dart';
import '../storage/lecture_file_store.dart';
import '../storage/secure_store.dart';
import '../storage/user_cache.dart';

final GetIt sl = GetIt.instance;

Future<void> configureDependencies() async {
  await Hive.initFlutter();
  final prefs = await SharedPreferences.getInstance();

  sl
    // Storage & platform
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerLazySingleton(() => AppPrefs(sl()))
    ..registerLazySingleton(() => SecureStore(const FlutterSecureStorage(), sl()))
    ..registerLazySingleton(() => DeviceIdService(sl()))
    ..registerLazySingleton(() => UserCache())
    ..registerLazySingleton(() => LectureFileStore())
    ..registerLazySingleton(() => LectureInkStore())
    ..registerLazySingleton(() => ReminderService())
    ..registerLazySingleton(() => ApiClient(secureStore: sl(), deviceIds: sl()))
    ..registerLazySingleton(() => Outbox(sl(), sl()))
    ..registerLazySingleton(() => OfflinePrefetch(sl(), sl()))

    // Repositories
    ..registerLazySingleton(() => AuthRepository(sl(), sl()))
    ..registerLazySingleton(() => SubjectsRepository(sl(), sl()))
    ..registerLazySingleton(() => LectureFileRepository(sl(), sl()))
    ..registerLazySingleton(() => VolunteerNotesRepository(sl(), sl()))
    ..registerLazySingleton(() => ExamsRepository(sl(), sl(), sl()))
    ..registerLazySingleton(() => FavoritesRepository(sl(), sl(), sl()))
    ..registerLazySingleton(() => TasksRepository(sl(), sl(), sl()))
    ..registerLazySingleton(() => ReviewsRepository(sl(), sl()))
    ..registerLazySingleton(() => ChatRepository(sl(), sl(), sl()))
    ..registerLazySingleton(() => ChatUnread(sl(), sl()))
    ..registerLazySingleton(() => NotificationsRepository(sl(), sl()))

    // App-scoped state (one instance for the whole app, reset per account)
    ..registerLazySingleton(() => SessionCubit(
          api: sl(),
          secureStore: sl(),
          prefs: sl(),
          cache: sl(),
          lectureFiles: sl(),
          lectureInk: sl(),
          reminders: sl(),
        ))
    ..registerLazySingleton(() => ThemeCubit(sl()))
    ..registerLazySingleton(() => SubjectsCubit(sl(), sl()))
    ..registerLazySingleton(() => FavoritesCubit(sl(), sl()))
    ..registerLazySingleton(() => TasksCubit(repository: sl(), reminders: sl(), prefs: sl(), session: sl()));
}
