import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../experience_v3/aarast_v3.dart';
import '../l10n/aarast_text.dart';
import '../widgets/aarast_ui.dart';
import 'map_pin.dart';
import 'map_tiles.dart';

/// Where the map opens when nothing is picked yet and no place is known
/// near it: Sana'a.
const _sanaa = MapPin(15.369445, 44.191006);

/// D181: opens the map over the form and returns the place under its pin,
/// or null when the person goes back without fixing one. Picking needs no
/// location permission: the map moves under a pin that stays in the
/// middle, and a touch moves it to that point. Only offered when the build
/// has tiles ([AarastMapTiles.isOn]).
Future<MapPin?> pickMapPin(BuildContext context, {MapPin? initial}) {
  return Navigator.of(context).push<MapPin>(
    MaterialPageRoute<MapPin>(
      fullscreenDialog: true,
      builder: (_) => MapPinPickerScreen(initial: initial),
    ),
  );
}

class MapPinPickerScreen extends StatefulWidget {
  const MapPinPickerScreen({this.initial, super.key});

  /// The place already picked, the map opens on it.
  final MapPin? initial;

  @override
  State<MapPinPickerScreen> createState() => _MapPinPickerScreenState();
}

class _MapPinPickerScreenState extends State<MapPinPickerScreen> {
  final _controller = MapController();
  late LatLng _center = _toLatLng(widget.initial ?? _sanaa);

  /// A piece of the map did not load (no internet): said once over it.
  bool _tilesFailed = false;

  static LatLng _toLatLng(MapPin pin) => LatLng(pin.latitude, pin.longitude);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.of(context).pop(MapPin(_center.latitude, _center.longitude));
  }

  @override
  Widget build(BuildContext context) {
    final gender = context.gender;
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      bottomNavigationBar: AarastV3FormActionBar(
        key: const ValueKey('map-pin-confirm'),
        label: aarastText.mapPickerConfirm(gender),
        icon: LucideIcons.mapPin,
        onPressed: _confirm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AarastV3Density.pageInsets.copyWith(
              bottom: AarastV3Space.x2,
            ),
            child: JourneySubHeader(
              title: aarastText.mapPickerTitle(gender),
              subtitle: aarastText.mapPickerHint(gender),
              onBack: () => Navigator.of(context).maybePop(),
            ),
          ),
          if (_tilesFailed)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AarastV3Density.pageHorizontal,
                0,
                AarastV3Density.pageHorizontal,
                AarastV3Space.x2,
              ),
              child: JourneyNote(
                key: const ValueKey('map-pin-offline'),
                text: aarastText.mapPickerOffline,
                icon: LucideIcons.wifiOff,
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: FlutterMap(
                    mapController: _controller,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: widget.initial == null ? 12 : 16,
                      minZoom: 3,
                      maxZoom: 19,
                      backgroundColor: AarastV3Color.paperQuiet,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onTap: (_, point) =>
                          _controller.move(point, _controller.camera.zoom),
                      onPositionChanged: (camera, _) =>
                          setState(() => _center = camera.center),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: AarastMapTiles.urlTemplate,
                        userAgentPackageName: 'com.aarast.aarast_mobile',
                        tileProvider: AarastMapTiles.tileProvider,
                        errorTileCallback: (_, _, _) {
                          if (!_tilesFailed && mounted) {
                            setState(() => _tilesFailed = true);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                // The pin's point is the map's middle: its foot sits on it.
                IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        bottom: AarastV3Icon.hero,
                      ),
                      child: Semantics(
                        label: aarastText.mapPickerPin,
                        child: Icon(
                          LucideIcons.mapPin,
                          size: AarastV3Icon.hero,
                          color: context.accent.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  end: AarastV3Space.x2,
                  bottom: AarastV3Space.x2,
                  child: _Attribution(text: AarastMapTiles.attribution),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The tile provider's credit, as its terms require, in a corner of the map.
class _Attribution extends StatelessWidget {
  const _Attribution({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AarastV3Color.paper.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AarastV3Radius.xs),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AarastV3Space.x2,
          vertical: AarastV3Space.half,
        ),
        child: Text(
          text,
          textDirection: TextDirection.ltr,
          style: JourneyType.of(
            JourneyType.caption,
            color: AarastV3Color.textMuted,
          ),
        ),
      ),
    );
  }
}
