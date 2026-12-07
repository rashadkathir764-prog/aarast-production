import 'package:flutter/material.dart';

import '../../../core/experience_v3/aarast_journey.dart';
import '../../../core/experience_v3/aarast_journey_profile.dart';
import '../../../core/experience_v3/aarast_v3_foundations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/aarast_pressable.dart';

class AarastNavigationItem {
  const AarastNavigationItem({
    required this.icon,
    required this.label,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final int badge;
}

class AarastPlanNavigationBar extends StatelessWidget {
  const AarastPlanNavigationBar({
    required List<AarastNavigationItem> this.items,
    required this.activeIndex,
    required this.onSelected,
    super.key,
  });

  /// The plan's five tabs, named and coloured in the plan's profile.
  const AarastPlanNavigationBar.plan({
    required this.activeIndex,
    required this.onSelected,
    super.key,
  }) : items = null;

  /// Other bars' tabs; null draws the plan's five [JourneySection]s.
  final List<AarastNavigationItem>? items;
  final int activeIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final planTabs = this.items == null;
    final items =
        this.items ??
        [
          for (final section in JourneySection.values)
            AarastNavigationItem(
              icon: section.icon,
              label: section.labelOf(context),
            ),
        ];
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final extraHeight = ((textScale - 1).clamp(0.0, 1.0) * _navigationGrowth)
        .toDouble();

    // The bar speaks the app's own language: the shape of its sheets (white,
    // 24 corners on top, a hairline edge, resting on the bottom edge). Every
    // tab is the same width with its icon over its name; the chosen one has a
    // soft pill behind its icon and its name in the plan's colour (D187), so
    // the row never jumps when a tab changes.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AarastV3Color.paper,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AarastV3Radius.sheet),
          ),
          border: Border.all(color: AarastV3Color.line),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AarastV3Space.x2,
              AarastV3Space.x2,
              AarastV3Space.x2,
              AarastV3Space.x1,
            ),
            child: SizedBox(
              height: _navigationHeight + extraHeight,
              child: Row(
                children: [
                  for (var index = 0; index < items.length; index++)
                    Expanded(
                      child: _PlanNavigationItem(
                        item: items[index],
                        active: activeIndex == index,
                        color: planTabs
                            ? JourneySection.values[index].colorOf(context)
                            : context.accent.primary,
                        onTap: () => onSelected(index),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tab's height: an icon over its name, a full touch target (D74).
const _navigationHeight = AarastV3Size.navigationTab;

/// What the bar grows by at the largest text size the app allows.
const _navigationGrowth = 18.0;

/// The chosen tab's pill behind its icon (Material 3's indicator width).
const _pillWidth = AarastV3Space.x16;

class _PlanNavigationItem extends StatelessWidget {
  const _PlanNavigationItem({
    required this.item,
    required this.active,
    required this.onTap,
    required this.color,
  });

  final AarastNavigationItem item;
  final bool active;
  final VoidCallback onTap;

  /// The plan's colour: the chosen tab's fill.
  final Color color;

  @override
  Widget build(BuildContext context) {
    // D187 (Rashad: «عدم الاتزان في شريط التنقل السفلي»): the chosen tab is
    // its icon on a soft pill of the plan's colour and its name in that
    // colour, not a whole block filled; the five keep one weight.
    final foreground = active ? color : AarastV3Color.textMuted;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTheme.motionFast;
    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(item.icon, color: foreground, size: AarastV3Icon.md),
        if (item.badge > 0)
          PositionedDirectional(
            start: -AarastV3Space.x2,
            top: -AarastV3Space.x1,
            child: Container(
              constraints: const BoxConstraints(minWidth: AarastV3Space.x4),
              height: AarastV3Space.x4,
              padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.x1),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AarastV3Color.danger,
                borderRadius: BorderRadius.circular(AarastV3Radius.pill),
                border: Border.all(color: AarastV3Color.paper),
              ),
              child: Text(
                item.badge > 9 ? '9+' : '${item.badge}',
                // «9+» reads as written, not mirrored into «+9».
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.noScaling,
                style: JourneyType.of(
                  JourneyType.badge,
                  weight: JourneyType.bold,
                  color: AarastV3Color.onPrimary,
                ),
              ),
            ),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.half),
      child: AarastPressable(
        onTap: onTap,
        semanticLabel: item.badge > 0
            ? '${item.label}، إشعارات غير مقروءة: ${item.badge}'
            : item.label,
        selected: active,
        borderRadius: BorderRadius.circular(AarastV3Radius.surface),
        child: SizedBox(
          key: ValueKey('${item.label}-$active'),
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                key: active ? const Key('plan-nav-active-pill') : null,
                duration: motion,
                curve: AppTheme.motionCurve,
                width: active ? _pillWidth : AarastV3Space.x8,
                height: AarastV3Space.x8,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // The plan's own soft colour (the icon tint, D187).
                  color: active
                      ? context.accent.primarySoft
                      : AarastV3Color.paper,
                  borderRadius: BorderRadius.circular(AarastV3Radius.pill),
                ),
                child: icon,
              ),
              const SizedBox(height: AarastV3Space.x1),
              // A tab name shrinks a little before it is ever cut, and keeps
              // air to the tab's edge so two names never touch (RA-MO-328).
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AarastV3Space.x1,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      style: JourneyType.of(
                        JourneyType.small,
                        weight: active ? JourneyType.bold : FontWeight.w500,
                        color: foreground,
                        height: AarastV3Line.tight,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
