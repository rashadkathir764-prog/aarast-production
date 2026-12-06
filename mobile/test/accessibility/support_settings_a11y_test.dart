import 'dart:ui' show SemanticsAction;

import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_settings_screen.dart';
import 'package:aarast_mobile/features/support/screens/support_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../features/provider_portal/provider_profile_test.dart' show ProfileApi;
import '../support/notification_settings_harness.dart';
import 'a11y_support.dart';

// The help screen for each role (owner, participant, provider with and
// without operations) and the new «المساعدة» row of the provider's settings.

void main() {
  final roles = <String, SupportScreen>{
    'support-owner': const SupportScreen(whatsAppOverride: '967777000000'),
    'support-owner-no-whatsapp': const SupportScreen(whatsAppOverride: ''),
    'support-participant': const SupportScreen(
      whatsAppOverride: '967777000000',
      isParticipant: true,
    ),
    'support-provider-pending': const SupportScreen(
      whatsAppOverride: '967777000000',
      isProvider: true,
    ),
    'support-provider-active': const SupportScreen(
      whatsAppOverride: '967777000000',
      isProvider: true,
      canUseProviderOperations: true,
    ),
  };

  for (final scale in a11yScales) {
    for (final entry in roles.entries) {
      testWidgets('${entry.key}, scale $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          phoneSize(tester);
          await tester.pumpWidget(a11yApp(home: entry.value, scale: scale));
          await tester.pumpAndSettle();
          final failures = await runGuidelines(tester, entry.key, scale);
          // Open the first question: the answer is read, not only drawn.
          final question = find
              .byWidgetPredicate((w) => w.runtimeType.toString() == '_Question')
              .first;
          await tester.ensureVisible(question);
          await tester.tap(question);
          await tester.pumpAndSettle();
          failures.addAll(
            await runGuidelines(tester, '${entry.key}-open', scale),
          );
          expect(failures, isEmpty, reason: failures.join('\n'));
        } finally {
          semantics.dispose();
        }
      });
    }

    testWidgets('provider settings with the help row, scale $scale', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        phoneSize(tester);
        final world = await NotificationSettingsWorld.create(
          owner: false,
          provider: true,
        );
        final dashboard = ProviderDashboardProvider(ProfileApi());
        addTearDown(dashboard.dispose);
        await dashboard.loadDashboard();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ...world.providers,
              ChangeNotifierProvider<ProviderDashboardProvider>.value(
                value: dashboard,
              ),
            ],
            child: a11yApp(home: const ProviderSettingsScreen(), scale: scale),
          ),
        );
        await tester.pumpAndSettle();
        final help = find.byKey(const Key('provider-settings-support'));
        await tester.scrollUntilVisible(help, 200);
        await tester.pumpAndSettle();
        // The row is one control that says its name and its line.
        final node = tester.getSemantics(help);
        // ignore: avoid_print
        print('A11Y help row label @$scale: «${node.label}»');
        expect(node.label, contains('المساعدة'));
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        expect(
          tester.getSize(help).height,
          greaterThanOrEqualTo(48),
          reason: 'the help row is at least 48 high',
        );
        final failures = await runGuidelines(
          tester,
          'provider-settings-help-row',
          scale,
        );
        expect(failures, isEmpty, reason: failures.join('\n'));
        expect(AppRouter.supportFromProviderSettings, isNotEmpty);
      } finally {
        semantics.dispose();
      }
    });
  }
}
