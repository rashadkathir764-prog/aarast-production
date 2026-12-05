import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../models/provider_board.dart';
import 'provider_result_card.dart' show planSideOf;

/// f01 «خدمات عرسك»: every service of the wedding and how far it got, with
/// the one next step on each row. The wedding is the owner's «عرسك» and a
/// participant's «العرس» (NEW-968).
class ProviderBoardView extends StatelessWidget {
  const ProviderBoardView({
    required this.rows,
    required this.onOpen,
    required this.onSearch,
    this.onExplore,
    this.canAddItems = true,
    super.key,
  });

  final List<ProviderBoardRow> rows;

  /// Whether the reader adds the wedding's items in the money. One who
  /// manages the providers but not the money is told where the services
  /// come from, never asked to add them (NEW-968).
  final bool canAddItems;
  final ValueChanged<ProviderBoardRow> onOpen;
  final ValueChanged<ProviderBoardRow> onSearch;

  /// Opens «الدليل»: the way to start from an empty board.
  final VoidCallback? onExplore;

  @override
  Widget build(BuildContext context) {
    final wedding = context.journeyProfile.wedding;
    if (rows.isEmpty) {
      return JourneyBox(
        key: const ValueKey('provider-board-empty'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              aarastText.providersBoardEmptyTitle(wedding),
              style: JourneyType.of(JourneyType.lead, weight: JourneyType.bold),
            ),
            const SizedBox(height: AarastV3Space.x1),
            Text(
              canAddItems
                  ? aarastText.providersBoardEmptyHelp(
                      wedding,
                      context.gender,
                      aarastText.providersVenueItem(planSideOf(context)),
                    )
                  : aarastText.providersBoardEmptyHelpReader(
                      context.gender,
                      aarastText.providersVenueItem(planSideOf(context)),
                    ),
              style: JourneyType.of(
                JourneyType.body,
                color: AarastV3Color.textMuted,
              ),
            ),
            // An empty board names where to start, with the way there.
            if (onExplore != null) ...[
              const SizedBox(height: AarastV3Space.x3),
              JourneyButton(
                key: const ValueKey('provider-board-empty-explore'),
                label: context.say('ابحث في الدليل', 'ابحثي في الدليل'),
                icon: LucideIcons.search,
                background: context.accent.primary,
                expand: true,
                onPressed: onExplore,
              ),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AarastV3Space.x1,
            0,
            AarastV3Space.x1,
            AarastV3Space.x2,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  aarastText.providersBoardTitle(wedding),
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  'طلب · عرض · طلب حجز · محجوز',
                  textAlign: TextAlign.end,
                  style: JourneyType.of(
                    JourneyType.small,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
        JourneyBox(
          padding: EdgeInsets.zero,
          child: JourneyList(
            children: [
              for (final row in rows)
                _BoardRow(
                  key: ValueKey('provider-board-${row.key}'),
                  row: row,
                  onOpen: () => onOpen(row),
                  onSearch: () => onSearch(row),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The picture beside a service's name. Only a picture: which providers an
/// item searches and where an offer is filed come from the server (G40,
/// `providerCategoryIds`), never from these words.
IconData providerServiceIcon(String name) =>
    switch (providerServiceKind(name)) {
      'hall' => LucideIcons.building2,
      'food' => LucideIcons.utensils,
      'photo' => LucideIcons.camera,
      'decor' => LucideIcons.flower2,
      'music' => LucideIcons.music,
      'attire' => LucideIcons.shirt,
      'beauty' => LucideIcons.scissors,
      'qat' => LucideIcons.leaf,
      'perfume' => LucideIcons.flame,
      'henna' => LucideIcons.sparkles,
      _ => LucideIcons.store,
    };

/// The kind of service a name reads as ('hall', 'food', … or 'other'), for
/// its picture and for the examples a provider sees while writing about it.
/// Like the picture, never used to decide anything.
String providerServiceKind(String name) {
  final source = _iconKey(name);
  if (source.isEmpty) return 'other';
  for (final (words, kind) in _serviceKinds) {
    if (words.any((word) => source.contains(_iconKey(word)))) return kind;
  }
  return 'other';
}

const _serviceKinds = <(List<String>, String)>[
  (['صالة', 'صالات', 'قاعة', 'قاعات', 'hall', 'venue'], 'hall'),
  (['غداء', 'عشاء', 'ضيافة', 'بوفيه', 'تموين', 'وجبات', 'ماء', 'cater'], 'food'),
  (['تصوير', 'مصور', 'فيديو', 'كاميرا', 'photo', 'video'], 'photo'),
  (['كوشة', 'ديكور', 'ورد', 'زفة', 'decor'], 'decor'),
  (
    ['فنان', 'فرقة', 'منشد', 'مزمار', 'مبرع', 'ديجي', 'dj', 'music', 'ترفيه'],
    'music',
  ),
  (['فستان', 'أزياء', 'ملابس', 'ملبوسات', 'بدلة', 'dress'], 'attire'),
  (['صالون', 'مكياج', 'تجميل', 'كوافير', 'beauty', 'salon'], 'beauty'),
  (['قات', 'مقوت', 'qat'], 'qat'),
  (['بخور', 'عطور', 'عطر', 'perfume'], 'perfume'),
  (['نقش', 'نقاش', 'حناء', 'مزين', 'henna'], 'henna'),
];

String _iconKey(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'[ً-ْـ]'), '');

class _BoardRow extends StatelessWidget {
  const _BoardRow({
    required this.row,
    required this.onOpen,
    required this.onSearch,
    super.key,
  });

  final ProviderBoardRow row;
  final VoidCallback onOpen;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final Widget trailing;
    // G40: «ابحث» only where the server lists categories to search; an
    // empty directory search would not be the truth.
    final searchable = row.providerCategoryIds.isNotEmpty;
    if (row.booked) {
      trailing = const JourneyTag(
        label: 'محجوز',
        color: AarastV3Color.mint,
        soft: AarastV3Color.mintSoft,
      );
    } else if (row.stage == 0 && !searchable) {
      trailing = const SizedBox.shrink();
    } else if (row.stage == 0) {
      trailing = _SoftAction(
        label: context.say('ابحث', 'ابحثي'),
        onTap: onSearch,
      );
    } else if (row.waitingOffers >= 2) {
      trailing = _SoftAction(
        label: context.say('قارن', 'قارني'),
        onTap: onOpen,
      );
    } else if (row.waitingOffers == 1) {
      trailing = _SoftAction(
        label: context.say('افتح العرض', 'افتحي العرض'),
        onTap: onOpen,
      );
    } else {
      trailing = const Icon(
        LucideIcons.chevronLeft,
        size: AarastV3Icon.md,
        color: AarastV3Color.textFaint,
      );
    }
    return InkWell(
      onTap: row.stage != 0
          ? onOpen
          : searchable
          ? onSearch
          : null,
      child: Padding(
        padding: AarastV3Density.chipInsets,
        child: JourneyEndRow(
          start: Row(
            children: [
              JourneyIconTile(
                icon: providerServiceIcon(row.title),
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                size: AarastV3Size.mark,
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.title,
                      style: JourneyType.of(
                        JourneyType.lead,
                        weight: JourneyType.bold,
                      ),
                    ),
                    Text(
                      row.detail,
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                    const SizedBox(height: AarastV3Space.x1),
                    _StageBar(stage: row.stage),
                  ],
                ),
              ),
            ],
          ),
          // Like JourneyListRow: the action never squeezes the name out.
          end: trailing,
        ),
      ),
    );
  }
}

/// Four short bars: طلب · عرض · طلب حجز · محجوز.
class _StageBar extends StatelessWidget {
  const _StageBar({required this.stage});

  final int stage;

  @override
  Widget build(BuildContext context) {
    const labels = ['لم يبدأ', 'طلب', 'عرض', 'طلب حجز', 'محجوز'];
    return Semantics(
      label: labels[stage],
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++) ...[
            Flexible(
              child: Container(
                width: AarastV3Space.x4,
                height: AarastV3Size.bar,
                decoration: BoxDecoration(
                  color: i < stage
                      ? (stage == 4
                            ? AarastV3Color.mint
                            : context.accent.primary)
                      : AarastV3Color.line,
                  borderRadius: BorderRadius.circular(AarastV3Radius.xs),
                ),
              ),
            ),
            if (i < 3) const SizedBox(width: AarastV3Space.x1),
          ],
        ],
      ),
    );
  }
}

class _SoftAction extends StatelessWidget {
  const _SoftAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.accent.primarySoft,
      borderRadius: BorderRadius.circular(AarastV3Radius.control),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AarastV3Radius.control),
        child: Padding(
          padding: AarastV3Density.chipInsets,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: JourneyType.of(
              JourneyType.body,
              weight: JourneyType.bold,
              color: context.accent.primary,
            ),
          ),
        ),
      ),
    );
  }
}
