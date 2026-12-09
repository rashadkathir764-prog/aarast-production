import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/features/sharing/models/participant_access.dart';
import 'package:aarast_mobile/features/sharing/models/plan_role_permissions.dart';
import 'package:aarast_mobile/features/sharing/widgets/participant_access_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// NEW-995: the D80 note said «الضيوف … ولمن أضافهم» to the bride, whose
// guests are women (D43).
void main() {
  Future<String> noteFor(WidgetTester tester, JourneyProfile profile) async {
    late String note;
    await tester.pumpWidget(
      JourneyProfileScope(
        profile: profile,
        child: Builder(
          builder: (context) {
            note = participantReadingNote(context);
            return const SizedBox();
          },
        ),
      ),
    );
    return note;
  }

  testWidgets('the bride reads of her women guests, the groom of his', (
    tester,
  ) async {
    expect(
      await noteFor(tester, JourneyProfile.bride),
      'كل مشارك يرى أسماء الضيفات والمهام والحجوزات، ويعدّل فقط في القسم '
      'الذي تفتحينه له. أرقام جوالات الضيفات لك ولمن أضافهن، ومصادر مالك '
      'وسُلفك تبقى لك.',
    );
    expect(
      await noteFor(tester, JourneyProfile.groom),
      'كل مشارك يرى أسماء الضيوف والمهام والحجوزات، ويعدّل فقط في القسم '
      'الذي تفتحه له. أرقام جوالات الضيوف لك ولمن أضافهم، ومصادر مالك '
      'وسُلفك تبقى لك.',
    );
  });

  test('the sections a role opens name the guests by the plan\'s side', () {
    const bride = JourneyProfile.bride;
    expect(
      ParticipantPreset.helper.describe(bride),
      'المهام والضيفات والمزوّدون',
    );
    expect(
      ParticipantPreset.helper.describe(JourneyProfile.groom),
      'المهام والضيوف والمزوّدون',
    );
    final helper = PlanRolePermissions.forRole('HELPER');
    expect(
      participantSummary(helper, plan: bride),
      startsWith('المهام والضيفات'),
    );
    expect(participantSummary(helper), startsWith('المهام والضيوف'));
  });

  // NEW-996: «نورة · مساعد», «الوالدة · مشاهد»: a woman's role in the
  // masculine, though the owner set her gender when adding her (Q-67).
  test('a participant\'s role is said in their own gender', () {
    expect(participantRoleLabel('HELPER', feminine: true), 'مساعدة');
    expect(participantRoleLabel('HELPER'), 'مساعد');
    expect(participantRoleLabel('VIEWER', feminine: true), 'مشاهدة');
    expect(participantRoleLabel('FAMILY', feminine: true), 'أهل');
    expect(participantRoleLabel('BRIDE'), 'شريكة');
    expect(participantRoleLabel('OWNER'), 'صاحب الخطة');
    expect(participantRoleLabel('SOMETHING'), 'مشارك');
    // The viewer's rights line repeats her role word, so the list hides it.
    expect(
      participantSummary(PlanRolePermissions.forRole('VIEWER'), feminine: true),
      'مشاهدة',
    );
  });
}
