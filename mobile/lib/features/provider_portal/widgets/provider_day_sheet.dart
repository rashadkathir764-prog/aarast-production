import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/preferences/device_preferences.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/utils/hijri_date.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../marketplace/marketplace_api.dart' show MarketplaceBooking;
import '../data/provider_own_bookings.dart';
import '../providers/provider_dashboard_provider.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../screens/provider_own_booking_screen.dart';
import 'provider_calendar_parts.dart';
import 'provider_own_booking_card.dart';
import 'provider_request_parts.dart';

/// p29: one day of his calendar in a journey sheet: his own bookings
/// (D189) with their money and receipts, Aarast's booking or the requests
/// waiting on the day, each opening its case, «سجّل حجزًا» while the day
/// has room, and closing or opening the day.
Future<void> showProviderDaySheet(BuildContext context, DateTime day) {
  return showJourneySheet<void>(
    context: context,
    builder: (_) => _ProviderDaySheet(day: day),
  );
}

class _ProviderDaySheet extends StatelessWidget {
  const _ProviderDaySheet({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider>();
    final ownBookings = context.watch<ProviderOwnBookingsProvider?>();
    final own = ownBookings?.onDay(day) ?? const <ProviderOwnBooking>[];
    final showHijri = context.watch<DevicePreferences?>()?.showHijri ?? true;
    final info = providerDayOf(day, dashboard, own: own);
    final hijri = showHijri ? HijriDate.fromGregorian(day) : null;
    String periodWord(int left) => left == 0
        ? (info.capacity > 1 ? aarastText.ownSlotFull : aarastText.ownSlotTaken)
        : info.capacity > 1
        ? aarastText.ownSlotLeft(left)
        : aarastText.ownSlotFree;
    // By period, a day that holds something says each period.
    final periodsLine =
        info.byPeriod &&
            (info.state == ProviderDayState.booked ||
                info.state == ProviderDayState.room)
        ? aarastText.ownDayPeriods(
            periodWord(info.leftMorning),
            periodWord(info.leftEvening),
          )
        : null;
    final stateLine =
        periodsLine ??
        switch (info.state) {
          ProviderDayState.booked =>
            info.capacity > 1
                ? 'اليوم ممتلئ'
                : info.confirmed.isEmpty
                ? aarastText.ownDayHasBooking
                : 'عندك حجز مؤكد',
          ProviderDayState.room => 'باقي ${info.left} من ${info.capacity}',
          ProviderDayState.waiting =>
            info.asked.length == 1 ? 'طلب ينتظر تأكيدك' : 'طلبات تنتظر تأكيدك',
          ProviderDayState.closed => 'أغلقته في تقويمك',
          ProviderDayState.free => 'متاح',
        };
    final bookings = [...info.confirmed, ...info.asked];
    final past = day.isBefore(providerToday());
    // A booking holds the day: the server refuses to close it, and a past
    // day is not closed.
    // Closing a day is the market's: only an active profile does it.
    final operating = dashboard.canUseProviderOperations;
    final canClose =
        operating &&
        !past &&
        !info.closed &&
        info.confirmed.isEmpty &&
        own.isEmpty;
    // D189 (9): a day he can take a booking on, a past one too: a wedding he
    // took before he had the app is his record.
    final canRecord =
        ownBookings != null &&
        dashboard.canKeepOwnRecords &&
        !info.closed &&
        info.hasRoom;
    return JourneySheetBody(
      title: formatArabicWeekdayDayMonth(day),
      subtitle: factsLine([?hijri?.dayAndMonth, stateLine]),
      children: [
        for (final booking in own) ...[
          ProviderOwnBookingCard(booking: booking),
          const SizedBox(height: AarastV3Space.x3),
        ],
        if (canRecord && own.isEmpty && bookings.isEmpty) ...[
          JourneyNote(
            text: aarastText.ownEmptyDay,
            icon: LucideIcons.calendarPlus,
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        if (canRecord) ...[
          JourneyButton(
            key: const Key('provider-day-record'),
            label: aarastText.ownAddBooking,
            icon: LucideIcons.plus,
            background: AarastV3Color.primary,
            expand: true,
            large: true,
            onPressed: () => ProviderOwnBookingScreen.open(context, day: day),
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
        if (bookings.isNotEmpty) ...[
          JourneyList(
            children: [
              for (final booking in bookings)
                _bookingRow(context, dashboard, booking),
            ],
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        if (info.closed && operating)
          JourneyButton(
            key: const Key('provider-day-open'),
            label: 'فتح اليوم',
            icon: LucideIcons.calendarPlus,
            background: AarastV3Color.paper,
            foreground: AarastV3Color.primary,
            expand: true,
            large: true,
            loading: dashboard.isSubmitting,
            onPressed: () => _change(context, dashboard, close: false),
          )
        else if (canClose)
          JourneyButton(
            key: const Key('provider-day-close'),
            label: 'أغلق اليوم',
            icon: LucideIcons.calendarX,
            background: AarastV3Color.paper,
            foreground: AarastV3Color.primary,
            expand: true,
            large: true,
            loading: dashboard.isSubmitting,
            onPressed: () => _change(context, dashboard, close: true),
          ),
      ],
    );
  }

  Widget _bookingRow(
    BuildContext context,
    ProviderDashboardProvider dashboard,
    MarketplaceBooking booking,
  ) {
    final quote = providerQuoteOfBooking(dashboard, booking);
    final name = booking.customerName?.trim().isNotEmpty == true
        ? booking.customerName!.trim()
        : quote == null
        ? 'العميل'
        : providerCustomerName(quote);
    final service = quote?.service?.title.trim() ?? '';
    final confirmed = booking.isConfirmed;
    return JourneyListRow(
      key: Key('provider-day-booking-${booking.id}'),
      icon: confirmed ? LucideIcons.calendarCheck : LucideIcons.calendarClock,
      color: confirmed ? AarastV3Color.mint : AarastV3Color.brandAccentStrong,
      soft: confirmed ? AarastV3Color.mintSoft : AarastV3Color.brandAccentSoft,
      title: 'عرس $name',
      subtitle: service.isEmpty
          ? (confirmed ? 'حجز مؤكد' : 'طلب حجز لهذا اليوم')
          : service,
      trailing: JourneyTag(
        label: confirmed ? 'محجوز' : 'ينتظر تأكيدك',
        color: confirmed ? AarastV3Color.mint : AarastV3Color.brandAccentStrong,
        soft: confirmed
            ? AarastV3Color.mintSoft
            : AarastV3Color.brandAccentSoft,
      ),
      onTap: () {
        final router = GoRouter.of(context);
        Navigator.of(context).pop();
        router.push(AppRouter.providerRequest(booking.quoteRequestId));
      },
    );
  }

  Future<void> _change(
    BuildContext context,
    ProviderDashboardProvider dashboard, {
    required bool close,
  }) async {
    final ok = close
        ? await dashboard.blockDate(day)
        : await dashboard.unblockDate(day);
    if (!context.mounted) return;
    if (!ok) {
      AarastToast.showError(
        context,
        dashboard.errorMessage ??
            (close ? 'لم نتمكن من إغلاق اليوم.' : 'لم نتمكن من فتح اليوم.'),
      );
      return;
    }
    Navigator.of(context).pop();
  }
}
