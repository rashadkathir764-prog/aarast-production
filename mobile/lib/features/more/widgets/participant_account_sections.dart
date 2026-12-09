import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/network/api_client.dart' show ApiException;
import '../../../core/routing/app_router.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show
        AccountContext,
        AccountContextController,
        AccountContextPermissions,
        AccountContextPersona,
        AccountContextRole;
import '../../auth/auth_api.dart' show AuthController;
import '../../sharing/sharing_api.dart' show PlanLeaveCoordinator;

/// q10 «حسابي» for a participant: the plans you help in, your own plan (or
/// starting one), and, for the plan open now, what you recorded and leaving
/// it. The account's own settings follow from g02.
class ParticipantAccountSections extends StatefulWidget {
  const ParticipantAccountSections({
    required this.current,
    this.recordedCount,
    super.key,
  });

  /// The participant's plan open now.
  final AccountContext current;

  /// How many things the participant recorded in the open plan.
  final int? recordedCount;

  @override
  State<ParticipantAccountSections> createState() =>
      _ParticipantAccountSectionsState();
}

class _ParticipantAccountSectionsState
    extends State<ParticipantAccountSections> {
  /// One id per leave, kept across retries so the server sees one request.
  String? _leaveRequestId;

  Future<void> _open(AccountContext path) async {
    final router = GoRouter.of(context);
    final controller = context.read<AccountContextController>();
    if (!path.isAvailable) {
      router.push(AppRouter.sharedPlanState(path.weddingPlanId!));
      return;
    }
    if (controller.selectedContext?.contextKey != path.contextKey &&
        !await controller.select(path.contextKey)) {
      return;
    }
    router.go(AppRouter.home);
  }

  Future<void> _leave() async {
    final current = widget.current;
    final planId = current.weddingPlanId!;
    final planTitle = current.displayName;
    final router = GoRouter.of(context);
    final userId = context.read<AuthController>().user?.id;
    final coordinator = context.read<PlanLeaveCoordinator>();
    final controller = context.read<AccountContextController>();
    final reader = context.journeyProfile;
    // RA-MO-264: leaving deletes the plan's copy and, with it, the changes
    // that have not gone yet. The sheet says how many before it asks.
    var unsent = 0;
    try {
      unsent = await coordinator.unsentChanges(planId);
    } on Object {
      // The count is a courtesy; a phone store that cannot be read does
      // not stop the person from leaving.
    }
    if (!mounted) return;
    // RA-MO-265: whether the server answered, or the leave is still owed.
    var answered = true;

    Future<void> leaveOnce() async {
      final membership = controller.selectedContext;
      if (userId == null ||
          userId.trim().isEmpty ||
          membership?.role != AccountContextRole.contributor ||
          membership?.weddingPlanId != planId ||
          membership?.membershipId == null ||
          membership?.membershipAuthorityVersion == null) {
        throw StateError('The current participant membership is needed');
      }
      answered = await coordinator.leavePlan(
        userId: userId,
        weddingPlanId: planId,
        expectedMemberId: membership!.membershipId!,
        expectedAuthorityVersion: membership.membershipAuthorityVersion!,
        clientRequestId: _leaveRequestId ??= _newUuidV4(),
        refreshAccountContexts: () async {
          await controller.exitWorkspace();
          await controller.refresh();
        },
      );
    }

    final left = await showJourneySheet<bool>(
      context: context,
      profile: reader,
      builder: (sheetContext) => _LeaveSheet(
        planTitle: planTitle,
        owner: current.planOwnerWord,
        reader: reader,
        unsent: unsent,
        onLeave: () async {
          try {
            await leaveOnce();
          } on ApiException catch (error) {
            if (error.serverCode != _membershipChangedCode) rethrow;
            // J2-10: the owner changed the rights after this path was
            // read. That request is answered for good, so the leave is
            // asked again once, as a new request with the fresh version.
            _leaveRequestId = null;
            await controller.refresh();
            await leaveOnce();
          }
        },
      ),
    );
    if (left != true) return;
    _leaveRequestId = null;
    // Leaving clears the open path, which may close this page first; the
    // app's router still reaches the home and its path choice, and the
    // toast goes on its navigator.
    final navigator = router.routerDelegate.navigatorKey.currentState;
    router.go(AppRouter.home);
    if (navigator != null && navigator.mounted) {
      // Without the server's answer the leave is kept and goes with the
      // network: the plan is hidden meanwhile, and «طلعت» would be said
      // of something not done yet.
      AarastToast.showInfo(
        navigator.context,
        answered
            ? reader.say('خرجت من $planTitle', 'خرجتِ من $planTitle')
            : 'لا اتصال الآن. خروجك من $planTitle يكتمل حين يعود.',
        overlay: navigator.overlay,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AccountContextController>();
    final current = widget.current;
    final planId = current.weddingPlanId!;
    final helped = [
      for (final path in controller.contexts)
        if (path.role == AccountContextRole.contributor) path,
    ];
    final own = [
      for (final path in controller.contexts)
        if (path.role == AccountContextRole.owner && path.isAvailable) path,
    ];
    final count = widget.recordedCount;
    // B5: every line here is said to the reader, as who they are.
    final reader = context.journeyProfile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JourneySectionTitle('الخطط التي أشارك فيها'),
        JourneyList(
          children: [
            for (final path in helped)
              _PlanRow(
                key: ValueKey('participant-plan-${path.contextKey}'),
                path: path,
                line: _helpedLine(path, reader),
                // NEW-963: the membership's one name, as every entry says
                // it; the open plan's read «شريك» or «مساعد» here.
                tag: !path.isAvailable
                    ? 'في الذكريات'
                    : path.memberName(feminine: reader.feminine),
                onTap: () => _open(path),
              ),
          ],
        ),
        if (own.isNotEmpty) ...[
          const JourneySectionTitle('خطتي'),
          JourneyList(
            children: [
              for (final path in own)
                _PlanRow(
                  key: ValueKey('participant-plan-${path.contextKey}'),
                  path: path,
                  line: reader.say('خطتك', 'خطتكِ'),
                  tag: path.persona == AccountContextPersona.bride
                      ? 'عروس'
                      : 'عريس',
                  onTap: () => _open(path),
                ),
            ],
          ),
        ],
        JourneySectionTitle('في ${current.displayName}'),
        JourneyList(
          children: [
            JourneyListRow(
              key: const ValueKey('participant-recorded'),
              icon: LucideIcons.history,
              color: AarastV3Color.textMuted,
              soft: AarastV3Color.canvas,
              title: 'ما سجّلته',
              subtitle: count == null
                  ? 'يبقى باسمك'
                  // Nothing recorded yet is said as that: «0 شي · تبقى
                  // باسمك» promised to keep nothing.
                  : count == 0
                  ? context.text.accountRecordedNothing(context.gender)
                  // RA-MO-280: the server counts the things recorded (a
                  // task edited three times is one), the page lists each
                  // change; «حركة» said the page's count, which it was not.
                  : '${arabicCount(count, one: 'شيء واحد', two: 'شيئان', few: 'أشياء', many: 'شيئًا')} · تبقى باسمك',
              onTap: () => context.push(AppRouter.contributionHistory(planId)),
            ),
            if (current.permissions.canInviteMembers)
              JourneyListRow(
                key: const ValueKey('participant-members'),
                icon: LucideIcons.users,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
                title: 'المشاركون',
                subtitle: reader.say(
                  'تضيف مشاركين إلى الخطة',
                  'تضيفين مشاركين إلى الخطة',
                ),
                onTap: () => context.push(AppRouter.sharing(planId)),
              ),
            // p13: not the account's door (logOut is «اطلع من حسابك»):
            // leaving a plan is leaving its people, as the owner's
            // «شيل من الخطة» draws it.
            JourneyListRow(
              key: const ValueKey('participant-leave'),
              icon: LucideIcons.userMinus,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
              title: reader.say('اخرج من الخطة', 'اخرجي من الخطة'),
              // «لو أرسل لك» took the plan's owner for a man (RA-MO-278).
              subtitle: reader.say(
                'يمكنك العودة إن وصلتك دعوة أخرى',
                'يمكنكِ العودة إن وصلتكِ دعوة أخرى',
              ),
              onTap: _leave,
            ),
          ],
        ),
        // p13: a father helping in his son's plan read «ابدأ خطة عرسك»
        // first thing; starting a plan of one's own is the last offer, and
        // asked as a question.
        if (own.isEmpty) ...[
          const SizedBox(height: AarastV3Space.x4),
          JourneyList(
            children: [
              JourneyListRow(
                key: const ValueKey('participant-start-own-plan'),
                icon: LucideIcons.plus,
                color: AarastV3Color.brandAccentStrong,
                soft: AarastV3Color.brandAccentSoft,
                title: reader.say(
                  'عندك عرس آخر؟ ابدأ خطة',
                  'عندك عرس آخر؟ ابدئي خطة',
                ),
                subtitle: 'بحسابك نفسه',
                onTap: () => context.push(AppRouter.createWeddingPlan),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// «المهام والضيوف»: the sections a plan opens to you, from its flags.
/// What the plan opens to the reader. The role is the row's tag and is not
/// said again here (RA-MO-131).
String _helpedLine(AccountContext path, JourneyProfile reader) {
  if (!path.isAvailable) return 'العرس تم';
  final sections = _openSections(
    path.permissions,
    JourneyProfile.fromPersona(
      path.persona == AccountContextPersona.bride ? 'BRIDE' : 'GROOM',
    ),
  );
  // One name for the viewer: «يشوف بس», said to him («تتابع» was a second).
  return sections.isEmpty
      ? reader.say('ترى الخطة فقط', 'ترين الخطة فقط')
      : sections.join(' و');
}

List<String> _openSections(
  AccountContextPermissions permissions,
  JourneyProfile plan,
) => [
  if (permissions.canManageTasks) 'المهام',
  // NEW-995: by the plan's side, as its tab names it.
  if (permissions.canManageGuests) plan.guestsSection,
  if (permissions.canManageProviders) 'المزوّدون',
  if (permissions.canViewMoney) 'المال',
];

/// One plan: a letter in the plan's colour, its name, its line and a tag.
class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.path,
    required this.line,
    required this.tag,
    required this.onTap,
    super.key,
  });

  final AccountContext path;
  final String line;
  final String tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = !path.isAvailable
        ? AarastV3Color.textMuted
        : path.role == AccountContextRole.owner
        ? AarastV3Color.brandAccentStrong
        : path.persona == AccountContextPersona.bride
        ? AarastV3Color.rose
        : AarastV3Color.primary;
    final name = path.displayName.trim();
    final source = name.startsWith('عرس ') ? name.substring(4).trim() : name;
    return AarastPressable(
      onTap: onTap,
      semanticLabel: '$name، $line، $tag',
      child: Padding(
        padding: const EdgeInsets.all(AarastV3Space.x3),
        child: Row(
          children: [
            JourneyAvatar(
              letter: source.isEmpty ? '' : source.characters.first,
              color: color,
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
                    line,
                    // Four sections do not fit one line on a small phone;
                    // what the plan opens is never cut.
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: JourneyType.of(
                      JourneyType.small,
                      color: AarastV3Color.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AarastV3Space.x2),
            JourneyTag(
              label: tag,
              color: color,
              soft: color.withValues(alpha: 0.12),
            ),
          ],
        ),
      ),
    );
  }
}

const _membershipChangedCode = 'MEMBERSHIP_CHANGED_SINCE_LEAVE_REQUEST';

/// «تطلع من عرس محمد؟»: leaving asks once; a failed leave says what
/// happened and stays. Only a failure that never reached the server is
/// blamed on the connection.
class _LeaveSheet extends StatefulWidget {
  const _LeaveSheet({
    required this.planTitle,
    required this.owner,
    required this.reader,
    required this.onLeave,
    this.unsent = 0,
  });

  final String planTitle;

  /// «العريس», «العروسة»: whose the open tasks become again.
  final String owner;

  /// The plan's changes still on this phone; leaving deletes them.
  final int unsent;

  /// B5: the sheet speaks to the reader as who they are.
  final JourneyProfile reader;
  final Future<void> Function() onLeave;

  @override
  State<_LeaveSheet> createState() => _LeaveSheetState();
}

class _LeaveSheetState extends State<_LeaveSheet> {
  bool _leaving = false;
  String? _error;

  Future<void> _leave() async {
    setState(() {
      _leaving = true;
      _error = null;
    });
    try {
      await widget.onLeave();
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _leaving = false;
          _error = _failureMessage(error);
        });
      }
    }
  }

  /// The server's refusal as it said it; the connection only when nothing
  /// was answered.
  String _failureMessage(Object error) {
    final say = widget.reader.say;
    if (error is ApiException) {
      if (error.serverCode == _membershipChangedCode) {
        return say(
          'تغيّرت صلاحياتك قبل قليل، وحدّثنا الخطة. حاول الخروج مجددًا.',
          'تغيّرت صلاحياتك قبل قليل، وحدّثنا الخطة. حاولي الخروج مجددًا.',
        );
      }
      final status = error.statusCode;
      if (status != null && status >= 400 && status < 500) {
        return error.message;
      }
    }
    return say(
      'لم نتمكن من إخراجك من الخطة. تحقّق من الاتصال ثم أعد المحاولة.',
      'لم نتمكن من إخراجك من الخطة. تحقّقي من الاتصال ثم أعيدي المحاولة.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final say = widget.reader.say;
    return JourneySheetBody(
      title: say(
        'تخرج من ${widget.planTitle}؟',
        'تخرجين من ${widget.planTitle}؟',
      ),
      // p14: what happens to his work, as the server does it (J2-08): the
      // open tasks lose their assignee, the history keeps his name.
      subtitle:
          'مهامك غير المنجزة تعود ${_toOwner(widget.owner)}، وما سجّلته '
          'يبقى باسمك. ${say('يمكنك العودة إن وصلتك دعوة أخرى.', 'يمكنكِ العودة إن وصلتكِ دعوة أخرى.')}',
      children: [
        if (widget.unsent > 0) ...[
          JourneyNote(
            key: const ValueKey('participant-leave-unsent'),
            text:
                'بقي على جوالك ${arabicCount(widget.unsent, one: 'تغيير واحد', two: 'تغييران', few: 'تغييرات', many: 'تغييرًا')} '
                'لهذه الخطة لم يُرسل بعد. '
                '${say('إن خرجت الآن', 'إن خرجتِ الآن')} يُحذف ولا يصل.',
            icon: LucideIcons.cloudOff,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        if (_error case final error?) ...[
          JourneyNote(
            key: const ValueKey('participant-leave-error'),
            text: error,
            icon: LucideIcons.alertCircle,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        JourneyButton(
          key: const ValueKey('participant-leave-confirm'),
          label: say('اخرج من الخطة', 'اخرجي من الخطة'),
          background: AarastV3Color.danger,
          expand: true,
          large: true,
          loading: _leaving,
          onPressed: _leave,
        ),
        const SizedBox(height: AarastV3Space.x1),
        Center(
          child: JourneyTextAction(
            label: 'رجوع',
            onPressed: _leaving ? null : () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}

/// «للعريس», «للعروسة», «لصاحب العرس»: the plan's word for its owner after
/// «ل», the article's alif dropped.
String _toOwner(String owner) =>
    owner.startsWith('ال') ? 'ل${owner.substring(1)}' : 'ل$owner';

/// A random version 4 id for the leave request, so a retry is the same one.
String _newUuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}
