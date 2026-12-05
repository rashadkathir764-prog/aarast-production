import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../wedding_plans/wedding_plans_api.dart' show PlanReadViewProvider;
import '../widgets/plan_read_bookings.dart';

/// q16 «المزودين · تشوف بس» (D52): the plan's bookings by day and status,
/// for a participant who follows the plan without working on its providers.
/// Prices, offers and requests stay with the plan's owner.
class ParticipantProvidersScreen extends StatefulWidget {
  const ParticipantProvidersScreen({
    required this.weddingPlanId,
    required this.planTitle,
    required this.ownerWord,
    this.memoryNote,
    super.key,
  });

  final String weddingPlanId;

  /// D112 (Q-21): the plan's owner reading it in the memories. Said in
  /// place of the note that sends the reader to the owner for prices.
  final String? memoryNote;

  /// «عرس محمد», for the status line.
  final String planTitle;

  /// «العريس», «العروسة»: who keeps the prices and offers.
  final String ownerWord;

  @override
  State<ParticipantProvidersScreen> createState() =>
      _ParticipantProvidersScreenState();
}

class _ParticipantProvidersScreenState
    extends State<ParticipantProvidersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async =>
      context.read<PlanReadViewProvider?>()?.load(widget.weddingPlanId);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlanReadViewProvider?>();
    final view = provider?.viewOf(widget.weddingPlanId);
    final title = widget.planTitle.trim();
    final failed =
        view == null &&
        provider?.errorMessage != null &&
        provider?.isLoading != true;

    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: RefreshIndicator(
        color: context.accent.primary,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AarastV3Density.pageInsets,
          children: [
            JourneyTabHeader(
              title: 'المزوّدون',
              status: factsLine([
                if (title.isNotEmpty) title,
                // NEW-963: the viewer's one name, the membership's word
                // for it («تشاهد فقط», «تشاهدين فقط»); «للاطلاع فقط» was a
                // second name for the same state.
                aarastText.accountMemberName('viewer', context.gender),
              ]),
            ),
            const SizedBox(height: AarastV3Space.x3),
            JourneyNote(
              key: const ValueKey('participant-providers-read-only'),
              text:
                  widget.memoryNote ??
                  // NEW-967: what is read here is what was booked in the
                  // app; a booking made outside it lives in the owner's
                  // money (D52), so the note names where it is.
                  'مواعيد من حُجز في اعّرست. الأسعار والعروض وما حُجز خارج اعّرست عند ${widget.ownerWord}.',
              icon: LucideIcons.eye,
              color: AarastV3Color.textMuted,
              soft: AarastV3Color.paper,
            ),
            const SizedBox(height: AarastV3Space.x3),
            // RA-MO-258 (D87): the phone's copy, said as such.
            if (view != null && provider?.isStale == true) ...[
              JourneyListNotice(offline: true, onRetry: _load),
              const SizedBox(height: AarastV3Space.x3),
            ],
            if (view == null)
              JourneyListState(
                phase: failed
                    ? JourneyListPhase.error
                    : JourneyListPhase.loading,
                section: JourneySection.providers,
                onRetry: failed ? _load : null,
              )
            else if (view.bookings.isEmpty)
              const JourneyListState(
                key: ValueKey('participant-providers-empty'),
                phase: JourneyListPhase.empty,
                section: JourneySection.providers,
                emptyIcon: LucideIcons.store,
                emptyTitle: 'لا مزوّد محجوز بعد',
                emptyMessage: 'حين يُحجز مزوّد يظهر هنا بيومه.',
              )
            else
              PlanReadBookingsCard(bookings: view.bookings),
          ],
        ),
      ),
    );
  }
}
