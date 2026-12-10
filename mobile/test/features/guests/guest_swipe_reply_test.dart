import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/features/guests/data/guests_api.dart';
import 'package:aarast_mobile/features/guests/models/guest.dart';
import 'package:aarast_mobile/features/guests/providers/guests_provider.dart';
import 'package:aarast_mobile/features/guests/screens/guest_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Owner 2026-12-09: a reply heard by phone is set from the list with a
// swipe, and «تراجع» puts the answer back.

Guest _guest(String id, String name, {bool editable = true}) => Guest(
  id: id,
  weddingPlanId: 'plan-1',
  name: name,
  side: 'GROOM',
  status: 'INVITED',
  invitationStatus: 'SENT',
  seatsCount: 1,
  editable: editable,
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

class _Api extends GuestsApi {
  _Api(super.apiClient, this.guests);

  final List<Guest> guests;
  final sent = <({String id, String? status, String? attendance})>[];

  @override
  Future<List<Guest>> getGuests(String weddingPlanId) async => guests;

  @override
  Future<List<GuestGroup>> getGroups(String weddingPlanId) async => const [];

  @override
  Future<GuestSummary> getSummary({
    required String weddingPlanId,
    List<Guest>? localGuests,
    List<GuestGroup>? localGroups,
  }) async => GuestSummary.fromGuests(
    weddingPlanId: weddingPlanId,
    guests: guests,
    groups: const [],
  );

  @override
  Future<Guest> updateGuest({
    required String id,
    String? name,
    String? phone,
    String? groupId,
    String? side,
    String? status,
    String? attendanceStatus,
    int? seatsCount,
    int? companionsCount,
    String? notes,
    List<String>? eventIds,
    List<({String planEventId, String attendanceStatus, int companionsCount})>?
    eventReplies,
  }) async {
    sent.add((id: id, status: status, attendance: attendanceStatus));
    final index = guests.indexWhere((g) => g.id == id);
    final old = guests[index];
    final updated = Guest(
      id: old.id,
      weddingPlanId: old.weddingPlanId,
      name: old.name,
      side: old.side,
      status: status ?? old.status,
      attendanceStatus: attendanceStatus ?? old.attendanceStatus,
      invitationStatus: old.invitationStatus,
      seatsCount: old.seatsCount,
      editable: old.editable,
      createdAt: old.createdAt,
      updatedAt: old.updatedAt,
    );
    guests[index] = updated;
    return updated;
  }
}

Future<_Api> _pump(WidgetTester tester, List<Guest> guests) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(384, 1400);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final authStorage = AuthStorage(preferences);
  final apiClient = ApiClient(tokenProvider: authStorage.readAccessToken);
  final database = JsonLocalDatabase(preferences);
  await database.initialize();
  final offline = OfflineSyncService(database: database, apiClient: apiClient);
  await offline.refreshStatus();
  final api = _Api(apiClient, guests);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: authStorage),
        ChangeNotifierProvider<OfflineSyncService>.value(value: offline),
        ChangeNotifierProvider<GuestsProvider>(
          create: (_) => GuestsProvider(api),
        ),
      ],
      child: MaterialApp(
        home: JourneyProfileScope(
          profile: JourneyProfile.groom,
          child: const GuestListScreen(
            weddingPlanId: 'plan-1',
            ownerWord: 'العريس',
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('a swipe sets the reply, «تراجع» puts it back', (tester) async {
    final api = await _pump(tester, [_guest('g1', 'سالم')]);
    final swipe = find.byKey(const ValueKey('guest-swipe-g1'));
    expect(swipe, findsOneWidget);

    // RTL: a finger drawn from the start (right) towards the left confirms.
    await tester.drag(swipe, const Offset(-220, 0));
    await tester.pumpAndSettle();
    expect(api.sent.single.status, 'CONFIRMED');
    expect(api.sent.single.attendance, 'CONFIRMED');
    expect(find.text('سالم'), findsWidgets, reason: 'the row stays');
    expect(find.text('أكّد سالم'), findsOneWidget);

    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(api.sent.last.status, 'INVITED');
    expect(api.sent.last.attendance, 'PENDING');

    await tester.drag(swipe, const Offset(220, 0));
    await tester.pumpAndSettle();
    expect(api.sent.last.status, 'DECLINED');
  });

  testWidgets('a guest the reader may not change does not slide', (
    tester,
  ) async {
    await _pump(tester, [_guest('g2', 'ناصر', editable: false)]);
    expect(find.byKey(const ValueKey('guest-swipe-g2')), findsNothing);
    expect(find.text('ناصر'), findsWidgets);
  });
}
