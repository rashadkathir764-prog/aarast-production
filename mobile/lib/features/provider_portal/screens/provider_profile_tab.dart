import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/media/media_upload_api.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../marketplace/marketplace_api.dart'
    show ProviderDashboardProfile, providerRespondsLabel;
import '../providers/provider_dashboard_provider.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../widgets/provider_by_period_row.dart';
import '../widgets/provider_join_parts.dart';
import 'provider_receipt_settings_screen.dart';
import '../widgets/provider_profile_parts.dart';

/// p35 «ملفي»: who he is to customers, and a row for each piece of his
/// profile. Only what the server holds is shown (classification p35): the
/// «موثّق» tag and «التوثيق» row only with `verifiedAt`, the rating only
/// with ratings, the reply speed only when the public page has it (F16), the
/// coverage as his city; no «تيك توك مربوط», no teams and no unanswered
/// review dot (B-09, B-15, B-16, B-17).
class ProviderProfileTab extends StatefulWidget {
  const ProviderProfileTab({this.now, super.key});

  /// The clock for «موثّق من أسبوعين»; tests pin it.
  final DateTime? now;

  @override
  State<ProviderProfileTab> createState() => _ProviderProfileTabState();
}

class _ProviderProfileTabState extends State<ProviderProfileTab> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProviderDashboardProvider>().loadResponsiveness();
    });
  }

  Future<void> _refresh() async {
    final dashboard = context.read<ProviderDashboardProvider>();
    await dashboard.loadDashboard();
    await dashboard.loadResponsiveness();
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider>();
    final profile = dashboard.profile;
    return RefreshIndicator(
      color: AarastV3Color.primary,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AarastV3Space.x4,
          AarastV3Space.x2,
          AarastV3Space.x4,
          AarastV3Density.pageBottom,
        ),
        children: [
          if (profile == null)
            dashboard.isLoading
                ? const JourneyListState(
                    phase: JourneyListPhase.loading,
                    section: JourneySection.home,
                  )
                : JourneyListState(
                    phase: JourneyListPhase.error,
                    section: JourneySection.home,
                    onRetry: dashboard.loadDashboard,
                  )
          else
            ..._profile(context, dashboard, profile),
        ],
      ),
    );
  }

  List<Widget> _profile(
    BuildContext context,
    ProviderDashboardProvider dashboard,
    ProviderDashboardProfile profile,
  ) {
    final operations = dashboard.canUseProviderOperations;
    final canManage = dashboard.canManageProviderProfile;
    final responds = operations
        ? providerRespondsLabel(dashboard.responsiveness)
        : null;
    final verifiedAt = profile.verifiedAt;
    final city = profile.city?.nameAr.trim() ?? '';
    final published = dashboard.reviews.where((r) => r.isPublished).length;
    final tags = [
      if (verifiedAt != null)
        const JourneyTag(
          key: Key('provider-me-verified'),
          label: 'موثّق',
          color: AarastV3Color.mint,
          soft: AarastV3Color.mintSoft,
        ),
      // Said once: with his operations open, the «التقييمات» row below
      // carries it and opens them; the tag is for a closed profile only.
      if (profile.ratingCount > 0 && !operations)
        JourneyTag(
          key: const Key('provider-me-rating'),
          icon: LucideIcons.star,
          label: providerRatingLabel(
            profile.ratingAverage,
            profile.ratingCount,
          ),
          color: AarastV3Color.brandAccentStrong,
          soft: AarastV3Color.brandAccentSoft,
        ),
      if (responds != null)
        JourneyTag(
          key: const Key('provider-me-responds'),
          label: responds,
          color: AarastV3Color.cobalt,
          soft: AarastV3Color.cobaltSoft,
        ),
    ];
    return [
      const SizedBox(height: AarastV3Space.x1),
      ProviderIdentityRow(
        name: profile.businessName,
        kind: providerKindLine(
          category: profile.primaryCategory?.nameAr,
          city: profile.city?.nameAr,
        ),
        logoUrl: profile.markLogoUrl,
        trailing: canManage
            ? JourneyRoundButton(
                key: const Key('provider-me-edit'),
                icon: LucideIcons.pencil,
                tooltip: 'تعديل ملفك',
                onPressed: _busy ? null : () => _openEdit(context),
              )
            : null,
      ),
      if (tags.isNotEmpty) ...[
        const SizedBox(height: AarastV3Space.x2),
        Wrap(spacing: 6, runSpacing: 6, children: tags),
      ],
      // RA-BE-152 (Q-39): what waits for the team; the row above is still
      // what customers read.
      if (profile.pendingChange case final change?) ...[
        const SizedBox(height: AarastV3Space.x3),
        ProviderPendingChangeCard(
          key: const Key('provider-me-pending-change'),
          lines: change.lines,
          busy: dashboard.isSubmitting,
          onWithdraw: canManage ? () => _withdraw(context, dashboard) : null,
        ),
      ],
      // His public page exists only while he is approved.
      if (operations) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyButton(
          key: const Key('provider-me-preview'),
          label: 'كيف يراك العرسان',
          icon: LucideIcons.eye,
          background: AarastV3Color.primarySoft,
          foreground: AarastV3Color.primary,
          expand: true,
          large: true,
          onPressed: () => context.push(AppRouter.providerDetails(profile.id)),
        ),
      ],
      const SizedBox(height: AarastV3Space.x3),
      JourneyList(
        children: [
          if (operations) ...[
            JourneyListRow(
              key: const Key('provider-profile-services'),
              icon: LucideIcons.package,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'خدماتك وباقاتك',
              subtitle: providerServicesLine(
                dashboard.services,
                dashboard.packages,
              ),
              // «من 250,0…» was cut at 320 and text 1.3: a price is whole.
              subtitleMaxLines: 2,
              onTap: () => context.push(AppRouter.providerServices),
            ),
            JourneyListRow(
              key: const Key('provider-me-gallery'),
              icon: LucideIcons.image,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'معرض الأعمال',
              subtitle: providerGalleryLine(profile),
              onTap: () => context.push(AppRouter.providerGallery),
            ),
          ],
          if (city.isNotEmpty)
            JourneyListRow(
              key: const Key('provider-me-coverage'),
              icon: LucideIcons.mapPin,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'التغطية',
              subtitle: city,
              onTap: canManage
                  ? () => context.push(AppRouter.providerProfileEdit)
                  : null,
            ),
          if (verifiedAt != null)
            JourneyListRow(
              key: const Key('provider-me-verification'),
              icon: LucideIcons.badgeCheck,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'التوثيق',
              subtitle: 'موثّق ${_since(verifiedAt)}',
            ),
          if (operations) ...[
            JourneyListRow(
              key: const Key('provider-me-reviews'),
              icon: LucideIcons.star,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'التقييمات',
              subtitle: published == 0
                  ? 'لا تقييمات بعد'
                  : profile.ratingCount > 0
                  ? providerRatingLabel(
                      profile.ratingAverage,
                      profile.ratingCount,
                    )
                  : arabicCount(
                      published,
                      one: 'تقييم واحد',
                      two: 'تقييمان',
                      few: 'تقييمات',
                      many: 'تقييمًا',
                      other: 'تقييم',
                    ),
              onTap: () => showJourneySheet<void>(
                context: context,
                builder: (_) => ProviderReviewsSheet(all: dashboard.reviews),
              ),
            ),
            JourneyListRow(
              key: const Key('provider-me-performance'),
              icon: LucideIcons.barChart3,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'أداؤك',
              subtitle: 'آخر 30 يومًا',
              onTap: () => context.push(AppRouter.providerPerformance),
            ),
            // B-18 (p47): the customers' agreed, paid and left, read only.
            JourneyListRow(
              key: const Key('provider-me-ledger'),
              icon: LucideIcons.wallet,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'ما سجّله العرسان لك',
              subtitle: 'ما وصلك والباقي لك، كما سجّلوه في خططهم',
              subtitleMaxLines: 2,
              onTap: () => context.push(AppRouter.providerLedger),
            ),
            // D189: what heads the receipts he sends.
            if (context.watch<ProviderOwnBookingsProvider?>() != null)
              JourneyListRow(
                key: const Key('provider-me-receipt'),
                icon: LucideIcons.receipt,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
                title: aarastText.ownReceiptSettings,
                subtitle: aarastText.ownReceiptSettingsRow,
                subtitleMaxLines: 2,
                onTap: () => ProviderReceiptSettingsScreen.open(context),
              ),
            // B-20: how many weddings he takes on one day; not drawn on
            // p35 (the drawn teams are gone for good, D41).
            JourneyListRow(
              key: const Key('provider-me-capacity'),
              icon: LucideIcons.calendarDays,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'كم عرسًا تقبل في اليوم',
              subtitle: profile.dailyBookingCapacity == 1
                  ? 'عرس واحد'
                  : arabicCount(
                      profile.dailyBookingCapacity,
                      one: 'عرس واحد',
                      two: 'عرسان',
                      few: 'أعراس',
                      many: 'عرسًا',
                    ),
              onTap: () => showJourneySheet<void>(
                context: context,
                builder: (_) => ProviderCapacitySheet(
                  initial: profile.dailyBookingCapacity,
                  save: (value) async =>
                      await dashboard.updateDailyCapacity(value)
                      ? null
                      : dashboard.errorMessage ??
                            'لم نتمكن من حفظ العدد. أعد المحاولة.',
                ),
              ),
            ),
            // D189 (8): his own choice to work each day in two periods.
            ProviderByPeriodRow(byPeriod: profile.bookingByPeriod),
            // B-43: the placement the team recorded, and until when; not
            // drawn on p35 (handoff design differences). Shown only while one
            // is recorded, and it leads nowhere: the app never invites paying
            // for it outside the store (D96, Play's payments policy).
            if (providerFeaturedLine(
                  startsAt: profile.featuredStartsAt,
                  endsAt: profile.featuredEndsAt,
                  now: widget.now,
                )
                case final featured?)
              JourneyListRow(
                key: const Key('provider-me-featured'),
                icon: LucideIcons.crown,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
                title: 'الظهور المميز',
                subtitle: featured,
              ),
            JourneyListRow(
              key: const Key('provider-me-share'),
              icon: LucideIcons.share2,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: 'مشاركة ملفك',
              subtitle: 'بطاقة لحالة واتساب',
              onTap: () => context.push(AppRouter.providerShare),
            ),
          ],
          JourneyListRow(
            key: const Key('provider-me-settings'),
            icon: LucideIcons.settings,
            color: AarastV3Color.primary,
            soft: AarastV3Color.primarySoft,
            title: 'الإعدادات',
            subtitle: 'الإشعارات والحساب',
            onTap: () => context.push(AppRouter.providerSettings),
          ),
        ],
      ),
    ];
  }

  Future<void> _withdraw(
    BuildContext context,
    ProviderDashboardProvider dashboard,
  ) async {
    final withdrawn = await dashboard.withdrawProfileChange();
    if (!context.mounted) return;
    if (withdrawn) {
      AarastToast.showSuccess(context, 'سحبت التعديل، وبقي ملفك كما كان.');
    } else {
      AarastToast.showError(
        context,
        dashboard.errorMessage ?? 'لم يُسحب التعديل.',
      );
    }
  }

  /// «من أسبوعين».
  String _since(DateTime at) {
    final ago = providerAgoLabel(at, now: widget.now);
    return switch (ago) {
      'اليوم' => 'اليوم',
      'أمس' => 'منذ أمس',
      _ => 'منذ ${ago.replaceFirst('قبل ', '')}',
    };
  }

  /// His details, logo and cover, from the pencil by his name.
  Future<void> _openEdit(BuildContext context) async {
    final choice = await showJourneySheet<String>(
      context: context,
      builder: (sheetContext) => JourneySheetBody(
        title: 'تعديل ملفك',
        children: [
          JourneyList(
            children: [
              JourneyListRow(
                key: const Key('provider-me-edit-details'),
                icon: LucideIcons.fileEdit,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
                title: 'بياناتك',
                subtitle: 'الاسم والمدينة والنبذة',
                onTap: () => Navigator.of(sheetContext).pop('details'),
              ),
              JourneyListRow(
                key: const Key('provider-me-edit-logo'),
                icon: LucideIcons.store,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
                title: 'الشعار',
                subtitle: 'الصورة التي بجانب اسمك',
                onTap: () => Navigator.of(sheetContext).pop('provider-logo'),
              ),
              JourneyListRow(
                key: const Key('provider-me-edit-cover'),
                icon: LucideIcons.image,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
                title: 'الغلاف',
                subtitle: 'الصورة العريضة أعلى ملفك',
                onTap: () => Navigator.of(sheetContext).pop('provider-cover'),
              ),
            ],
          ),
        ],
      ),
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'details') {
      await context.push(AppRouter.providerProfileEdit);
      return;
    }
    await _upload(choice);
  }

  Future<void> _upload(String purpose) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 84,
      maxWidth: purpose == 'provider-cover' ? 2200 : 1200,
    );
    if (file == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final ticket = await context.read<MediaUploadApi>().uploadImage(
        file: file,
        purpose: purpose,
      );
      if (!mounted) return;
      final dashboard = context.read<ProviderDashboardProvider>();
      final saved = await dashboard.updateProfileMedia(
        logoUrl: purpose == 'provider-logo' ? ticket.publicUrl : null,
        coverUrl: purpose == 'provider-cover' ? ticket.publicUrl : null,
      );
      if (!mounted) return;
      if (!saved) {
        AarastToast.showError(
          context,
          dashboard.errorMessage ?? 'لم نتمكن من حفظ الصورة في ملفك.',
        );
        return;
      }
      final logo = purpose == 'provider-logo';
      final waiting = dashboard.profile?.pendingChange;
      AarastToast.showSuccess(
        context,
        providerImageSavedLine(
          logo: logo,
          waits: (logo ? waiting?.logoUrl : waiting?.coverUrl) != null,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) AarastToast.showError(context, error.message);
    } catch (_) {
      if (mounted) {
        AarastToast.showError(context, 'لم نتمكن من رفع الصورة. أعد المحاولة.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
