import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../guests/guests_api.dart' show GuestSummary;
import '../../tasks/tasks_api.dart' show TaskSummary;
import '../providers/dashboard_summary_provider.dart';

/// Publishes already-confirmed domain summaries to the visible plan pulse.
///
/// The dashboard remains a projection, not a second source of truth. Missing
/// dashboard scope is valid in isolated routes and preview tests.
void publishTaskPlanPulse(
  BuildContext context, {
  required String weddingPlanId,
  required TaskSummary summary,
}) {
  context.read<DashboardSummaryProvider?>()?.reconcileTaskCounts(
    weddingPlanId: weddingPlanId,
    total: summary.total,
    completed: summary.completed,
    overdue: summary.overdue,
    dueToday: summary.dueToday,
  );
}

void publishGuestPlanPulse(
  BuildContext context, {
  required String weddingPlanId,
  required GuestSummary summary,
}) {
  context.read<DashboardSummaryProvider?>()?.reconcileGuestCounts(
    weddingPlanId: weddingPlanId,
    total: summary.totalGuests,
    confirmed: summary.confirmed,
    pending: summary.pending,
    awaitingReply: summary.awaitingReply,
    declined: summary.declined,
    incomplete: summary.incompleteGuestsCount,
  );
}
