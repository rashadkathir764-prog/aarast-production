import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/amount_words.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/hijri_date.dart';
import '../../../core/utils/money_formatters.dart';
import '../../../core/widgets/release_field_focus.dart';
import 'money_input_formatter.dart';

/// a06 «اتفقتوا على المهر؟»: the mahr, what was handed over (the groom) or
/// received (the bride), and the day the rest is due. One set of fields for the welcome steps
/// and for b01's mahr step once the plan exists.
class MahrFields extends StatelessWidget {
  const MahrFields({
    required this.pays,
    required this.totalController,
    required this.settledController,
    required this.dueDate,
    required this.onPickDueDate,
    required this.onChanged,
    this.totalError,
    this.settledError,
    this.currency = 'YER',
    this.deferredController,
    this.deferredDueDate,
    this.onPickDeferredDueDate,
    this.deferredError,
    super.key,
  });

  /// D171, D174-2 (B5): «منه مؤخّر», the part due after the wedding, and
  /// its optional day; the field shows when a controller is given.
  final TextEditingController? deferredController;
  final DateTime? deferredDueDate;
  final VoidCallback? onPickDeferredDueDate;
  final String? deferredError;

  /// D86: the plan's currency; the mahr is not always in rial.
  final String currency;

  /// The groom's plan pays the mahr to the bride's family; the bride's plan
  /// receives it (C1). The plan's side, not the reader's gender.
  final bool pays;
  final TextEditingController totalController;
  final TextEditingController settledController;
  final DateTime? dueDate;
  final VoidCallback onPickDueDate;
  final VoidCallback onChanged;
  final String? totalError;
  final String? settledError;

  static int? amountOf(TextEditingController controller) {
    final digits = controller.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits);
  }

  /// What is left of the mahr, or null before the mahr is typed.
  static int? remainingOf(
    TextEditingController total,
    TextEditingController settled,
  ) {
    final mahr = amountOf(total);
    if (mahr == null || mahr <= 0) return null;
    return mahr - (amountOf(settled) ?? 0);
  }

  /// What is left of the advance (the mahr less what was handed over and
  /// the deferred part), or null before the mahr is typed.
  static int? advanceLeftOf(
    TextEditingController total,
    TextEditingController settled,
    TextEditingController? deferred,
  ) {
    final rest = remainingOf(total, settled);
    if (rest == null) return null;
    return rest - (deferred == null ? 0 : amountOf(deferred) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final total = amountOf(totalController);
    final deferredField = deferredController;
    final deferred = deferredField == null ? 0 : amountOf(deferredField) ?? 0;
    final remaining = advanceLeftOf(
      totalController,
      settledController,
      deferredField,
    );
    const formatters = [MoneyInputFormatter()];
    final text = context.text;
    final gender = context.gender;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JourneyTextField(
          key: const ValueKey('mahr-total'),
          label: 'المهر',
          controller: totalController,
          large: true,
          hint: 'مثلًا: 3,000,000',
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          inputFormatters: formatters,
          suffix: currencyLabelAr(currency),
          errorText: totalError,
          onChanged: (_) => onChanged(),
        ),
        if (total != null && total > 0) ...[
          const SizedBox(height: AarastV3Space.x2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.x1),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    amountInWords(total, currency: currencyLabelAr(currency)),
                    style: JourneyType.of(
                      JourneyType.small,
                      weight: JourneyType.bold,
                      color: context.accent.primaryDark,
                    ),
                  ),
                ),
                // B5: «باقي المقدّم X» is longer; at 320 / 1.3 it wraps
                // rather than pushing the row past the screen.
                if (remaining != null && remaining > 0)
                  Flexible(
                    child: Text(
                      deferred > 0
                          ? text.mahrAdvanceLeft(mahrWords(remaining, currency))
                          : 'المتبقي ${mahrWords(remaining, currency)}',
                      key: const ValueKey('mahr-remaining'),
                      style: JourneyType.of(
                        JourneyType.small,
                        weight: JourneyType.bold,
                        color: context.accent.primaryDark,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AarastV3Space.x3),
        JourneyTextField(
          key: const ValueKey('mahr-settled'),
          label: pays
              ? context.say('سلّمت منه', 'سلّمتِ منه')
              : context.say('استلمت منه', 'استلمتِ منه'),
          controller: settledController,
          suffix: currencyLabelAr(currency),
          hint: '0',
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          inputFormatters: formatters,
          errorText: settledError,
          onChanged: (_) => onChanged(),
        ),
        if (deferredField != null) ...[
          const SizedBox(height: AarastV3Space.x3),
          JourneyTextField(
            key: const ValueKey('mahr-deferred'),
            label: text.mahrDeferredLabel,
            helper: text.mahrDeferredHelper(context.gender),
            // A fixed explanation, muted like the others: in the plan's bold
            // burgundy it read as an error under an empty field (2026-12-06).
            helperColor: AarastV3Color.textMuted,
            controller: deferredField,
            suffix: currencyLabelAr(currency),
            hint: '0',
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            inputFormatters: formatters,
            errorText: deferredError,
            onChanged: (_) => onChanged(),
          ),
          if (deferred > 0) ...[
            const SizedBox(height: AarastV3Space.x3),
            JourneyPickerField(
              key: const ValueKey('mahr-deferred-due-date'),
              label: text.mahrDeferredDueLabel,
              value: deferredDueDate == null
                  ? null
                  : '${formatArabicWeekdayDayMonth(deferredDueDate!)} '
                        '${deferredDueDate!.year}',
              helper: deferredDueDate == null
                  ? null
                  : HijriDate.fromGregorian(deferredDueDate!)?.full,
              icon: LucideIcons.calendarDays,
              iconAtEnd: true,
              placeholder: text.mahrDeferredNoDay(gender),
              onTap: onPickDeferredDueDate ?? () {},
            ),
          ],
        ],
        if (remaining == null || remaining > 0) ...[
          const SizedBox(height: AarastV3Space.x3),
          JourneyPickerField(
            key: const ValueKey('mahr-due-date'),
            // The groom hands the rest over, the bride receives it; with a
            // deferred part, the rest of the advance.
            label: deferred > 0
                ? text.mahrAdvanceDueLabel(pays ? 'pays' : 'receives')
                : pays
                ? 'موعد تسليم المتبقي'
                : 'موعد استلام المتبقي',
            value: dueDate == null
                ? null
                : '${formatArabicWeekdayDayMonth(dueDate!)} ${dueDate!.year}',
            helper: dueDate == null
                ? null
                : HijriDate.fromGregorian(dueDate!)?.full,
            icon: LucideIcons.calendarDays,
            iconAtEnd: true,
            placeholder: context.say('اختر اليوم', 'اختاري اليوم'),
            onTap: onPickDueDate,
          ),
        ],
      ],
    );
  }
}

/// An amount in a sentence beside its field, whole (D173): «1,500,000»,
/// «500,000», as it was typed; the field beside it names the currency.
String mahrWords(num amount, [String currency = 'YER']) =>
    fullMoneyParts(amount, currencyCode: currency).number;

/// The day the rest of the mahr is due, from today on.
/// [accent] is the plan's, when [context] sits above its profile scope.
Future<DateTime?> pickMahrDueDate(
  BuildContext context,
  DateTime? current, {
  JourneyAccent? accent,
}) {
  releaseFieldFocus();
  final today = DateUtils.dateOnly(appNow());
  final colours = accent ?? context.accent;
  return showDatePicker(
    context: context,
    initialDate: current != null && !current.isBefore(today) ? current : today,
    firstDate: today,
    lastDate: DateTime(today.year + 5),
    locale: const Locale('ar'),
    // The plan's colour (the bride's rose), not the app's default teal.
    builder: (context, child) => Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: colours.primary,
          onPrimary: AarastV3Color.onPrimary,
        ),
      ),
      child: child!,
    ),
  );
}
