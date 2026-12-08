import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/phone/phone_countries.dart';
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
    await tester.tap(find.byKey(const ValueKey('journey-phone-country-SA')));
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
    await tester.tap(find.byKey(const ValueKey('journey-phone-country-YE')));
    await tester.pumpAndSettle();
    await tester.enterText(_input, '777000101');
    expect(controller.text, '777 000 101');
  });

  testWidgets('every country is found by its name or code', (tester) async {
    await _pump(tester);
    await tester.tap(_country);
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('journey-phone-country-search'));
    await tester.enterText(
      find.descendant(of: search, matching: find.byType(EditableText)),
      'موريتانيا',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('journey-phone-country-MR')), findsOne);
    expect(find.byKey(const ValueKey('journey-phone-country-YE')), findsNothing);

    await tester.enterText(
      find.descendant(of: search, matching: find.byType(EditableText)),
      '+1',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('journey-phone-country-US')), findsOne);
    expect(find.byKey(const ValueKey('journey-phone-country-CA')), findsOne);
  });

  test('a shared code opens on its main country; the list is whole', () {
    expect(phoneCountryOf('15551234567')?.iso, 'US');
    expect(phoneCountryOf('447700900123')?.iso, 'GB');
    expect(phoneCountryOf('79161234567')?.iso, 'RU');
    expect(phoneCountryOf('249912345678')?.iso, 'SD');
    expect(phoneCountries.length, greaterThan(230));
    final isos = phoneCountries.map((c) => c.iso).toList();
    expect(isos.toSet().length, isos.length);
    // The 22 Arab League members lead the list, Yemen first.
    expect(isos.first, 'YE');
    expect(searchPhoneCountries('الامارات').single.iso, 'AE');
  });

  testWidgets('the picker is read aloud with the country', (tester) async {
    await _pump(tester);
    expect(tester.getSemantics(_country).label, contains('اليمن'));
  });
}
