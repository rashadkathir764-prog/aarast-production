import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/forms/latin_digits_formatter.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../data/provider_own_bookings.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../widgets/provider_own_words.dart';

/// D189: the booking he took outside Aarast, written for [day]; with
/// [booking] it changes that booking. Saving locks the day for couples.
class ProviderOwnBookingScreen extends StatefulWidget {
  const ProviderOwnBookingScreen({required this.day, this.booking, super.key});

  final DateTime day;
  final ProviderOwnBooking? booking;

  static Future<ProviderOwnBooking?> open(
    BuildContext context, {
    required DateTime day,
    ProviderOwnBooking? booking,
  }) => Navigator.of(context).push<ProviderOwnBooking>(
    MaterialPageRoute(
      builder: (_) => ProviderOwnBookingScreen(day: day, booking: booking),
    ),
  );

  @override
  State<ProviderOwnBookingScreen> createState() =>
      _ProviderOwnBookingScreenState();
}

class _ProviderOwnBookingScreenState extends State<ProviderOwnBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.booking?.clientName);
  late final _phone = TextEditingController(text: widget.booking?.clientPhone);
  late final _price = TextEditingController(
    text: widget.booking?.price?.toString(),
  );
  final _deposit = TextEditingController();
  late final _nextDue = TextEditingController(
    text: widget.booking?.nextDueAmount?.toString(),
  );
  late final _note = TextEditingController(text: widget.booking?.note);
  late ProviderOwnOccasion _occasion =
      widget.booking?.occasion ?? ProviderOwnOccasion.wedding;
  late ProviderOwnPeriod? _period = widget.booking?.period;
  late String? _time = widget.booking?.startTime;
  late DateTime? _nextDueDate = widget.booking?.nextDueDate;

  /// The wedding's day; editing may move it (the server checks the new day).
  late DateTime _day = widget.day;

  bool get _editing => widget.booking != null;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _price,
      _deposit,
      _nextDue,
      _note,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final own = context.watch<ProviderOwnBookingsProvider>();
    final text = aarastText;
    final currency = currencyLabelAr(defaultCurrencyCode);
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      resizeToAvoidBottomInset: true,
      bottomNavigationBar: AarastV3FormActionBar(
        key: const Key('own-booking-save'),
        label: text.ownSave,
        loading: own.isSubmitting,
        onPressed: own.isSubmitting ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: AarastV3Density.pageInsets,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            JourneySubHeader(
              title: _editing ? text.ownEditTitle : text.ownNewTitle,
              subtitle: formatArabicDate(_day),
              onBack: () => Navigator.of(context).maybePop(),
            ),
            if (_editing)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: JourneyTextAction(
                  key: const Key('own-booking-move'),
                  label: text.ownMoveDay,
                  icon: LucideIcons.calendarDays,
                  color: AarastV3Color.primary,
                  onPressed: _pickDay,
                ),
              ),
            if (!_editing) ...[
              AarastV3FocusPrompt(
                eyebrow: text.ownFormEyebrow,
                question: text.ownFormQuestion,
                supportingText: text.ownFormSupport,
                icon: LucideIcons.calendarCheck,
              ),
              const SizedBox(height: AarastV3Space.x2),
            ],
            const SizedBox(height: AarastV3Space.x2),
            AarastV3FormSurface(
              children: [
                JourneyTextField(
                  key: const Key('own-booking-name'),
                  controller: _name,
                  label: text.ownFieldClient,
                  icon: LucideIcons.user,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(80)],
                  validator: (value) => value == null || value.trim().isEmpty
                      ? text.ownFieldClientError
                      : null,
                ),
                const SizedBox(height: AarastV3Field.gap),
                JourneyTextField(
                  key: const Key('own-booking-phone'),
                  controller: _phone,
                  label: text.ownFieldPhone,
                  helper: text.ownFieldPhoneHelper,
                  icon: LucideIcons.phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                  inputFormatters: [
                    const LatinDigitsFormatter(),
                    LengthLimitingTextInputFormatter(20),
                  ],
                ),
                const SizedBox(height: AarastV3Field.gap),
                JourneyFieldLabel(text.ownFieldOccasion),
                const SizedBox(height: AarastV3Space.x2),
                Wrap(
                  spacing: AarastV3Space.x2,
                  runSpacing: AarastV3Space.x2,
                  children: [
                    for (final occasion in ProviderOwnOccasion.values)
                      JourneyChip(
                        key: Key('own-occasion-${occasion.name}'),
                        label: ownOccasionChip(occasion),
                        large: true,
                        selected: _occasion == occasion,
                        onTap: () => setState(() => _occasion = occasion),
                      ),
                  ],
                ),
                const SizedBox(height: AarastV3Field.gap),
                JourneyFieldLabel(text.ownFieldPeriod),
                const SizedBox(height: AarastV3Space.x2),
                Wrap(
                  spacing: AarastV3Space.x2,
                  runSpacing: AarastV3Space.x2,
                  children: [
                    for (final period in ProviderOwnPeriod.values)
                      JourneyChip(
                        key: Key('own-period-${period.name}'),
                        label: ownPeriodWord(period),
                        large: true,
                        selected: _period == period,
                        // A second tap takes the period away.
                        onTap: () => setState(
                          () => _period = _period == period ? null : period,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AarastV3Field.gap),
                JourneyPickerField(
                  key: const Key('own-booking-time'),
                  label: text.ownFieldTime,
                  icon: LucideIcons.clock,
                  value: _time == null ? null : ownTimeLabel(_time!),
                  placeholder: '--:--',
                  onTap: _pickTime,
                ),
              ],
            ),
            const SizedBox(height: AarastV3Space.x3),
            AarastV3FormSurface(
              children: [
                _amountField(
                  key: 'own-booking-price',
                  controller: _price,
                  label: text.ownFieldPrice,
                  icon: LucideIcons.wallet,
                  currency: currency,
                ),
                if (!_editing) ...[
                  const SizedBox(height: AarastV3Field.gap),
                  _amountField(
                    key: 'own-booking-deposit',
                    controller: _deposit,
                    label: text.ownFieldDeposit,
                    icon: LucideIcons.coins,
                    currency: currency,
                    extra: (amount) {
                      final price = typedWhole(_price.text);
                      return price != null && amount != null && amount > price
                          ? text.ownErrorDepositOver
                          : null;
                    },
                  ),
                ],
                const SizedBox(height: AarastV3Field.gap),
                _amountField(
                  key: 'own-booking-next-due',
                  controller: _nextDue,
                  label: text.ownFieldNextDue,
                  icon: LucideIcons.calendarClock,
                  currency: currency,
                ),
                const SizedBox(height: AarastV3Field.gap),
                JourneyPickerField(
                  key: const Key('own-booking-next-due-date'),
                  label: text.ownFieldNextDueDate,
                  icon: LucideIcons.calendar,
                  value: _nextDueDate == null
                      ? null
                      : formatArabicDayMonth(_nextDueDate!),
                  placeholder: text.ownPickDay,
                  onTap: _pickNextDueDate,
                ),
              ],
            ),
            const SizedBox(height: AarastV3Space.x3),
            AarastV3FormSurface(
              children: [
                JourneyTextField(
                  key: const Key('own-booking-note'),
                  controller: _note,
                  label: text.ownFieldNote,
                  hint: text.ownFieldNoteHint,
                  icon: LucideIcons.stickyNote,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                ),
              ],
            ),
            if (own.errorMessage != null) ...[
              const SizedBox(height: AarastV3Space.x3),
              JourneyNote(
                text: own.errorMessage!,
                icon: LucideIcons.alertCircle,
                color: AarastV3Color.danger,
                soft: AarastV3Color.dangerSoft,
              ),
            ],
            const SizedBox(height: AarastV3Space.x6),
          ],
        ),
      ),
    );
  }

  Widget _amountField({
    required String key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String currency,
    String? Function(int? amount)? extra,
  }) {
    return JourneyTextField(
      key: Key(key),
      controller: controller,
      label: label,
      icon: icon,
      suffix: currency,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.right,
      inputFormatters: [
        const LatinDigitsFormatter(),
        LengthLimitingTextInputFormatter(12),
      ],
      validator: (value) {
        final raw = value?.trim() ?? '';
        if (raw.isEmpty) return null;
        final amount = typedWhole(raw);
        if (amount == null || amount <= 0) return aarastText.ownErrorAmount;
        return extra?.call(amount);
      },
    );
  }

  Future<void> _pickTime() async {
    releaseFieldFocus();
    final parts = (_time ?? '20:00').split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 20,
        minute: int.tryParse(parts.last) ?? 0,
      ),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _time =
          '${picked.hour.toString().padLeft(2, '0')}:'
          '${picked.minute.toString().padLeft(2, '0')}',
    );
  }

  Future<void> _pickNextDueDate() async {
    releaseFieldFocus();
    final today = sanaaToday();
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate ?? today,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: addPlanDays(today, 3650),
      locale: const Locale('ar'),
    );
    if (picked == null || !mounted) return;
    setState(() => _nextDueDate = picked);
  }

  Future<void> _pickDay() async {
    releaseFieldFocus();
    final today = sanaaToday();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.isBefore(today) ? today : _day,
      firstDate: today,
      lastDate: addPlanDays(today, 730),
      locale: const Locale('ar'),
    );
    if (picked == null || !mounted) return;
    setState(() => _day = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    releaseFieldFocus();
    final own = context.read<ProviderOwnBookingsProvider>();
    final draft = ProviderOwnBookingDraft(
      eventDate: _day,
      clientName: _name.text,
      clientPhone: _phone.text,
      occasion: _occasion,
      period: _period,
      startTime: _time,
      price: typedWhole(_price.text),
      deposit: typedWhole(_deposit.text),
      nextDueAmount: typedWhole(_nextDue.text),
      nextDueDate: typedWhole(_nextDue.text) == null ? null : _nextDueDate,
      note: _note.text,
    );
    final saved = _editing
        ? await own.update(widget.booking!.id, draft)
        : await own.create(draft);
    if (!mounted || saved == null) return;
    Navigator.of(context).pop(saved);
  }
}

/// A whole amount typed in a field, or null when it holds none.
int? typedWhole(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.isEmpty ? null : int.tryParse(digits);
}
