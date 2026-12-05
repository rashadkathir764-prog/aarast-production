import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/phone/phone_number_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// D158: every valid international number; the phone field picks the
// country (Yemen first) and its code. The screens read one value from the
// field's controller: a Yemeni number as typed, any other with its code.

Future<TextEditingController> _pump(
  WidgetTester tester, {
  String text = '',
}) async {
  final controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: JourneyPhoneField(controller: controller)),
      ),
    ),
  );
  await tester.pump();
  return controller;
}

Finder get _input => find.byKey(const ValueKey('journey-phone-input'));
Finder get _country => find.byKey(const ValueKey('journey-phone-country'));

void main() {
  testWidgets('Yemen first: «+967» and the number as typed', (tester) async {
    final controller = await _pump(tester);
    expect(
      find.descendant(of: _country, matching: find.text('+967')),
      findsOneWidget,
    );
    await tester.enterText(_input, '777000101');
    // As the field always gave it: grouped as it is read.
    expect(controller.text, '777 000 101');
    expect(
      PhoneNumberUtils.analyze(controller.text).normalizedPhone,
      '+967777000101',
    );
  });

  testWidgets('another country is picked, and its code leads the number', (
    tester,
  ) async {
    final controller = await _pump(tester);
    await tester.tap(_country);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('journey-phone-country-966')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: _country, matching: find.text('+966')),
      findsOneWidget,
    );
    await tester.enterText(_input, '512345678');
    expect(controller.text, '+966512345678');
    final analysis = PhoneNumberUtils.analyze(controller.text);
    expect(analysis.isValid, isTrue);
    expect(analysis.normalizedPhone, '+966512345678');
  });

  testWidgets('a number kept with its code opens on its country', (
    tester,
  ) async {
    await _pump(tester, text: '+447700900123');
    expect(
      find.descendant(of: _country, matching: find.text('+44')),
      findsOneWidget,
    );
    expect(find.text('7700900123'), findsOneWidget);
  });

  testWidgets('back to Yemen drops the other code', (tester) async {
    final controller = await _pump(tester, text: '+966512345678');
    await tester.tap(_country);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('journey-phone-country-967')));
    await tester.pumpAndSettle();
    await tester.enterText(_input, '777000101');
    expect(controller.text, '777 000 101');
  });

  testWidgets('the picker is read aloud with the country', (tester) async {
    await _pump(tester);
    expect(tester.getSemantics(_country).label, contains('اليمن'));
  });
}
