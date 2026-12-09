part of 'provider_marketplace_screen.dart';

/// A participant who works on the plan's providers (a helper) sees only the
/// requests they made on «طلباتي». Reading is separate from editing (D52,
/// D80, Q-51): the plan's bookings, whoever made them, are read from the
/// plan's view, without amounts, in the card and in the tab's line; only
/// the side of a request acts on its booking.
extension _ParticipantPlan on _ProviderMarketplaceScreenState {
  /// The plan's id when the reader is its participant, otherwise null.
  String? get _participantPlanId {
    final planId = _weddingLocationPlanId;
    final selected = context.read<AccountContextController?>()?.selectedContext;
    if (planId == null ||
        selected == null ||
        selected.role != AccountContextRole.contributor ||
        selected.weddingPlanId != planId) {
      return null;
    }
    return planId;
  }

  /// Whether the reader sets the plan's details, its place among them: the
  /// owner, a plan kept on the phone, or a participant given that right.
  /// NEW-968: «أين عرسك؟» sent every participant to a place they could not
  /// set.
  bool get _readerSetsPlan =>
      _participantPlanId == null ||
      context
              .read<AccountContextController?>()
              ?.selectedContext
              ?.permissions
              .canEditPlan ==
          true;

  void _loadParticipantPlan() {
    final planId = _participantPlanId;
    if (planId == null) return;
    context.read<PlanReadViewProvider?>()?.load(planId);
    unawaited(_loadPlanHeld(planId));
  }

  /// NEW-968: the plan's confirmed bookings, whoever asked, so the
  /// directory says a provider the plan holds that day is the plan's
  /// («محجوز للخطة يوم العرس»), not a day someone else took. Without an
  /// answer each row keeps what the directory says.
  Future<void> _loadPlanHeld(String planId) async {
    final client = context.read<ApiClient?>();
    if (client == null) return;
    final marketplace = context.read<ProviderMarketplaceProvider>();
    try {
      final bookings = await PlanBookingsLookup(client).list(planId);
      if (!mounted) return;
      marketplace.setPlanHeldBookings(planId, [
        for (final booking in bookings)
          if (booking.confirmed && booking.providerId != null)
            (providerId: booking.providerId!, day: booking.eventDate),
      ]);
    } on Object {
      // The plan's bookings are a refinement of the rows' day words.
    }
  }

  /// The plan's bookings a participant reads; null for the owner, or while
  /// the plan's view is not loaded.
  List<PlanReadBooking>? _participantBookings({bool watch = false}) {
    final planId = _participantPlanId;
    if (planId == null) return null;
    final provider = watch
        ? context.watch<PlanReadViewProvider?>()
        : context.read<PlanReadViewProvider?>();
    return provider?.viewOf(planId)?.bookings;
  }

  /// Whether the plan's view still has to say if the plan has bookings.
  bool get _participantPlanPending =>
      _participantPlanId != null &&
      _participantBookings() == null &&
      context.read<PlanReadViewProvider?>()?.errorMessage == null;

  /// RA-MO-338 (Q-51 (أ)): «محجوز 3 · ينتظر 1» are the plan's bookings,
  /// whoever asked, as the card under it lists them; the offers waiting
  /// are his own requests'.
  String _boardStatus(List<ProviderBoardRow> board) {
    final bookings = _participantBookings(watch: true) ?? const [];
    final booked = bookings.where((booking) => booking.confirmed).length;
    return participantBoardStatus(
      board,
      planBooked: booked,
      planWaiting: bookings.length - booked,
      reader: context.journeyProfile,
      services: _serverServices(),
    );
  }

  /// q16's card at the top of «طلباتي» for a participant: what the plan has
  /// booked, read only.
  List<Widget> _participantBookingsSection() {
    final bookings = _participantBookings(watch: true);
    if (bookings == null || bookings.isEmpty) return const [];
    return [
      const JourneySectionTitle('في الخطة'),
      PlanReadBookingsCard(bookings: bookings),
      const SizedBox(height: AarastV3Space.x3),
    ];
  }
}
