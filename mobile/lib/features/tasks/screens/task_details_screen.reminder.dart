part of 'task_details_screen.dart';

/// A reminder's day and time in the app's words.
String _reminderWords(DateTime at) {
  final local = at.toLocal();
  // RA-MO-187 (12:30 at noon said «المساء») holds in the one clock.
  return '${formatArabicWeekdayDayMonth(local)} · ${formatArabicClock(local)}';
}

/// G36: the task's reminder, set, moved and taken off from the page.
extension _TaskReminder on _TaskDetailsScreenState {
  Future<void> _removeReminder(
    TaskTimelineProvider provider,
    WeddingTask task,
  ) async {
    final ok = await provider.setTaskReminder(widget.weddingPlanId, task, null);
    if (!mounted) return;
    if (ok) {
      AarastToast.showSuccess(context, 'أُزيل التذكير');
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من إزالة التذكير',
      );
    }
  }

  /// A day and a time to be reminded; clearing it removes the reminder.
  Future<void> _pickReminder(
    TaskTimelineProvider provider,
    WeddingTask task,
  ) async {
    final current = task.reminderAt?.toLocal();
    final day = await pickTaskDate(context, initial: current ?? task.dueDate);
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    final at = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (!at.isAfter(appNow())) {
      AarastToast.showError(
        context,
        context.say(
          'اختر وقتًا قادمًا، لا ماضيًا',
          'اختاري وقتًا قادمًا، لا ماضيًا',
        ),
      );
      return;
    }
    final ok = await provider.setTaskReminder(widget.weddingPlanId, task, at);
    if (!mounted) return;
    if (ok) {
      AarastToast.showSuccess(context, 'سنذكّرك ${_reminderWords(at)}');
      // RA-MO-360: a reminder is the reason to say what the alerts are for.
      context.reachPushPermissionMoment();
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من حفظ التذكير',
      );
    }
  }
}
