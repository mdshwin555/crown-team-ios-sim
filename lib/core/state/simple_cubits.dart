import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/app_prefs.dart';

/// Light/dark/system, persisted.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._prefs) : super(_parse(_prefs.themeMode));

  final AppPrefs _prefs;

  static ThemeMode _parse(String value) => switch (value) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };

  Future<void> setMode(ThemeMode mode) async {
    emit(mode);
    await _prefs.setThemeMode(mode.name);
  }
}

/// Ticks once a second; drives countdowns without stateful widgets.
class ClockCubit extends Cubit<DateTime> {
  ClockCubit() : super(DateTime.now()) {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => emit(DateTime.now()));
  }

  late final Timer _timer;

  @override
  Future<void> close() {
    _timer.cancel();
    return super.close();
  }
}

/// Current page of the onboarding pager (owns the PageController).
class OnboardingCubit extends Cubit<int> {
  OnboardingCubit() : super(0);

  static const int pageCount = 3;
  final PageController pageController = PageController();

  bool get isLast => state == pageCount - 1;

  void onPageChanged(int page) => emit(page);

  void next() => pageController.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);

  void previous() => pageController.previousPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);

  @override
  Future<void> close() {
    pageController.dispose();
    return super.close();
  }
}
