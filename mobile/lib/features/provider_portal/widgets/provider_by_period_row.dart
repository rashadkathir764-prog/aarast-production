import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../providers/provider_dashboard_provider.dart';

/// D189 (8): his own choice, in «ملفي», to work each day in two periods,
/// morning and evening, each taking his daily number.
class ProviderByPeriodRow extends StatelessWidget {
  const ProviderByPeriodRow({required this.byPeriod, super.key});

  /// He works by period now.
  final bool byPeriod;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider>();
    return JourneyListRow(
      key: const Key('provider-me-by-period'),
      icon: LucideIcons.sunMoon,
      color: AarastV3Color.primary,
      soft: AarastV3Color.primarySoft,
      title: aarastText.ownByPeriodTitle,
      subtitle: byPeriod ? aarastText.ownByPeriodOn : aarastText.ownByPeriodOff,
      subtitleMaxLines: 2,
      trailingIsAction: true,
      trailing: JourneyToggle(
        key: const Key('provider-me-by-period-switch'),
        value: byPeriod,
        semanticLabel: aarastText.ownByPeriodTitle,
        onChanged: dashboard.isSubmitting
            ? null
            : (value) async {
                if (await dashboard.updateBookingByPeriod(value) ||
                    !context.mounted) {
                  return;
                }
                AarastToast.showError(
                  context,
                  dashboard.errorMessage ?? aarastText.ownByPeriodSaveFailed,
                );
              },
      ),
    );
  }
}
