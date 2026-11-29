import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/facts_line.dart';
import '../../marketplace/marketplace_api.dart'
    show
        MarketplaceService,
        ProviderDashboardProfile,
        ProviderPackage,
        ProviderReview,
        ProviderReviewReply,
        portfolioSocialLabel,
        portfolioSocialNetworks;
import 'provider_request_parts.dart' show providerGroupedAmount;

/// A fixed dimension of this layout, not a spacing step (D74).
const _profileLabelWidth = 72.0;

/// «قبل أسبوعين»: how long ago, in the words p36 and p35 use.
String providerAgoLabel(DateTime then, {DateTime? now}) {
  final clock = now ?? appNow();
  final local = then.toLocal();
  final days = DateTime(
    clock.year,
    clock.month,
    clock.day,
  ).difference(DateTime(local.year, local.month, local.day)).inDays;
  if (days < 1) return 'اليوم';
  if (days == 1) return 'أمس';
  if (days < 14) {
    return 'قبل ${arabicDays(days)}';
  }
  if (days < 30) {
    final weeks = days ~/ 7;
    return 'قبل ${arabicCount(weeks, one: 'أسبوع', two: 'أسبوعين', few: 'أسابيع', many: 'أسبوعًا')}';
  }
  if (days >= 365) return 'قبل أكثر من سنة';
  final months = days ~/ 30;
  return 'قبل ${arabicCount(months, one: 'شهر', two: 'شهرين', few: 'أشهر', many: 'شهرًا')}';
}

/// p35's «الظهور المميز» line (B-43): «مميز لين 31 ديسمبر» while the team's
/// recorded placement runs, «يبدأ 1 يناير · لين 31 مارس» for one booked
/// later, and null with none: the app never invites paying for it outside
/// the store (D96, Play's payments policy). `endsAt` starts the day after
/// the last one covered, in Sana'a time, and is the end of his run of
/// renewals (the server joins back-to-back ones). It is read against the
/// clock when shown: a profile loaded before the end does not keep saying
/// «مميز» after it.
String? providerFeaturedLine({
  DateTime? startsAt,
  DateTime? endsAt,
  DateTime? now,
}) {
  final clock = now ?? appNow();
  if (startsAt == null || endsAt == null || !endsAt.isAfter(clock)) {
    return null;
  }
  final lastDay = formatArabicDayMonth(
    _sanaaDay(endsAt.subtract(const Duration(milliseconds: 1))),
  );
  if (startsAt.isAfter(clock)) {
    return 'يبدأ ${formatArabicDayMonth(_sanaaDay(startsAt))} · حتى $lastDay';
  }
  return 'مميز حتى $lastDay';
}

DateTime _sanaaDay(DateTime at) {
  final sanaa = at.toUtc().add(const Duration(hours: 3));
  return DateTime(sanaa.year, sanaa.month, sanaa.day);
}

/// «3 ساعات», «يومين»: a reply time in hours, as p39 reads it.
String providerHoursLabel(int hours) {
  if (hours < 24) {
    return arabicCount(
      hours < 1 ? 1 : hours,
      one: 'ساعة',
      two: 'ساعتين',
      few: 'ساعات',
      many: 'ساعة',
    );
  }
  final days = (hours / 24).ceil();
  return arabicDays(days);
}

/// «4.7 · 38 تقييم».
String providerRatingLabel(double average, int count) =>
    '${average.toStringAsFixed(1)} · ${arabicCount(count, one: 'تقييم واحد', two: 'تقييمان', few: 'تقييمات', many: 'تقييمًا', other: 'تقييم')}';

/// p35 «معرض الشغل» (B-16): «18 صورة · تيك توك مربوط», the photos he keeps
/// (refused ones aside) and the networks he linked.
String providerGalleryLine(ProviderDashboardProfile profile) {
  final photos = profile.portfolioPhotos;
  final parts = [
    photos == 0
        ? 'لا صور بعد'
        : arabicCount(
            photos,
            one: 'صورة واحدة',
            two: 'صورتان',
            few: 'صور',
            many: 'صورة',
          ),
    for (final network in portfolioSocialNetworks)
      if (profile.socialNetworks.contains(network))
        '${portfolioSocialLabel(network)} مربوط',
  ];
  return factsLine(parts);
}

/// «3 خدمات · باقتين · من 350,000»: what he offers and the lowest price
/// among the active ones; what to add first when he has none.
String providerServicesLine(
  List<MarketplaceService> services,
  List<ProviderPackage> packages,
) {
  if (services.isEmpty && packages.isEmpty) return 'خدماتك وأسعارك';
  num? lowest;
  for (final price in [
    for (final service in services)
      if (service.isActive) service.basePrice,
    for (final package in packages)
      if (package.isActive) package.price,
  ]) {
    final value = num.tryParse(price?.trim() ?? '');
    if (value != null && value > 0 && (lowest == null || value < lowest)) {
      lowest = value;
    }
  }
  return factsLine([
    if (services.isNotEmpty)
      arabicCount(
        services.length,
        one: 'خدمة واحدة',
        two: 'خدمتان',
        few: 'خدمات',
        many: 'خدمة',
      ),
    if (packages.isNotEmpty)
      arabicCount(
        packages.length,
        one: 'باقة واحدة',
        two: 'باقتان',
        few: 'باقات',
        many: 'باقة',
      ),
    if (lowest != null) 'من ${providerGroupedAmount('$lowest')}',
  ]);
}

/// «الأسعار بريال صنعاء»: the currency his prices are in, when they share
/// one.
String? providerPricesCurrencyLine(
  List<MarketplaceService> services,
  List<ProviderPackage> packages,
) {
  final currencies = {
    for (final service in services)
      if (service.basePrice?.trim().isNotEmpty == true)
        (service.currency ?? defaultCurrencyCode).toUpperCase(),
    for (final package in packages)
      if (package.price?.trim().isNotEmpty == true)
        (package.currency ?? defaultCurrencyCode).toUpperCase(),
  };
  if (currencies.length != 1) return null;
  return 'الأسعار ب${currencySpokenLabelAr(currencies.single)}';
}

/// p35 «التقييمات»: the published reviews, as customers read them on his
/// page (D35), and how many are not shown. Each card is p27's: the name,
/// the stars and the words in quotes, with his reply under it (B-09); a
/// card opens p27, where he replies once. The server keeps no occasion or
/// tags (F15) and no reports (B-28), so the card says when the review was
/// written instead of «الزفة · 21 يناير», and no «بلّغ عنه» is offered.
class ProviderReviewsSheet extends StatelessWidget {
  const ProviderReviewsSheet({required this.all, super.key});

  final List<ProviderReview> all;

  @override
  Widget build(BuildContext context) {
    final reviews = [
      for (final review in all)
        if (review.isPublished) review,
    ];
    final hidden = all.length - reviews.length;
    return JourneySheetBody(
      title: 'التقييمات',
      subtitle: [
        reviews.isEmpty
            ? 'لا تقييم منشور بعد'
            : '${arabicCount(reviews.length, one: 'تقييم واحد', two: 'تقييمان', few: 'تقييمات', many: 'تقييمًا', other: 'تقييم')} في ملفك',
        // Hidden by the admin or waiting for review (D35).
        if (hidden == 1) 'وتقييم لا يظهر للعرسان',
        if (hidden > 1)
          'و${arabicCount(hidden, one: '', two: 'تقييمان لا يظهران', few: 'تقييمات لا تظهر', many: 'تقييمًا لا تظهر')} للعرسان',
      ].join('، '),
      children: [
        if (reviews.isEmpty)
          const JourneyNote(
            icon: LucideIcons.star,
            text: 'التقييمات تصل من العرسان بعد أعراسهم، وتظهر هنا وفي ملفك.',
          )
        else
          for (final review in reviews) ...[
            AarastPressable(
              key: Key('provider-review-open-${review.id}'),
              onTap: () {
                Navigator.of(context).pop();
                context.push(AppRouter.providerReview(review.id));
              },
              child: ProviderReviewCard(review: review),
            ),
            if (review.reply case final reply?) ...[
              const SizedBox(height: AarastV3Space.x1),
              ProviderReviewReplyBox(reply: reply),
            ],
            const SizedBox(height: AarastV3Space.x2),
          ],
      ],
    );
  }
}

/// p27's review card: «محمد» and five stars, when it was written, and the
/// words in quotes.
class ProviderReviewCard extends StatelessWidget {
  const ProviderReviewCard({required this.review, this.now, super.key});

  final ProviderReview review;

  /// The clock the age line reads; the device's when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final name = review.userName?.trim().isNotEmpty == true
        ? review.userName!.trim()
        // RA-MO-303: the reviewer may be a bride.
        : 'من عملاء اعّرست';
    final comment = review.comment?.trim() ?? '';
    final written = review.createdAt;
    final rating = review.rating.clamp(0, 5);
    return JourneyBox(
      key: Key('provider-review-${review.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  name,
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                  ),
                ),
              ),
              const SizedBox(width: AarastV3Space.x2),
              Semantics(
                label: '$rating من 5',
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var star = 1; star <= 5; star++)
                        Icon(
                          LucideIcons.star,
                          size: AarastV3Icon.sm,
                          color: star <= rating
                              ? AarastV3Color.saffron
                              : AarastV3Color.line,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (written != null)
            Text(
              providerAgoLabel(written, now: now),
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: AarastV3Space.x2),
            Text(
              '«$comment»',
              style: JourneyType.of(
                JourneyType.body,
                height: AarastV3Line.reading,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// p27's «ردك» once he replied: his words as customers read them under the
/// review, or that the team hid them (a10).
class ProviderReviewReplyBox extends StatelessWidget {
  const ProviderReviewReplyBox({required this.reply, super.key});

  final ProviderReviewReply reply;

  @override
  Widget build(BuildContext context) {
    return JourneyBox(
      key: const Key('provider-review-reply'),
      borderColor: AarastV3Color.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reply.isHidden
                ? 'ردك · فريق اعّرست أخفاه، فلا يراه العرسان'
                : 'ردك · يراه الجميع تحت التقييم',
            style: JourneyType.of(
              JourneyType.small,
              color: reply.isHidden
                  ? AarastV3Color.danger
                  : AarastV3Color.textMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x1),
          Text(
            reply.body,
            style: JourneyType.of(
              JourneyType.lead,
              weight: JourneyType.bold,
              height: AarastV3Line.reading,
            ),
          ),
        ],
      ),
    );
  }
}

/// B-20: «كم عرس تاخذ في اليوم», 1 to 20. A lower number keeps the
/// bookings he already confirmed; a day that reaches it is full. [save]
/// returns the error to show, or null once saved.
class ProviderCapacitySheet extends StatefulWidget {
  const ProviderCapacitySheet({
    required this.initial,
    required this.save,
    super.key,
  });

  final int initial;
  final Future<String?> Function(int value) save;

  @override
  State<ProviderCapacitySheet> createState() => _ProviderCapacitySheetState();
}

class _ProviderCapacitySheetState extends State<ProviderCapacitySheet> {
  late int _value = widget.initial;
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    final error = await widget.save(_value);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      AarastToast.showError(context, error);
      return;
    }
    AarastToast.showSuccess(context, 'تغيّر عدد الأعراس في اليوم.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return JourneySheetBody(
      title: 'كم عرسًا تقبل في اليوم',
      subtitle: 'يمتلئ اليوم حين تبلغ حجوزاته المؤكدة هذا العدد.',
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              key: const Key('provider-capacity-less'),
              tooltip: 'أقل',
              icon: const Icon(LucideIcons.minus),
              onPressed: _value > 1 && !_busy
                  ? () => setState(() => _value -= 1)
                  : null,
            ),
            SizedBox(
              width: _profileLabelWidth,
              child: Text(
                '$_value',
                key: const Key('provider-capacity-value'),
                textAlign: TextAlign.center,
                style: JourneyType.of(
                  JourneyType.lead,
                  weight: JourneyType.bold,
                ),
              ),
            ),
            IconButton(
              key: const Key('provider-capacity-more'),
              tooltip: 'أكثر',
              icon: const Icon(LucideIcons.plus),
              onPressed: _value < 20 && !_busy
                  ? () => setState(() => _value += 1)
                  : null,
            ),
          ],
        ),
        if (_value < widget.initial) ...[
          const SizedBox(height: AarastV3Space.x2),
          const JourneyNote(
            text:
                'الحجوزات المؤكدة تبقى، لكن اليوم الممتلئ لا يُؤكَّد فيه حجز إضافي.',
          ),
        ],
        const SizedBox(height: AarastV3Space.x3),
        JourneyButton(
          key: const Key('provider-capacity-save'),
          label: 'حفظ العدد',
          expand: true,
          loading: _busy,
          onPressed: _busy || _value == widget.initial ? null : _save,
        ),
      ],
    );
  }
}

/// What he reads after sending a new logo or cover: once approved it waits
/// for the team (RA-BE-152), before that it is his at once.
String providerImageSavedLine({required bool logo, required bool waits}) {
  final word = logo ? 'شعارك' : 'غلافك';
  return waits
      ? 'وصل $word الجديد، ويظهر للعرسان بعد مراجعتنا.'
      : 'تغيّر $word.';
}

/// RA-BE-152 (Q-39 (أ)): p35's «قيد المراجعة». Once approved, his new name,
/// logo, cover, city or category wait for the team; customers keep seeing
/// the live ones until it is approved. He can take it back.
class ProviderPendingChangeCard extends StatelessWidget {
  const ProviderPendingChangeCard({
    required this.lines,
    required this.onWithdraw,
    this.busy = false,
    super.key,
  });

  /// «الاسم: …», «شعار جديد»: what waits, one item per field.
  final List<String> lines;
  final VoidCallback? onWithdraw;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return JourneyBox(
      borderColor: AarastV3Color.line,
      borderWidth: AarastV3Space.hair,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.hourglass,
                size: AarastV3Icon.sm,
                color: AarastV3Color.brandAccentStrong,
              ),
              const SizedBox(width: AarastV3Space.x2),
              Text(
                'قيد المراجعة',
                style: JourneyType.of(
                  JourneyType.lead,
                  weight: JourneyType.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AarastV3Space.x1),
          Text(factsLine(lines), style: JourneyType.of(JourneyType.body)),
          const SizedBox(height: AarastV3Space.x1),
          Text(
            'العرسان يرون ملفك الحالي حتى نوافق على التعديل.',
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
              height: AarastV3Line.reading,
            ),
          ),
          const SizedBox(height: AarastV3Space.x3),
          JourneyButton.quiet(
            key: const Key('provider-me-withdraw-change'),
            label: 'اسحب التعديل',
            icon: LucideIcons.undo2,
            loading: busy,
            onPressed: busy ? null : onWithdraw,
          ),
        ],
      ),
    );
  }
}
