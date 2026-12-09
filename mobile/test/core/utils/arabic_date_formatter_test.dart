import 'package:aarast_mobile/core/utils/arabic_date_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Arabic date formatter', () {
    test('formats compact Arabic date with month names', () {
      expect(formatArabicCompactDate(DateTime(2026, 12, 28)), '28 ديسمبر 2026');
    });

    test('formats full Arabic date with weekday by default', () {
      // LANGUAGE.md §4.7: «الخميس 21 يناير», no comma after the weekday.
      expect(
        formatArabicDate(DateTime(2026, 12, 28)),
        'الاثنين 28 ديسمبر 2026',
      );
      expect(
        formatArabicWeekdayDayMonth(DateTime(2027, 1, 21)),
        'الخميس 21 يناير',
      );
    });

    test('can omit weekday for dense cards', () {
      expect(
        formatArabicDate(DateTime(2026, 12, 28), includeWeekday: false),
        '28 ديسمبر 2026',
      );
    });

    // One clock for every time the app shows: chat read «20:00» while the
    // log beside it read «3:00 الليل» (bride walk, 2026-12-10).
    test('a time reads as a person says it, on a twelve-hour clock', () {
      expect(formatArabicClock(DateTime(2026, 8, 2, 20)), '8:00 المساء');
      expect(formatArabicClock(DateTime(2026, 8, 2, 2)), '2:00 الليل');
      expect(formatArabicClock(DateTime(2026, 8, 2, 0, 5)), '12:05 الليل');
      expect(formatArabicClock(DateTime(2026, 8, 2, 6)), '6:00 الصباح');
      expect(formatArabicClock(DateTime(2026, 8, 2, 12, 30)), '12:30 الظهر');
      expect(formatArabicClock(DateTime(2026, 8, 2, 16)), '4:00 العصر');
    });
  });
}
