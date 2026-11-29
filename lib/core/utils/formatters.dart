import 'package:intl/intl.dart';

abstract final class Formatters {
  // Western digits everywhere ("8:30 م", "2026/10/12"): the 'ar' locale would
  // print Arabic-Indic ones, which the app does not use.
  static final _date = DateFormat('yyyy/MM/dd');
  static final _dayName = DateFormat('EEEE', 'ar');
  static final _apiDate = DateFormat('yyyy-MM-dd');

  static String date(DateTime value) => _date.format(value);

  /// "8:30 م": 12-hour time, Western digits, Arabic AM/PM.
  static String time(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${value.hour < 12 ? 'ص' : 'م'}';
  }

  static String dayName(DateTime value) => _dayName.format(value);

  // Levantine month names: the 'ar' locale says "أكتوبر", students say "تشرين الأول".
  static const _months = [
    'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', //
    'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
  ];

  /// Indexed by [DateTime.weekday] - 1 (Monday first). Short enough for a day card.
  static const _shortDays = ['اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];

  static String monthName(DateTime value) => _months[value.month - 1];

  static String shortDayName(DateTime value) => _shortDays[value.weekday - 1];

  /// "الاثنين 12 تشرين الأول 2026": today's date above the day cards.
  static String longDate(DateTime value) => '${dayName(value)} ${value.day} ${monthName(value)} ${value.year}';

  static String apiDate(DateTime value) => _apiDate.format(value);

  static String dateTime(DateTime value) => '${date(value)} • ${time(value)}';

  /// "منذ 5 دقائق" style, for message and note timestamps.
  static String relative(DateTime value, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(value);
    if (diff.inSeconds < 60) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
    return date(value);
  }

  static String countdown(Duration d) {
    if (d.isNegative) return '00:00:00';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }
}
