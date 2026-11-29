import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:med_team2/core/state/resource_cubit.dart';
import 'package:med_team2/core/utils/formatters.dart';
import 'package:med_team2/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:med_team2/features/tasks/presentation/widgets/week_strip.dart';
import 'package:mocktail/mocktail.dart';

class _Tasks extends MockCubit<TasksState> implements TasksCubit {}

void main() {
  test('today heading and short day names', () async {
    await initializeDateFormatting('ar');
    expect(Formatters.longDate(DateTime(2026, 10, 12)), 'الاثنين 12 تشرين الأول 2026');
    expect(Formatters.longDate(DateTime(2026, 5, 18)), 'الاثنين 18 أيار 2026');
    expect(Formatters.shortDayName(DateTime(2026, 10, 12)), 'اثنين');
    expect(Formatters.shortDayName(DateTime(2026, 10, 17)), 'سبت');
  });

  for (final (width, height, textScale) in [
    (390.0, 844.0, 1.0),
    (360.0, 740.0, 1.0),
    (360.0, 740.0, 1.4),
  ]) {
    testWidgets('day cards at ${width}x$height, text x$textScale: no overflow, scroll sideways to the last day',
        (tester) async {
      tester.view.physicalSize = Size(width * 3, height * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final today = WeekStrip.firstDay();
      final cubit = _Tasks();
      when(() => cubit.state).thenReturn(TasksState(status: LoadStatus.success));

      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: BlocProvider<TasksCubit>.value(value: cubit, child: const WeekStrip()),
              ),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull, reason: 'no overflow at ${width}x$height, text x$textScale');

      final lastDay = Formatters.shortDayName(today.add(const Duration(days: 6)));
      await tester.scrollUntilVisible(find.text(lastDay), 60, scrollable: find.byType(Scrollable));
      expect(find.text(lastDay), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
