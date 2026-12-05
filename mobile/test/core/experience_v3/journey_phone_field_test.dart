import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/phone/phone_number_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// D75: the number reads in threes as it is typed, and a fix in its middle
// keeps the caret where the finger is.
void main() {
  Future<TextEditingController> pump(WidgetTester tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: JourneyPhoneField(controller: controller)),
        ),
      ),
    );
    return controller;
  }

  testWidgets('a local number reads 777 123 456', (tester) async {
    final controller = await pump(tester);
    await tester.enterText(find.byType(TextField), '777123456');
    expect(controller.text, '777 123 456');
  });

  testWidgets('a digit typed in the middle keeps the caret after it', (
    tester,
  ) async {
    final controller = await pump(tester);
    await tester.enterText(find.byType(TextField), '77712345');
    expect(controller.text, '777 123 45');
    // Type «9» after the fourth digit («7771|2345»).
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '777 1923 45',
        selection: TextSelection.collapsed(offset: 6),
      ),
    );
    await tester.pump();
    expect(controller.text, '777 192 345');
    expect(controller.selection.baseOffset, 6);
  });

  testWidgets('backspace just after a group space takes the digit before it', (
    tester,
  ) async {
    final controller = await pump(tester);
    await tester.enterText(find.byType(TextField), '777123');
    expect(controller.text, '777 123');
    // The caret after the space («777 |123»), backspace removes the space.
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '777 123',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    await tester.pump();
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '777123',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await tester.pump();
    expect(controller.text, '771 23');
    expect(controller.selection.baseOffset, 2);
  });

  testWidgets('a Yemeni number pasted with its code loses the code', (
    tester,
  ) async {
    // The field already shows +967; it read «+967 +967777123456».
    final controller = await pump(tester);
    await tester.enterText(find.byType(TextField), '+967777123456');
    expect(controller.text, '777 123 456');
    await tester.enterText(find.byType(TextField), '00967777123456');
    expect(controller.text, '777 123 456');
    // Longer than the field's 16 with its spaces: the code goes first, so
    // the last digit is kept.
    await tester.enterText(find.byType(TextField), '00 967 777 123 456');
    expect(controller.text, '777 123 456');
    await tester.enterText(find.byType(TextField), '٠٠٩٦٧٧٧٧١٢٣٤٥٦');
    expect(controller.text, '٧٧٧ ١٢٣ ٤٥٦');
  });

  testWidgets('any other number with a code is left as typed', (tester) async {
    final controller = await pump(tester);
    await tester.enterText(find.byType(TextField), '+966501234567');
    expect(controller.text, '+966501234567');
  });

  // D158: a number of any country is taken, written the way it is read
  // out. The field cut it at 16 characters: «00966 50 123 4567» lost its
  // last digit, and a 15-digit number after «00» could never be typed.
  testWidgets('a number of another country is never cut short', (tester) async {
    final controller = await pump(tester);
    for (final (typed, e164) in [
      ('00966 50 123 4567', '+966501234567'),
      ('+44 7911 123 456', '+447911123456'),
      ('00 971 50 123 4567', '+971501234567'),
      ('00123456789012345', '+123456789012345'),
    ]) {
      await tester.enterText(find.byType(TextField), typed);
      expect(controller.text, typed);
      expect(PhoneNumberUtils.normalizeYemeni(controller.text), e164);
    }
  });
}
