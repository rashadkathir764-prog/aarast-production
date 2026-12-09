import 'dart:typed_data';

import 'package:aarast_mobile/core/media/media_upload_api.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/chat/data/chat_api.dart';
import 'package:aarast_mobile/features/chat/data/chat_realtime_client.dart';
import 'package:aarast_mobile/features/chat/models/chat_models.dart';
import 'package:aarast_mobile/features/chat/providers/chat_provider.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/models/provider_portfolio.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/provider_portal/data/provider_approval_ledger.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_approved_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_changes_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_pending_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_portal_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_rejected_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_suspended_screen.dart';
import 'package:aarast_mobile/features/provider_portal/widgets/provider_join_parts.dart';
import 'package:aarast_mobile/features/provider_portal/widgets/provider_photo_upload.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';
import '../../support/facts.dart';

// The review states the portal opens on: p08 while the team reviews, p10
// once after an approval or a claim this phone waited for, and p12 while
// suspended. Each says only what the server keeps.

void main() {
  group('p08 pending', () {
    testWidgets('says when it was sent and that the notice comes here', (
      tester,
    ) async {
      final now = appNow();
      final api = _Api(
        status: 'PENDING',
        createdAt: DateTime(now.year, now.month, now.day, 10),
      );
      await _pumpPortal(tester, api);

      expect(find.byType(ProviderPendingScreen), findsOneWidget);
      expect(find.text('طلبك قيد المراجعة'), findsOneWidget);
      expect(
        find.text('أرسلته اليوم 10 صباحًا. يصلك إشعار على جوالك حين نقرر.'),
        findsOneWidget,
      );
      expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
      expect(find.text(facts('التصوير · صنعاء')), findsOneWidget);
      expect(find.text('ملفك مخفي عن العرسان حتى نوافق'), findsOneWidget);
      expect(
        find.text('يمكنك تعديل بيانات ملفك حتى أثناء الانتظار'),
        findsOneWidget,
      );
      // No WhatsApp, no review time, no photos before approval (F2).
      expect(find.textContaining('واتساب'), findsNothing);
      expect(find.textContaining('يومين'), findsNothing);
      expect(find.textContaining('تضيف صور'), findsNothing);
      // No tabs while waiting.
      expect(find.text('الطلبات'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edits the request, previews it and reaches the account', (
      tester,
    ) async {
      final api = _Api(status: 'PENDING');
      await _pumpPortal(tester, api);

      await tester.tap(find.byKey(const Key('provider-pending-preview')));
      await tester.pumpAndSettle();
      expect(find.text('هكذا سيراك العرسان'), findsOneWidget);
      expect(find.byType(ProviderPreviewCard), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      // «عدّل طلبك» asks which part: his profile's details or his service.
      await tester.tap(find.byKey(const Key('provider-pending-edit')));
      await tester.pumpAndSettle();
      expect(find.text('ماذا تعدّل؟'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('provider-pending-edit-option-profile')),
      );
      await tester.pumpAndSettle();
      expect(find.text('تعديل الملف'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('provider-state-account')));
      await tester.pumpAndSettle();
      expect(find.text('حسابي'), findsOneWidget);
    });

    testWidgets('pulls to read the status again', (tester) async {
      final api = _Api(status: 'PENDING');
      await _pumpPortal(tester, api);

      final loads = api.profileLoads;
      await tester.fling(
        find.byType(RefreshIndicator),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(api.profileLoads, greaterThan(loads));
    });

    testWidgets('after «أرسلت التعديل» it says when he last sent it, not when '
        'he applied (finding 1)', (tester) async {
      final now = appNow();
      final api = _Api(
        status: 'PENDING',
        createdAt: now.subtract(const Duration(days: 20)),
        resubmittedAt: DateTime(now.year, now.month, now.day, 9),
      );
      await _pumpPortal(tester, api);
      expect(
        find.text('أرسلته اليوم 9 صباحًا. يصلك إشعار على جوالك حين نقرر.'),
        findsOneWidget,
      );
    });

    testWidgets('waiting for review he fixes the service he joined with from '
        '«عدّل طلبك» (finding 14)', (tester) async {
      final api = _Api(status: 'PENDING', service: _joiningService());
      await _pumpPortal(tester, api);

      await tester.tap(find.byKey(const Key('provider-pending-edit')));
      await tester.pumpAndSettle();
      expect(find.text('خدمة «صور وفيديو» وسعرها'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('provider-pending-edit-option-service')),
      );
      await tester.pumpAndSettle();
      expect(find.text('خدمتك وسعرها'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('provider-service-sheet-price')).first,
        '600000',
      );
      await tester.tap(find.byKey(const Key('provider-service-sheet-save')));
      await tester.pumpAndSettle();
      expect(api.serviceUpdates, [('صور وفيديو', '600000')]);
      expect(find.byType(ProviderPendingScreen), findsOneWidget);
    });
  });

  // Review 2026-12-09: a service kept in dollars opened as «ر.ي» and was
  // saved with no currency; it opens and stays in dollars.
  testWidgets('waiting for review, a service in dollars is edited in dollars', (
    tester,
  ) async {
    final api = _Api(
      status: 'PENDING',
      service: _joiningService(price: '900', currency: 'USD'),
    );
    await _pumpPortal(tester, api);
    await tester.tap(find.byKey(const Key('provider-pending-edit')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('provider-pending-edit-option-service')),
    );
    await tester.pumpAndSettle();
    expect(find.text('دولار'), findsOneWidget);
    expect(find.text('ر.ي'), findsNothing);
    await tester.tap(find.byKey(const Key('provider-service-sheet-save')));
    await tester.pumpAndSettle();
    expect(api.serviceUpdateCurrencies, ['USD']);
  });

  group('p10 approved', () {
    testWidgets('welcomes once after the review this phone waited for', (
      tester,
    ) async {
      final api = _Api(status: 'PENDING');
      await _pumpPortal(tester, api);
      expect(find.byType(ProviderPendingScreen), findsOneWidget);

      api.status = 'ACTIVE';
      await tester.fling(
        find.byType(RefreshIndicator),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProviderApprovedScreen), findsOneWidget);
      expect(find.text('مبروك، أصبحت في أعرست'), findsOneWidget);
      expect(find.text('العرسان في صنعاء يرونك من الآن.'), findsOneWidget);
      // The photos are the first step: a profile went live with none.
      expect(find.text('أربع خطوات أولى'), findsOneWidget);
      expect(
        tester
            .getTopLeft(find.byKey(const Key('provider-first-step-photos')))
            .dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const Key('provider-first-step-calendar')))
              .dy,
        ),
      );
      expect(
        find.text('العرسان يختارون من صورك. أضف 6 صور على الأقل.'),
        findsOneWidget,
      );
      expect(find.text('تحديث تقويمك'), findsOneWidget);
      expect(find.text('خدماتك وأسعارك'), findsOneWidget);
      expect(find.text('فعّل الإشعارات'), findsOneWidget);
      // No verification request and no visibility promise (F17).
      expect(find.text('وثّق ملفك'), findsNothing);
      expect(find.textContaining('تزيد الطلبات'), findsNothing);
      expect(find.textContaining('ظهورك'), findsNothing);

      await tester.tap(find.byKey(const Key('provider-approved-start')));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderApprovedScreen), findsNothing);
      expect(find.text('الطلبات'), findsWidgets);

      final ledger = ProviderApprovalLedger(
        await SharedPreferences.getInstance(),
      );
      expect(await ledger.welcomeDue('provider-1', 'ACTIVE'), isFalse);
    });

    testWidgets('an approval this phone never waited for opens the portal', (
      tester,
    ) async {
      await _pumpPortal(tester, _Api(status: 'ACTIVE'));
      expect(find.byType(ProviderApprovedScreen), findsNothing);
      expect(find.text('الطلبات'), findsWidgets);
    });

    for (final (step, location) in [
      ('provider-first-step-photos', 'معرض الشغل'),
      ('provider-first-step-services', 'خدمة جديدة'),
      ('provider-first-step-notifications', 'التنبيهات'),
    ]) {
      testWidgets('a first step opens its place: $location', (tester) async {
        await _pumpPortal(tester, _Api(status: 'ACTIVE'), seen: 'PENDING');
        expect(find.byType(ProviderApprovedScreen), findsOneWidget);

        await tester.tap(find.byKey(Key(step)));
        await tester.pumpAndSettle();
        expect(find.text(location), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(ProviderApprovedScreen), findsNothing);
      });
    }

    testWidgets('the calendar step lands on the home tab and its days', (
      tester,
    ) async {
      await _pumpPortal(tester, _Api(status: 'ACTIVE'), seen: 'CLAIMED');
      await tester.tap(find.byKey(const Key('provider-first-step-calendar')));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderApprovedScreen), findsNothing);
      expect(find.text('الرئيسية'), findsWidgets);
    });
  });

  group('p09 needs changes', () {
    testWidgets('each note under its field, his fields to fix, and «أرسلت '
        'التعديل» back to review (B-01)', (tester) async {
      final now = appNow();
      final api = _Api(
        status: 'NEEDS_CHANGES',
        fieldNotes: const {
          'BUSINESS_NAME': 'اكتب الاسم اللي يعرفك فيه الناس.',
          'SERVICE': 'اكتب ايش تشمل: كم صورة، ومدة الفيلم، والألبوم.',
        },
        reviewedAt: DateTime(now.year, now.month, now.day - 1, 9),
        description: 'تصوير أعراس رجال ونساء.',
        service: _joiningService(),
      );
      await _pumpPortal(tester, api);

      expect(find.byType(ProviderChangesScreen), findsOneWidget);
      expect(find.text('يحتاج إلى تعديل بسيط'), findsOneWidget);
      expect(
        find.text('ملفك قريب. بقي تعديل الملاحظتين أدناه، ونراجعه أولًا بأول.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('provider-changes-note')), findsNothing);
      expect(find.text('اسم النشاط'), findsOneWidget);
      expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
      expect(find.text('اكتب الاسم اللي يعرفك فيه الناس.'), findsOneWidget);
      expect(find.text('القسم'), findsOneWidget);
      expect(find.text('التصوير'), findsOneWidget);
      expect(find.text('المدينة'), findsOneWidget);
      expect(find.text('صنعاء'), findsOneWidget);
      expect(find.text('نبذة النشاط'), findsOneWidget);
      expect(find.text('خدمة «صور وفيديو»'), findsOneWidget);
      expect(find.text('550,000\u00a0ر.ي'), findsOneWidget);
      expect(
        find.text('اكتب ايش تشمل: كم صورة، ومدة الفيلم، والألبوم.'),
        findsOneWidget,
      );
      expect(find.text('الملاحظات من فريق المراجعة · أمس'), findsOneWidget);
      // Named for what it does, not as if it were done.
      expect(find.text('أرسل للمراجعة'), findsOneWidget);
      expect(find.text('أرسلت التعديل'), findsNothing);
      // No tabs while changes are asked.
      expect(find.text('الطلبات'), findsNothing);

      await tester.tap(find.byKey(const Key('provider-changes-name')));
      await tester.pumpAndSettle();
      expect(find.text('تعديل الملف'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Nothing noted was changed: it asks first, and can go back.
      await tester.tap(find.byKey(const Key('provider-changes-resubmit')));
      await tester.pumpAndSettle();
      expect(
        find.text('لم تعدّل اسم النشاط والخدمة. أنرسل الملف كما هو؟'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('provider-changes-keep-editing')));
      await tester.pumpAndSettle();
      expect(api.resubmits, 0);
      expect(find.byType(ProviderChangesScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-changes-resubmit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-changes-send-anyway')));
      await tester.pumpAndSettle();
      expect(api.resubmits, 1);
      // Back to review: p08 shows, and the confirmation says so.
      expect(find.byType(ProviderPendingScreen), findsOneWidget);
      expect(
        find.text('وصلنا تعديلك. يصلك إشعار على جوالك حين نقرر.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'the service he joined with is fixed in a sheet, with its note',
      (tester) async {
        final api = _Api(
          status: 'NEEDS_CHANGES',
          fieldNotes: const {'SERVICE': 'حدد سعر الليلة.'},
          service: _joiningService(),
        );
        await _pumpPortal(tester, api);

        await tester.tap(find.byKey(const Key('provider-changes-service')));
        await tester.pumpAndSettle();
        expect(find.text('خدمتك وسعرها'), findsOneWidget);
        expect(find.text('حدد سعر الليلة.'), findsNWidgets(2));
        await tester.enterText(
          find.byKey(const Key('provider-service-sheet-price')).first,
          '600000',
        );
        await tester.tap(find.byKey(const Key('provider-service-sheet-save')));
        await tester.pumpAndSettle();
        expect(api.serviceUpdates, [('صور وفيديو', '600000')]);
        expect(find.text('600,000\u00a0ر.ي'), findsOneWidget);
        // The noted field changed: it says so, and the send asks nothing.
        expect(
          find.byKey(const Key('provider-changes-fixed-SERVICE')),
          findsOneWidget,
        );
        expect(find.text('عدّلته'), findsOneWidget);
        await tester.tap(find.byKey(const Key('provider-changes-resubmit')));
        await tester.pumpAndSettle();
        expect(find.textContaining('نرسل الملف كذا؟'), findsNothing);
        expect(api.resubmits, 1);
      },
    );

    testWidgets('«عدّلته» stays after the app opens again: what the notes '
        'were written on is kept on the phone', (tester) async {
      final api = _Api(
        status: 'NEEDS_CHANGES',
        fieldNotes: const {'SERVICE': 'حدد سعر الليلة.'},
        latestDecisionId: 'decision-1',
        service: _joiningService(),
      );
      // This phone first read the notes when the price was 400,000.
      const start =
          '{"decision":"decision-1","values":{"BUSINESS_NAME":'
          '"استوديو ضوء صنعاء","CATEGORY":"cat-photo","CITY":"city-sanaa",'
          '"DESCRIPTION":"","SERVICE":"service-1|صور وفيديو|400000|"}}';
      await _pumpPortal(
        tester,
        api,
        stored: const {'aarast_provider_changes_start:provider-1': start},
      );
      expect(
        find.byKey(const Key('provider-changes-fixed-SERVICE')),
        findsOneWidget,
      );
      expect(find.text('عدّلته'), findsOneWidget);
    });

    testWidgets('a refusal reopened keeps its reason as the note (B-02)', (
      tester,
    ) async {
      await _pumpPortal(
        tester,
        _Api(status: 'NEEDS_CHANGES', reviewNote: 'وضّحي الخدمة.'),
      );
      expect(find.byKey(const Key('provider-changes-note')), findsOneWidget);
      expect(find.text('وضّحي الخدمة.'), findsOneWidget);
      expect(
        find.text('ملفك قريب. بقي تعديل ما في الملاحظة، ونراجعه أولًا بأول.'),
        findsOneWidget,
      );
      // A profile from before B-10 adds its service here.
      expect(find.text('خدمة بسعرها'), findsOneWidget);
    });

    testWidgets('the category is picked again before approval (B-01)', (
      tester,
    ) async {
      final api = _Api(
        status: 'NEEDS_CHANGES',
        fieldNotes: const {'CATEGORY': 'نشاطك مزمار مش تصوير.'},
      );
      await _pumpPortal(tester, api);
      expect(find.text('نشاطك مزمار مش تصوير.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-changes-category')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey('provider-changes-category-option-cat-mizmar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(api.categoryMoves, ['cat-mizmar']);
    });

    testWidgets('p09 counts his work photos and adds the ones the review '
        'needs, and a refused send for them says so (Q-59)', (tester) async {
      final api = _Api(
        status: 'NEEDS_CHANGES',
        service: _joiningService(),
        photoKeys: ['provider-portfolio/u/old.jpg'],
        refuseResubmitForPhotos: true,
      );
      var uploads = 0;
      await _pumpPortal(
        tester,
        api,
        pickPhotos: () async => [
          XFile.fromData(Uint8List(3), name: 'a.jpg'),
          XFile.fromData(Uint8List(3), name: 'b.jpg'),
        ],
        uploadPhoto: (file) async => MediaUploadTicket(
          // XFile.fromData keeps no name off the web: a, then b.
          key: 'provider-portfolio/u/${(uploads++) == 0 ? 'a' : 'b'}.jpg',
          attachmentRef: '',
          uploadUrl: '',
          publicUrl: '',
          contentType: 'image/jpeg',
          byteSize: 3,
        ),
      );

      expect(find.text('صور من أعمالك'), findsOneWidget);
      expect(find.text('1 من 3'), findsOneWidget);
      expect(find.text('المراجعة تحتاج إلى 3 صور على الأقل.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-changes-resubmit')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'المراجعة تحتاج إلى 3 صور من أعمالك على الأقل. أضفها ثم أرسل.',
        ),
        findsOneWidget,
      );
      expect(find.byType(ProviderChangesScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-changes-photos')));
      await tester.pumpAndSettle();
      expect(api.savedPortfolios.single.map((item) => item['key']), [
        'provider-portfolio/u/old.jpg',
        'provider-portfolio/u/a.jpg',
        'provider-portfolio/u/b.jpg',
      ]);
      expect(find.text('3 من 3'), findsOneWidget);
      expect(find.text('المراجعة تحتاج إلى 3 صور على الأقل.'), findsNothing);
    });

    testWidgets('«أرسل للمراجعة» names the notes he read; notes rewritten '
        'meanwhile show with the reason it did not go (finding 7)', (
      tester,
    ) async {
      final api = _Api(
        status: 'NEEDS_CHANGES',
        fieldNotes: const {'SERVICE': 'حدد سعر الليلة.'},
        latestDecisionId: 'decision-read',
        rewriteBeforeSend: const {'BUSINESS_NAME': 'الاسم اللي يعرفونك فيه.'},
        service: _joiningService(),
      );
      await _pumpPortal(tester, api);

      await tester.tap(find.byKey(const Key('provider-changes-resubmit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-changes-send-anyway')));
      await tester.pumpAndSettle();
      expect(api.resubmittedWith, ['decision-read']);
      expect(api.resubmits, 0);
      // Still p09, with the team's new notes and why the send did not go.
      expect(find.byType(ProviderChangesScreen), findsOneWidget);
      expect(find.text('الاسم اللي يعرفونك فيه.'), findsOneWidget);
      expect(find.text('حدد سعر الليلة.'), findsNothing);
      expect(
        find.text(
          'غيّر فريق المراجعة ملاحظاته قبل أن يصله تعديلك. الملاحظات الجديدة في الأسفل، والإرسال بعد تعديلها.',
        ),
        findsOneWidget,
      );

      // The new note is about a field not changed since: it asks first.
      await tester.tap(find.byKey(const Key('provider-changes-resubmit')));
      await tester.pumpAndSettle();
      expect(
        find.text('لم تعدّل اسم النشاط. أنرسل الملف كما هو؟'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('provider-changes-send-anyway')));
      await tester.pumpAndSettle();
      expect(api.resubmittedWith, ['decision-read', 'decision-rewritten']);
      expect(api.resubmits, 1);
      expect(find.byType(ProviderPendingScreen), findsOneWidget);
    });

    testWidgets('a service the team switched off is replaced by a new one '
        '(finding 8)', (tester) async {
      final api = _Api(
        status: 'NEEDS_CHANGES',
        service: _joiningService(active: false),
      );
      await _pumpPortal(tester, api);

      // The switched-off service is not his joining service.
      expect(find.text('خدمة بسعرها'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-changes-service')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('provider-service-sheet-title')).first,
        'تصوير الليلة',
      );
      await tester.enterText(
        find.byKey(const Key('provider-service-sheet-price')).first,
        '400000',
      );
      await tester.tap(find.byKey(const Key('provider-service-sheet-save')));
      await tester.pumpAndSettle();
      expect(api.serviceCreates, [('تصوير الليلة', '400000', 'YER')]);
      expect(api.serviceUpdates, isEmpty);
      expect(find.text('خدمة «تصوير الليلة»'), findsOneWidget);
    });

    testWidgets('a failed save stays in the service sheet, not under p09 '
        '(finding 14)', (tester) async {
      final api = _Api(
        status: 'NEEDS_CHANGES',
        service: _joiningService(),
        failServiceSave: true,
      );
      await _pumpPortal(tester, api);

      await tester.tap(find.byKey(const Key('provider-changes-service')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-service-sheet-save')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('provider-service-sheet-error')),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderChangesScreen), findsOneWidget);
      expect(find.byKey(const Key('provider-changes-error')), findsNothing);
    });

    testWidgets('a refused resubmit stays and says why', (tester) async {
      final api = _Api(status: 'NEEDS_CHANGES', failResubmit: true);
      await _pumpPortal(tester, api);
      await tester.tap(find.byKey(const Key('provider-changes-resubmit')));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderChangesScreen), findsOneWidget);
      expect(
        find.text('أضف خدمة واحدة بسعرها قبل إرسال ملفك.'),
        findsOneWidget,
      );
    });

    testWidgets('without a note it asks him to fix his profile and pulls '
        'to read the status again', (tester) async {
      final api = _Api(status: 'NEEDS_CHANGES');
      await _pumpPortal(tester, api);

      expect(find.byKey(const Key('provider-changes-note')), findsNothing);
      expect(
        find.text('ملفك قريب. بقي تعديل بياناته، ونراجعه أولًا بأول.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('provider-changes-about')), findsNothing);
      expect(find.textContaining('الملاحظات من فريق'), findsNothing);

      final loads = api.profileLoads;
      await tester.fling(
        find.byType(RefreshIndicator),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(api.profileLoads, greaterThan(loads));

      await tester.tap(find.byKey(const Key('provider-state-account')));
      await tester.pumpAndSettle();
      expect(find.text('حسابي'), findsOneWidget);
    });
  });

  group('p11 rejected', () {
    testWidgets('the reason, support, and «تعديل الملف وإعادة التقديم» reopens '
        'it for fixing (B-02)', (tester) async {
      final api = _Api(
        status: 'REJECTED',
        reviewNote: 'الصور مأخوذة من حساب ثاني. نحتاج صور شغلك أنت.',
      );
      await _pumpPortal(tester, api);

      expect(find.byType(ProviderRejectedScreen), findsOneWidget);
      expect(find.text('لم نتمكن من الموافقة الآن'), findsOneWidget);
      expect(
        find.text('ليست نهاية الطريق. بعد التعديل يعود الطلب إلى المراجعة.'),
        findsOneWidget,
      );
      // No gender is kept for a provider, so these never address one.
      expect(find.text('التواصل مع الدعم'), findsOneWidget);
      expect(find.text('تعديل الملف وإعادة التقديم'), findsOneWidget);
      expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
      expect(find.text(facts('التصوير · صنعاء')), findsOneWidget);
      expect(find.text('السبب'), findsOneWidget);
      expect(
        find.text('الصور مأخوذة من حساب ثاني. نحتاج صور شغلك أنت.'),
        findsOneWidget,
      );
      expect(find.text('الطلبات'), findsNothing);
      expect(
        find.byKey(const Key('provider-rejected-support')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('provider-rejected-reopen')));
      await tester.pumpAndSettle();
      expect(api.reopens, 1);
      // Open for fixing, the reason as its note (p09).
      expect(find.byType(ProviderChangesScreen), findsOneWidget);
      expect(
        find.text('الصور مأخوذة من حساب ثاني. نحتاج صور شغلك أنت.'),
        findsOneWidget,
      );
    });

    testWidgets('support stays one tap away', (tester) async {
      await _pumpPortal(tester, _Api(status: 'REJECTED'));
      await tester.tap(find.byKey(const Key('provider-rejected-support')));
      await tester.pumpAndSettle();
      expect(find.text('صفحة الدعم'), findsOneWidget);
    });

    testWidgets('without a reason, no reason box', (tester) async {
      final api = _Api(status: 'REJECTED');
      await _pumpPortal(tester, api);
      expect(find.byKey(const Key('provider-rejected-reason')), findsNothing);

      // The state changed meanwhile: a pull reads it.
      api.status = 'ACTIVE';
      await tester.fling(
        find.byType(RefreshIndicator),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProviderRejectedScreen), findsNothing);
    });
  });

  group('p12 suspended', () {
    testWidgets('since when, why, and the confirmed weddings ahead', (
      tester,
    ) async {
      final now = appNow();
      final api = _Api(
        status: 'SUSPENDED',
        reviewNote: '3 بلاغات عن تأخير تسليم الصور.',
        reviewedAt: DateTime(now.year, now.month, now.day - 1, 9),
        bookings: [
          _booking('booking-1', 'CONFIRMED', 20),
          _booking('booking-2', 'CONFIRMED', 40),
          _booking('booking-3', 'REQUESTED', 30),
        ],
      );
      await _pumpPortal(tester, api);

      expect(find.byType(ProviderSuspendedScreen), findsOneWidget);
      expect(find.text('حسابك موقوف مؤقتًا'), findsOneWidget);
      expect(
        find.text('منذ أمس. لا تصلك طلبات جديدة حتى يُحل الأمر.'),
        findsOneWidget,
      );
      expect(find.text('السبب'), findsOneWidget);
      expect(find.text('3 بلاغات عن تأخير تسليم الصور.'), findsOneWidget);
      expect(find.text('حجوزاتك المؤكدة مستمرة'), findsOneWidget);
      expect(
        find.text('عرسان قادمان. العرسان يعتمدون عليك، فأكملها.'),
        findsOneWidget,
      );
      expect(api.bookingLoads, 1);

      // «كمّلها» has a way to them: the confirmed weddings ahead, nearest
      // first, never the one only asked for.
      await tester.tap(
        find.byKey(const Key('provider-suspended-open-bookings')),
      );
      await tester.pumpAndSettle();
      expect(find.text('حجوزاتك القادمة'), findsOneWidget);
      final first = find.byKey(
        const Key('provider-suspended-booking-booking-1'),
      );
      final second = find.byKey(
        const Key('provider-suspended-booking-booking-2'),
      );
      expect(first, findsOneWidget);
      expect(second, findsOneWidget);
      expect(
        find.byKey(const Key('provider-suspended-booking-booking-3')),
        findsNothing,
      );
      expect(
        tester.getTopLeft(first).dy,
        lessThan(tester.getTopLeft(second).dy),
      );
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('provider-suspended-support')));
      await tester.pumpAndSettle();
      expect(find.text('صفحة الدعم'), findsOneWidget);
    });

    testWidgets('no confirmed wedding ahead, no bookings box', (tester) async {
      await _pumpPortal(tester, _Api(status: 'SUSPENDED'));
      expect(
        find.byKey(const Key('provider-suspended-bookings')),
        findsNothing,
      );
      expect(find.byKey(const Key('provider-suspended-reason')), findsNothing);
    });

    testWidgets('an unread bookings list shows no number', (tester) async {
      await _pumpPortal(tester, _Api(status: 'SUSPENDED', failBookings: true));
      expect(find.text('حجوزاتك المؤكدة مستمرة'), findsOneWidget);
      expect(find.text('العرسان يعتمدون عليك، فأكملها.'), findsOneWidget);
      // Nothing read, nothing to open.
      expect(
        find.byKey(const Key('provider-suspended-open-bookings')),
        findsNothing,
      );
    });
  });

  group('the welcome record', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('a review this phone waited for is welcomed until seen', () async {
      final ledger = ProviderApprovalLedger(
        await SharedPreferences.getInstance(),
      );
      expect(await ledger.welcomeDue('p', 'PENDING'), isFalse);
      expect(await ledger.welcomeDue('p', 'ACTIVE'), isTrue);
      expect(await ledger.welcomeDue('p', 'ACTIVE'), isTrue);
      await ledger.markWelcomed('p');
      expect(await ledger.welcomeDue('p', 'ACTIVE'), isFalse);
    });

    test(
      'a first look at an active profile or a lifted suspension is not',
      () async {
        final ledger = ProviderApprovalLedger(
          await SharedPreferences.getInstance(),
        );
        expect(await ledger.welcomeDue('a', 'ACTIVE'), isFalse);
        expect(await ledger.welcomeDue('b', 'SUSPENDED'), isFalse);
        expect(await ledger.welcomeDue('b', 'ACTIVE'), isFalse);
        await ledger.markClaimed('c');
        expect(await ledger.welcomeDue('c', 'ACTIVE'), isTrue);
      },
    );

    test('the moment reads as the design writes it', () {
      final now = DateTime(2026, 10, 24, 15);
      expect(
        providerMomentLabel(DateTime(2026, 10, 24, 10), now: now),
        'اليوم 10 صباحًا',
      );
      expect(
        providerMomentLabel(DateTime(2026, 10, 23, 16, 30), now: now),
        'أمس 4:30 عصرًا',
      );
      expect(
        providerMomentLabel(DateTime(2026, 10, 1, 20), now: now),
        '1 أكتوبر 8 مساءً',
      );
      expect(providerDayLabel(DateTime(2026, 10, 23), now: now), 'أمس');
    });
  });
}

MarketplaceBooking _booking(String id, String status, int daysAhead) {
  final day = appNow().add(Duration(days: daysAhead));
  return MarketplaceBooking.fromJson({
    'id': id,
    'quoteRequestId': 'quote-$id',
    'providerId': 'provider-1',
    'eventDate': MarketplaceBooking.dayParam(day),
    'status': status,
    'lifecycleStatus': status,
  });
}

Future<void> _pumpPortal(
  WidgetTester tester,
  _Api api, {
  String? seen,
  Map<String, Object> stored = const {},
  ProviderPhotoPicker? pickPhotos,
  ProviderPhotoUploader? uploadPhoto,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 900);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'aarast_provider_review_status:provider-1': ?seen,
    ...stored,
  });
  final storage = AuthStorage(await SharedPreferences.getInstance());
  final chat = _IdleChat(storage);
  addTearDown(chat.dispose);
  final router = GoRouter(
    initialLocation: '/portal',
    routes: [
      GoRoute(
        path: '/portal',
        builder: (_, _) => ProviderPortalScreen(
          pickPhotos: pickPhotos,
          uploadPhoto: uploadPhoto,
        ),
      ),
      GoRoute(
        path: appRoute('/support'),
        builder: (_, _) => const Scaffold(body: Text('صفحة الدعم')),
      ),
      GoRoute(
        path: appRoute('/more'),
        builder: (_, _) =>
            Scaffold(appBar: AppBar(), body: const Text('حسابي')),
      ),
      GoRoute(
        // p10's notification step opens p40 (D40).
        path: '/provider/settings',
        builder: (_, _) =>
            Scaffold(appBar: AppBar(), body: const Text('التنبيهات')),
      ),
      GoRoute(
        path: appRoute('/provider/profile/edit'),
        builder: (_, _) =>
            Scaffold(appBar: AppBar(), body: const Text('تعديل الملف')),
      ),
      GoRoute(
        // p10's photos step opens the gallery.
        path: '/provider/gallery',
        builder: (_, _) =>
            Scaffold(appBar: AppBar(), body: const Text('معرض الشغل')),
      ),
      GoRoute(
        path: appRoute('/provider/services/new'),
        builder: (_, _) =>
            Scaffold(appBar: AppBar(), body: const Text('خدمة جديدة')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProviderDashboardProvider>(
          create: (_) => ProviderDashboardProvider(api),
        ),
        ChangeNotifierProvider<ProviderMarketplaceProvider>(
          create: (_) => _Market(),
        ),
        ChangeNotifierProvider<ChatProvider>.value(value: chat),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

/// The categories p09's picker offers.
class _Market extends ProviderMarketplaceProvider {
  _Market() : super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  @override
  List<ProviderCategory> get categories => const [
    ProviderCategory(id: 'cat-photo', nameAr: 'التصوير'),
    ProviderCategory(id: 'cat-mizmar', nameAr: 'المزمار'),
  ];

  @override
  Future<void> loadReferenceData() async {}
}

class _IdleChat extends ChatProvider {
  _IdleChat(AuthStorage storage)
    : super(
        api: ChatApi(ApiClient(tokenProvider: () async => null)),
        realtime: ChatRealtimeClient(storage),
        authStorage: storage,
      );

  @override
  List<ChatConversation> get conversations => const [];

  @override
  Future<void> initialize() async {}
}

/// «صور وفيديو» at 550,000: the service the provider joined with (B-10).
MarketplaceService _joiningService({
  String price = '550000',
  String title = 'صور وفيديو',
  String id = 'service-1',
  bool active = true,
  String currency = 'YER',
}) => MarketplaceService.fromJson({
  'id': id,
  'providerId': 'provider-1',
  'title': title,
  'basePrice': price,
  'currency': currency,
  'isActive': active,
  'isFeatured': false,
});

class _Api extends ProviderDashboardApi {
  _Api({
    required this.status,
    this.createdAt,
    this.reviewNote,
    this.fieldNotes = const {},
    this.reviewedAt,
    this.description,
    this.service,
    this.bookings = const [],
    this.failBookings = false,
    this.failResubmit = false,
    this.resubmittedAt,
    this.latestDecisionId,
    this.rewriteBeforeSend,
    this.failServiceSave = false,
    List<String> photoKeys = const [],
    this.refuseResubmitForPhotos = false,
  }) : photoKeys = [...photoKeys],
       super(ApiClient(tokenProvider: () async => null));

  /// His portfolio photos, none refused (Q-59).
  final List<String> photoKeys;

  /// The server refuses «أرسل للمراجعة» while fewer than three photos stand.
  final bool refuseResubmitForPhotos;
  final savedPortfolios = <List<Map<String, Object?>>>[];

  ProviderPortfolio _portfolio() => ProviderPortfolio.fromJson({
    'items': [
      for (final (index, key) in photoKeys.indexed)
        {'id': 'photo-$index', 'key': key, 'status': 'PENDING'},
    ],
  });

  @override
  Future<ProviderPortfolio> getPortfolio() async => _portfolio();

  @override
  Future<ProviderPortfolio> savePortfolio({
    required List<Map<String, Object?>> items,
    required List<String> knownKeys,
    Map<String, String>? socialLinks,
  }) async {
    savedPortfolios.add(items);
    photoKeys
      ..clear()
      ..addAll([for (final item in items) item['key']! as String]);
    return _portfolio();
  }

  String status;
  final String? description;
  final DateTime? createdAt;
  final DateTime? resubmittedAt;
  String? reviewNote;
  Map<String, String> fieldNotes;

  /// The decision whose notes the profile shows.
  String? latestDecisionId;

  /// Notes the team writes while he fixes, before his first send lands.
  Map<String, String>? rewriteBeforeSend;
  final bool failServiceSave;
  final resubmittedWith = <String?>[];
  final serviceCreates = <(String, String?, String?)>[];
  final DateTime? reviewedAt;
  MarketplaceService? service;
  final List<MarketplaceBooking> bookings;
  final bool failBookings;
  final bool failResubmit;
  int profileLoads = 0;
  int bookingLoads = 0;
  int resubmits = 0;
  int reopens = 0;
  final serviceUpdates = <(String, String?)>[];
  final serviceUpdateCurrencies = <String?>[];

  @override
  Future<ProviderDashboardProfile> getProfile() async {
    profileLoads += 1;
    return _profile();
  }

  ProviderDashboardProfile _profile() => ProviderDashboardProfile.fromJson({
    'id': 'provider-1',
    'businessName': 'استوديو ضوء صنعاء',
    'status': status,
    'ratingAverage': '0',
    'ratingCount': 0,
    'cityId': 'city-sanaa',
    'city': {'id': 'city-sanaa', 'nameAr': 'صنعاء'},
    'primaryCategoryId': 'cat-photo',
    'primaryCategory': {
      'id': 'cat-photo',
      'nameAr': 'التصوير',
      'showForGroom': true,
      'showForBride': true,
    },
    'reviewNote': reviewNote,
    'fieldNotes': [
      for (final entry in fieldNotes.entries)
        {'field': entry.key, 'note': entry.value},
    ],
    'description': description,
    'latestDecision': latestDecisionId == null
        ? null
        : {'id': latestDecisionId, 'kind': 'CHANGES_REQUESTED'},
    'reviewedAt': reviewedAt?.toIso8601String(),
    'resubmittedAt': resubmittedAt?.toIso8601String(),
    'createdAt': createdAt?.toIso8601String(),
    'portfolio': {'photos': photoKeys.length, 'pending': photoKeys.length},
  });

  @override
  Future<ProviderDashboardProfile> resubmitApplication({
    required String? latestDecisionId,
  }) async {
    resubmittedWith.add(latestDecisionId);
    final rewrite = rewriteBeforeSend;
    if (rewrite != null) {
      // The team rewrote its notes before this send arrived (B-01).
      rewriteBeforeSend = null;
      fieldNotes = rewrite;
      this.latestDecisionId = 'decision-rewritten';
      // As the network boundary turns the server's refusal into words.
      final request = RequestOptions(
        path: '/api/v1/provider/me/application/resubmit',
      );
      throw ApiException.fromDio(
        DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: request,
            statusCode: 409,
            data: const {
              'statusCode': 409,
              'code': 'PROVIDER_REVIEW_CHANGED',
              'message':
                  'The review team changed its notes; read them before sending',
            },
          ),
        ),
      );
    }
    if (refuseResubmitForPhotos && photoKeys.length < 3) {
      throw const ApiException(
        'At least 3 work photos are required before review',
        statusCode: 422,
        serverCode: 'PROVIDER_PHOTOS_REQUIRED',
      );
    }
    if (failResubmit) {
      throw const ApiException(
        'At least one service with its price is required before review',
        statusCode: 422,
        serverCode: 'PROVIDER_SERVICE_REQUIRED',
      );
    }
    resubmits += 1;
    status = 'PENDING';
    fieldNotes = const {};
    reviewNote = null;
    return _profile();
  }

  final categoryMoves = <String>[];

  @override
  Future<ProviderDashboardProfile> updateProfileCategory(
    String categoryId,
  ) async {
    categoryMoves.add(categoryId);
    return _profile();
  }

  @override
  Future<ProviderDashboardProfile> reopenApplication() async {
    reopens += 1;
    status = 'NEEDS_CHANGES';
    return _profile();
  }

  @override
  Future<MarketplaceService> updateService({
    required String serviceId,
    String? title,
    String? description,
    String? basePrice,
    String? priceUnit,
    String? currency,
    bool? isActive,
  }) async {
    if (failServiceSave) {
      throw const ApiException('offline', statusCode: 503);
    }
    serviceUpdates.add((title ?? '', basePrice));
    serviceUpdateCurrencies.add(currency);
    service = _joiningService(
      price: basePrice ?? '550000',
      currency: currency ?? 'YER',
    );
    return service!;
  }

  @override
  Future<MarketplaceService> createService({
    required String title,
    required String categoryId,
    required String clientRequestId,
    String? description,
    String? basePrice,
    String? priceUnit,
    String? currency,
    String? cityId,
  }) async {
    serviceCreates.add((title, basePrice, currency));
    service = _joiningService(
      id: 'service-2',
      title: title,
      price: basePrice ?? '0',
    );
    return service!;
  }

  @override
  Future<ProviderDashboardSummary> getSummary() async =>
      ProviderDashboardSummary.empty();

  @override
  Future<List<MarketplaceService>> getServices() async =>
      service == null ? const [] : [service!];

  @override
  Future<List<ProviderPackage>> getPackages() async => const [];

  @override
  Future<List<QuoteRequest>> getQuoteRequests() async => const [];

  @override
  Future<List<ProviderReview>> getReviews() async => const [];

  @override
  Future<List<MarketplaceBooking>> getBookings() async {
    bookingLoads += 1;
    if (failBookings) throw const ApiException('offline');
    return bookings;
  }

  @override
  Future<List<DateTime>> getBlockedDates() async => const [];
}
