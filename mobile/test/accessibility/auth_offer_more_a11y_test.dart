import 'dart:typed_data';
import 'dart:ui' show SemanticsAction;

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/preferences/device_preferences.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/screens/otp_screen.dart';
import 'package:aarast_mobile/features/auth/screens/provider_register_screen.dart';
import 'package:aarast_mobile/features/more/screens/more_screen.dart';
import 'package:aarast_mobile/features/onboarding/data/guest_onboarding_storage.dart';
import 'package:aarast_mobile/features/provider_portal/widgets/provider_offer_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'a11y_support.dart';

// Provider register (p01), the code screen for a provider, the offer lines
// of a quote offer and the account screen's avatar button.

void main() {
  for (final scale in a11yScales) {
    testWidgets('canary: a 20 point button fails the tap target guideline', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        phoneSize(tester);
        await tester.pumpWidget(
          a11yApp(
            scale: scale,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(40),
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    minimumSize: const Size(20, 20),
                    maximumSize: const Size(20, 20),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('ص'),
                ),
              ),
            ),
          ),
        );
        final failures = await runGuidelines(tester, 'canary', scale);
        expect(
          failures.where((each) => each.contains('androidTapTarget')),
          isNotEmpty,
          reason: 'the harness must be able to see a failure',
        );
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('provider register p01, scale $scale', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        phoneSize(tester);
        final auth = await _auth();
        addTearDown(auth.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: auth,
            child: a11yApp(scale: scale, home: const ProviderRegisterScreen()),
          ),
        );
        await tester.pumpAndSettle();
        final failures = await runGuidelines(
          tester,
          'provider-register',
          scale,
        );
        // NEW-965: the steps' count read from the application's own list.
        // D194 added the password field above them; built when scrolled to.
        expect(
          find.text('بعد رمز واتساب، 5 خطوات', skipOffstage: false),
          findsOneWidget,
        );
        expect(failures, isEmpty, reason: failures.join('\n'));
      } finally {
        semantics.dispose();
      }
    });

    for (final purpose in ['REGISTER', 'VERIFY_PHONE']) {
      testWidgets('otp screen $purpose for a provider, scale $scale', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        try {
          phoneSize(tester);
          final auth = await _auth();
          addTearDown(auth.dispose);
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthController>.value(
              value: auth,
              child: a11yApp(
                scale: scale,
                home: OtpScreen(
                  phone: '+967773210455',
                  purpose: purpose,
                  successLocation: '/provider/apply',
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          final failures = await runGuidelines(tester, 'otp-$purpose', scale);
          if (purpose == 'REGISTER') {
            expect(
              find.text('بعد الرمز: طلب الانضمام، 5 خطوات.'),
              findsOneWidget,
            );
          }
          // Tear the tree down so the resend timer is cancelled.
          await tester.pumpWidget(const SizedBox.shrink());
          expect(failures, isEmpty, reason: failures.join('\n'));
        } finally {
          semantics.dispose();
        }
      });
    }

    // The full tap-target guidelines over this editor fail today, on BEFORE
    // 05b3ca83c as well (the inner text fields are 22 to 28 points high for a
    // screen reader): NEW-949. That case is kept out of the suite, never as a
    // skipped test; it comes back failing first with its fix
    // (docs/closure/evidence/codex-android-2026-12-05/a11y/).

    testWidgets('provider offer lines: the line field says what to type, '
        'scale $scale', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        phoneSize(tester);
        await tester.pumpWidget(
          a11yApp(
            scale: scale,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ProviderOfferLinesEditor(
                  lines: const [],
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        const words = {
          'INCLUDED': 'ما يشمله السعر',
          'EXCLUDED': 'ما لا يشمله السعر',
          'EXTRA': 'اسم الإضافة',
        };
        for (final entry in words.entries) {
          await tester.tap(
            find.byKey(Key('provider-offer-line-kind-${entry.key}')),
          );
          await tester.pumpAndSettle();
          expect(find.text(entry.value), findsOneWidget);
          // The visible label is its own node; the field node itself has no
          // name (JourneyTextField's pattern, the same on BEFORE): NEW-949.
          expect(
            find.bySemanticsLabel(entry.value),
            findsOneWidget,
            reason: 'the visible label is read as a node',
          );
        }
        // The chips and «إضافة السطر» reach 48 points.
        for (final key in [
          'provider-offer-line-kind-INCLUDED',
          'provider-offer-line-kind-EXCLUDED',
          'provider-offer-line-kind-EXTRA',
          'provider-offer-line-add',
        ]) {
          expect(
            tester.getSize(find.byKey(Key(key))).height,
            greaterThanOrEqualTo(48),
            reason: key,
          );
        }
      } finally {
        semantics.dispose();
      }
    });

    // The avatar button alone. The full guidelines over the account screen
    // fail today, on BEFORE 05b3ca83c as well (four settings rows carry an
    // unlabeled tappable wrapper node): NEW-950. That case is kept out of the
    // suite, never as a skipped test; it comes back failing first with its fix.
    testWidgets(
      'account screen avatar button, scale $scale',
      (tester) async => _avatarCase(tester, scale),
    );
  }
}

Future<void> _avatarCase(WidgetTester tester, double scale) async {
  {
    {
      final semantics = tester.ensureSemantics();
      try {
        phoneSize(tester);
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final storage = _SignedInStorage(preferences);
        final repository = _MoreRepository(storage);
        final auth = AuthController(repository);
        addTearDown(auth.dispose);
        await auth.restoreSession();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AuthStorage>.value(value: storage),
              Provider<AuthRepository>.value(value: repository),
              Provider<GuestOnboardingStorage>.value(
                value: GuestOnboardingStorage(preferences),
              ),
              ChangeNotifierProvider<AuthController>.value(value: auth),
              ChangeNotifierProvider<DevicePreferences>.value(
                value: DevicePreferences(preferences),
              ),
            ],
            child: a11yApp(scale: scale, home: const MoreScreen()),
          ),
        );
        for (var i = 0; i < 6; i += 1) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final avatar = find.byKey(const ValueKey('account-avatar'));
        final node = tester.getSemantics(avatar);
        expect(node.label, 'تعديل صورة الحساب');
        // One announcement, not the name twice (label and tooltip).
        expect(node.tooltip, isEmpty);
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        expect(
          tester.getSize(avatar).shortestSide,
          greaterThanOrEqualTo(48),
          reason: 'the avatar button is at least 48 points',
        );
        // The photo button reads before the phone number it sits beside, and
        // sits at the right edge in RTL.
        expect(tester.getTopRight(avatar).dx, greaterThan(180));
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        semantics.dispose();
      }
    }
  }
}

Future<AuthController> _auth() async {
  SharedPreferences.setMockInitialValues({});
  final storage = AuthStorage(await SharedPreferences.getInstance());
  return AuthController(
    AuthRepository(ApiClient(tokenProvider: storage.readAccessToken), storage),
  );
}

class _SignedInStorage extends AuthStorage {
  _SignedInStorage(super.preferences);

  @override
  Future<String?> readAccessToken() async => 'token';
}

class _MoreRepository extends AuthRepository {
  _MoreRepository(AuthStorage storage)
    : super(ApiClient(tokenProvider: () async => 'token'), storage);

  static const _user = SafeUser(
    id: 'u1',
    name: 'رشاد',
    role: 'USER',
    status: 'ACTIVE',
    phone: '+967777000000',
  );

  @override
  Future<String?> readAccessToken() async => 'token';

  @override
  SafeUser? readCachedUser() => _user;

  @override
  Future<SafeUser> me() async => _user;

  @override
  Future<SafeUser> updateAvatar({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async => _user;
}
