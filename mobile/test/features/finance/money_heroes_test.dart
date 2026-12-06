import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:aarast_mobile/features/finance/widgets/money_heroes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The money heroes read the one server picture (C2); these hold the words
// each says against the figures the server sent.

Future<void> _pump(WidgetTester tester, Widget Function(BuildContext) hero) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      home: JourneyProfileScope(
        profile: JourneyProfile.groom,
        child: Scaffold(body: Builder(builder: hero)),
      ),
    ),
  );
}

void main() {
  // Review 2026-12-06 (MODEL R3): with no source recorded the server sends
  // no verdict while something is on him. A groom whose whole mahr is
  // deferred after the wedding owes nothing before it; the hero read only
  // that and said «لا شيء عليك» over a 2,000,000 debt.
  testWidgets('a deferred mahr after the wedding and no source asks where '
      'the money comes from, never «لا شيء عليك»', (tester) async {
    final summary = MoneySummary.fromJson({
      'planId': 'plan-1',
      'currency': 'YER',
      'costs': {'total': '2500000', 'paid': '500000', 'outstanding': '2000000'},
      'outstanding': {
        'total': '2000000',
        'owner': '2000000',
        'ownerMahr': '2000000',
        'others': '0',
        'ownerByWedding': '0',
        'ownerAfterWedding': '2000000',
      },
      'funding': {'sourcesCount': 0},
      'coverage': null,
    });
    await _pump(
      tester,
      (context) => moneySummaryHero(context, summary, hidden: false),
    );

    expect(find.textContaining('لا شيء عليك'), findsNothing);
    expect(find.textContaining('سجّل من أين مالك'), findsOneWidget);
  });

  testWidgets('nothing on him at all still reads «لا شيء عليك»', (
    tester,
  ) async {
    final summary = MoneySummary.fromJson({
      'planId': 'plan-1',
      'currency': 'YER',
      'costs': {'total': '500000', 'paid': '500000', 'outstanding': '0'},
      'outstanding': {
        'total': '0',
        'owner': '0',
        'ownerMahr': '0',
        'others': '0',
        'ownerByWedding': '0',
        'ownerAfterWedding': '0',
      },
      'funding': {'sourcesCount': 0},
      'coverage': null,
    });
    await _pump(
      tester,
      (context) => moneySummaryHero(context, summary, hidden: false),
    );

    expect(find.textContaining('لا شيء عليك'), findsOneWidget);
  });
}
