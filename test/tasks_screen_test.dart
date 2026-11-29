import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:med_team2/core/session/app_user.dart';
import 'package:med_team2/core/session/session_cubit.dart';
import 'package:med_team2/core/session/session_state.dart';
import 'package:med_team2/core/state/resource_cubit.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/core/utils/formatters.dart';
import 'package:med_team2/core/widgets/arc_header.dart';
import 'package:med_team2/features/tasks/data/task.dart';
import 'package:med_team2/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:med_team2/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:med_team2/features/tasks/presentation/widgets/week_strip.dart';
import 'package:mocktail/mocktail.dart';

class _Session extends MockCubit<SessionState> implements SessionCubit {}

class _Tasks extends MockCubit<TasksState> implements TasksCubit {}

Future<_Tasks> _pump(
  WidgetTester tester,
  DateTime selected, {
  List<StudyTask> list = const [],
}) async {
  final session = _Session();
  when(() => session.state).thenReturn(
    const SessionState.authenticated(AppUser(id: 1, name: 'ط', phone: '0')),
  );
  final tasks = _Tasks();
  when(() => tasks.state).thenReturn(
    TasksState(status: LoadStatus.success, selectedDay: selected, tasks: list),
  );
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<SessionCubit>.value(value: session),
              BlocProvider<TasksCubit>.value(value: tasks),
            ],
            child: const TasksScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return tasks;
}

void main() {
  setUpAll(() => initializeDateFormatting('ar'));

  testWidgets('task header fits an iPhone Dynamic Island safe area', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 186, bottom: 102);
    addTearDown(tester.view.reset);
    await _pump(tester, WeekStrip.firstDay());
    expect(tester.takeException(), isNull);
  });

  testWidgets('today is called "اليوم", and the days sit clear of the arc', (
    tester,
  ) async {
    await _pump(tester, WeekStrip.firstDay());
    expect(find.text('اليوم'), findsOneWidget);

    final arcBottom = tester.getRect(find.byType(ArcHeader)).bottom;
    final stripTop = tester.getRect(find.byType(WeekStrip)).top;
    expect(stripTop - arcBottom, greaterThan(12), reason: 'room under the arc');
  });

  testWidgets('another day shows its name and date', (tester) async {
    final tomorrow = WeekStrip.firstDay().add(const Duration(days: 1));
    await _pump(tester, tomorrow);
    expect(find.text('اليوم'), findsNothing);
    expect(
      find.text('${Formatters.dayName(tomorrow)} ${Formatters.date(tomorrow)}'),
      findsOneWidget,
    );
  });

  testWidgets('"no tasks" sits in the middle of the room under the days', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _pump(tester, WeekStrip.firstDay());
    final heading = tester.getRect(find.text('اليوم'));
    final message = tester.getRect(find.text('لا توجد مهام في هذا اليوم'));
    final button = tester.getRect(find.text('أضف مهمة'));
    // The block (image to button) is centred between the heading and the bottom bar's room.
    final blockTop = message.top - 12 - 170 * (844 / 844);
    final above = blockTop - heading.bottom;
    final below = (844 - 90) - button.bottom;
    expect(
      (above - below).abs(),
      lessThan(40),
      reason: 'above $above, below $below',
    );
  });

  testWidgets('task cards: overdue says so, done says done', (tester) async {
    final today = WeekStrip.firstDay();
    await _pump(
      tester,
      today,
      list: [
        StudyTask(
          id: 1,
          title: 'مراجعة المحاضرة',
          description: 'الفصل الأول',
          // Today, 00:01: already past.
          scheduledAt: today.add(const Duration(minutes: 1)),
        ),
        StudyTask(
          id: 2,
          title: 'حل الاختبار',
          description: '',
          scheduledAt: today.add(const Duration(hours: 23, minutes: 59)),
          isCompleted: true,
        ),
      ],
    );
    expect(find.text('انتهى الوقت'), findsOneWidget);
    expect(
      find.text('تمت'),
      findsNothing,
      reason: 'done shows on the button, no chip',
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('00:00:00'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the three dots open edit / delete; delete asks first, then deletes',
    (tester) async {
      final today = WeekStrip.firstDay();
      final task = StudyTask(
        id: 7,
        title: 'مراجعة المحاضرة',
        description: '',
        scheduledAt: today.add(const Duration(hours: 23)),
        remindAt: today.add(const Duration(hours: 22, minutes: 45)),
        isCompleted: true,
      );
      final cubit = await _pump(tester, today, list: [task]);
      when(() => cubit.delete(task)).thenAnswer((_) async => null);

      // No reminder chip, and a done title is not struck through.
      expect(find.textContaining('قبل'), findsNothing);
      final title = tester.widget<Text>(find.text('مراجعة المحاضرة'));
      expect(title.style?.decoration, isNot(TextDecoration.lineThrough));

      await tester.tap(find.byTooltip('خيارات'));
      await tester.pumpAndSettle();
      expect(find.text('تعديل'), findsOneWidget);
      await tester.tap(find.text('حذف'));
      await tester.pumpAndSettle();

      // The confirm dialog, then the delete.
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('حذف'),
        ),
      );
      await tester.pumpAndSettle();
      verify(() => cubit.delete(task)).called(1);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
}
