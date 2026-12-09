import 'package:aarast_mobile/core/utils/arabic_date_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

// NEW-993: one set of hour words for the whole app. The participants' log
// read «12:00 الليل», the provider's screens «11:59 مساءً» and the reminders
// «4 ظهرًا» for the hour the provider read «4 عصرًا».
void main() {
  test('an hour is said as people say it, in one set of words', () {
    String at(int hour, [int minute = 0]) =>
        arabicClock(DateTime(2026, 12, 9, hour, minute));
    expect(at(0), 'منتصف الليل');
    expect(at(0, 30), '12:30 ليلًا');
    expect(at(3, 5), '3:05 ليلًا');
    expect(at(9), '9 صباحًا');
    expect(at(12), '12 ظهرًا');
    expect(at(16), '4 عصرًا');
    expect(at(21), '9 مساءً');
    expect(at(23, 59), '11:59 مساءً');
  });
}
