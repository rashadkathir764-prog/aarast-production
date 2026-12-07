import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../experience_v3/aarast_v3.dart';
import '../l10n/aarast_text.dart';
import 'map_pin.dart';
import 'map_pin_picker.dart';
import 'map_tiles.dart';

/// D181: a form's place on the map, beside its typed address. One field:
/// «حدّد على الخريطة» opens the map; once picked it reads «محدد على
/// الخريطة» (never the numbers) with [helper] under it, and a way to take
/// the pin away. Nothing at all when the build has no map tiles
/// ([AarastMapTiles.isOn], D184): the typed address stays the way.
class MapPinField extends StatelessWidget {
  const MapPinField({
    required this.pin,
    required this.onChanged,
    required this.helper,
    this.enabled = true,
    super.key,
  });

  final MapPin? pin;
  final ValueChanged<MapPin?> onChanged;

  /// What the picked place is for, under the field once it is picked.
  final String helper;
  final bool enabled;

  Future<void> _open(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await pickMapPin(context, initial: pin);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    if (!AarastMapTiles.isOn) return const SizedBox.shrink();
    final pin = this.pin;
    final gender = context.gender;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        JourneyPickerField(
          key: const ValueKey('map-pin-field'),
          label: aarastText.mapPinLabel,
          icon: LucideIcons.map,
          value: pin == null ? null : aarastText.mapPinSet,
          placeholder: aarastText.mapPinPick(gender),
          helper: pin == null ? null : helper,
          onTap: enabled ? () => _open(context) : null,
        ),
        if (pin != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: JourneyTextAction(
              key: const ValueKey('map-pin-remove'),
              label: aarastText.mapPinRemove(gender),
              icon: LucideIcons.x,
              onPressed: enabled ? () => onChanged(null) : null,
            ),
          ),
      ],
    );
  }
}
