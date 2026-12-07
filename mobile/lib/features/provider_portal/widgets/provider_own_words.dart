import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/facts_line.dart';
import '../data/provider_own_bookings.dart';

/// D189: the occasion before the client's name («عرس محمد»).
String ownOccasionWord(ProviderOwnOccasion occasion) => switch (occasion) {
  ProviderOwnOccasion.wedding => aarastText.ownOccasionWedding,
  ProviderOwnOccasion.milka => aarastText.ownOccasionMilka,
  ProviderOwnOccasion.engagement => aarastText.ownOccasionEngagement,
  ProviderOwnOccasion.other => aarastText.ownOccasionOther,
};

/// The occasion as a choice in the form.
String ownOccasionChip(ProviderOwnOccasion occasion) =>
    occasion == ProviderOwnOccasion.other
    ? aarastText.ownOccasionOtherChip
    : ownOccasionWord(occasion);

String ownPeriodWord(ProviderOwnPeriod period) => switch (period) {
  ProviderOwnPeriod.morning => aarastText.ownPeriodMorning,
  ProviderOwnPeriod.afternoon => aarastText.ownPeriodAfternoon,
  ProviderOwnPeriod.evening => aarastText.ownPeriodEvening,
};

/// «20:30» as «8:30 م».
String ownTimeLabel(String time) {
  final parts = time.split(':');
  final hour = int.tryParse(parts.first) ?? 0;
  final minute = parts.length > 1 ? parts[1] : '00';
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  return '$twelve:$minute ${hour < 12 ? aarastText.ownAm : aarastText.ownPm}';
}

/// «عرس محمد الحمدي».
String ownBookingTitle(ProviderOwnBooking booking) =>
    '${ownOccasionWord(booking.occasion)} ${booking.clientName}';

/// «ليلية · 8:00 م · سجّلته أنت».
String ownBookingWhen(ProviderOwnBooking booking) => factsLine([
  if (booking.period != null) ownPeriodWord(booking.period!),
  if (booking.startTime != null) ownTimeLabel(booking.startTime!),
  aarastText.ownByYou,
]);
