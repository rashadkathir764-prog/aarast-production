import 'package:aarast_mobile/features/auth/widgets/keep_visible_while_typing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// D139: the sign-in forms keep their main button under the field. A
// Scaffold that resizes for the keyboard hides the keyboard from its body's
// MediaQuery, so the button stayed under the keyboard on a phone
// («أرسل الرمز» hidden while typing the number, 2026-12-06).
void main() {
  testWidgets('the button under the field comes into view when the keyboard '
      'rises', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: true,
          body: ListView(
            children: [
              const SizedBox(height: 440),
              const TextField(),
              const SizedBox(height: 60),
              KeepVisibleWhileTyping(
                child: ElevatedButton(
                  onPressed: () {},
                  child: const Text('أرسل الرمز'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // 640 high: the button sits near the bottom, inside.
    expect(tester.getRect(find.text('أرسل الرمز')).bottom, lessThan(640));

    // The keyboard takes the lower 280 of the 640.
    tester.view.viewInsets = const FakeViewPadding(bottom: 840);
    await tester.pumpAndSettle();

    expect(find.text('أرسل الرمز'), findsOneWidget);
    expect(
      tester.getRect(find.byType(ElevatedButton)).bottom,
      lessThanOrEqualTo(640 - 280),
    );
  });
}
