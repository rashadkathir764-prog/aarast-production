import 'package:aarast_mobile/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The home's mahr card: 2,960,000 of 3 million read «سلّمت 3 من 3 مليون»,
  // as if it were all handed over while 40,000 is left. D173: every amount
  // is whole, so it never can.
  test('what was handed over never reads as the whole while some is left', () {
    expect(mahrHomeWords(2960000), '2,960,000');
    expect(mahrHomeWords(3000000), '3,000,000');
    expect(mahrHomeWords(2000000), '2,000,000');
    expect(mahrHomeWords(500000), '500,000');
  });
}
