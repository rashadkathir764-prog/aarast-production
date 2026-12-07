import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/offline_contract.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/guests/data/guests_api.dart';
import 'package:aarast_mobile/features/guests/models/guest.dart';
import 'package:aarast_mobile/features/guests/providers/guests_provider.dart';
import 'package:flutter_test/flutter_test.dart';

// NEW-955: «آخر تحديث» on the guests' offline card is the last time the
// list came from the server. It was the sync queue's last empty pass, which
// sends nothing, so an empty queue read «آخر تحديث الآن» over a copy that
// had not been read for hours.

const _plan = 'plan-1';

Guest _guest() => Guest(
  id: 'g1',
  weddingPlanId: _plan,
  name: 'أحمد',
  side: 'GROOM',
  status: 'INVITED',
  attendanceStatus: 'PENDING',
  invitationStatus: 'NOT_SENT',
  seatsCount: 1,
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

/// The phone's store, shared by every provider of one test: what a restart
/// finds again.
class _Phone {
  DateTime? readAt;
}

class _Api extends GuestsApi {
  _Api(this.phone) : super(ApiClient(tokenProvider: () async => null));

  final _Phone phone;

  /// Whether the server answers; when it does not, the contract serves the
  /// phone's copy and counts it (D87), as `OfflineReads.list` does.
  bool online = true;

  @override
  Future<List<Guest>> getGuests(String weddingPlanId) async {
    if (!online) OfflineReads.noteCopyServed();
    return [_guest()];
  }

  @override
  Future<List<Guest>> cachedGuests(String weddingPlanId) async => [_guest()];

  @override
  Future<List<GuestGroup>> getGroups(String weddingPlanId) async => const [];

  @override
  Future<List<GuestGroup>> cachedGroups(String weddingPlanId) async => const [];

  @override
  Future<GuestSummary> getSummary({
    required String weddingPlanId,
    List<Guest>? localGuests,
    List<GuestGroup>? localGroups,
  }) async => GuestSummary.fromGuests(
    weddingPlanId: weddingPlanId,
    guests: localGuests ?? const [],
    groups: localGroups ?? const [],
  );

  @override
  Future<DateTime?> guestsReadAt(String weddingPlanId) async => phone.readAt;

  @override
  Future<void> noteGuestsRead(String weddingPlanId, DateTime at) async =>
      phone.readAt = at;
}

void main() {
  tearDown(resetAppClock);

  test(
    'the server\'s answer sets «آخر تحديث»; a copy served leaves it',
    () async {
      final phone = _Phone();
      final api = _Api(phone);
      final provider = GuestsProvider(api);

      pinAppClock(DateTime(2026, 12, 5, 9));
      await provider.loadGuests(_plan);
      expect(provider.serverReadAt(_plan), DateTime(2026, 12, 5, 9));

      // Three hours later the server is out of reach: the copy shows, the
      // time it was read stays.
      pinAppClock(DateTime(2026, 12, 5, 12));
      api.online = false;
      await provider.loadGuests(_plan);
      expect(provider.isStale, isTrue);
      expect(provider.serverReadAt(_plan), DateTime(2026, 12, 5, 9));
    },
  );

  test('a restart without a connection still knows when it was read', () async {
    final phone = _Phone()..readAt = DateTime(2026, 12, 4, 20);
    final api = _Api(phone)..online = false;
    final provider = GuestsProvider(api);

    pinAppClock(DateTime(2026, 12, 5, 9));
    await provider.loadGuests(_plan);
    expect(provider.serverReadAt(_plan), DateTime(2026, 12, 4, 20));
    expect(provider.serverReadAt('another-plan'), isNull);
  });
}
