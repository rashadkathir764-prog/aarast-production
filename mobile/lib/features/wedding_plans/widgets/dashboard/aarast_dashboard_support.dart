part of 'aarast_dashboard_view.dart';

class _DashboardTeamStrip extends StatelessWidget {
  const _DashboardTeamStrip({required this.summary, required this.onTap});

  final DashboardSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The row counts the people the owner brought in, not the owner.
    final others = summary.otherParticipants;
    final people = others == 0
        // An empty team is an invitation, not a state (Rashad 2026-12-06).
        ? context.say(
            'أضف من يساعدك في التجهيز',
            'أضيفي من يساعدك في التجهيز',
          )
        : arabicCount(
            others,
            one: 'مشارك واحد',
            two: 'مشاركان',
            few: 'مشاركين',
            many: 'مشاركًا',
          );
    final invites = arabicCount(
      summary.pendingInvites,
      one: 'دعوة تنتظر الرد',
      two: 'دعوتان تنتظران الرد',
      few: 'دعوات تنتظر الرد',
      many: 'دعوة تنتظر الرد',
    );
    return JourneyBox(
      key: const ValueKey('aarast-dashboard-sharing'),
      borderColor: AarastV3Color.line,
      borderWidth: AarastV3Space.hair,
      padding: EdgeInsets.zero,
      child: JourneyListRow(
        icon: LucideIcons.users,
        color: context.accent.primary,
        soft: context.accent.primarySoft,
        title: 'فريق الخطة',
        subtitle: summary.pendingInvites > 0 ? '$people · $invites' : people,
        // The invitation is cut at 320 and text 1.3 («… في التجـ…»).
        subtitleMaxLines: 2,
        trailing: const Icon(
          LucideIcons.chevronLeft,
          size: AarastV3Icon.md,
          color: AarastV3Color.textFaint,
        ),
        onTap: onTap,
      ),
    );
  }
}
