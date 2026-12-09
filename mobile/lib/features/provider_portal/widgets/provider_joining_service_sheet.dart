import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/currency_label.dart';
import '../data/provider_text_limits.dart';
import '../../../core/forms/latin_digits_formatter.dart';
import '../../finance/finance_api.dart'
    show MoneyInputFormatter, formatMoneyInputValue;

/// What the provider wrote for the service he joins with.
typedef ProviderJoiningServiceInput = ({
  String title,
  String price,
  String currency,
  String about,
});

/// «خدمتك وسعرها» in a sheet (p09, B-10): before approval the provider
/// fixes only the name, the price and the words of the service he joined
/// with, or adds it when his profile has none. [onSave] says why it was not
/// saved, or null once saved.
Future<void> showProviderJoiningServiceSheet(
  BuildContext context, {
  required String? title,
  required String? price,
  required String? currency,
  required String? about,
  required String? note,
  required Future<String?> Function(ProviderJoiningServiceInput input) onSave,
}) {
  return showJourneySheet<void>(
    context: context,
    builder: (_) => _JoiningServiceSheet(
      title: title,
      price: price,
      currency: currency,
      about: about,
      note: note,
      onSave: onSave,
    ),
  );
}

class _JoiningServiceSheet extends StatefulWidget {
  const _JoiningServiceSheet({
    required this.title,
    required this.price,
    required this.currency,
    required this.about,
    required this.note,
    required this.onSave,
  });

  final String? title;
  final String? price;

  /// The service's stored currency: a price kept in dollars is shown and
  /// saved in dollars, never relabelled «ر.ي» (review, 2026-12-09).
  final String? currency;
  final String? about;
  final String? note;
  final Future<String?> Function(ProviderJoiningServiceInput input) onSave;

  @override
  State<_JoiningServiceSheet> createState() => _JoiningServiceSheetState();
}

class _JoiningServiceSheetState extends State<_JoiningServiceSheet> {
  late final _title = TextEditingController(text: widget.title ?? '');
  late final _price = TextEditingController(
    text: formatMoneyInputValue(_wholeAmount(widget.price)),
  );
  late final _about = TextEditingController(text: widget.about ?? '');
  late String _currency = knownCurrencyOr(widget.currency, defaultCurrencyCode);
  bool _attempted = false;
  bool _saving = false;
  String? _error;

  /// The stored amount («150000.00») as the digits the field takes.
  static String _wholeAmount(String? amount) {
    final whole = (amount ?? '').trim().split('.').first;
    return RegExp(r'^\d+$').hasMatch(whole) && whole != '0' ? whole : '';
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _about.dispose();
    super.dispose();
  }

  bool get _valid =>
      _title.text.trim().length >= 2 &&
      (int.tryParse(typedAmount(_price.text)) ?? 0) > 0;

  Future<void> _save() async {
    if (!_valid) {
      setState(() => _attempted = true);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave((
      title: _title.text.trim(),
      price: typedAmount(_price.text),
      currency: _currency,
      about: _about.text.trim(),
    ));
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    return JourneySheetBody(
      title: 'خدمتك وسعرها',
      subtitle: 'يمكنك تعديل اسمها وسعرها وما تشمله حتى نوافق.',
      children: [
        if (note != null) ...[
          JourneyNote(
            text: note,
            icon: LucideIcons.messageSquare,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
        JourneyTextField(
          key: const Key('provider-service-sheet-title'),
          label: 'اسم الخدمة',
          controller: _title,
          textInputAction: TextInputAction.next,
          maxLength: providerTitleMax,
          errorText: _attempted && _title.text.trim().length < 2
              ? 'اكتب اسم خدمتك'
              : null,
          onChanged: (_) {
            if (_attempted) setState(() {});
          },
        ),
        const SizedBox(height: AarastV3Space.x2),
        JourneyTextField(
          key: const Key('provider-service-sheet-price'),
          label: 'السعر',
          controller: _price,
          suffix: currencyLabelAr(_currency),
          keyboardType: TextInputType.number,
          inputFormatters: const [MoneyInputFormatter()],
          textInputAction: TextInputAction.next,
          errorText:
              _attempted && (int.tryParse(typedAmount(_price.text)) ?? 0) <= 0
              ? 'اكتب سعر خدمتك'
              : null,
          onChanged: (_) {
            if (_attempted) setState(() {});
          },
        ),
        const SizedBox(height: AarastV3Space.x2),
        JourneyCurrencyChoice(
          keyPrefix: 'provider-service-sheet-currency',
          label: aarastText.providerPriceCurrency,
          value: _currency,
          onChanged: _saving
              ? null
              : (code) => setState(() => _currency = code),
        ),
        const SizedBox(height: AarastV3Space.x2),
        JourneyTextField(
          key: const Key('provider-service-sheet-about'),
          label: 'ما تشمله (اختياري)',
          controller: _about,
          textInputAction: TextInputAction.done,
          minLines: 2,
          maxLines: 4,
          maxLength: providerDescriptionMax,
        ),
        if (_error case final error?) ...[
          const SizedBox(height: AarastV3Space.x2),
          JourneyNote(
            key: const Key('provider-service-sheet-error'),
            text: error,
            icon: LucideIcons.alertCircle,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
        ],
        const SizedBox(height: AarastV3Space.x3),
        JourneyButton(
          key: const Key('provider-service-sheet-save'),
          label: 'حفظ الخدمة',
          expand: true,
          large: true,
          loading: _saving,
          onPressed: _save,
        ),
      ],
    );
  }
}
