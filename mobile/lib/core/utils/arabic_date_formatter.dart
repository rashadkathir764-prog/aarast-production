const _arabicMonths = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const _arabicWeekdays = <String>[
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// «الخميس 21 يناير 2027», or «21 يناير 2027» without [includeWeekday]:
/// the one date format (LANGUAGE.md §4.7), the weekday before the day with
/// no comma between them.
String formatArabicDate(DateTime date, {bool includeWeekday = true}) {
  final month = _arabicMonths[date.month - 1];
  final core = '${date.day} $month ${date.year}';
  if (!includeWeekday) return core;
  return '${_arabicWeekdays[date.weekday - 1]} $core';
}

String formatArabicCompactDate(DateTime date) {
  return formatArabicDate(date, includeWeekday: false);
}

/// «يناير».
String arabicMonthName(int month) => _arabicMonths[month - 1];

/// «نوفمبر», or «نوفمبر 2027» when the month is not in [thisYear]: a bare
/// month name reads as the nearest one.
String arabicMonthInYear(DateTime month, {required int thisYear}) =>
    month.year == thisYear
    ? arabicMonthName(month.month)
    : '${arabicMonthName(month.month)} ${month.year}';

/// «21 يناير».
String formatArabicDayMonth(DateTime date) =>
    '${date.day} ${_arabicMonths[date.month - 1]}';

/// When something happened, as a person says it: «اليوم», «أمس», or
/// «21 يناير» further back. [at] is turned to the phone's day; [now] is the
/// app's clock. One implementation for every «طلبت … / وصلت … / ألغاه …».
/// It names a past moment: a server clock a little ahead of the phone's
/// still reads «اليوم».
String arabicWhenDay(DateTime at, DateTime now) {
  final local = at.toLocal();
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;
  if (days <= 0) return 'اليوم';
  if (days == 1) return 'أمس';
  return formatArabicDayMonth(local);
}

/// NEW-993: an hour as people say it, one set of words for the whole app:
/// «10 صباحًا», «4:30 عصرًا», «9 مساءً», «1:15 ليلًا», and midnight itself
/// «منتصف الليل». The minutes show only when they are not on the hour.
String arabicClock(DateTime at) {
  final hour = at.hour;
  if (hour == 0 && at.minute == 0) return 'منتصف الليل';
  final part = switch (hour) {
    < 4 => 'ليلًا',
    < 12 => 'صباحًا',
    < 15 => 'ظهرًا',
    < 18 => 'عصرًا',
    _ => 'مساءً',
  };
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  final minute = at.minute == 0
      ? ''
      : ':${at.minute.toString().padLeft(2, '0')}';
  return '$twelve$minute $part';
}

/// «الخميس».
String formatArabicWeekday(DateTime date) => _arabicWeekdays[date.weekday - 1];

/// «الخميس 21 يناير», the way the journey names a wedding day.
String formatArabicWeekdayDayMonth(DateTime date) =>
    '${_arabicWeekdays[date.weekday - 1]} ${formatArabicDayMonth(date)}';
