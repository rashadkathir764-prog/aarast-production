import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/offline/offline_sync_service.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/widgets/aarast_ui.dart' show AarastScreenFrame;
import '../../auth/auth_api.dart' show AuthController;
import '../widgets/account_data_download.dart';

/// w06 «الحذف بعد 30 يوم» (D63, a01): an account waiting out its deletion
/// sees only this, from the moment it asks or signs in, on any phone. It
/// reads the day of the erasure and may take the request back, or sign out.
/// Nothing else is reachable: the server refuses every other route
/// (`ACCOUNT_DELETION_PENDING`), its plans are closed to their members and
/// nobody is reminded of anything.
class DeletionPendingScreen extends StatefulWidget {
  const DeletionPendingScreen({super.key, this.openDownload});

  /// Opens the data download link; the phone's browser unless a test says.
  final DownloadLinkOpener? openDownload;

  @override
  State<DeletionPendingScreen> createState() => _DeletionPendingScreenState();
}

class _DeletionPendingScreenState extends State<DeletionPendingScreen> {
  String? _error;

  /// RA-MO-157 (C59): signing out wipes what this phone has not sent; it
  /// is named first, as on g11, before it is lost.
  Future<void> _signOut(AuthController auth) async {
    OfflineSyncService? sync;
    try {
      sync = context.read<OfflineSyncService>();
    } on ProviderNotFoundException {
      sync = null;
    }
    final unsent = sync?.unsyncedCount ?? 0;
    if (unsent > 0) {
      final leave = await showJourneySheet<bool>(
        context: context,
        builder: (sheetContext) => JourneySheetBody(
          title: context.say('تخرج؟', 'تخرجين؟'),
          subtitle:
              '${unsent == 1 ? 'تغيير واحد' : arabicCount(unsent, one: 'تغيير', two: 'تغييران', few: 'تغييرات', many: 'تغييرًا')} '
              'على جوالك لم يُرسل، ويضيع إن خرجت الآن.',
          children: [
            JourneyButton(
              key: const Key('deletion-pending-sign-out-anyway'),
              label: context.say('اخرج على كل حال', 'اخرجي على كل حال'),
              background: AarastV3Color.danger,
              expand: true,
              onPressed: () => Navigator.pop(sheetContext, true),
            ),
            const SizedBox(height: AarastV3Space.x2),
            JourneyButton(
              label: 'رجوع',
              background: AarastV3Color.paper,
              foreground: AarastV3Color.ink,
              expand: true,
              onPressed: () => Navigator.pop(sheetContext, false),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    await auth.logout();
  }

  Future<void> _restore() async {
    setState(() => _error = null);
    final error = await context.read<AuthController>().cancelAccountDeletion();
    if (mounted && error != null) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final requestedAt = user?.deletionRequestedAt?.toLocal();
    final scheduledFor = user?.deletionScheduledFor?.toLocal();
    final now = appNow();
    final today = DateTime(now.year, now.month, now.day);
    final daysLeft = scheduledFor == null
        ? 0
        : DateTime(
            scheduledFor.year,
            scheduledFor.month,
            scheduledFor.day,
          ).difference(today).inDays;
    return AarastScreenFrame(
      key: const Key('deletion-pending-screen'),
      backgroundColor: AarastV3Color.canvas,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AarastV3Space.x4,
          AarastV3Space.x8,
          AarastV3Space.x4,
          AarastV3Space.x6,
        ),
        children: [
          const Center(
            child: JourneyIconTile(
              icon: LucideIcons.hourglass,
              color: AarastV3Color.amber,
              soft: AarastV3Color.amberSoft,
              size: AarastV3Size.markLarge,
              radius: 26,
            ),
          ),
          const SizedBox(height: AarastV3Space.x4),
          Text(
            daysLeft <= 0
                ? 'حسابك يُحذف اليوم'
                : 'حسابك يُحذف بعد ${arabicDays(daysLeft)}',
            key: const Key('deletion-pending-title'),
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.pageTitle,
              weight: JourneyType.bold,
            ),
          ),
          const SizedBox(height: AarastV3Space.x1),
          if (requestedAt != null && scheduledFor != null)
            Text(
              context.say(
                'طلبت الحذف ${formatArabicDayMonth(requestedAt)}. حتى ${formatArabicDayMonth(scheduledFor)} يمكنك التراجع وكل شيء كما هو.',
                'طلبتِ الحذف ${formatArabicDayMonth(requestedAt)}. حتى ${formatArabicDayMonth(scheduledFor)} يمكنكِ التراجع وكل شيء كما هو.',
              ),
              key: const Key('deletion-pending-dates'),
              textAlign: TextAlign.center,
              style: JourneyType.of(
                JourneyType.body,
                color: AarastV3Color.textMuted,
              ),
            ),
          const SizedBox(height: AarastV3Space.x5),
          // L29: the person speaks to the app, the same for both.
          JourneyButton(
            key: const Key('deletion-pending-restore'),
            label: 'تراجعت، أعيدوا حسابي',
            expand: true,
            large: true,
            loading: auth.isSubmitting,
            onPressed: auth.isSubmitting ? null : _restore,
          ),
          const SizedBox(height: AarastV3Space.x2),
          // RA-BE-56: these days are when someone leaving wants their data;
          // the server took the download back only with the deletion.
          JourneyButton(
            key: const Key('deletion-pending-download'),
            label: context.say('نزّل بياناتك', 'نزّلي بياناتك'),
            background: AarastV3Color.paper,
            foreground: AarastV3Color.text,
            expand: true,
            onPressed: auth.isSubmitting
                ? null
                : () => widget.openDownload == null
                      ? downloadAccountData(context)
                      : downloadAccountData(
                          context,
                          open: widget.openDownload!,
                        ),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyButton(
            key: const Key('deletion-pending-sign-out'),
            label: context.say('اخرج', 'اخرجي'),
            background: AarastV3Color.paper,
            foreground: AarastV3Color.textMuted,
            expand: true,
            onPressed: auth.isSubmitting ? null : () => _signOut(auth),
          ),
          if (_error != null) ...[
            const SizedBox(height: AarastV3Space.x3),
            JourneyNote(
              key: const Key('deletion-pending-error'),
              icon: LucideIcons.alertTriangle,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
              text: _error!,
            ),
          ],
          const SizedBox(height: AarastV3Space.x4),
          const JourneyNote(
            icon: LucideIcons.lock,
            text: 'لا أحد يستطيع دخول خطتك خلال هذه المدة، ولا تصلك تذكيرات.',
          ),
        ],
      ),
    );
  }
}
