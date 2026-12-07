import 'package:aarast_mobile/core/maps/map_pin.dart';
import 'package:aarast_mobile/core/maps/map_tiles.dart';
import 'package:flutter_test/flutter_test.dart';

// D184: the map is offered only with a keyed https tile address given at
// build time, never OpenStreetMap's own servers; a pin is sent and linked
// with six decimals at most.
void main() {
  tearDown(AarastMapTiles.resetForTest);

  test('a build without a tile address offers no map', () {
    expect(AarastMapTiles.isOn, isFalse);
  });

  test('only an https tile address with {z}/{x}/{y}, not OSM', () {
    const maptiler =
        'https://api.maptiler.com/maps/streets-v2/256/{z}/{x}/{y}.png?key=k';
    expect(AarastMapTiles.isUsableTemplate(maptiler), isTrue);
    expect(
      AarastMapTiles.isUsableTemplate(
        'http://api.maptiler.com/maps/streets-v2/256/{z}/{x}/{y}.png?key=k',
      ),
      isFalse,
    );
    expect(
      AarastMapTiles.isUsableTemplate(
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      ),
      isFalse,
    );
    expect(
      AarastMapTiles.isUsableTemplate('https://api.maptiler.com/{z}/{x}.png'),
      isFalse,
    );
    expect(AarastMapTiles.isUsableTemplate(''), isFalse);
  });

  test('the attribution defaults to the OpenStreetMap credit', () {
    expect(AarastMapTiles.attribution, '© OpenStreetMap contributors');
    AarastMapTiles.attributionOverride = '© MapTiler © OpenStreetMap contributors';
    expect(AarastMapTiles.attribution, '© MapTiler © OpenStreetMap contributors');
  });

  test('a pin: six decimals at most, range kept, both or none', () {
    expect(MapPin.degrees(15.3694449999), '15.369445');
    expect(MapPin.degrees(44.2), '44.2');
    expect(MapPin.degrees(-0.0000001), '0');
    expect(MapPin.tryFrom('91', '44'), isNull);
    expect(MapPin.tryFrom('15', '-181'), isNull);
    expect(MapPin.tryFrom('15', null), isNull);
    expect(MapPin.tryFrom(15.5, '44.25'), const MapPin(15.5, 44.25));
    expect(
      const MapPin(15.5, 44.25).mapLink,
      'https://www.google.com/maps/search/?api=1&query=15.5,44.25',
    );
  });
}
