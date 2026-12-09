import 'package:aarast_mobile/core/diagnostics/diagnostic_report_sender.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/account_contexts/account_contexts_api.dart';
import 'package:aarast_mobile/features/support/screens/support_screen.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('both legal links meet Android touch targets at phone widths', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      for (final width in [320.0, 360.0, 420.0]) {
        await tester.binding.setSurfaceSize(Size(width, 880));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const SupportScreen(whatsAppOverride: ''),
          ),
        );
        await tester.pumpAndSettle();
        for (final key in ['support-privacy-link', 'support-terms-link']) {
          final link = find.byKey(ValueKey(key));
          expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }
    } finally {
      semantics.dispose();
      await tester.binding.setSurfaceSize(null);
    }
  });

  testWidgets('help changes when the selected account context changes', (
    tester,
  ) async {
    final role = ValueNotifier(AccountContextRole.provider);
    addTearDown(role.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ValueListenableBuilder(
          valueListenable: role,
          builder: (context, selected, child) => SupportScreen(
            whatsAppOverride: '',
            isProvider: selected == AccountContextRole.provider,
            isParticipant: selected == AccountContextRole.contributor,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('كيف أتابع طلب الانضمام؟'), findsOneWidget);
    expect(find.textContaining('أجّلت العرس'), findsNothing);

    role.value = AccountContextRole.contributor;
    await tester.pumpAndSettle();
    expect(find.text('أين أجد الخطط التي أشارك فيها؟'), findsOneWidget);
    expect(find.text('كيف أتابع طلب الانضمام؟'), findsNothing);
    expect(find.textContaining('أجّلت العرس'), findsNothing);

    role.value = AccountContextRole.owner;
    await tester.pumpAndSettle();
    expect(find.textContaining('أجّلت العرس'), findsOneWidget);
    expect(find.text('أين أجد الخطط التي أشارك فيها؟'), findsNothing);
  });
  // g10 (D26): WhatsApp, the five questions, privacy and terms.
  testWidgets('g10 answers the common questions in place', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const SupportScreen(whatsAppOverride: '+967777000111'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('المساعدة'), findsOneWidget);
    expect(find.text('راسلنا على واتساب'), findsOneWidget);
    expect(find.textContaining('777 000 111'), findsOneWidget);
    expect(find.text('أسئلة شائعة'), findsOneWidget);
    // V1 checklist 6.3: the published policy and terms are one tap away.
    expect(find.byKey(const Key('support-privacy-link')), findsOneWidget);
    expect(find.byKey(const Key('support-terms-link')), findsOneWidget);
    expect(find.textContaining('قناة الدعم ستظهر هنا'), findsNothing);
    // A closed question sits on its icon's middle; it stood at the top
    // with an empty line under it (walk 2026-12-09).
    final question = find.text('هل يحوّل أعرست المال؟');
    final icon = find.descendant(
      of: find.ancestor(of: question, matching: find.byType(Row)).first,
      matching: find.byIcon(LucideIcons.helpCircle),
    );
    expect(
      (tester.getCenter(question).dy - tester.getCenter(icon).dy).abs(),
      lessThan(1),
    );

    final semantics = tester.ensureSemantics();
    try {
      final answer = find.bySemanticsLabel(RegExp('يسجّل ما دفعته'));
      expect(answer, findsNothing);
      expect(find.textContaining('يسجّل ما دفعته'), findsNothing);
      await tester.tap(find.text('هل يحوّل أعرست المال؟'));
      await tester.pumpAndSettle();
      expect(find.textContaining('يسجّل ما دفعته'), findsOneWidget);
      expect(answer, findsOneWidget);
      expect(find.textContaining('أقساط'), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('g10 leaves WhatsApp out when no number is set', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const SupportScreen(whatsAppOverride: ''),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('support-whatsapp')), findsNothing);
    expect(find.text('أسئلة شائعة'), findsOneWidget);
  });

  testWidgets('diagnostic report requires fresh explicit consent per send', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final service = _FakeDiagnosticReportService();

    await tester.pumpWidget(
      Provider<DiagnosticReportService>.value(
        value: service,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SupportScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('diagnostic-report-send')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('diagnostic-report-send')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('diagnostic-report-consent-dialog')),
      findsOneWidget,
    );
    expect(service.sendCalls, 0);

    await tester.tap(find.byKey(const Key('diagnostic-report-cancel')));
    await tester.pumpAndSettle();
    expect(service.sendCalls, 0);

    await tester.tap(find.byKey(const Key('diagnostic-report-send')));
    await tester.pumpAndSettle();
    expect(service.sendCalls, 0);

    await tester.tap(find.byKey(const Key('diagnostic-report-confirm')));
    await tester.pumpAndSettle();

    expect(service.sendCalls, 1);
    expect(find.text('وصل التقرير، شكرًا لك.'), findsOneWidget);
  });
}

final class _FakeDiagnosticReportService implements DiagnosticReportService {
  int sendCalls = 0;

  @override
  bool get isAvailable => true;

  @override
  Future<DiagnosticReportSendResult> send() async {
    sendCalls += 1;
    return DiagnosticReportSendResult.sent;
  }
}
