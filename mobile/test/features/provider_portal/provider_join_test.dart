import 'dart:typed_data';

import 'package:aarast_mobile/core/media/media_upload_api.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/push/push_lifecycle_bridge.dart';
import 'package:aarast_mobile/core/push/push_notifications_controller.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/account_contexts/providers/account_context_controller.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/provider_portal/data/provider_approval_ledger.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_apply_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account_contexts/account_context_test_data.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';
import '../../support/plugin_like_push_gateway.dart';

// The joining after the account: p02 asks the review team for a listing
// under this phone (B-12); otherwise p03 «نشاطك», p04 «وين تشتغل؟», p06
// «خدمتك وسعرها» and p07 «كذا بيشوفك العرسان» are kept on the phone and sent
// together with the priced service the review needs (F1, B-10).

const _sanaa = MarketplaceCity(id: 'city-sanaa', nameAr: 'صنعاء');
const _photo = ProviderCategory(
  id: 'cat-photo',
  nameAr: 'التصوير',
  slug: 'photography',
);
const _hall = ProviderCategory(
  id: 'cat-hall',
  nameAr: 'صالة',
  slug: 'wedding-halls',
);

const _car = ProviderCategory(
  id: 'cat-car',
  nameAr: 'سيارة',
  slug: 'wedding-car',
);

void main() {
  testWidgets('p03 asks the name and the category, nothing the server lacks', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester);

    expect(find.text('طلب الانضمام'), findsOneWidget);
    expect(find.text('نشاطك'), findsNWidgets(2)); // the step and the title
    expect(find.text('اسم النشاط كما يعرفه الناس'), findsOneWidget);
    expect(find.text('القسم'), findsOneWidget);
    // Dropped until the server has them (B-10, B-14).
    expect(find.text('يخدم مين؟'), findsNothing);
    expect(find.text('شغلك'), findsNothing);
    expect(find.text('طريقتك'), findsNothing);
    expect(find.text('خدماتك'), findsNothing);
    expect(harness.api.applications, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'p05 and p06 guide the current activity after a category change',
    (tester) async {
      await _Harness.pump(tester);
      await _business(tester, categoryId: _hall.id);
      await _where(tester);
      expect(find.textContaining('صور للقاعة وتجهيزاتها'), findsOneWidget);
      await _photos(tester);

      expect(
        find.textContaining('ما مدة الحجز؟ وما تجهيزات القاعة'),
        findsOneWidget,
      );
      expect(find.text('مثلًا: حجز قاعة للزفاف'), findsOneWidget);
      expect(
        find.text('مثلًا: القاعة والكراسي لمدة خمس ساعات'),
        findsOneWidget,
      );
      expect(find.text('مثلًا: صور وفيديو للزفاف'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('provider-apply-service')).first,
        'حجز قاعة',
      );
      await tester.enterText(
        find.byKey(const Key('provider-apply-price')).first,
        '250000',
      );
      await tester.enterText(
        find.byKey(const Key('provider-apply-service-about')).first,
        'خمس ساعات',
      );
      await _returnToCategory(tester);
      await _business(tester, categoryId: _car.id);
      await _where(tester);
      expect(find.textContaining('صور للسيارة'), findsOneWidget);
      expect(find.textContaining('صور للقاعة وتجهيزاتها'), findsNothing);
      expect(find.text('0 من 3'), findsOneWidget);
      await _photos(tester);

      expect(find.textContaining('ما مدة التأجير؟'), findsOneWidget);
      expect(find.text('مثلًا: تأجير سيارة للزفاف'), findsOneWidget);
      expect(find.text('250000'), findsNothing);
      expect(find.text('حجز قاعة'), findsNothing);
      expect(find.text('خمس ساعات'), findsNothing);

      await _returnToCategory(tester);
      expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
      await _business(tester, categoryId: _hall.id);
      await _where(tester);
      expect(find.text('3 من 3'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
      await tester.pumpAndSettle();
      expect(find.text('250000'), findsOneWidget);
      expect(find.text('حجز قاعة'), findsOneWidget);
      expect(find.text('خمس ساعات'), findsOneWidget);
    },
  );

  testWidgets('p03 holds the next step until both are given', (tester) async {
    await _Harness.pump(tester);

    await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
    await tester.pumpAndSettle();
    expect(find.text('اكتب اسم نشاطك'), findsOneWidget);
    expect(find.text('اختر قسمك'), findsOneWidget);
    expect(find.text('أين تعمل؟'), findsNothing);
  });

  testWidgets('the steps are sent together from p07 as one application', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester);

    await _business(tester);
    expect(find.text('أين تعمل؟'), findsOneWidget);
    // p04 keeps the city and the shop; districts and travel are dropped.
    expect(find.text('المناطق اللي تغطيها'), findsNothing);
    expect(find.text('تسافر لمحافظة ثانية؟'), findsNothing);
    await _where(tester, address: 'شارع الزبيري، جنب جولة كنتاكي');

    // p05 (Q-59): three work photos go with the application.
    expect(find.text('صور من أعمالك'), findsOneWidget);
    await _photos(tester);

    // p06 as D41 keeps it: one service with its price, no teams.
    expect(find.text('خدمتك وسعرها'), findsOneWidget);
    expect(
      find.text(
        'ما مدة التصوير؟ وما الذي يتسلّمه العرسان من صور أو فيديو؟ تكفي خدمة واحدة بسعرها للمراجعة.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('فريق'), findsNothing);
    await _service(tester, about: '300 صورة معدّلة وفيلم 10 دقايق');

    expect(find.text('هكذا سيراك العرسان'), findsOneWidget);
    expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
    expect(find.text(facts('التصوير · صنعاء')), findsOneWidget);
    expect(find.text('من 550,000\u00a0ر.ي'), findsOneWidget);
    expect(find.text('نشاطك ومدينتك'), findsOneWidget);
    expect(find.text('مكان المحل'), findsOneWidget);
    expect(find.text('3 صور من أعمالك'), findsOneWidget);
    expect(find.text('صور وفيديو للزفاف'), findsOneWidget);
    expect(
      find.text(
        'بعد الموافقة يمكنك إضافة خدمات أخرى في قسمك. تغيير القسم بعد الموافقة عن طريق الدعم.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('الصور والخدمات الثانية'), findsNothing);
    expect(
      find.text('نراجع طلبك، ويصلك إشعار على جوالك حين نقرر.'),
      findsOneWidget,
    );
    // No promise or figure the server does not keep.
    expect(find.textContaining('يومين'), findsNothing);
    expect(find.textContaining('6 صور'), findsNothing);
    expect(find.textContaining('فرق'), findsNothing);
    expect(find.textContaining('يرفع ظهورك'), findsNothing);
    expect(harness.api.applications, isEmpty);

    await tester.tap(find.byKey(const ValueKey('provider-apply-send')));
    await tester.pumpAndSettle();

    expect(harness.api.applications, [
      ('استوديو ضوء صنعاء', '+967773210455', 'city-sanaa', 'cat-photo'),
    ]);
    expect(harness.api.services, [
      ('صور وفيديو للزفاف', '550000', '300 صورة معدّلة وفيلم 10 دقايق'),
    ]);
    expect(harness.api.photos, [
      [
        'provider-portfolio/user-1/1.jpg',
        'provider-portfolio/user-1/2.jpg',
        'provider-portfolio/user-1/3.jpg',
      ],
    ]);
    expect(harness.api.addresses, ['شارع الزبيري، جنب جولة كنتاكي']);
    expect(harness.auth.refreshes, 1);
    expect(harness.contexts.selectedContext?.isProvider, isTrue);
    expect(find.text('بوابة المزود'), findsOneWidget);
  });

  testWidgets('p05 holds the next step until three photos are up, and a '
      'photo can be taken back (Q-59)', (tester) async {
    final harness = await _Harness.pump(tester);

    await _business(tester);
    await _where(tester);
    expect(find.text('صور من أعمالك'), findsOneWidget);
    expect(find.textContaining('من أعمال نشاطك'), findsOneWidget);
    expect(find.text('0 من 3'), findsOneWidget);
    // Nothing promised the server does not keep: no review duration.
    expect(find.textContaining('يومين'), findsNothing);
    expect(find.textContaining('ساعة'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
    await tester.pumpAndSettle();
    expect(find.text('المتبقي: 3 صور'), findsOneWidget);
    expect(find.text('خدمتك وسعرها'), findsNothing);

    harness.picks.add(2);
    await tester.tap(find.byKey(const Key('provider-apply-photos-add')));
    await tester.pumpAndSettle();
    expect(find.text('2 من 3'), findsOneWidget);
    expect(find.text('المتبقي: صورة واحدة'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
    await tester.pumpAndSettle();
    expect(find.text('خدمتك وسعرها'), findsNothing);

    harness.picks.add(2);
    await tester.tap(find.byKey(const Key('provider-apply-photos-add')));
    await tester.pumpAndSettle();
    expect(find.text('4 صور'), findsOneWidget);
    await tester.tap(
      find.byKey(
        const Key(
          'provider-apply-photo-remove-provider-portfolio/user-1/1.jpg',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 من 3'), findsOneWidget);
    expect(find.textContaining('باقي'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
    await tester.pumpAndSettle();
    expect(find.text('خدمتك وسعرها'), findsOneWidget);
    await _service(tester);
    await tester.tap(find.byKey(const ValueKey('provider-apply-send')));
    await tester.pumpAndSettle();
    expect(harness.api.photos, [
      [
        'provider-portfolio/user-1/2.jpg',
        'provider-portfolio/user-1/3.jpg',
        'provider-portfolio/user-1/4.jpg',
      ],
    ]);
  });

  testWidgets('a server that asks for the photos says so on p07 (Q-59)', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester);
    harness.api.refusePhotos = true;

    await _business(tester);
    await _where(tester);
    await _photos(tester);
    await _service(tester);
    await tester.tap(find.byKey(const ValueKey('provider-apply-send')));
    await tester.pumpAndSettle();

    expect(
      find.text('المراجعة تحتاج إلى 3 صور من أعمالك على الأقل. أضفها ثم أرسل.'),
      findsOneWidget,
    );
    expect(harness.contexts.selectedContext, isNull);
  });

  testWidgets(
    'p06 holds the next step until the service and its price are given',
    (tester) async {
      await _Harness.pump(tester);

      await _business(tester);
      await _where(tester);
      await _photos(tester);
      await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
      await tester.pumpAndSettle();
      expect(find.text('اكتب اسم الخدمة أو المنتج'), findsOneWidget);
      expect(find.text('اكتب سعر خدمتك'), findsOneWidget);
      expect(find.text('هكذا سيراك العرسان'), findsNothing);
    },
  );

  // RA-MO-360 for a provider: no moment ever came to him, so no question,
  // no registration and no push of the team's decision.
  testWidgets('an application sent says on the portal what his alerts are '
      'for, and «اسمح» asks the phone', (tester) async {
    final (push, gateway) = (await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      final gateway = PluginLikePushGateway();
      final push = PushNotificationsController(
        preferences: await SharedPreferences.getInstance(),
        gateway: gateway,
        registrationApi: RecordingPushRegistry(),
      );
      await push.initialize();
      await push.bindAuthenticatedUser(_user.id);
      return (push, gateway);
    }))!;
    addTearDown(push.dispose);
    await _Harness.pump(tester, push: push);

    await _business(tester);
    await _where(tester);
    await _photos(tester);
    await _service(tester);
    await tester.tap(find.byKey(const ValueKey('provider-apply-send')));
    await tester.pumpAndSettle();
    // The phone's answer about notifications comes off the frame.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
    }

    expect(find.text('بوابة المزود'), findsOneWidget);
    expect(find.byKey(const ValueKey('push-permission-sheet')), findsOne);
    expect(find.text('نخبرك بكل جديد'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('push-permission-allow')));
    await tester.pumpAndSettle();
    expect(gateway.permissionRequests, 1);
  });

  testWidgets('without a shop place only the application is sent', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester);

    await _business(tester);
    await _where(tester);
    await _photos(tester);
    await _service(tester);
    expect(find.text('مكان المحل'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('provider-apply-send')));
    await tester.pumpAndSettle();

    expect(harness.api.applications, hasLength(1));
    expect(harness.api.addresses, isEmpty);
  });

  testWidgets('a refused application stays on p07 and says why', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester, failApply: true);

    await _business(tester);
    await _where(tester);
    await _photos(tester);
    await _service(tester);
    await tester.tap(find.byKey(const ValueKey('provider-apply-send')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('provider-apply-error')), findsOneWidget);
    expect(find.text('هكذا سيراك العرسان'), findsOneWidget);
    expect(harness.contexts.selectedContext, isNull);
  });

  testWidgets('back goes one step at a time and keeps what was typed', (
    tester,
  ) async {
    await _Harness.pump(tester);

    await _business(tester);
    await tester.tap(find.byTooltip('رجوع'));
    await tester.pumpAndSettle();
    expect(find.text('اسم النشاط كما يعرفه الناس'), findsOneWidget);
    expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
    expect(find.text('التصوير'), findsOneWidget);
  });

  testWidgets('the cities that did not load can be asked again', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester, referenceFails: true);

    expect(
      find.text('لم نتمكن من تحميل المدن والأقسام. قد يكون الاتصال مقطوعًا.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('provider-apply-retry')));
    await tester.pumpAndSettle();
    expect(harness.market.loads, 2);
    expect(
      find.text('لم نتمكن من تحميل المدن والأقسام. قد يكون الاتصال مقطوعًا.'),
      findsNothing,
    );
  });

  testWidgets('p02 opens when a listing waits under this phone', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester, claimable: true);

    expect(find.text('وجدنا ملفًا برقمك نفسه'), findsOneWidget);
    expect(
      find.text('فريق اعّرست أضافه من الدليل. استلمه وأكمله.'),
      findsOneWidget,
    );
    expect(find.text('الفنان علي'), findsOneWidget);
    // The kind line under the name, as p02 draws «تصوير · صنعاء» (finding 13).
    expect(find.text(facts('زفة · صنعاء')), findsOneWidget);
    // What he can change once it is his, not «كل شيء» (RA-BE-152).
    expect(find.textContaining('تعدّل كل شيء'), findsNothing);
    expect(
      find.text('بعد استلامه: النبذة والرقم والأسعار تتغير فورًا'),
      findsOneWidget,
    );
    expect(
      find.text('والاسم والمدينة والشعار والغلاف تتغير للعرسان بعد موافقتنا'),
      findsOneWidget,
    );
    // The lookup gives the name only: no requests, views or new profile.
    expect(find.textContaining('طلبين'), findsNothing);
    expect(find.textContaining('شافوا ملفك'), findsNothing);
    expect(find.text('مش أنا، أشتي ملف جديد'), findsNothing);

    await tester.tap(find.byKey(const Key('provider-claim-support')));
    await tester.pumpAndSettle();
    expect(find.text('صفحة الدعم'), findsOneWidget);
    expect(harness.api.claims, isEmpty);
  });

  testWidgets('a claim waits for the team, then its approval opens the portal '
      'and welcomes the listing once', (tester) async {
    final harness = await _Harness.pump(tester, claimable: true);

    await tester.tap(find.byKey(const Key('provider-claim-confirm')));
    await tester.pumpAndSettle();

    // B-12: the team decides; the account is no provider meanwhile.
    expect(harness.api.claims, ['listing-1']);
    expect(find.text('طلب الاستلام قيد المراجعة'), findsOneWidget);
    expect(find.text('الملف لا يستقبل طلبات حتى نسلّمك إياه'), findsOneWidget);
    expect(harness.contexts.selectedContext, isNull);
    expect(find.text('بوابة المزود'), findsNothing);

    // The team approves: a pull reads the listing as this account's.
    harness.api.approveClaim();
    await tester.fling(
      find.byType(RefreshIndicator),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(harness.contexts.selectedContext?.isProvider, isTrue);
    expect(find.text('بوابة المزود'), findsOneWidget);
    final ledger = ProviderApprovalLedger(
      await SharedPreferences.getInstance(),
    );
    expect(await ledger.welcomeDue('listing-1', 'ACTIVE'), isTrue);
  });

  testWidgets('a waiting claim opens on its waiting state', (tester) async {
    final harness = await _Harness.pump(tester, claimable: true);
    harness.api.claimStatus = 'PENDING';
    await harness.dashboard.loadClaim();
    await tester.pumpAndSettle();
    expect(find.text('طلب الاستلام قيد المراجعة'), findsOneWidget);
  });

  testWidgets('a refused claim shows the reason on p02 and can be sent again', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester, claimable: true);
    harness.api.claimStatus = 'REJECTED';
    await harness.dashboard.loadClaim();
    await tester.pumpAndSettle();
    expect(
      find.text('لم نقبل الاستلام: اتصلنا بالرقم وما رد.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('provider-claim-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('طلب الاستلام قيد المراجعة'), findsOneWidget);
  });

  testWidgets('a failed claim stays on p02 and says why', (tester) async {
    final harness = await _Harness.pump(
      tester,
      claimable: true,
      failClaim: true,
    );

    await tester.tap(find.byKey(const Key('provider-claim-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('provider-claim-error')), findsOneWidget);
    expect(harness.contexts.selectedContext, isNull);
  });

  testWidgets('a phone whose listing appears while applying is sent to p02', (
    tester,
  ) async {
    final harness = await _Harness.pump(tester, listingOnApply: true);

    await _business(tester);
    await _where(tester);
    await _photos(tester);
    await _service(tester);
    await tester.tap(find.byKey(const ValueKey('provider-apply-send')));
    await tester.pumpAndSettle();

    expect(harness.api.applications, isEmpty);
    expect(find.text('وجدنا ملفًا برقمك نفسه'), findsOneWidget);
  });

  testWidgets('an account that already applied is sent to its portal', (
    tester,
  ) async {
    await _Harness.pump(tester, existingStatus: 'PENDING');
    expect(find.text('بوابة المزود'), findsOneWidget);
  });

  testWidgets('the joining fits 320 points with the largest text', (
    tester,
  ) async {
    await _Harness.pump(tester, width: 320, textScale: 1.3);
    await _business(tester);
    await _where(tester, address: 'شارع الزبيري');
    await _photos(tester);
    await _service(tester, about: 'مصوّرين، 300 صورة معدّلة وفيلم 10 دقايق');
    expect(tester.takeException(), isNull);
  });
}

Future<void> _service(WidgetTester tester, {String? about}) async {
  await tester.enterText(
    find.byKey(const Key('provider-apply-service')).first,
    'صور وفيديو للزفاف',
  );
  await tester.enterText(
    find.byKey(const Key('provider-apply-price')).first,
    '550000',
  );
  if (about != null) {
    await tester.enterText(
      find.byKey(const Key('provider-apply-service-about')).first,
      about,
    );
  }
  await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
  await tester.pumpAndSettle();
}

/// p05: three photos up in one pick, then the next step.
Future<void> _photos(WidgetTester tester) async {
  final harness = _Harness.current!;
  harness.picks.add(3);
  await tester.tap(find.byKey(const Key('provider-apply-photos-add')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
  await tester.pumpAndSettle();
}

Future<void> _returnToCategory(WidgetTester tester) async {
  for (var back = 0; back < 3; back++) {
    await tester.tap(find.byTooltip('رجوع'));
    await tester.pumpAndSettle();
  }
}

Future<void> _business(
  WidgetTester tester, {
  String categoryId = 'cat-photo',
}) async {
  await tester.enterText(
    find.byKey(const Key('provider-apply-name')).first,
    'استوديو ضوء صنعاء',
  );
  await tester.tap(find.byKey(const Key('provider-apply-category')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('provider-apply-option-$categoryId')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
  await tester.pumpAndSettle();
}

Future<void> _where(WidgetTester tester, {String? address}) async {
  await tester.tap(find.byKey(const Key('provider-apply-city')));
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(const ValueKey('provider-apply-option-city-sanaa')),
  );
  await tester.pumpAndSettle();
  if (address != null) {
    await tester.enterText(
      find.byKey(const Key('provider-apply-address')).first,
      address,
    );
  }
  await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
  await tester.pumpAndSettle();
}

class _Harness {
  _Harness(this.api, this.auth, this.contexts, this.market, this.dashboard);

  /// The harness the running test pumped.
  static _Harness? current;

  final _JoinApi api;
  final _SignedIn auth;
  final AccountContextController contexts;
  final _Market market;
  final ProviderDashboardProvider dashboard;

  /// How many photos each next pick chooses, in order.
  final picks = <int>[];
  int _uploaded = 0;

  Future<List<XFile>> _pick() async {
    final count = picks.isEmpty ? 0 : picks.removeAt(0);
    return [
      for (var index = 0; index < count; index += 1)
        XFile.fromData(Uint8List(3), name: 'photo-$index.jpg'),
    ];
  }

  Future<MediaUploadTicket> _upload(XFile file) async {
    _uploaded += 1;
    return MediaUploadTicket(
      key: 'provider-portfolio/user-1/$_uploaded.jpg',
      attachmentRef: '',
      uploadUrl: '',
      publicUrl: '',
      contentType: 'image/jpeg',
      byteSize: 3,
    );
  }

  static Future<_Harness> pump(
    WidgetTester tester, {
    bool claimable = false,
    bool failApply = false,
    bool failClaim = false,
    bool listingOnApply = false,
    bool referenceFails = false,
    String? existingStatus,
    double width = 390,
    double textScale = 1,
    PushNotificationsController? push,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 900);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final storage = AuthStorage(await SharedPreferences.getInstance());
    await storage.saveSession(accessToken: 'token', user: _user);
    final api = _JoinApi(
      claimable: claimable,
      failApply: failApply,
      failClaim: failClaim,
      listingOnApply: listingOnApply,
      existingStatus: existingStatus,
    );
    final repository = AuthRepository(
      ApiClient(tokenProvider: storage.readAccessToken),
      storage,
    );
    final auth = _SignedIn(repository);
    final gateway = _Contexts(api);
    final contexts = AccountContextController(
      contextsApi: gateway,
      authStorage: storage,
      setActiveWeddingPlan: (_) async {},
    );
    final market = _Market(fails: referenceFails);
    final dashboard = ProviderDashboardProvider(api);
    final harness = _Harness(api, auth, contexts, market, dashboard);
    current = harness;
    addTearDown(() => current = null);
    final router = GoRouter(
      initialLocation: '/provider/apply',
      routes: [
        GoRoute(
          path: appRoute('/provider/apply'),
          builder: (_, _) => ProviderApplyScreen(
            pickImages: harness._pick,
            uploadImage: harness._upload,
          ),
        ),
        GoRoute(
          path: appRoute('/provider/dashboard'),
          builder: (_, _) => const Scaffold(body: Text('بوابة المزود')),
        ),
        GoRoute(
          path: appRoute('/support'),
          builder: (_, _) => const Scaffold(body: Text('صفحة الدعم')),
        ),
        GoRoute(
          path: appRoute('/home'),
          builder: (_, _) => const Scaffold(body: Text('الرئيسية')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthStorage>.value(value: storage),
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<AccountContextController>.value(
            value: contexts,
          ),
          ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
            value: market,
          ),
          ChangeNotifierProvider<ProviderDashboardProvider>.value(
            value: dashboard,
          ),
          if (push != null)
            ChangeNotifierProvider<PushNotificationsController>.value(
              value: push,
            ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
          builder: (context, child) {
            final scaled = MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: appTextScaler(textScale)),
              child: child!,
            );
            // As in the app: the bridge stands above every shell.
            return push == null
                ? scaled
                : AarastPushLifecycleBridge(
                    router: router,
                    authenticatedUserId: _user.id,
                    child: scaled,
                  );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return harness;
  }
}

const _user = SafeUser(
  id: 'user-1',
  name: 'علي الشامي',
  role: 'USER',
  status: 'ACTIVE',
  phone: '+967773210455',
);

class _SignedIn extends AuthController {
  _SignedIn(super.authRepository);

  int refreshes = 0;

  @override
  AuthStatus get status => AuthStatus.authenticated;

  @override
  SafeUser? get user => _user;

  @override
  Future<void> refreshCurrentUser() async => refreshes += 1;
}

class _Contexts implements AccountContextsGateway {
  _Contexts(this.api);

  final _JoinApi api;

  AccountContext get _provider => accountContext(
    role: AccountContextRole.provider,
    providerId: api.providerId,
    lifecycle: api.status,
    accessMode: api.status == 'ACTIVE'
        ? AccountContextAccessMode.full
        : AccountContextAccessMode.limited,
  );

  @override
  Future<List<AccountContext>> listContexts() async =>
      api.status == null ? const [] : [_provider];

  @override
  Future<AccountContext> validateContext(String contextKey) async => _provider;
}

class _Market extends ProviderMarketplaceProvider {
  _Market({required this.fails})
    : super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  bool fails;
  int loads = 0;

  @override
  List<MarketplaceCity> get cities => fails ? const [] : const [_sanaa];

  @override
  List<ProviderCategory> get categories =>
      fails ? const [] : const [_photo, _hall, _car];

  @override
  bool get isReferenceDataLoading => false;

  @override
  String? get referenceDataErrorMessage =>
      fails ? providerReferenceDataErrorMessage : null;

  @override
  Future<void> loadReferenceData() async {
    loads += 1;
    if (loads > 1) fails = false;
    notifyListeners();
  }
}

class _JoinApi extends ProviderDashboardApi {
  _JoinApi({
    required this.claimable,
    required this.failApply,
    required this.failClaim,
    required this.listingOnApply,
    this.existingStatus,
  }) : status = existingStatus,
       super(ApiClient(tokenProvider: () async => null));

  bool claimable;
  final bool failApply;
  final bool failClaim;
  final bool listingOnApply;
  final String? existingStatus;
  String? status;
  String providerId = 'provider-1';
  final applications = <(String, String, String, String)>[];
  final services = <(String, String, String?)>[];
  final addresses = <String>[];
  final claims = <String>[];

  /// The photos each application carried (Q-59).
  final photos = <List<String>>[];

  /// The server refuses the application for its photos.
  bool refusePhotos = false;

  /// The account's latest claim (B-12): null, PENDING or REJECTED.
  String? claimStatus;

  ProviderClaim? _claim() => claimStatus == null
      ? null
      : ProviderClaim(
          id: 'claim-1',
          status: claimStatus!,
          providerId: 'listing-1',
          businessName: 'الفنان علي',
          note: claimStatus == 'REJECTED' ? 'اتصلنا بالرقم وما رد.' : null,
          createdAt: appNow(),
        );

  /// The review team hands the listing over.
  void approveClaim() {
    providerId = 'listing-1';
    claimable = false;
    claimStatus = 'APPROVED';
    status = 'ACTIVE';
  }

  ProviderDashboardProfile _profile() => ProviderDashboardProfile(
    id: providerId,
    businessName: 'استوديو ضوء صنعاء',
    status: status ?? 'PENDING',
    ratingAverage: 0,
    ratingCount: 0,
  );

  @override
  Future<ProviderDashboardProfile> getProfile() async {
    if (status == null) {
      throw const ApiException('Provider profile not found', statusCode: 404);
    }
    return _profile();
  }

  @override
  Future<ProviderClaimableListing?> getClaimableListing() async => claimable
      ? ProviderClaimableListing.fromJson(const {
          'id': 'listing-1',
          'businessName': 'الفنان علي',
          'city': {'id': 'city-sanaa', 'nameAr': 'صنعاء'},
          'primaryCategory': {'id': 'cat-zaffa', 'nameAr': 'زفة'},
        })
      : null;

  @override
  Future<ProviderClaim> claimListing(String providerId) async {
    if (failClaim) throw const ApiException('ما قدرنا نستلم الملف.');
    claims.add(providerId);
    claimStatus = 'PENDING';
    return _claim()!;
  }

  @override
  Future<ProviderClaim?> getClaim() async => _claim();

  @override
  Future<ProviderDashboardProfile> applyProvider({
    required String businessName,
    required String phone,
    required String cityId,
    required List<String> categoryIds,
    required String serviceTitle,
    required String servicePrice,
    required List<String> portfolioKeys,
    String? serviceDescription,
    String? description,
  }) async {
    if (refusePhotos) {
      throw const ApiException(
        'At least 3 work photos are required before review',
        statusCode: 422,
        serverCode: 'PROVIDER_PHOTOS_REQUIRED',
      );
    }
    if (listingOnApply) {
      claimable = true;
      throw const ApiException(
        'A provider listing already exists for this phone; claim it',
        statusCode: 409,
        serverCode: 'PROVIDER_LISTING_CLAIMABLE',
      );
    }
    if (failApply) throw const ApiException('المدينة غير متاحة الحين.');
    applications.add((businessName, phone, cityId, categoryIds.join(',')));
    photos.add(portfolioKeys);
    services.add((
      serviceTitle,
      servicePrice,
      serviceDescription?.trim().isEmpty == true ? null : serviceDescription,
    ));
    status = 'PENDING';
    return _profile();
  }

  @override
  Future<ProviderDashboardProfile> updateProfileAddress(String address) async {
    addresses.add(address);
    return _profile();
  }
}
