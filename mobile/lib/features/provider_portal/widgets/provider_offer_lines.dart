import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/forms/latin_digits_formatter.dart';
import '../../finance/finance_api.dart' show MoneyInputFormatter;
import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/facts_line.dart';
import '../../marketplace/marketplace_api.dart' show QuoteOfferLine;
import '../data/provider_text_limits.dart';

/// B-07: «يشمل · ما يشمل · إضافة» lines of an offer, and its delivery days
/// (B-23). The customer reads them under the price.
class ProviderOfferLinesEditor extends StatefulWidget {
  const ProviderOfferLinesEditor({
    required this.lines,
    required this.onChanged,
    super.key,
  });

  final List<QuoteOfferLine> lines;
  final ValueChanged<List<QuoteOfferLine>> onChanged;

  @override
  State<ProviderOfferLinesEditor> createState() =>
      ProviderOfferLinesEditorState();
}

const _kindWords = {
  'INCLUDED': 'يشمل',
  'EXCLUDED': 'لا يشمل',
  'EXTRA': 'إضافة',
};

/// The editor's state; the offer form calls [addTyped] before its preview.
class ProviderOfferLinesEditorState extends State<ProviderOfferLinesEditor> {
  final _label = TextEditingController();
  final _amount = TextEditingController();
  String _kind = 'INCLUDED';
  String? _error;

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// Adds a line typed but not added with «إضافة السطر»: the send lost it.
  /// False when the typed line is not valid (its error shows); true when
  /// it was added or nothing was typed.
  bool addTyped() {
    final hasExtraPrice =
        _kind == 'EXTRA' && typedAmount(_amount.text).isNotEmpty;
    if (_label.text.trim().isEmpty && !hasExtraPrice) {
      return true;
    }
    return _add();
  }

  bool _add() {
    final label = _label.text.trim();
    // RA-MO-301: an extra's price typed on an Arabic keyboard was refused.
    final amount = typedAmount(_amount.text);
    if (label.isEmpty) {
      setState(() => _error = 'اكتب السطر.');
      return false;
    }
    // D112 (Q-25): whole riyals; the server refuses a fraction.
    if (_kind == 'EXTRA' &&
        amount.isNotEmpty &&
        (!RegExp(r'^\d{1,12}$').hasMatch(amount) || int.parse(amount) <= 0)) {
      setState(() => _error = 'سعر الإضافة رقم صحيح أكبر من صفر.');
      return false;
    }
    widget.onChanged([
      ...widget.lines,
      QuoteOfferLine(
        label: label,
        kind: _kind,
        amount: _kind == 'EXTRA' && amount.isNotEmpty ? amount : null,
      ),
    ]);
    _label.clear();
    _amount.clear();
    setState(() => _error = null);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('provider-offer-lines'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'تفاصيل العرض',
          style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
        ),
        const SizedBox(height: AarastV3Space.x2),
        for (var index = 0; index < widget.lines.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: AarastV3Space.x1),
            child: Row(
              children: [
                JourneyTag(
                  label: _kindWords[widget.lines[index].kind] ?? '',
                  color: widget.lines[index].isExcluded
                      ? AarastV3Color.danger
                      : AarastV3Color.mint,
                  soft: widget.lines[index].isExcluded
                      ? AarastV3Color.dangerSoft
                      : AarastV3Color.mintSoft,
                ),
                const SizedBox(width: AarastV3Space.x2),
                Expanded(
                  child: Text(
                    factsLine([
                      widget.lines[index].label,
                      ?widget.lines[index].amount,
                    ]),
                    style: JourneyType.of(JourneyType.body),
                  ),
                ),
                IconButton(
                  key: Key('provider-offer-line-remove-$index'),
                  tooltip: 'إزالة السطر',
                  icon: const Icon(LucideIcons.x, size: AarastV3Icon.md),
                  onPressed: () => widget.onChanged([
                    for (var i = 0; i < widget.lines.length; i++)
                      if (i != index) widget.lines[i],
                  ]),
                ),
              ],
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            for (final kind in _kindWords.keys)
              JourneyChip(
                key: Key('provider-offer-line-kind-$kind'),
                label: _kindWords[kind]!,
                selected: _kind == kind,
                onTap: () => setState(() => _kind = kind),
              ),
          ],
        ),
        const SizedBox(height: AarastV3Space.x2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: JourneyTextField(
                key: const Key('provider-offer-line-label'),
                label: context.text.providerOfferLineLabel(_kind.toLowerCase()),
                controller: _label,
                maxLength: providerOfferLineMax,
                errorText: _error,
              ),
            ),
            if (_kind == 'EXTRA') ...[
              const SizedBox(width: AarastV3Space.x2),
              Expanded(
                flex: 2,
                child: JourneyTextField(
                  key: const Key('provider-offer-line-amount'),
                  label: 'سعرها',
                  controller: _amount,
                  inputFormatters: const [MoneyInputFormatter()],
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: JourneyTextAction(
            key: const Key('provider-offer-line-add'),
            label: 'إضافة السطر',
            icon: LucideIcons.plus,
            onPressed: () => _add(),
          ),
        ),
      ],
    );
  }
}

/// B-23: the delivery promise after the wedding (none, a week, two weeks, a
/// month, two months).
const providerOfferDeliveryChoices = [null, 7, 14, 30, 60];

String providerOfferDeliveryLabel(int? days) => switch (days) {
  null => 'بدون',
  7 => 'أسبوع',
  14 => 'أسبوعين',
  30 => 'شهر',
  60 => 'شهرين',
  _ => arabicDays(days),
};
