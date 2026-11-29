import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_ui.dart';

/// q07, q08: a tab the participant cannot open shows a calm lock in the
/// tab's colour. «اطلب من محمد» and «اطلب صلاحية» wait for asking (q13),
/// and «تشوف مواعيدهم في البرنامج» for the wedding's programme.
class ParticipantLockedScreen extends StatelessWidget {
  const ParticipantLockedScreen({
    required this.section,
    required this.planTitle,
    required this.roleTag,
    required this.owner,
    super.key,
  });

  final JourneySection section;

  /// «عرس محمد».
  final String planTitle;

  /// «أنت مساعد».
  final String roleTag;

  /// «العريس», «العروسة»: the owner, whose name the server does not send.
  final String owner;

  @override
  Widget build(BuildContext context) {
    // J2-18: every lock says who opens it, and where: the owner's screen
    // is «المشاركين». The verb follows the plan's owner.
    final opener = context.planWord(
      'يفتحها لك $owner من «المشاركين».',
      'تفتحها لك $owner من «المشاركين».',
    );
    final (title, message) = switch (section) {
      JourneySection.money => (
        'المال خاص ب$owner',
        context.say(
          'ليست عندك صلاحية رؤية المال في هذه الخطة. $opener',
          'ليست عندكِ صلاحية رؤية المال في هذه الخطة. $opener',
        ),
      ),
      JourneySection.providers => (
        'المزوّدون عند $owner',
        'الطلبات والعروض خاصة ب$owner. $opener',
      ),
      JourneySection.tasks => (
        'المهام عند $owner',
        'ليست عندك صلاحية على المهام في هذه الخطة. $opener',
      ),
      JourneySection.guests => (
        'الضيوف عند $owner',
        'ليست عندك صلاحية على الضيوف في هذه الخطة. $opener',
      ),
      JourneySection.home => ('', ''),
    };
    return AarastScreenFrame(
      key: ValueKey('participant-locked-${section.name}'),
      backgroundColor: AarastV3Color.canvas,
      child: ListView(
        padding: AarastV3Density.pageInsets,
        children: [
          JourneyTabHeader(
            title: section.labelOf(context),
            status: factsLine([
              if (planTitle.trim().isNotEmpty) planTitle.trim(),
              roleTag,
            ]),
          ),
          const SizedBox(height: AarastV3Space.x6),
          Center(
            child: JourneyIconTile(
              icon: LucideIcons.lock,
              color: section.colorOf(context),
              soft: section.softOf(context),
              size: AarastV3Size.markLarge,
              radius: 26,
            ),
          ),
          const SizedBox(height: AarastV3Space.x4),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: JourneyType.of(
                JourneyType.pageTitle,
                weight: JourneyType.bold,
              ),
            ),
          ),
          const SizedBox(height: AarastV3Space.x1),
          Text(
            message,
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.body,
              color: AarastV3Color.textMuted,
              height: AarastV3Line.reading,
            ),
          ),
        ],
      ),
    );
  }
}
