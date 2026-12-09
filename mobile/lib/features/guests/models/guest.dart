import '../../../core/utils/app_clock.dart';
import 'guest_invite_text.dart';

/// D99 (RA-BE-62): how many guests one plan holds, the server's
/// PLAN_GUESTS_MAX. The plan's list is read whole, so the phone stops an add
/// past it itself instead of queueing one the server refuses.
const planGuestsMax = 5000;

/// Why an add past [planGuestsMax] is refused, in the server's own words
/// (PLAN_GUESTS_LIMIT); [count] is how many guests the plan has now.
String planGuestsFullMessage(int count) =>
    'تتسع الخطة لـ $planGuestsMax اسم على الأكثر، وفيها الآن $count.';

/// D83: the guest's reply to one of the plan's events beyond the wedding
/// (the lunch, the aqd...). Their reply to the wedding itself is the guest's
/// own `attendanceStatus`.
class GuestEventReply {
  const GuestEventReply({
    required this.planEventId,
    this.attendanceStatus = 'PENDING',
    this.companionsCount = 0,
    this.respondedAt,
    this.answeredVersion,
  });

  factory GuestEventReply.fromJson(Map<String, dynamic> json) {
    return GuestEventReply(
      planEventId: json['planEventId']?.toString() ?? '',
      attendanceStatus: json['attendanceStatus']?.toString() ?? 'PENDING',
      companionsCount:
          int.tryParse(json['companionsCount']?.toString() ?? '') ?? 0,
      respondedAt: Guest._dateTimeOrNull(json['respondedAt']),
      answeredVersion: int.tryParse(json['answeredVersion']?.toString() ?? ''),
    );
  }

  final String planEventId;
  final String attendanceStatus;
  final int companionsCount;
  final DateTime? respondedAt;

  /// D116: the event's version answered; null for an answer from before
  /// versions (taken as given to the current one).
  final int? answeredVersion;

  Map<String, dynamic> toJson() => {
    'planEventId': planEventId,
    'attendanceStatus': attendanceStatus,
    'companionsCount': companionsCount,
    if (respondedAt != null) 'respondedAt': respondedAt!.toIso8601String(),
    'answeredVersion': ?answeredVersion,
  };

  bool get isConfirmed => attendanceStatus == 'CONFIRMED';
  bool get isDeclined => attendanceStatus == 'DECLINED';
  bool get isPending => !isConfirmed && !isDeclined;
}

/// D116: what the guest was told of one occasion (the wedding row among
/// them), read by the server from the record of sends the person said were
/// sent: the version named, when, and the last reminder.
class GuestToldOccasion {
  const GuestToldOccasion({
    required this.planEventId,
    required this.version,
    required this.at,
    this.remindedAt,
  });

  factory GuestToldOccasion.fromJson(Map<String, dynamic> json) {
    return GuestToldOccasion(
      planEventId: json['planEventId']?.toString() ?? '',
      version: int.tryParse(json['version']?.toString() ?? '') ?? 1,
      at: Guest._dateTimeOrNull(json['at']) ?? appNow(),
      remindedAt: Guest._dateTimeOrNull(json['remindedAt']),
    );
  }

  final String planEventId;
  final int version;
  final DateTime at;
  final DateTime? remindedAt;

  Map<String, dynamic> toJson() => {
    'planEventId': planEventId,
    'version': version,
    'at': at.toIso8601String(),
    if (remindedAt != null) 'remindedAt': remindedAt!.toIso8601String(),
  };
}

/// D116: the guest's last prepared send, so a round left half way is asked
/// about («أرسلت له؟») instead of being taken as sent.
class GuestLastSend {
  const GuestLastSend({
    required this.id,
    required this.kind,
    required this.status,
    required this.createdAt,
    this.planEventId,
  });

  static GuestLastSend? fromJson(Object? value) {
    if (value is! Map) return null;
    final json = Map<String, dynamic>.from(value);
    final id = json['id']?.toString();
    if (id == null || id.isEmpty) return null;
    return GuestLastSend(
      id: id,
      kind: json['kind']?.toString() ?? 'INVITATION',
      status: json['status']?.toString() ?? 'PREPARED',
      planEventId: json['planEventId']?.toString(),
      createdAt: Guest._dateTimeOrNull(json['createdAt']) ?? appNow(),
    );
  }

  final String id;
  final String kind;
  final String status;
  final String? planEventId;
  final DateTime createdAt;

  bool get awaitsAnswer => status == 'PREPARED';

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'status': status,
    'planEventId': ?planEventId,
    'createdAt': createdAt.toIso8601String(),
  };
}

class Guest {
  const Guest({
    required this.id,
    required this.weddingPlanId,
    required this.name,
    required this.side,
    required this.status,
    required this.seatsCount,
    required this.createdAt,
    required this.updatedAt,
    this.companionsCount = 0,
    this.invitationStatus = 'NOT_SENT',
    this.attendanceStatus = 'PENDING',
    this.groupId,
    this.phone,
    this.notes,
    this.editable = true,
    this.events = const [],
    this.weddingAnsweredVersion,
    this.linkOpenedAt,
    this.told = const [],
    this.lastSend,
  });

  factory Guest.fromJson(Map<String, dynamic> json) {
    final events = json['events'];
    final told = json['told'];
    return Guest(
      id: json['id'].toString(),
      weddingPlanId: json['weddingPlanId'].toString(),
      groupId: json['groupId']?.toString(),
      name: json['name'].toString(),
      phone: json['phone']?.toString(),
      side: json['side']?.toString() ?? 'OTHER',
      status: json['status']?.toString() ?? 'INVITED',
      seatsCount: int.tryParse(json['seatsCount']?.toString() ?? '') ?? 1,
      companionsCount:
          int.tryParse(json['companionsCount']?.toString() ?? '') ?? 0,
      invitationStatus: json['invitationStatus']?.toString() ?? 'NOT_SENT',
      attendanceStatus:
          json['attendanceStatus']?.toString() ??
          _attendanceStatusFromStatus(json['status']?.toString()),
      notes: json['notes']?.toString(),
      // An older server sends no flag and only the reader's own guests.
      editable: json['editable'] != false,
      createdAt: _dateTimeOrNull(json['createdAt']) ?? appNow(),
      updatedAt: _dateTimeOrNull(json['updatedAt']) ?? appNow(),
      events: [
        if (events is List)
          for (final item in events)
            if (item is Map)
              GuestEventReply.fromJson(Map<String, dynamic>.from(item)),
      ],
      weddingAnsweredVersion: int.tryParse(
        json['weddingAnsweredVersion']?.toString() ?? '',
      ),
      linkOpenedAt: _dateTimeOrNull(json['linkOpenedAt']),
      told: [
        if (told is List)
          for (final item in told)
            if (item is Map)
              GuestToldOccasion.fromJson(Map<String, dynamic>.from(item)),
      ],
      lastSend: GuestLastSend.fromJson(json['lastSend']),
    );
  }

  final String id;
  final String weddingPlanId;
  final String? groupId;
  final String name;
  final String? phone;
  final String side;
  final String status;
  final int seatsCount;
  final int companionsCount;
  final String invitationStatus;
  final String attendanceStatus;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// D80: the reader may change this guest and reads its number: the owner
  /// for every guest, a helper for the guests they added. Every other guest
  /// is read by name and reply only.
  final bool editable;

  /// D83: the plan's events beyond the wedding this guest is invited to.
  final List<GuestEventReply> events;

  /// D116: the wedding row's version the wedding answer was given to.
  final int? weddingAnsweredVersion;

  /// D116: when the guest's page was first drawn in a browser.
  final DateTime? linkOpenedAt;

  /// D116: what the guest was told of each occasion.
  final List<GuestToldOccasion> told;

  /// D116: the guest's last prepared send.
  final GuestLastSend? lastSend;

  List<String> get eventIds => [for (final event in events) event.planEventId];

  /// D116: whether an invitation ever reached this guest: a send the person
  /// said went (the send log, which also holds the guests invited before
  /// it existed). The one source for «بلا دعوة» on every screen; the old
  /// `invitationStatus` column is kept for older app versions only.
  bool get everTold => told.isNotEmpty;

  /// D116: whether the wedding's own invitation reached this guest (its row
  /// is `wedding_<plan>`). «لم يردّوا» on the wedding counts these alone, as
  /// the guests tab and a helper's view do; a guest sent the lunch alone has
  /// not been asked to the wedding (review 2026-12-09).
  bool toldOfWedding(String weddingPlanId) =>
      told.any((occasion) => occasion.planEventId == 'wedding_$weddingPlanId');

  bool get isConfirmed =>
      attendanceStatus == 'CONFIRMED' || status == 'CONFIRMED';

  bool get isDeclined => attendanceStatus == 'DECLINED' || status == 'DECLINED';

  bool get isPending => !isConfirmed && !isDeclined;

  /// Invited and not answered: who is waited on for a reminder (e08). Only a
  /// guest the reader keeps: another's guest has no number or link to send.
  /// The reminder screen says who of them has no number; a count of who a
  /// reminder reaches is [canBeRemindedOnWhatsApp].
  bool get canBeReminded => editable && isPending && everTold;

  /// Waited on and reachable: the reminder goes to a number (RA-MO-61: «ذكّر
  /// الـ N» counted the guests without one; RA-MO-66: the rule belongs to the
  /// count, not to who is waited on, or the screen said nobody was waiting).
  bool get canBeRemindedOnWhatsApp => canBeReminded && hasPhone;

  /// No invitation has gone out to this guest yet (e04), from this reader.
  bool get awaitsInvitation => editable && !everTold && !isDeclined;

  bool get hasPhone => phone?.trim().isNotEmpty == true;

  /// The number is missing, not kept by the owner (D80).
  bool get missesPhone => editable && !hasPhone;

  bool get hasMissingData => name.trim().isEmpty || missesPhone;

  /// This guest after its group is deleted: the server keeps the guest and
  /// only clears the group (`onDelete: SetNull`).
  Guest withoutGroup() => Guest(
    id: id,
    weddingPlanId: weddingPlanId,
    name: name,
    side: side,
    status: status,
    seatsCount: seatsCount,
    createdAt: createdAt,
    updatedAt: updatedAt,
    companionsCount: companionsCount,
    invitationStatus: invitationStatus,
    attendanceStatus: attendanceStatus,
    phone: phone,
    notes: notes,
    editable: editable,
    events: events,
    weddingAnsweredVersion: weddingAnsweredVersion,
    linkOpenedAt: linkOpenedAt,
    told: told,
    lastSend: lastSend,
  );

  static DateTime? _dateTimeOrNull(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static String _attendanceStatusFromStatus(String? status) {
    return switch (status) {
      'CONFIRMED' => 'CONFIRMED',
      'DECLINED' => 'DECLINED',
      _ => 'PENDING',
    };
  }
}

class GuestGroup {
  const GuestGroup({
    required this.id,
    required this.weddingPlanId,
    required this.name,
    this.notes,
    this.sortOrder = 0,
    this.editable = true,
  });

  factory GuestGroup.fromJson(Map<String, dynamic> json) {
    return GuestGroup(
      id: json['id'].toString(),
      weddingPlanId: json['weddingPlanId'].toString(),
      name: json['name']?.toString() ?? '',
      notes: json['notes']?.toString(),
      sortOrder: int.tryParse(json['sortOrder']?.toString() ?? '') ?? 0,
      editable: json['editable'] != false,
    );
  }

  final String id;
  final String weddingPlanId;
  final String name;
  final String? notes;
  final int sortOrder;

  /// D80: the reader may rename, remove and add guests to this group.
  final bool editable;
}

/// D83: one event's figures in the guests summary (the server's).
class GuestEventCounters {
  const GuestEventCounters({
    required this.planEventId,
    required this.label,
    required this.invited,
    required this.confirmed,
    required this.declined,
    required this.pending,
    required this.companions,
  });

  factory GuestEventCounters.fromJson(Map<String, dynamic> json) {
    return GuestEventCounters(
      planEventId: json['planEventId']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      invited: GuestSummary._intOrZero(json['invited']),
      confirmed: GuestSummary._intOrZero(json['confirmed']),
      declined: GuestSummary._intOrZero(json['declined']),
      pending: GuestSummary._intOrZero(json['pending']),
      companions: GuestSummary._intOrZero(json['companions']),
    );
  }

  final String planEventId;
  final String label;
  final int invited;
  final int confirmed;
  final int declined;
  final int pending;
  final int companions;
}

/// D83: the plan's one invitation card, as the account keeps it. The
/// names, the date, the time and the venue are the plan's, not the card's.
class InvitationCard {
  const InvitationCard({
    this.hostLine,
    this.freeText,
    this.photoUrl,
    this.mapUrl,
    this.address,
    this.updatedAt,
    this.isReadyCard = false,
  });

  factory InvitationCard.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) {
      final trimmed = value?.toString().trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    }

    return InvitationCard(
      hostLine: text(json['hostLine']),
      freeText: text(json['freeText']),
      // 6a: the bucket keeps the photo private; the server's short signed
      // read is what draws. A photo picked here and still queued has none.
      photoUrl: text(json['photoReadUrl']) ?? text(json['photoUrl']),
      mapUrl: text(json['mapUrl']),
      address: text(json['address']),
      updatedAt: Guest._dateTimeOrNull(json['updatedAt']),
      isReadyCard: json['photoKind']?.toString() == 'CARD',
    );
  }

  final String? hostLine;
  final String? freeText;

  /// D116: the picture is a card designed elsewhere, sent and shown whole,
  /// with nothing written over it; otherwise a photo drawn inside the card
  /// Aarast lays out.
  final bool isReadyCard;

  /// The photo as the phone can draw it: the server's signed read (valid
  /// two minutes, re-issued on every read of the card), or the address of a
  /// photo picked on this phone that the server has not answered for yet.
  /// The phone never sends it back; a new photo is sent as its own upload.
  final String? photoUrl;
  final String? mapUrl;
  final String? address;
  final DateTime? updatedAt;

  bool get isEmpty =>
      hostLine == null &&
      freeText == null &&
      photoUrl == null &&
      mapUrl == null &&
      address == null;
}

class GuestSummary {
  const GuestSummary({
    required this.weddingPlanId,
    required this.totalGuests,
    required this.confirmed,
    required this.pending,
    required this.declined,
    required this.missingPhoneCount,
    required this.missingNameCount,
    required this.incompleteGuestsCount,
    required this.expectedSeatsCount,
    required this.companionsExpectedCount,
    required this.bySideForSuper,
    required this.byGroup,
    required this.groupsCount,
    this.byEvent = const [],
    this.confirmedSeatsCount = 0,
    this.awaitingReply,
  });

  factory GuestSummary.empty(String weddingPlanId) {
    return GuestSummary(
      weddingPlanId: weddingPlanId,
      totalGuests: 0,
      confirmed: 0,
      pending: 0,
      declined: 0,
      missingPhoneCount: 0,
      missingNameCount: 0,
      incompleteGuestsCount: 0,
      expectedSeatsCount: 0,
      companionsExpectedCount: 0,
      bySideForSuper: const {'groom': 0, 'bride': 0, 'unknown': 0},
      byGroup: const {},
      groupsCount: 0,
    );
  }

  factory GuestSummary.fromJson(Map<String, dynamic> json) {
    final weddingPlanId = json['weddingPlanId']?.toString() ?? '';
    final bySide = _mapOfInt(json['bySideForSuper']);
    final byGroup = _mapOfInt(json['byGroup']);
    final byEvent = json['byEvent'];
    return GuestSummary(
      byEvent: [
        if (byEvent is List)
          for (final item in byEvent)
            if (item is Map)
              GuestEventCounters.fromJson(Map<String, dynamic>.from(item)),
      ],
      weddingPlanId: weddingPlanId,
      totalGuests:
          _intOrNull(json['totalGuests']) ?? _intOrZero(json['guestCount']),
      confirmed:
          _intOrNull(json['confirmed']) ?? _intOrZero(json['confirmedGuests']),
      pending:
          _intOrNull(json['pending']) ??
          _intOrNull(json['waiting']) ??
          _intOrZero(json['pendingGuests']),
      declined:
          _intOrNull(json['declined']) ??
          _intOrNull(json['notAttending']) ??
          _intOrZero(json['declinedGuests']),
      missingPhoneCount: _intOrZero(json['missingPhoneCount']),
      missingNameCount: _intOrZero(json['missingNameCount']),
      incompleteGuestsCount: _intOrZero(json['incompleteGuestsCount']),
      expectedSeatsCount:
          _intOrNull(json['expectedSeatsCount']) ??
          _intOrZero(json['seatsTotal']),
      companionsExpectedCount:
          _intOrNull(json['companionsExpectedCount']) ??
          _intOrZero(json['companionsTotal']),
      bySideForSuper: {
        'groom': bySide['groom'] ?? 0,
        'bride': bySide['bride'] ?? 0,
        'unknown': bySide['unknown'] ?? 0,
      },
      byGroup: byGroup,
      groupsCount: _intOrZero(json['groupsCount']),
      awaitingReply: _intOrNull(json['awaitingReply']),
    );
  }

  factory GuestSummary.fromGuests({
    required String weddingPlanId,
    required List<Guest> guests,
    List<GuestGroup> groups = const [],
  }) {
    var confirmed = 0;
    var pending = 0;
    var awaitingReply = 0;
    var declined = 0;
    var missingPhone = 0;
    var missingName = 0;
    var expectedSeats = 0;
    var companions = 0;
    var confirmedSeats = 0;
    final bySide = {'groom': 0, 'bride': 0, 'unknown': 0};
    final byGroup = <String, int>{};
    final groupNames = {for (final group in groups) group.id: group.name};

    for (final guest in guests) {
      if (guest.isConfirmed) {
        confirmed++;
        // RA-MO-59, D200 (review 2026-12-09): a confirmed guest and who
        // comes with them. The seats are the most the owner allowed (the
        // form writes them as the companions and one); the companions are
        // the latest word (a reply by link writes only those), so a guest
        // who answers with fewer is counted as fewer. The guests tab counts
        // the same people (`OccasionCounts.people`).
        confirmedSeats += 1 + guest.companionsCount;
      } else if (guest.isDeclined) {
        declined++;
      } else {
        pending++;
        if (guest.toldOfWedding(weddingPlanId)) awaitingReply++;
      }
      if (guest.missesPhone) missingPhone++;
      if (guest.name.trim().isEmpty) missingName++;
      expectedSeats += guest.seatsCount;
      companions += guest.companionsCount;

      final sideKey = switch (guest.side) {
        'GROOM' => 'groom',
        'BRIDE' => 'bride',
        _ => 'unknown',
      };
      bySide[sideKey] = (bySide[sideKey] ?? 0) + 1;

      final groupName = guest.groupId == null
          ? 'ungrouped'
          : groupNames[guest.groupId] ?? 'grouped';
      byGroup[groupName] = (byGroup[groupName] ?? 0) + 1;
    }

    return GuestSummary(
      weddingPlanId: weddingPlanId,
      totalGuests: guests.length,
      confirmed: confirmed,
      pending: pending,
      declined: declined,
      missingPhoneCount: missingPhone,
      missingNameCount: missingName,
      incompleteGuestsCount: guests
          .where((guest) => guest.hasMissingData)
          .length,
      expectedSeatsCount: expectedSeats,
      companionsExpectedCount: companions,
      confirmedSeatsCount: confirmedSeats,
      bySideForSuper: bySide,
      byGroup: byGroup,
      groupsCount: groups.length,
      awaitingReply: awaitingReply,
    );
  }

  final String weddingPlanId;
  final int totalGuests;
  final int confirmed;
  final int pending;

  /// D116: of [pending], the guests an invitation reached; the rest are
  /// «بلا دعوة». Null from a server that does not count it yet.
  final int? awaitingReply;
  final int declined;

  /// RA-MO-59: the seats the confirmed guests need, their companions
  /// counted (the hall's and the caterer's number); counted on the phone.
  final int confirmedSeatsCount;
  final int missingPhoneCount;
  final int missingNameCount;
  final int incompleteGuestsCount;
  final int expectedSeatsCount;
  final int companionsExpectedCount;
  final Map<String, int> bySideForSuper;
  final Map<String, int> byGroup;
  final int groupsCount;

  /// D83: per event beyond the wedding, in the plan's order; only events
  /// with invited guests. Empty for a plan kept on the phone.
  final List<GuestEventCounters> byEvent;

  /// These counts with [events] in place of [byEvent]: the per-event replies
  /// are the server's alone (the phone does not keep them per event).
  GuestSummary withEvents(List<GuestEventCounters> events) => GuestSummary(
    weddingPlanId: weddingPlanId,
    totalGuests: totalGuests,
    confirmed: confirmed,
    pending: pending,
    declined: declined,
    missingPhoneCount: missingPhoneCount,
    missingNameCount: missingNameCount,
    incompleteGuestsCount: incompleteGuestsCount,
    expectedSeatsCount: expectedSeatsCount,
    companionsExpectedCount: companionsExpectedCount,
    bySideForSuper: bySideForSuper,
    byGroup: byGroup,
    groupsCount: groupsCount,
    byEvent: events,
    confirmedSeatsCount: confirmedSeatsCount,
  );

  double get completionRatio {
    if (totalGuests <= 0) return 0;
    final complete = totalGuests - incompleteGuestsCount;
    return complete.clamp(0, totalGuests) / totalGuests;
  }

  int get completionPercent => (completionRatio * 100).round();

  static int _intOrZero(Object? value) => _intOrNull(value) ?? 0;

  static int? _intOrNull(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value.toString());
  }

  static Map<String, int> _mapOfInt(Object? value) {
    if (value is! Map) return const {};
    return {
      for (final entry in value.entries)
        entry.key.toString(): _intOrZero(entry.value),
    };
  }
}

/// A guest's personal RSVP link and the WhatsApp text that carries it (4.7).
class GuestInvitationLink {
  const GuestInvitationLink({
    required this.url,
    required this.message,
    this.phone,
    this.sendId,
    this.kind = 'INVITATION',
    this.eventIds = const [],
  });

  factory GuestInvitationLink.fromJson(Map<String, dynamic> json) {
    final events = json['events'];
    return GuestInvitationLink(
      url: json['url']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      phone: json['phone']?.toString(),
      sendId: json['sendId']?.toString(),
      kind: json['kind']?.toString() ?? 'INVITATION',
      eventIds: [
        if (events is List)
          for (final event in events)
            if (event is Map && event['planEventId'] != null)
              event['planEventId'].toString(),
      ],
    );
  }

  final String url;
  final String message;

  /// The guest's number in E.164, when the plan has it.
  final String? phone;

  /// D116: the prepared send, settled with what the person says happened;
  /// null from a server before D116.
  final String? sendId;

  /// D116: INVITATION, ADDITION, CHANGE or REMINDER.
  final String kind;

  /// D116: the occasions the text names.
  final List<String> eventIds;

  /// WhatsApp with the message ready: to the guest's chat when the number is
  /// known, otherwise WhatsApp's own picker.
  /// Null when the number has no country ([guestWhatsAppUri]).
  Uri? get whatsAppUri => guestWhatsAppUri(phone, message);
}
