import 'package:flutter/foundation.dart';

/// D181: a place picked on the map, in degrees.
@immutable
class MapPin {
  const MapPin(this.latitude, this.longitude);

  /// From the server's values (a number or a decimal text); null unless
  /// both are there and inside the Earth's range (±90, ±180), as the server
  /// keeps them.
  static MapPin? tryFrom(Object? latitude, Object? longitude) {
    double? read(Object? value) => switch (value) {
      num() => value.toDouble(),
      String() => double.tryParse(value.trim()),
      _ => null,
    };
    final lat = read(latitude);
    final lng = read(longitude);
    if (lat == null || lng == null || !lat.isFinite || !lng.isFinite) {
      return null;
    }
    if (lat.abs() > 90 || lng.abs() > 180) return null;
    return MapPin(lat, lng);
  }

  final double latitude;
  final double longitude;

  /// Six decimals (about 11 cm), trailing zeros dropped: what is sent and
  /// what a link carries.
  static String degrees(double value) {
    var text = value.toStringAsFixed(6);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      text = text.replaceFirst(RegExp(r'\.$'), '');
    }
    return text == '-0' ? '0' : text;
  }

  String get latitudeText => degrees(latitude);
  String get longitudeText => degrees(longitude);

  /// The one link to this place outside the app: the provider's page opens
  /// it and an occasion's guests receive it. A web link every phone opens
  /// (the maps app where there is one, else the browser), with no key.
  String get mapLink =>
      'https://www.google.com/maps/search/?api=1&query=$latitudeText,$longitudeText';

  Uri get mapUri => Uri.parse(mapLink);

  @override
  bool operator ==(Object other) =>
      other is MapPin &&
      degrees(other.latitude) == degrees(latitude) &&
      degrees(other.longitude) == degrees(longitude);

  @override
  int get hashCode => Object.hash(latitudeText, longitudeText);

  @override
  String toString() => 'MapPin($latitudeText, $longitudeText)';
}
