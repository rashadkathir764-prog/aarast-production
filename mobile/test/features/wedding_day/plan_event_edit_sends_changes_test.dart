import 'package:aarast_mobile/core/maps/map_pin.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/features/wedding_day/data/plan_events_api.dart';
import 'package:aarast_mobile/features/wedding_day/models/plan_event.dart';
import 'package:flutter_test/flutter_test.dart';

// RA-MO-286: editing an event sent every field as the phone had read it,
// and so did the invitation card when it saved the wedding's place. A save
// from a copy a little old undid what the partner had changed meanwhile.
// The server keeps what it is not sent, so an edit sends what it changed.

final _maqeel = PlanEvent(
  id: 'maqeel',
  type: PlanEventType.maqeel,
  date: DateTime(2027, 1, 20),
  slot: PlanEventSlot.afterDhuhr,
  placeLabel: 'بيت الوالد',
  note: 'القات عند صالح',
);

PlanEventDraft _draftOf(PlanEvent event, {String? placeLabel, String? note}) =>
    PlanEventDraft(
      title: event.title,
      date: event.date,
      slot: event.slot,
      exactTime: event.exactTime,
      placeLabel: placeLabel ?? event.placeLabel,
      responsibleName: event.responsibleName,
      note: note ?? event.note,
    );

void main() {
  test(
    'a corrected place sends the place, and nothing it did not touch',
    () async {
      final client = _Client();

      await PlanEventsApi(
        client,
      ).update('plan-1', _maqeel, _draftOf(_maqeel, placeLabel: 'الديوان'));

      expect(
        client.sent.single.path,
        '/api/v1/wedding-plans/plan-1/events/maqeel',
      );
      expect(client.sent.single.method, 'PATCH');
      expect(client.sent.single.data, {'placeLabel': 'الديوان'});
    },
  );

  test('a cleared note is sent as cleared', () async {
    final client = _Client();

    await PlanEventsApi(
      client,
    ).update('plan-1', _maqeel, _draftOf(_maqeel, note: ' '));

    expect(client.sent.single.data, {'note': null});
  });

  // D116: the occasion sheet says the map link and the address, so a
  // changed one is sent; a draft from elsewhere leaves them as they are.
  test('the sheet sends a changed map link, and only that', () async {
    final client = _Client();
    final event = PlanEvent(
      id: 'maqeel',
      type: PlanEventType.maqeel,
      date: DateTime(2027, 1, 20),
      slot: PlanEventSlot.afterDhuhr,
      placeLabel: 'بيت الوالد',
      address: 'شارع حدة',
      mapUrl: 'https://maps.app.goo.gl/old',
    );

    await PlanEventsApi(client).update(
      'plan-1',
      event,
      PlanEventDraft(
        date: event.date,
        slot: event.slot,
        placeLabel: event.placeLabel,
        address: event.address,
        mapUrl: 'https://maps.app.goo.gl/new',
        setsPlaceLinks: true,
      ),
    );

    expect(client.sent.single.data, {'mapUrl': 'https://maps.app.goo.gl/new'});
  });

  // D181 (L2): the place picked on the map is sent as its two coordinates,
  // together, even when it moved along one line only; the server takes both
  // or neither.
  test('a pin moved along one line sends both coordinates', () async {
    final client = _Client();
    final event = PlanEvent(
      id: 'maqeel',
      type: PlanEventType.maqeel,
      placeLabel: 'بيت الوالد',
      pin: const MapPin(15.3542, 44.2067),
    );

    await PlanEventsApi(client).update(
      'plan-1',
      event,
      PlanEventDraft(
        placeLabel: event.placeLabel,
        pin: const MapPin(15.36, 44.2067),
        setsPlaceLinks: true,
      ),
    );

    expect(client.sent.single.data, {
      'latitude': '15.36',
      'longitude': '44.2067',
    });
  });

  test('a pin taken away clears both coordinates', () async {
    final client = _Client();
    final event = PlanEvent(
      id: 'maqeel',
      type: PlanEventType.maqeel,
      pin: const MapPin(15.3542, 44.2067),
    );

    await PlanEventsApi(
      client,
    ).update('plan-1', event, const PlanEventDraft(setsPlaceLinks: true));

    expect(client.sent.single.data, {'latitude': null, 'longitude': null});
  });

  test('an untouched pin is not sent; the event reads it back', () async {
    final client = _Client();
    final event = PlanEvent.fromJson({
      'id': 'maqeel',
      'type': 'MAQEEL',
      'latitude': '15.3542',
      'longitude': '44.2067',
    });
    expect(event.pin, const MapPin(15.3542, 44.2067));
    expect(
      event.guestMapLink,
      'https://www.google.com/maps/search/?api=1&query=15.3542,44.2067',
    );

    await PlanEventsApi(client).update(
      'plan-1',
      event,
      PlanEventDraft(pin: event.pin, setsPlaceLinks: true),
    );

    expect(client.sent, isEmpty);
  });

  // D181, release compatibility: the server before D181 refuses fields it
  // does not know (forbidNonWhitelisted), so a new occasion with no pin
  // must not name the coordinates, or the new app could not create one
  // against it. With a pin the pair is sent.
  test('a new occasion without a pin does not name the coordinates', () async {
    final client = _Client();

    await PlanEventsApi(client).create(
      'plan-1',
      PlanEventType.lunch,
      const PlanEventDraft(placeLabel: 'الديوان', setsPlaceLinks: true),
    );

    final sent = client.sent.single.data as Map;
    expect(client.sent.single.method, 'POST');
    expect(sent['placeLabel'], 'الديوان');
    expect(sent.containsKey('latitude'), isFalse);
    expect(sent.containsKey('longitude'), isFalse);
  });

  test('a new occasion with a pin sends both coordinates', () async {
    final client = _Client();

    await PlanEventsApi(client).create(
      'plan-1',
      PlanEventType.lunch,
      const PlanEventDraft(
        pin: MapPin(15.36, 44.2067),
        setsPlaceLinks: true,
      ),
    );

    final sent = client.sent.single.data as Map;
    expect(sent['latitude'], '15.36');
    expect(sent['longitude'], '44.2067');
  });

  test('a draft that does not say the place links never clears them', () {
    final draft = PlanEventDraft(placeLabel: 'الديوان');
    final json = draft.toJson(isMain: false);
    expect(json.containsKey('mapUrl'), isFalse);
    expect(json.containsKey('address'), isFalse);
    expect(json.containsKey('latitude'), isFalse);
    expect(json.containsKey('longitude'), isFalse);
  });

  test('a save that changed nothing asks the server for nothing', () async {
    final client = _Client();

    final saved = await PlanEventsApi(
      client,
    ).update('plan-1', _maqeel, _draftOf(_maqeel));

    expect(client.sent, isEmpty);
    expect(saved.placeLabel, 'بيت الوالد');
  });
}

class _Client extends ApiClient {
  _Client() : super(tokenProvider: () async => 'token');

  final sent = <({String path, String method, Map<String, dynamic> data})>[];

  @override
  Future<Map<String, dynamic>> mutateJson(
    String path,
    Map<String, dynamic> data, {
    required String method,
    required String clientRequestId,
  }) async {
    sent.add((path: path, method: method, data: data));
    return {
      'id': 'maqeel',
      'type': 'MAQEEL',
      'date': '2027-01-20',
      'timeSlot': 'AFTER_DHUHR',
      'placeLabel': 'بيت الوالد',
      'note': 'القات عند صالح',
      ...data,
    };
  }
}
