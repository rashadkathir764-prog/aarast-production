import 'package:flutter/material.dart';

import '../utils/currency_label.dart';
import 'aarast_journey.dart';
import 'aarast_v3_foundations.dart';

/// D195: the product's three currencies (ريال يمني، ريال سعودي، دولار
/// أمريكي) as chips, the one choice for a plan's currency, a provider's
/// price and a provider's own booking. Nothing is converted between them:
/// the chosen one is the amount's own. [label], when given, names the
/// choice above it; the chips are keyed `$keyPrefix-YER` and so on.
class JourneyCurrencyChoice extends StatelessWidget {
  const JourneyCurrencyChoice({
    required this.value,
    required this.onChanged,
    this.label,
    this.keyPrefix = 'currency',
    super.key,
  });

  /// The chosen currency's code («YER»).
  final String value;

  /// Null while the choice cannot change (a form that is sending).
  final ValueChanged<String>? onChanged;
  final String? label;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final chosen = value.trim().toUpperCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label case final label?) ...[
          Text(
            label,
            style: JourneyType.of(
              JourneyType.small,
              weight: JourneyType.bold,
              color: AarastV3Color.textMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
        Wrap(
          spacing: AarastV3Space.x2,
          runSpacing: AarastV3Space.x2,
          children: [
            for (final (code, name) in weddingCurrencyOptions)
              JourneyChip(
                key: ValueKey('$keyPrefix-$code'),
                label: name,
                selected: chosen == code,
                onTap: onChanged == null ? null : () => onChanged!(code),
              ),
          ],
        ),
      ],
    );
  }
}
