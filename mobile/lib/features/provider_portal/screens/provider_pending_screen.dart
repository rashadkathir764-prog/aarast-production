import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../marketplace/marketplace_api.dart' show ProviderDashboardProfile;
import '../widgets/provider_join_parts.dart';
import 'provider_calendar_tab.dart' show ProviderOwnRecordsEntry;

/// p08 «طلبك قيد المراجعة»: what happens while the team reviews.
///
/// The answer reaches his phone as a notice ([providerDecisionNoticeLine]);
/// no WhatsApp and no review time the server does not keep. Photos need approval (F2), so
/// the provider can edit his profile's details while he waits.
class ProviderPendingScreen extends StatelessWidget {
  const ProviderPendingScreen({
    required this.profile,
    required this.onRefresh,
    required this.onEdit,
    required this.onAccount,
    super.key,
  });

  final ProviderDashboardProfile profile;
  final Future<void> Function() onRefresh;
  final VoidCallback onEdit;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    // After «أرسلت التعديل» it is the latest send, not the application.
    final sentAt = profile.sentForReviewAt;
    final kind = providerKindLine(
      category: profile.primaryCategory?.nameAr,
      city: profile.city?.nameAr,
    );
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: AarastV3Color.primary,
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AarastV3Density.pageInsets,
                children: [
                  ProviderStateHeading(
                    name: profile.businessName,
                    kind: kind,
                    icon: LucideIcons.hourglass,
                    color: AarastV3Color.brandAccentStrong,
                    soft: AarastV3Color.brandAccentSoft,
                    title: 'طلبك قيد المراجعة',
                    message: sentAt == null
                        ? 'وصلنا طلبك. $providerDecisionNoticeLine'
                        : 'أرسلته ${providerMomentLabel(sentAt)}. $providerDecisionNoticeLine',
                    trailing: ProviderAccountButton(onPressed: onAccount),
                  ),
                  const JourneyBox(
                    child: Column(
                      children: [
                        ProviderFactRow(
                          icon: LucideIcons.eyeOff,
                          text: 'ملفك مخفي عن العرسان حتى نوافق',
                        ),
                        ProviderFactRow(
                          icon: LucideIcons.pencil,
                          text: 'يمكنك تعديل بيانات ملفك حتى أثناء الانتظار',
                        ),
                        ProviderFactRow(
                          icon: LucideIcons.phone,
                          text: 'قد يتصل بك فريق أعرست ليتأكد من البيانات',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AarastV3Space.x2),
                  JourneyButton(
                    key: const Key('provider-pending-preview'),
                    label: 'اعرض ملفك كما يراه العرسان',
                    icon: LucideIcons.eye,
                    background: AarastV3Color.paper,
                    foreground: AarastV3Color.primary,
                    expand: true,
                    onPressed: () => _preview(context, kind),
                  ),
                  // D189: his outside bookings do not wait for the review.
                  const ProviderOwnRecordsEntry(),
                ],
              ),
            ),
          ),
          Padding(
            padding: AarastV3Density.actionInsets,
            child: JourneyButton(
              key: const Key('provider-pending-edit'),
              label: 'تعديل طلبك',
              icon: LucideIcons.pencil,
              background: AarastV3Color.paper,
              foreground: AarastV3Color.primary,
              expand: true,
              large: true,
              onPressed: onEdit,
            ),
          ),
        ],
      ),
    );
  }

  /// The profile as the couples will see it, built from what was sent.
  Future<void> _preview(BuildContext context, String kind) {
    return showJourneySheet<void>(
      context: context,
      builder: (_) => JourneySheetBody(
        title: 'هكذا سيراك العرسان',
        subtitle: 'بعد الموافقة',
        children: [ProviderPreviewCard(name: profile.businessName, kind: kind)],
      ),
    );
  }
}
