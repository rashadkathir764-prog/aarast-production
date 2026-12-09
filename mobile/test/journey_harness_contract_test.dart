import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aarast_mobile/core/experience_v3/aarast_journey.dart';
import 'package:aarast_mobile/core/experience_v3/aarast_journey_money_hero.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../integration_test/journeys/support/journey_harness.dart';

void main() {
  testWidgets('offline money must match the actual online figure and unit', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // D176: the money tab's hero is «عليك حتى العرس» and its figure.
    Widget screen(num figure, [String title = 'عليك حتى العرس']) => MaterialApp(
      home: Scaffold(
        body: JourneyMoneyHero(
          key: const ValueKey('money-summary-hero'),
          title: title,
          figure: figure,
          currency: 'YER',
          parts: const [],
          columns: const [],
        ),
      ),
    );
    final walk = JourneyWalk(tester, 'offline-money-contract');
    await tester.pumpWidget(screen(2200000));
    await walk.rememberMoneyHero();
    await walk.expectRememberedMoneyHero();
    await tester.pumpWidget(screen(1600000));
    await expectLater(walk.expectRememberedMoneyHero(), throwsStateError);
    await tester.pumpWidget(screen(2200000, 'عليه حتى العرس'));
    await expectLater(walk.expectRememberedMoneyHero(), throwsStateError);
    await (await SharedPreferences.getInstance()).clear();
    await expectLater(walk.expectRememberedMoneyHero(), throwsStateError);
  });

  testWidgets(
    'a status check belongs to its own surface and rejects a missing surface',
    (tester) async {
      Widget screen({required bool inactiveHall}) => MaterialApp(
        home: Column(
          children: [
            Column(
              key: const ValueKey('hall'),
              children: [
                const Text('صالة الياسمين'),
                if (inactiveHall) const Text('غير مفعّل'),
              ],
            ),
            const Column(children: [Text('مصور الحارة'), Text('غير مفعّل')]),
          ],
        ),
      );
      final walk = JourneyWalk(tester, 'surface-contract');
      final hall = find.byKey(const ValueKey('hall'));
      await tester.pumpWidget(screen(inactiveHall: false));
      expect(walk.expectNotSee('غير مفعّل', within: hall), isTrue);
      await tester.pumpWidget(screen(inactiveHall: true));
      expect(
        () => walk.expectNotSee('غير مفعّل', within: hall),
        throwsStateError,
      );
      expect(
        () => walk.expectNotSee(
          'غير مفعّل',
          within: find.byKey(const ValueKey('missing')),
        ),
        throwsStateError,
      );
    },
  );

  testWidgets(
    'journey text accepts nonbreaking spaces but keeps exact figures',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Text('باقي المهر 1\u00a0مليون\u00a0ر.ي · عليك 1.6\u00a0مليون'),
        ),
      );
      final walk = JourneyWalk(tester, 'text-contract');
      expect(walk.sees('باقي المهر 1 مليون'), isTrue);
      expect(walk.sees('عليك 1.6 مليون'), isTrue);
      expect(walk.sees('عليك 1.7 مليون'), isFalse);
      expect(walk.sees('باقي المهر 2 مليون'), isFalse);
    },
  );

  // RA-TS-24: a field that was not on the screen was typed into the first
  // field that was, and the step passed on the wrong input.
  testWidgets('typing into a field that is not there fails and types nowhere', (
    tester,
  ) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    addTearDown(name.dispose);
    addTearDown(phone.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              JourneyTextField(label: 'الاسم', controller: name),
              JourneyTextField(label: 'الجوال', controller: phone),
            ],
          ),
        ),
      ),
    );
    final walk = JourneyWalk(tester, 'field-contract');

    await walk.enterField('الجوال', '777');
    expect(phone.text, '777');
    expect(name.text, isEmpty);

    // Awaited in place, not inside expectLater: the walk scrolls to look
    // for the field first (2026-12-09), and a drag inside expectLater is a
    // guarded call conflict.
    Object? missing;
    try {
      await walk.enterField('البريد', 'a@b.c');
    } on StateError catch (error) {
      missing = error;
    }
    expect(missing, isA<StateError>());
    expect(name.text, isEmpty);
    expect(phone.text, '777');
  });
}
