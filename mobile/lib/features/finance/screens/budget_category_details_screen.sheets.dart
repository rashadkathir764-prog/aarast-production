part of 'budget_category_details_screen.dart';

/// w18: the item went over what it was given.
class _OverCard extends StatelessWidget {
  const _OverCard({
    required this.over,
    required this.agreed,
    required this.allocated,
  });

  final String over;
  final String agreed;
  final String allocated;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('category-over'),
      padding: const EdgeInsets.all(AarastV3Space.x4),
      decoration: BoxDecoration(
        color: AarastV3Color.paper,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
        border: Border.all(
          color: AarastV3Color.danger,
          width: AarastV3Size.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.alertTriangle,
                size: AarastV3Icon.md,
                color: AarastV3Color.danger,
              ),
              const SizedBox(width: AarastV3Space.x2),
              Expanded(
                child: Text(
                  'تجاوز المخصص له بـ$over',
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                    color: AarastV3Color.danger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AarastV3Space.x2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '$agreed من $allocated',
              style: JourneyType.of(
                JourneyType.pageTitle,
                weight: JourneyType.bold,
              ),
            ),
          ),
          const SizedBox(height: AarastV3Space.x2),
          const JourneyBar(value: 1, color: AarastV3Color.danger),
        ],
      ),
    );
  }
}

/// w18's ways out: grow the budget by what it went over, take it from
/// another item, or leave it (the warning then stays).
class _OverChoices extends StatelessWidget {
  const _OverChoices({
    required this.over,
    required this.overLabel,
    required this.budgetAfter,
    required this.fromUnshared,
    required this.reserveAfter,
    required this.totalOver,
    required this.onGrow,
    required this.onMove,
  });

  final num over;
  final String overLabel;
  final String budgetAfter;

  /// The reserve (the budget not shared out) covers it; null when not.
  final VoidCallback? fromUnshared;

  /// What the reserve keeps after it.
  final String reserveAfter;

  /// By how much the whole wedding is over the budget; null when it is not.
  final String? totalOver;
  final VoidCallback onGrow;
  final VoidCallback onMove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fromUnshared case final fromUnshared?) ...[
          JourneyChoiceCard(
            key: const ValueKey('category-over-unshared'),
            choosable: false,
            title: context.say('خذها من الاحتياط', 'خذيها من الاحتياط'),
            subtitle: 'يزيد المخصص له $overLabel، ويبقى الاحتياط $reserveAfter',
            leading: Icon(
              LucideIcons.plusCircle,
              color: context.accent.primary,
            ),
            onTap: fromUnshared,
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
        JourneyChoiceCard(
          key: const ValueKey('category-over-grow'),
          choosable: false,
          title: '${context.say('زِد', 'زيدي')} الميزانية $overLabel',
          subtitle: 'تصير ميزانية عرسك $budgetAfter',
          leading: Icon(LucideIcons.trendingUp, color: context.accent.primary),
          onTap: onGrow,
        ),
        const SizedBox(height: AarastV3Space.x2),
        JourneyChoiceCard(
          key: const ValueKey('category-over-move'),
          choosable: false,
          title: context.say('خذها من بند آخر', 'خذيها من بند آخر'),
          subtitle: context.say(
            'تنقص من بند لم يحتج كل ما خصصته له',
            'تنقص من بند لم يحتج كل ما خصصتِه له',
          ),
          leading: Icon(
            LucideIcons.arrowLeftRight,
            color: context.accent.primary,
          ),
          onTap: onMove,
        ),
        const SizedBox(height: AarastV3Space.x2),
        Text(
          totalOver == null
              ? '${context.say('إن تركتها', 'إن تركتِها')} هكذا، يبقى البند فوق المخصص له، ومجموع العرس تحت الميزانية.'
              : 'مجموع العرس فوق الميزانية بـ$totalOver.',
          style: JourneyType.of(
            JourneyType.small,
            color: AarastV3Color.textMuted,
          ),
        ),
      ],
    );
  }
}

class _CategoryMenu extends StatelessWidget {
  const _CategoryMenu({required this.onEdit, required this.onRemove});

  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<bool>(
      key: const ValueKey('money-category-overflow'),
      tooltip: 'إجراءات البند',
      icon: const Icon(LucideIcons.moreHorizontal),
      onSelected: (edit) => edit ? onEdit() : onRemove(),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: true,
          child: Row(
            children: [
              Icon(LucideIcons.pencil, size: AarastV3Icon.md),
              SizedBox(width: AarastV3Space.x2),
              Flexible(child: Text('تعديل البند')),
            ],
          ),
        ),
        PopupMenuItem(
          key: const ValueKey('money-category-remove'),
          value: false,
          child: Row(
            children: [
              const Icon(
                LucideIcons.trash2,
                size: AarastV3Icon.md,
                color: AarastV3Color.danger,
              ),
              const SizedBox(width: AarastV3Space.x2),
              Flexible(
                child: Text(
                  context.say('احذف البند', 'احذفي البند'),
                  style: const TextStyle(color: AarastV3Color.danger),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _RemoveChoice { remove, keepWithoutAmount }

/// x15 «تحذف بند …؟». Removing is a hard delete today («يُحذف البند»), and
/// its share goes back to the reserve (C15), not out of the budget.
class _RemoveCategorySheet extends StatefulWidget {
  const _RemoveCategorySheet({
    required this.name,
    required this.agreements,
    required this.allocated,
  });

  final String name;
  final int agreements;

  /// What the item was given, or null when nothing.
  final String? allocated;

  @override
  State<_RemoveCategorySheet> createState() => _RemoveCategorySheetState();
}

class _RemoveCategorySheetState extends State<_RemoveCategorySheet> {
  _RemoveChoice _choice = _RemoveChoice.remove;

  @override
  Widget build(BuildContext context) {
    final blocked = widget.agreements > 0;
    return JourneySheetBody(
      title: blocked
          ? '${context.say('لا يمكنك حذف', 'لا يمكنكِ حذف')} ${widget.name}'
          : '${context.say('تحذف', 'تحذفين')} بند ${widget.name}؟',
      subtitle: blocked
          ? 'عليه ${arabicCount(widget.agreements, one: 'اتفاق واحد', two: 'اتفاقان', few: 'اتفاقات', many: 'اتفاقًا')}. ${context.say('احذفها أو انقلها', 'احذفيها أو انقليها')} إلى بند آخر أولًا.'
          : widget.allocated == null
          ? context.say('لم تخصص له مبلغًا', 'لم تخصصي له مبلغًا')
          : '${context.say('خصصت', 'خصصتِ')} له ${widget.allocated}، ولا اتفاقات عليه',
      children: [
        if (!blocked) ...[
          if (widget.allocated != null) ...[
            JourneyBox(
              padding: const EdgeInsets.all(AarastV3Space.x3),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.wallet,
                    size: AarastV3Icon.md,
                    color: context.accent.primary,
                  ),
                  const SizedBox(width: AarastV3Space.x2),
                  Expanded(
                    child: Text(
                      'يرجع ${widget.allocated} للاحتياط',
                      style: JourneyType.of(
                        JourneyType.body,
                        weight: JourneyType.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AarastV3Space.x3),
          ],
          JourneyChoiceCard(
            key: const ValueKey('category-remove-delete'),
            title: context.say('احذفه', 'احذفيه'),
            subtitle: 'يُحذف البند',
            leading: const Icon(
              LucideIcons.trash2,
              color: AarastV3Color.danger,
            ),
            selected: _choice == _RemoveChoice.remove,
            onTap: () => setState(() => _choice = _RemoveChoice.remove),
          ),
          if (widget.allocated != null) ...[
            const SizedBox(height: AarastV3Space.x2),
            JourneyChoiceCard(
              key: const ValueKey('category-remove-keep'),
              title: context.say(
                'أبقِه، لكن بدون مبلغ',
                'أبقيه، لكن بدون مبلغ',
              ),
              subtitle: 'إن كانت العائلة ستتكفل به مثلًا',
              leading: Icon(
                LucideIcons.minusCircle,
                color: context.accent.primary,
              ),
              selected: _choice == _RemoveChoice.keepWithoutAmount,
              onTap: () =>
                  setState(() => _choice = _RemoveChoice.keepWithoutAmount),
            ),
          ],
          const SizedBox(height: AarastV3Space.x3),
        ],
        JourneyButton(
          key: const ValueKey('category-remove-confirm'),
          label: blocked
              ? 'حسنًا'
              : _choice == _RemoveChoice.remove
              ? context.say('احذف البند', 'احذفي البند')
              : context.say('أبقِه بدون مبلغ', 'أبقيه بدون مبلغ'),
          background: !blocked && _choice == _RemoveChoice.remove
              ? AarastV3Color.danger
              : context.accent.primary,
          expand: true,
          large: true,
          onPressed: () => Navigator.pop(context, blocked ? null : _choice),
        ),
      ],
    );
  }
}
