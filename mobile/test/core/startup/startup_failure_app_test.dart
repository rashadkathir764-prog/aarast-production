import 'package:aarast_mobile/core/startup/startup_failure_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// RA-MO-97: when the phone's secure store or its offline database cannot be
// opened at start, the app showed a sentence and nothing to press: a dead
// end on every launch. It offers «جرّب مرة ثانية», and, when the secure
// store is what failed, «ابدأ من جديد» after saying what is lost.

void main() {
  testWidgets('«جرّب مرة ثانية» starts the app again', (tester) async {
    var retries = 0;
    await tester.pumpWidget(StartupFailureApp(onRetry: () async => retries++));
    await tester.pumpAndSettle();

    expect(find.text('لم نتمكن من فتح التطبيق بأمان'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('startup-failure-retry')));
    await tester.pumpAndSettle();
    expect(retries, 1);
    // The database's own failure has no «start over»: nothing to erase.
    expect(find.byKey(const ValueKey('startup-failure-reset')), findsNothing);
  });

  testWidgets('«ابدأ من جديد» says what is lost, and only a yes erases', (
    tester,
  ) async {
    var resets = 0;
    await tester.pumpWidget(
      StartupFailureApp(onRetry: () async {}, onReset: () async => resets++),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('startup-failure-reset')));
    await tester.pumpAndSettle();
    expect(find.textContaining('ما لم يُرسل بعد'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('startup-failure-reset-cancel')),
    );
    await tester.pumpAndSettle();
    expect(resets, 0);

    await tester.tap(find.byKey(const ValueKey('startup-failure-reset')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('startup-failure-reset-confirm')),
    );
    await tester.pumpAndSettle();
    expect(resets, 1);
  });

  testWidgets('a retry that fails again leaves the buttons there', (
    tester,
  ) async {
    await tester.pumpWidget(
      StartupFailureApp(onRetry: () async => throw StateError('still locked')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('startup-failure-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('startup-failure-retry')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
