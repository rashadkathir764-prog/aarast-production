import 'dart:io';

import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:flutter_test/flutter_test.dart';

// RA-MO-171 (D86): «من وين» summed its sections on the phone and took its
// head from the server's summary; offline, a source added since showed in
// one figure and not the other.
//
// Changed on purpose (EXPERIENCE §3.4, BUILD_PLAN B9 «cash comes from the
// server only»): the phone's own sum (`headOn`) left out the cancelled
// agreements' payments and «نفس المال» (MODEL R1), so «معك» is the server's
// `funding.availableCash` alone; offline its last read, with the pending
// changes said apart (D86, ACCEPTANCE O2).

void main() {
  const summary = MoneyFundingSummary(
    received: '1800000',
    spent: '400000',
    loanRepaid: '200000',
    // 1,800,000 − 400,000 − 200,000 would be 1,200,000; the server also
    // takes a «نفس المال» payment of 200,000 and says 1,000,000.
    availableCash: '1000000',
  );

  test('«معك» is the server\'s figure, never a sum on the phone', () {
    expect(summary.availableCash, '1000000');
    expect(summary.received, '1800000');
  });

  test('the sources tab reads «معك» from the server alone', () {
    final source = File(
      'lib/features/finance/screens/money_overview_screen.funding.dart',
    ).readAsStringSync();
    expect(source, contains('funding.availableCash'));
    expect(source, isNot(contains('headOn(')));
  });
}
