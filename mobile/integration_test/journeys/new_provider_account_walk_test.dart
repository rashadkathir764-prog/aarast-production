import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/journey_harness.dart';

// D139: a provider's own account. The number and its WhatsApp code come
// first, as before; the other ways in sit under «أو», and only those this
// phone can run show. The walk runs on Windows, where neither Google nor
// Apple runs, so neither shows, and nothing says «غير متاح».
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a new provider registers by phone, other ways under «أو»', (
    tester,
  ) async {
    final walk = JourneyWalk(tester, 'new_provider_account');
    final stamp = DateTime.now().millisecondsSinceEpoch % 10000000;
    final phone = '77${stamp.toString().padLeft(7, '0')}';
    await walk.boot();

    await walk.step('register', 'حساب المزوّد برقمه', () async {
      await walk.tapKey('door-provider');
      walk.expectSee('استقبال طلبات العرسان');
      expect(find.textContaining('غير متاح'), findsNothing);
      expect(find.byKey(const Key('sign-in-apple')), findsNothing);
      expect(find.byKey(const Key('sign-in-google')), findsNothing);
    });

    await walk.step('registration', 'إنشاء حساب مزوّد برقم جديد', () async {
      await tester.enterText(find.byType(EditableText).at(0), 'مزوّد تجربة');
      await tester.enterText(find.byType(EditableText).at(1), phone);
      // D194: a new account sets its password at sign-up.
      await tester.enterText(
        find.byKey(const Key('provider-register-password')),
        'walk-provider-2026',
      );
      await walk.tapKey('provider-register-submit', wait: 4);
    });

    await walk.step('application', 'طلب الانضمام بعد التحقق', () async {
      final field = find.byKey(const Key('otp-code-field'));
      expect(await walk.waitFor(field), isTrue);
      await tester.enterText(field, devOtpCode);
      expect(await walk.waitFor(find.text('طلب الانضمام')), isTrue);
    });

    await walk.finish();
  });
}
