part of 'task_details_screen.dart';

/// A fixed dimension of this layout, not a spacing step (D74), measured at
/// text size 1; it grows with the reader's text size, so the words in it stay
/// whole (NEW-970: «المسؤو / ل» at 1.3).
const _taskSheetLabelWidth = 64.0;

/// The contact card's width, at text size 1, from which «واتساب» and «رسالة
/// نصية» sit side by side whole; under it they go one under the other.
const _sendSideBySide = 260.0;

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AarastV3Space.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AarastV3Icon.md, color: context.accent.primary),
          const SizedBox(width: AarastV3Space.x2),
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(_taskSheetLabelWidth),
            child: Text(
              label,
              style: JourneyType.of(
                JourneyType.body,
                color: AarastV3Color.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
            ),
          ),
        ],
      ),
    );
  }
}

/// y14: the night box over a fireworks task, painted with solid colours
/// (D3).
class _FireworksHero extends StatelessWidget {
  const _FireworksHero();

  @override
  Widget build(BuildContext context) {
    // D118: a slim band of the sheet's width, not 120.
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: AarastV3Media.slimBand,
        child: Container(
          key: const ValueKey('task-fireworks-hero'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.accent.night,
            borderRadius: BorderRadius.circular(AarastV3Radius.card),
          ),
          child: CustomPaint(
            painter: JourneyFireworksPainter(
              bursts: JourneyFireworksPainter.burstsFor(context.accent),
            ),
          ),
        ),
      ),
    );
  }
}

/// The responsible person, with a call, and the task sent to them on
/// WhatsApp or as a text.
class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.name,
    required this.phone,
    required this.onCall,
    required this.onWhatsApp,
    required this.onSms,
  });

  final String name;
  final String phone;
  final VoidCallback onCall;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onSms;

  @override
  Widget build(BuildContext context) {
    final send = context.say('أرسل', 'أرسلي');
    Widget sendButton(
      String key,
      String label,
      IconData icon,
      String how,
      VoidCallback onPressed,
    ) => Semantics(
      button: true,
      label: '$send المهمة لـ$name $how',
      onTap: onPressed,
      excludeSemantics: true,
      child: JourneyButton.outline(
        key: ValueKey(key),
        label: label,
        icon: icon,
        expand: true,
        onPressed: onPressed,
      ),
    );
    final buttons = [
      if (onWhatsApp case final onWhatsApp?)
        sendButton(
          'task-contact-whatsapp',
          'واتساب',
          LucideIcons.messageCircle,
          'على واتساب',
          onWhatsApp,
        ),
      if (onSms case final onSms?)
        sendButton(
          'task-contact-sms',
          'رسالة نصية',
          LucideIcons.messageSquare,
          'برسالة نصية',
          onSms,
        ),
    ];
    return JourneyBox(
      key: const ValueKey('task-contact'),
      padding: const EdgeInsets.all(AarastV3Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _contactRow(context),
          if (buttons.isNotEmpty) ...[
            const SizedBox(height: AarastV3Space.x3),
            // Side by side while each keeps its word whole; on a narrow
            // phone at a large text «واتساب» broke inside the word, so the
            // two go one under the other.
            LayoutBuilder(
              builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                if (buttons.length == 1 ||
                    box.maxWidth / scale >= _sendSideBySide) {
                  return Row(
                    children: [
                      for (final (i, button) in buttons.indexed) ...[
                        if (i > 0) const SizedBox(width: AarastV3Space.x2),
                        Expanded(child: button),
                      ],
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, button) in buttons.indexed) ...[
                      if (i > 0) const SizedBox(height: AarastV3Space.x2),
                      button,
                    ],
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _contactRow(BuildContext context) {
    return Row(
      children: [
        // D188: the same soft face as the task rows above it.
        JourneyAvatar(
          letter: nameLetter(name),
          color: context.accent.primarySoft,
          letterColor: context.accent.primary,
          size: AarastV3Size.mark,
        ),
        const SizedBox(width: AarastV3Space.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: JourneyType.of(
                  JourneyType.body,
                  weight: JourneyType.bold,
                ),
              ),
              Text(
                PhoneNumberUtils.directionalDisplay(phone) ?? phone,
                style: JourneyType.of(
                  JourneyType.small,
                  color: AarastV3Color.textMuted,
                ),
              ),
            ],
          ),
        ),
        JourneyRoundButton(
          key: const ValueKey('task-contact-call'),
          icon: LucideIcons.phone,
          tooltip: '${context.say('اتصل', 'اتصلي')} بـ$name',
          onPressed: onCall,
        ),
      ],
    );
  }
}

/// A named person with no number: nothing can be sent to them until it is
/// written, and [onAdd] leads to where it is.
class _NoPhoneNote extends StatelessWidget {
  const _NoPhoneNote({required this.name, required this.onAdd});

  final String name;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return JourneyBox(
      key: const ValueKey('task-contact-no-phone'),
      padding: const EdgeInsets.all(AarastV3Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ليس عندنا رقم لـ$name، فلا يمكن إرسال المهمة.',
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
          JourneyTextAction(
            key: const ValueKey('task-contact-add-phone'),
            label: context.say('أضف الرقم', 'أضيفي الرقم'),
            icon: LucideIcons.phone,
            color: context.accent.primary,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

/// R4: what the task waits on, leading to it: the item names itself once the
/// money is read, and the words say how the task ends or how it ended.
class _TaskLinkRow extends StatelessWidget {
  const _TaskLinkRow({required this.task, required this.itemName});

  final WeddingTask task;
  final String? itemName;

  @override
  Widget build(BuildContext context) {
    final costId = task.linkedCostId;
    final itemId = task.linkedBudgetCategoryId;
    final payment = costId != null;
    return JourneyListRow(
      key: const ValueKey('task-link'),
      icon: payment ? LucideIcons.calendarClock : LucideIcons.tags,
      color: context.accent.primary,
      soft: context.accent.primarySoft,
      title: payment ? 'الدفعة في المال' : itemName ?? 'البند في المال',
      subtitle: switch ((payment, task.closedByLink)) {
        (true, true) => 'انتهت حين سُجّلت الدفعة',
        (true, false) => 'تنتهي وحدها حين تُسجَّل الدفعة',
        (false, true) => 'انتهت حين حُجز البند',
        (false, false) => 'تنتهي وحدها حين يُحجز البند',
      },
      trailing: const Icon(
        LucideIcons.chevronLeft,
        size: AarastV3Icon.md,
        color: AarastV3Color.textFaint,
      ),
      onTap: () => context.push(
        payment
            ? AppRouter.moneyCostDetails(task.weddingPlanId, costId)
            : AppRouter.moneyCategoryDetails(task.weddingPlanId, itemId!),
      ),
    );
  }
}

enum _TaskAction { handOver, moveDate, link, edit, reopen, cancel, delete }

/// x16: what can be done with a task besides finishing it. A free-text time
/// («بعد العصر») is not offered: a task keeps a day only.
class _TaskMenu extends StatelessWidget {
  const _TaskMenu({
    required this.open,
    required this.canLink,
    required this.disabled,
    required this.onSelected,
  });

  final bool open;

  /// R4: linking needs the money in sight.
  final bool canLink;
  final bool disabled;
  final ValueChanged<_TaskAction> onSelected;

  @override
  Widget build(BuildContext context) {
    PopupMenuItem<_TaskAction> item(
      _TaskAction action,
      IconData icon,
      String title, {
      bool danger = false,
    }) => PopupMenuItem(
      key: ValueKey('task-menu-${action.name}'),
      value: action,
      child: Row(
        children: [
          Icon(
            icon,
            size: AarastV3Icon.md,
            color: danger ? AarastV3Color.danger : AarastV3Color.ink,
          ),
          const SizedBox(width: AarastV3Space.x2),
          Flexible(
            child: Text(
              title,
              style: TextStyle(color: danger ? AarastV3Color.danger : null),
            ),
          ),
        ],
      ),
    );
    return PopupMenuButton<_TaskAction>(
      key: const ValueKey('task-menu'),
      enabled: !disabled,
      tooltip: 'خيارات المهمة',
      icon: const Icon(LucideIcons.moreHorizontal),
      onSelected: onSelected,
      itemBuilder: (context) => [
        if (open) ...[
          item(
            _TaskAction.handOver,
            LucideIcons.userPlus,
            context.say('حوّلها إلى شخص آخر', 'حوّليها إلى شخص آخر'),
          ),
          item(
            _TaskAction.moveDate,
            LucideIcons.calendarClock,
            context.say('غيّر موعدها', 'غيّري موعدها'),
          ),
          if (canLink)
            item(
              _TaskAction.link,
              LucideIcons.link,
              context.say('اربطها ببند أو دفعة', 'اربطيها ببند أو دفعة'),
            ),
        ],
        item(
          _TaskAction.edit,
          LucideIcons.pencil,
          context.say('عدّل المهمة', 'عدّلي المهمة'),
        ),
        if (!open)
          item(
            _TaskAction.reopen,
            LucideIcons.rotateCcw,
            context.say('أعد فتحها', 'أعيدي فتحها'),
          )
        else
          item(_TaskAction.cancel, LucideIcons.x, 'لا نحتاجها', danger: true),
        item(
          _TaskAction.delete,
          LucideIcons.trash2,
          context.say('احذفها', 'احذفيها'),
          danger: true,
        ),
      ],
    );
  }
}

class _DeleteSheet extends StatelessWidget {
  const _DeleteSheet({required this.title, required this.open});

  final String title;

  /// RA-MO-199: «ما نحتاجها» is offered for an open task only; a done or
  /// cancelled one was sent to an action it does not have.
  final bool open;

  @override
  Widget build(BuildContext context) {
    return JourneySheetBody(
      title: '${context.say('تحذف', 'تحذفين')} «$title»؟',
      subtitle: !open
          ? 'تُحذف هي وخطواتها، ولا يمكن استرجاعها.'
          : context.say(
              'تُحذف هي وخطواتها. إن كنت لا تحتاجها فقط، فـ«لا نحتاجها» تبقيها في السجل.',
              'تُحذف هي وخطواتها. إن كنتِ لا تحتاجينها فقط، فـ«لا نحتاجها» تبقيها في السجل.',
            ),
      children: [
        JourneyButton(
          key: const ValueKey('task-delete-confirm'),
          label: context.say('احذفها', 'احذفيها'),
          background: AarastV3Color.danger,
          expand: true,
          large: true,
          onPressed: () => Navigator.pop(context, true),
        ),
        Center(
          child: JourneyTextAction(
            label: 'رجوع',
            onPressed: () => Navigator.pop(context, false),
          ),
        ),
      ],
    );
  }
}
