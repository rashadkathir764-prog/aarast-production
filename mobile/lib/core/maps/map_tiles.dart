import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

/// D184: the map's pictures come from a keyed tile host the owner opens at
/// release (MapTiler or the like), given at build time:
///
///   --dart-define=AARAST_MAP_TILE_URL=https://…/{z}/{x}/{y}.png?key=…
///   --dart-define=AARAST_MAP_ATTRIBUTION=© MapTiler © OpenStreetMap contributors
///
/// The key is never written in the code. Without a usable address the map
/// is not offered at all: every place keeps its typed address (and an
/// occasion its pasted link), never a blank box. OpenStreetMap's own tile
/// servers are refused: their policy forbids an app's traffic.
abstract final class AarastMapTiles {
  static const _url = String.fromEnvironment('AARAST_MAP_TILE_URL');
  static const _attribution = String.fromEnvironment('AARAST_MAP_ATTRIBUTION');

  /// What the tiles of OpenStreetMap's data always require, when the build
  /// names no provider's own line.
  static const defaultAttribution = '© OpenStreetMap contributors';

  @visibleForTesting
  static String? urlOverride;

  @visibleForTesting
  static String? attributionOverride;

  /// A test's tiles (drawn without the network).
  @visibleForTesting
  static TileProvider? tileProviderOverride;

  /// Where the tiles come from: null is the network (flutter_map's own).
  static TileProvider? get tileProvider => tileProviderOverride;

  static String get urlTemplate => (urlOverride ?? _url).trim();

  static bool get isOn => isUsableTemplate(urlTemplate);

  static String get attribution {
    final given = (attributionOverride ?? _attribution).trim();
    return given.isEmpty ? defaultAttribution : given;
  }

  /// An https address with the three tile numbers, not OpenStreetMap's
  /// public servers.
  static bool isUsableTemplate(String template) {
    final uri = Uri.tryParse(template.replaceAll(RegExp(r'[{}]'), ''));
    if (uri == null || !uri.isScheme('https') || uri.host.isEmpty) {
      return false;
    }
    if (uri.host == 'openstreetmap.org' ||
        uri.host.endsWith('.openstreetmap.org')) {
      return false;
    }
    return template.contains('{z}') &&
        template.contains('{x}') &&
        template.contains('{y}');
  }

  @visibleForTesting
  static void resetForTest() {
    urlOverride = null;
    attributionOverride = null;
    tileProviderOverride = null;
  }
}
