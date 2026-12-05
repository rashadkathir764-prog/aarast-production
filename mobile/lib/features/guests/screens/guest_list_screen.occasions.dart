part of 'guest_list_screen.dart';

// D116: the guests tab by occasion. With more than the wedding, the reader
// picks the occasion and the figures, the send action and the families
// follow it; the card and the occasions each have a door that never hides.

/// What the guests of one occasion are due next, in the order it matters:
/// those never told, those holding an old day or place, those told and
/// silent.
enum SendAudience {
  notTold('new'),
  changed('change'),
  silent('remind');

  const SendAudience(this.wire);

  final String wire;

  static SendAudience? fromWire(String? value) {
    for (final audience in values) {
      if (audience.wire == value) return audience;
    }
    return null;
  }

  bool includes(OccasionStanding standing) => switch (this) {
    SendAudience.notTold => standing == OccasionStanding.notTold,
    SendAudience.changed =>
      standing == OccasionStanding.toldOld ||
          standing == OccasionStanding.confirmedOld,
    SendAudience.silent => standing == OccasionStanding.waiting,
  };
}

/// The occasion chips over the figures; drawn only when the plan has more
/// than the wedding.
class _OccasionPicker extends StatelessWidget {
  const _OccasionPicker({
    required this.occasions,
    required this.selected,
    required this.weddingPlanId,
    required this.onSelected,
  });

  final List<PlanEvent> occasions;
  final String selected;
  final String weddingPlanId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final profile = context.journeyProfile;
    return SingleChildScrollView(
      key: const ValueKey('guests-occasions'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final event in occasions) ...[
            JourneyChip(
              key: ValueKey(
                'guests-occasion-${occasionKey(event, weddingPlanId)}',
              ),
              label: event.nameIn(profile, occasions),
              selected: occasionKey(event, weddingPlanId) == selected,
              selectedColor: context.accent.primary,
              onTap: () => onSelected(occasionKey(event, weddingPlanId)),
            ),
            const SizedBox(width: AarastV3Space.x2),
          ],
        ],
      ),
    );
  }
}

/// One occasion's figures: who confirmed of who is invited, who did not
/// answer, who declined, who was never told; and the one send it is due,
/// inside the same card. Pressing the figures opens «كم سيحضر؟».
class _OccasionSummaryCard extends StatelessWidget {
  const _OccasionSummaryCard({
    required this.label,
    required this.counts,
    required this.onTap,
    this.showLabel = false,
    this.sendLabel,
    this.sendKey,
    this.onSend,
  });

  final String label;
  final OccasionCounts counts;
  final VoidCallback onTap;

  /// The occasion is named over the figures when the plan has several.
  final bool showLabel;

  /// The one send due («ذكّر 3 ضيوف»), the hero's saffron tag.
  final String? sendLabel;
  final Key? sendKey;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final words = GuestWords.of(context);
    final unanswered = counts.unanswered;
    final parts = [
      // The verb agrees with its count: «1 لم يردّ», not «1 لم يردّوا».
      if (unanswered > 0) '$unanswered ${words.pendingOf(unanswered)}',
      if (counts.declined > 0)
        '${counts.declined} ${words.declinedOf(counts.declined)}',
      if (counts.notTold > 0) '${counts.notTold} ${words.noInvitation}',
    ];
    final invited = counts.invited;
    final soft = AarastV3Color.onPrimary.withValues(alpha: 0.78);
    // Rashad 2026-11-17: the home's hero, its look and size exactly
    // (JourneyPlanHero): who confirmed the big figure, of whom beside it,
    // the rest under it, the send due as the saffron tag, the share
    // confirmed as the bar. Pressing it opens «كم سيحضر؟».
    final send = sendLabel;
    return JourneyPlanHero(
      key: const ValueKey('guests-summary'),
      // D177: the tag beside the figure at every width and text size;
      // its words stay as the app counts them, wrapping in their pill.
      tagPlacement: JourneyHeroTagPlacement.beside,
      figure: '${counts.confirmed}',
      // «1 أكد من 4», the verb agreeing with its count.
      title: '${words.confirmedOf(counts.confirmed)} من $invited',
      subtitle: showLabel ? label : 'كم سيحضر؟',
      onTap: onTap,
      semanticLabel:
          'كم سيحضر؟ ${showLabel ? '$label، ' : ''}'
          '${counts.confirmed} ${words.confirmedOf(counts.confirmed)} من $invited'
          '${parts.isEmpty ? '' : '، ${parts.join('، ')}'}',
      tag: send == null
          ? null
          : JourneyHeroTag(
              key: sendKey,
              label: send,
              icon: LucideIcons.send,
              onTap: onSend,
              // Beside the figure its words have the room it leaves (D177).
              snug: true,
            ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (parts.isNotEmpty) ...[
            Text(
              factsLine(parts),
              key: const ValueKey('guests-summary-parts'),
              // Rashad's phone 2026-11-17: in bold it spoke louder
              // than «كم سيحضر؟» beside the figure.
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.onPrimary,
              ),
            ),
            const SizedBox(height: AarastV3Space.x1),
          ],
          // RA-MO-59: the hall counts seats, the confirmed with who
          // comes with them; the occasion's own number.
          if (counts.companions > 0) ...[
            Text(
              '${words.withCompanions}: ${arabicSeats(counts.people)}',
              key: const ValueKey('guests-summary-seats'),
              style: JourneyType.of(JourneyType.small, color: soft),
            ),
            const SizedBox(height: AarastV3Space.x1),
          ],
          if (counts.confirmedOld > 0) ...[
            Text(
              '${counts.confirmedOld} ${words.profile.plan('أكدوا', 'أكّدن')} '
              'قبل تغيّر الموعد أو المكان',
              key: const ValueKey('guests-summary-old'),
              style: JourneyType.of(JourneyType.small, color: soft),
            ),
            const SizedBox(height: AarastV3Space.x1),
          ],
          const SizedBox(height: AarastV3Space.x1),
          JourneyHeroBar(value: invited == 0 ? 0 : counts.confirmed / invited),
        ],
      ),
    );
  }
}

/// The occasions' door and the card's door, each with a word on what is
/// behind it; never hidden. A plan kept on the phone says why they wait.
/// D177: two small cards side by side, «المناسبات» first; one under the
/// other, each the row's width, once a title no longer fits its line in its
/// half (measured at the text's size; the text is never shrunk or cut).
class _InvitationDoors extends StatelessWidget {
  const _InvitationDoors({
    required this.weddingPlanId,
    required this.localPlan,
  });

  final String weddingPlanId;
  final bool localPlan;

  @override
  Widget build(BuildContext context) {
    if (localPlan) {
      return JourneyNote(
        key: const ValueKey('guests-doors-local'),
        text: context.say(
          'بطاقة الدعوة والمناسبات والإرسال تعمل حين تحفظ خطتك برقمك.',
          'بطاقة الدعوة والمناسبات والإرسال تعمل حين تحفظين خطتك برقمك.',
        ),
        icon: LucideIcons.mail,
        color: AarastV3Color.textMuted,
        soft: AarastV3Color.paper,
      );
    }
    final occasions = _DoorCard(
      key: const ValueKey('guests-occasions-door'),
      icon: LucideIcons.calendarHeart,
      title: 'المناسبات',
      subtitle: context.text.guestsOccasionsDoorLine(
        context.journeyProfile.isBride ? 'bride' : 'groom',
      ),
      onTap: () => context.push(AppRouter.planEvents(weddingPlanId)),
    );
    final card = _DoorCard(
      key: const ValueKey('guests-invite-card'),
      icon: LucideIcons.mail,
      title: 'بطاقة الدعوة',
      subtitle: context.text.guestsInviteCardLine,
      onTap: () => context.push(AppRouter.guestInvite(weddingPlanId)),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - AarastV3Space.x3) / 2;
        final fits = [occasions, card].every(
          (door) => door.titleWidth(context) <= _DoorCard.titleRoom(half),
        );
        if (!fits) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              occasions,
              const SizedBox(height: AarastV3Space.x3),
              card,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: occasions),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(child: card),
            ],
          ),
        );
      },
    );
  }
}

/// One of the two small cards: its icon beside its title, a line under it;
/// it grows only by that line when the text grows.
class _DoorCard extends StatelessWidget {
  const _DoorCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  static TextStyle get _titleStyle =>
      JourneyType.of(JourneyType.body, weight: JourneyType.bold);

  /// What a card [width] wide leaves its title.
  static double titleRoom(double width) =>
      width -
      AarastV3Space.x3 * 2 -
      AarastV3Size.mark -
      AarastV3Space.x2 -
      AarastV3Space.hair * 2;

  /// The title's width on one line at this screen's text size.
  double titleWidth(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: _titleStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title، $subtitle',
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
        child: JourneyBox(
          borderColor: AarastV3Color.line,
          borderWidth: AarastV3Space.hair,
          padding: const EdgeInsets.all(AarastV3Space.x3),
          child: Row(
            children: [
              JourneyIconTile(
                icon: icon,
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                size: AarastV3Size.mark,
              ),
              const SizedBox(width: AarastV3Space.x2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title, style: _titleStyle),
                    Text(
                      subtitle,
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoorRow extends StatelessWidget {
  const _DoorRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title، $subtitle',
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AarastV3Space.x3),
          child: Row(
            children: [
              JourneyIconTile(
                icon: icon,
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
                      title,
                      style: JourneyType.of(
                        JourneyType.body,
                        weight: JourneyType.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AarastV3Space.x2),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? LucideIcons.chevronLeft
                    : LucideIcons.chevronRight,
                size: AarastV3Icon.md,
                color: AarastV3Color.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What «+» adds: one guest, many at once, an occasion, a group.
enum _AddChoice { guest, contacts, paste, occasion, group }

Future<_AddChoice?> _showAddMenu(
  BuildContext context, {
  required bool localPlan,
}) {
  final words = GuestWords.of(context);
  return showJourneySheet<_AddChoice>(
    context: context,
    builder: (sheetContext) => JourneySheetBody(
      title: context.say('ماذا تضيف؟', 'ماذا تضيفين؟'),
      children: [
        for (final (choice, icon, label) in [
          (_AddChoice.guest, LucideIcons.userPlus, words.newGuest),
          if (ContactPickerService.isAvailable)
            (_AddChoice.contacts, LucideIcons.contact, 'من جهات الاتصال'),
          (
            _AddChoice.paste,
            LucideIcons.clipboardList,
            context.say('الصق قائمة أسماء', 'الصقي قائمة أسماء'),
          ),
          if (!localPlan) ...[
            (_AddChoice.occasion, LucideIcons.calendarPlus, 'مناسبة'),
            (_AddChoice.group, LucideIcons.users, 'مجموعة'),
          ],
        ]) ...[
          _DoorRow(
            key: ValueKey('guests-add-${choice.name}'),
            icon: icon,
            title: label,
            subtitle: switch (choice) {
              _AddChoice.guest => 'اسم ورقم، ومناسباته',
              _AddChoice.contacts => 'أكثر من اسم مرة واحدة',
              _AddChoice.paste => 'كل سطر اسم',
              _AddChoice.occasion =>
                '${context.planWord('غداء، سمرة', 'غداء، حفلة')}، أو أي مناسبة، بموعدها ومكانها',
              _AddChoice.group => 'الأهل، الأصدقاء، الجيران',
            },
            onTap: () => Navigator.of(sheetContext).pop(choice),
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
      ],
    ),
  );
}
