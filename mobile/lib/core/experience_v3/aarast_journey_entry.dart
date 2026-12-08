import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../l10n/aarast_text.dart';
import '../phone/phone_countries.dart';
import '../widgets/aarast_pressable.dart';
import 'aarast_journey.dart';
import 'aarast_journey_profile.dart';
import 'aarast_journey_sheet.dart';
import 'aarast_v3_foundations.dart';

/// The pieces of the entry screens (D75): the door, the groom-or-bride
/// choice, the plan's three questions, saving the plan and signing in. Each
/// one is drawn once here so every entry screen says the same thing the same
/// way.

/// The height of a person's picture card («أنت العريس ولا العروسة؟»), so
/// both choices weigh the same.
const _personaCard = AarastV3Size.personaCard;

/// The width of the picture on a person's card.
const _personaPictureWidth = AarastV3Size.personaPicture;

/// The thickness of the questions' progress track.
const _stepTrack = 8.0;

/// Back, and on the plan's three questions the progress: a done question is
/// full, the current one half, the next ones empty.
class JourneyStepBar extends StatelessWidget {
  const JourneyStepBar({
    required this.onBack,
    this.step,
    this.total = 3,
    super.key,
  });

  final VoidCallback onBack;

  /// The current question, from 1; null shows the back button alone.
  final int? step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final step = this.step;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AarastV3Space.x2),
      child: Row(
        children: [
          JourneyRoundButton(
            icon: LucideIcons.arrowRight,
            tooltip: 'رجوع',
            onPressed: onBack,
          ),
          if (step != null) ...[
            const SizedBox(width: AarastV3Space.x2),
            Expanded(
              child: Semantics(
                label: 'السؤال $step من $total',
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var i = 1; i <= total; i++) ...[
                        if (i > 1) const SizedBox(width: AarastV3Space.x2),
                        Expanded(
                          child: _StepTrack(
                            share: i < step ? 1 : (i == step ? 0.5 : 0),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepTrack extends StatelessWidget {
  const _StepTrack({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AarastV3Radius.pill);
    return Container(
      height: _stepTrack,
      decoration: BoxDecoration(
        color: AarastV3Color.line,
        borderRadius: radius,
      ),
      alignment: AlignmentDirectional.centerStart,
      child: share == 0
          ? null
          : FractionallySizedBox(
              widthFactor: share,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.accent.primary,
                  borderRadius: radius,
                ),
              ),
            ),
    );
  }
}

/// The question and the line that says why it is asked.
class JourneyEntryQuestion extends StatelessWidget {
  const JourneyEntryQuestion({required this.question, this.help, super.key});

  final String question;
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AarastV3Space.x5),
        Semantics(
          header: true,
          child: Text(
            question,
            style: JourneyType.of(JourneyType.hero, weight: JourneyType.bold),
          ),
        ),
        if (help != null) ...[
          const SizedBox(height: AarastV3Space.x2),
          Text(
            help!,
            style: JourneyType.of(
              JourneyType.lead,
              color: AarastV3Color.textMuted,
              height: AarastV3Line.reading,
            ),
          ),
        ],
      ],
    );
  }
}

/// The action under an entry screen: the main button, and under it the
/// second way out. The second line keeps its room even when empty, so the
/// main button stays in one place from screen to screen.
class JourneyEntryActions extends StatelessWidget {
  const JourneyEntryActions({
    required this.primary,
    this.secondary,
    this.above,
    this.reserve = true,
    super.key,
  });

  final Widget primary;
  final Widget? secondary;

  /// A note that belongs to the action (an error), right over it.
  final Widget? above;
  final bool reserve;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (above != null) ...[
          above!,
          const SizedBox(height: AarastV3Space.x3),
        ],
        primary,
        const SizedBox(height: AarastV3Space.x1),
        if (secondary != null)
          Center(child: secondary)
        else if (reserve)
          const SizedBox(height: AarastV3Size.action),
      ],
    );
  }
}

/// One way in from the door: an icon, what it is, who it is for.
class JourneyDoor extends StatelessWidget {
  const JourneyDoor({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title، $subtitle',
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
        child: Container(
          constraints: const BoxConstraints(minHeight: AarastV3Size.door),
          padding: const EdgeInsets.all(AarastV3Space.x4),
          // D180: on the very light ivory a white door keeps its edge by
          // the hairline the home's cards have.
          decoration: BoxDecoration(
            color: AarastV3Color.paper,
            borderRadius: BorderRadius.circular(AarastV3Radius.card),
            border: Border.all(
              color: AarastV3Color.line,
              width: AarastV3Space.hair,
            ),
          ),
          child: Row(
            children: [
              JourneyIconTile(
                icon: icon,
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                radius: AarastV3Radius.control,
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: JourneyType.of(
                        JourneyType.lead,
                        weight: JourneyType.bold,
                      ),
                    ),
                    const SizedBox(height: AarastV3Space.x1),
                    Text(
                      subtitle,
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AarastV3Space.x2),
              const Icon(
                LucideIcons.chevronLeft,
                size: AarastV3Icon.md,
                color: AarastV3Color.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The groom's or the bride's card: their name in their colour, what their
/// plan holds, and their picture at the far edge. Both are the same size.
class JourneyPersonaCard extends StatelessWidget {
  const JourneyPersonaCard({
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.picture,
    required this.onTap,
    super.key,
  });

  final JourneyAccent accent;
  final String title;
  final String subtitle;
  final Widget picture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AarastV3Radius.card);
    return Semantics(
      button: true,
      label: '$title، $subtitle',
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: _personaCard),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AarastV3Color.paper,
            borderRadius: radius,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AarastV3Space.x4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: JourneyType.of(
                                  JourneyType.pageTitle,
                                  weight: JourneyType.bold,
                                  color: accent.primaryDark,
                                ),
                              ),
                              const SizedBox(height: AarastV3Space.x1),
                              Text(
                                subtitle,
                                style: JourneyType.of(
                                  JourneyType.body,
                                  color: AarastV3Color.textMuted,
                                  height: AarastV3Line.reading,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AarastV3Space.x2),
                        const Icon(
                          LucideIcons.chevronLeft,
                          size: AarastV3Icon.md,
                          color: AarastV3Color.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: _personaPictureWidth,
                  child: ColoredBox(
                    color: accent.primarySoft,
                    child: ClipRect(child: picture),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A saved/routed number uses the same local display as a number just typed.
/// Run this before building the field, rather than changing its caller's
/// controller while a widget is building. Invalid/foreign input remains visible
/// so the existing validation can explain it; the account's number is unchanged.
TextEditingValue journeyPhoneInitialValue(String? initialPhone) {
  final text = initialPhone?.trim() ?? '';
  final value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
  final local = const _CountryCodeFormatter().formatEditUpdate(
    TextEditingValue.empty,
    value,
  );
  return const _PhoneGroupsFormatter().formatEditUpdate(
    TextEditingValue.empty,
    local,
  );
}

/// D158: the phone field's country list, every country, with a search
/// by name or code at its top; the rows are built as they come into view.
class _PhoneCountrySheet extends StatefulWidget {
  const _PhoneCountrySheet({required this.current});

  final PhoneCountry current;

  @override
  State<_PhoneCountrySheet> createState() => _PhoneCountrySheetState();
}

class _PhoneCountrySheetState extends State<_PhoneCountrySheet> {
  final _query = TextEditingController();
  List<PhoneCountry> _shown = phoneCountries;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return JourneySheetBody(
      title: aarastText.phoneCountryPick,
      itemCount: _shown.length,
      itemBuilder: _row,
      children: [
        JourneyTextField(
          key: const ValueKey('journey-phone-country-search'),
          label: context.text.phoneCountrySearch(context.gender),
          hint: aarastText.phoneCountrySearchHint,
          icon: LucideIcons.search,
          controller: _query,
          textInputAction: TextInputAction.search,
          onChanged: (text) =>
              setState(() => _shown = searchPhoneCountries(text)),
        ),
        const SizedBox(height: AarastV3Space.x3),
        if (_shown.isEmpty)
          Text(
            aarastText.phoneCountryNone,
            style: JourneyType.of(
              JourneyType.body,
              color: AarastV3Color.textMuted,
            ),
          ),
      ],
    );
  }

  Widget _row(BuildContext sheetContext, int index) {
    final country = _shown[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: AarastV3Space.x2),
      child: JourneyOption(
        key: ValueKey('journey-phone-country-${country.iso}'),
        title: country.name,
        subtitle: '+${country.dialCode}',
        selected: country == widget.current,
        onTap: () => Navigator.of(sheetContext).pop(country),
      ),
    );
  }
}

/// «رقم جوالك»: the country's code, then the number, left to right as it is
/// read and dialled; the code opens the country list (D158).
class JourneyPhoneField extends StatefulWidget {
  const JourneyPhoneField({
    required this.controller,
    this.label = 'رقم جوالك',
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool enabled;

  @override
  State<JourneyPhoneField> createState() => _JourneyPhoneFieldState();
}

class _JourneyPhoneFieldState extends State<JourneyPhoneField> {
  final _focus = FocusNode();

  /// D158: what is typed after the country's code; [widget.controller]
  /// holds the whole value the screens read (a Yemeni number as typed, any
  /// other with «+» and its code).
  final _local = TextEditingController();
  PhoneCountry _country = yemenPhoneCountry;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_repaint);
    _readWhole();
    widget.controller.addListener(_onWhole);
    _local.addListener(_onLocal);
  }

  @override
  void didUpdateWidget(covariant JourneyPhoneField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onWhole);
      widget.controller.addListener(_onWhole);
      _readWhole();
    }
  }

  void _repaint() => setState(() {});

  /// The whole value split into its country and what follows the code; a
  /// number with a code the list does not have stays whole in the field.
  void _readWhole() {
    final whole = widget.controller.text.trim();
    var country = yemenPhoneCountry;
    var local = whole;
    final international = RegExp(r'^(?:\+|00)').firstMatch(whole);
    if (international != null) {
      final digits = whole
          .substring(international.end)
          .replaceAll(RegExp(r'[\s\-]'), '');
      final known = phoneCountryOf(digits);
      if (known != null) {
        country = known;
        local = digits.substring(known.dialCode.length);
      }
    }
    _syncing = true;
    _country = country;
    if (_local.text != local) _local.text = local;
    _syncing = false;
  }

  void _onWhole() {
    if (_syncing || widget.controller.text == _wholeOf(_local.text)) return;
    setState(_readWhole);
  }

  /// Yemen's number as typed; another country's with «+» and its code; a
  /// number typed with its own «+code» as typed.
  String _wholeOf(String local) {
    final typed = local.trim();
    if (_country == yemenPhoneCountry ||
        typed.isEmpty ||
        typed.startsWith('+') ||
        typed.startsWith('00')) {
      return local;
    }
    final digits = typed
        .replaceAll(RegExp(r'\s'), '')
        .replaceFirst(RegExp(r'^0+'), '');
    return '+${_country.dialCode}$digits';
  }

  void _onLocal() {
    if (_syncing) return;
    final local = _local.value;
    final whole = _wholeOf(local.text);
    // The caret stays where the person put it: the same place when the
    // whole is what was typed (Yemen), else after the same digits.
    final selection = whole == local.text
        ? local.selection
        : TextSelection.collapsed(
            offset:
                whole.length -
                local.text
                    .substring(local.selection.end.clamp(0, local.text.length))
                    .replaceAll(RegExp(r'\s'), '')
                    .length,
          );
    if (widget.controller.text == whole &&
        widget.controller.selection == selection) {
      return;
    }
    _syncing = true;
    widget.controller.value = TextEditingValue(
      text: whole,
      selection: selection,
    );
    _syncing = false;
  }

  Future<void> _pickCountry() async {
    final picked = await showJourneySheet<PhoneCountry>(
      context: context,
      builder: (sheetContext) => _PhoneCountrySheet(current: _country),
    );
    if (picked == null || !mounted) return;
    setState(() => _country = picked);
    _onLocal();
    widget.onChanged?.call(widget.controller.text);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onWhole);
    _local.dispose();
    _focus
      ..removeListener(_repaint)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.errorText;
    final focused = _focus.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // D158: the number field named by its label and its country
        // («اليمن +967»). One node the box's height (NEW-949: two nodes
        // inside it were 22 points high); picking another country is the
        // node's named action, as the code's tap is on screen.
        Semantics(
          container: true,
          customSemanticsActions: widget.enabled
              ? {
                  CustomSemanticsAction(label: aarastText.phoneCountryPick):
                      _pickCountry,
                }
              : null,
          child: JourneyFieldBox(
            focused: focused,
            error: error != null,
            onTap: _focus.requestFocus,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(child: JourneyFieldLabel(widget.label)),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      // D158: the country's code, Yemen first; a tap picks
                      // another country.
                      Semantics(
                        label: '${_country.name} +${_country.dialCode}',
                        excludeSemantics: true,
                        child: AarastPressable(
                          key: const ValueKey('journey-phone-country'),
                          onTap: widget.enabled ? _pickCountry : null,
                          borderRadius: BorderRadius.circular(
                            AarastV3Radius.control,
                          ),
                          // The field's own height (56) holds; the code and
                          // its arrow are the tap, and a screen reader has
                          // its own action above.
                          child: Container(
                            padding: const EdgeInsets.only(
                              right: AarastV3Space.x2,
                            ),
                            margin: const EdgeInsets.only(
                              right: AarastV3Space.x3,
                            ),
                            decoration: const BoxDecoration(
                              border: Border(
                                right: BorderSide(color: AarastV3Color.line),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '+${_country.dialCode}',
                                  style: JourneyType.of(
                                    JourneyType.lead,
                                    weight: JourneyType.bold,
                                    color: AarastV3Color.textMuted,
                                  ),
                                ),
                                const SizedBox(width: AarastV3Space.x1),
                                const Icon(
                                  LucideIcons.chevronDown,
                                  size: AarastV3Icon.sm,
                                  color: AarastV3Color.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          label: widget.label,
                          child: TextField(
                            key: const ValueKey('journey-phone-input'),
                            controller: _local,
                            focusNode: _focus,
                            autofocus: widget.autofocus,
                            enabled: widget.enabled,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9٠-٩+ ]'),
                              ),
                              // The code goes before the length is cut: a long
                              // pasted «00 967 777 123 456» kept its code and
                              // lost its last digit.
                              const _CountryCodeFormatter(),
                              const _PhoneLengthFormatter(),
                              const _PhoneGroupsFormatter(),
                            ],
                            // The screens read the whole number, code and all.
                            onChanged: (local) =>
                                widget.onChanged?.call(_wholeOf(local)),
                            onSubmitted: (local) =>
                                widget.onSubmitted?.call(_wholeOf(local)),
                            cursorColor: context.accent.primary,
                            style: JourneyType.of(
                              JourneyType.lead,
                              weight: JourneyType.bold,
                              height: AarastV3Field.valueHeight,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                              hintText: _country == yemenPhoneCountry
                                  ? '7XX XXX XXX'
                                  : null,
                              hintStyle: JourneyType.of(
                                JourneyType.lead,
                                color: AarastV3Color.textFaint,
                                height: AarastV3Field.valueHeight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (error != null) JourneyFieldError(error),
      ],
    );
  }
}

/// «على هذا الجوال الحين · عرس محمد · صنعاء · 12 بند»: the plan the number
/// will save, so it is clear what is being saved.
class JourneyKeptPlanStrip extends StatelessWidget {
  const JourneyKeptPlanStrip({required this.line, super.key});

  final String line;

  @override
  Widget build(BuildContext context) {
    final dark = context.accent.primaryDark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AarastV3Space.x4,
        vertical: AarastV3Space.x3,
      ),
      decoration: BoxDecoration(
        color: context.accent.primarySoft,
        borderRadius: BorderRadius.circular(AarastV3Radius.surface),
      ),
      child: Row(
        children: [
          JourneyIconTile(
            icon: LucideIcons.smartphone,
            color: context.accent.primary,
            soft: AarastV3Color.paper,
            radius: AarastV3Radius.control,
          ),
          const SizedBox(width: AarastV3Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'على هذا الجوال الآن',
                  style: JourneyType.of(JourneyType.small, color: dark),
                ),
                Text(
                  line,
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                    color: dark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// «0:42» for a countdown in seconds.
String journeyClock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// «الرمز ما وصل؟»: what to check, send it again, fix the number, and one
/// more way out (look at the plan first, or sign in with a password). Codes
/// go by WhatsApp only.
class JourneyCodeHelpSheet extends StatefulWidget {
  const JourneyCodeHelpSheet({
    super.key,
    required this.resendSeconds,
    required this.changeLabel,
    required this.onResend,
    required this.onChangeNumber,
    required this.onLater,
    required this.onPassword,
  });

  final int Function() resendSeconds;
  final String changeLabel;
  final VoidCallback onResend;
  final VoidCallback onChangeNumber;

  /// With a plan kept on the phone: look at it first, save it later.
  final VoidCallback? onLater;

  /// Without one: an account with a password can still sign in.
  final VoidCallback? onPassword;

  @override
  State<JourneyCodeHelpSheet> createState() => _CodeHelpSheetState();
}

class _CodeHelpSheetState extends State<JourneyCodeHelpSheet> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = widget.resendSeconds();
    final onLater = widget.onLater;
    final onPassword = widget.onPassword;
    return JourneySheetBody(
      title: 'لم يصل الرمز؟',
      children: [
        JourneyNote(
          text: context.say(
            'تأكد أن على الرقم واتساب.',
            'تأكدي أن على الرقم واتساب.',
          ),
          icon: LucideIcons.messageCircle,
          tone: JourneyNoteTone.bare,
        ),
        JourneyNote(
          text: context.say('تأكد أن الاتصال يعمل.', 'تأكدي أن الاتصال يعمل.'),
          icon: LucideIcons.wifi,
          tone: JourneyNoteTone.bare,
        ),
        const SizedBox(height: AarastV3Space.x2),
        _HelpRow(
          icon: LucideIcons.refreshCw,
          label: ReaderVoice.say('أرسله مجددًا', 'أرسليه مجددًا'),
          sub: seconds > 0 ? 'بعد ${journeyClock(seconds)}' : null,
          onTap: seconds > 0 ? null : widget.onResend,
        ),
        _HelpRow(
          icon: LucideIcons.smartphone,
          label: widget.changeLabel,
          onTap: widget.onChangeNumber,
        ),
        if (onLater != null)
          _HelpRow(
            icon: LucideIcons.clock,
            label: context.say('لاحقًا، سأتصفح أولًا', 'لاحقًا، سأتصفح أولًا'),
            sub: context.say(
              'الخطة على هذا الجوال، وتحفظها برقمك في أي وقت',
              'الخطة على هذا الجوال، وتحفظينها برقمك في أي وقت',
            ),
            onTap: onLater,
          )
        else if (onPassword != null)
          _HelpRow(
            icon: LucideIcons.lock,
            label: 'الدخول بكلمة المرور',
            sub: context.say(
              'لو حطيت كلمة مرور لحسابك',
              'لو حطيتي كلمة مرور لحسابك',
            ),
            onTap: onPassword,
          ),
      ],
    );
  }
}

/// A row of the sheet: an icon, what it does, a smaller line, and a chevron
/// while it can be tapped.
class _HelpRow extends StatelessWidget {
  const _HelpRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.sub,
  });

  final IconData icon;
  final String label;
  final String? sub;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: [label, ?sub].join('، '),
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AarastV3Radius.control),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AarastV3Size.row),
          child: Row(
            children: [
              JourneyIconTile(
                icon: icon,
                color: context.accent.primary,
                soft: enabled
                    ? context.accent.primarySoft
                    : AarastV3Color.canvas,
                radius: AarastV3Radius.control,
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: JourneyType.of(
                        JourneyType.lead,
                        weight: JourneyType.bold,
                        color: enabled
                            ? AarastV3Color.ink
                            : AarastV3Color.textMuted,
                      ),
                    ),
                    if (sub != null)
                      Text(
                        sub!,
                        style: JourneyType.of(
                          JourneyType.small,
                          color: AarastV3Color.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              if (enabled)
                const Icon(
                  LucideIcons.chevronLeft,
                  size: AarastV3Icon.md,
                  color: AarastV3Color.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Under the code boxes: when the code can be sent again (or the way to send
/// it now), and «ما وصلني الرمز».
class JourneyCodeResendRow extends StatelessWidget {
  const JourneyCodeResendRow({
    required this.seconds,
    required this.onResend,
    required this.onHelp,
    super.key,
  });

  /// Seconds left before the code can be sent again; 0 when it can.
  final int seconds;
  final VoidCallback? onResend;
  final VoidCallback? onHelp;

  @override
  Widget build(BuildContext context) {
    final dark = context.accent.primaryDark;
    final onHelp = this.onHelp;
    return Row(
      children: [
        Expanded(
          child: seconds > 0
              ? Text(
                  'نرسله مجددًا بعد ${journeyClock(seconds)}',
                  key: const ValueKey('otp-resend-button'),
                  style: JourneyType.of(
                    JourneyType.body,
                    color: AarastV3Color.textMuted,
                  ),
                )
              : Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: JourneyTextAction(
                    key: const ValueKey('otp-resend-button'),
                    label: ReaderVoice.say('أرسله مجددًا', 'أرسليه مجددًا'),
                    color: dark,
                    onPressed: onResend,
                  ),
                ),
        ),
        if (onHelp != null)
          JourneyTextAction(
            key: const ValueKey('otp-code-help'),
            label: 'لم يصلني الرمز',
            color: dark,
            onPressed: onHelp,
          ),
      ],
    );
  }
}

/// A Yemeni number pasted or autofilled with its country code («+967…»,
/// «00967…», «٠٠٩٦٧…», spaced or not) loses the code: the field already shows
/// +967, and read «+967 +967…». Any other text is left as it is.
class _CountryCodeFormatter extends TextInputFormatter {
  const _CountryCodeFormatter();

  static final _withCode = RegExp(r'^(?:\+|00|٠٠)?(?:967|٩٦٧)([0-9٠-٩]{9})$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final match = _withCode.firstMatch(newValue.text.replaceAll(' ', ''));
    if (match == null) return newValue;
    final local = match.group(1)!;
    return TextEditingValue(
      text: local,
      selection: TextSelection.collapsed(offset: local.length),
    );
  }
}

/// D158: the longest number of any country, «00» and fifteen digits, with
/// the spaces it is read out in. Spaces do not count: a cut at 16
/// characters took the last digit of «00966 50 123 4567». A longer paste
/// keeps its first seventeen signs.
class _PhoneLengthFormatter extends TextInputFormatter {
  const _PhoneLengthFormatter();

  static const _maxSigns = 17;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    var signs = 0;
    for (var i = 0; i < text.length; i++) {
      if (text[i] == ' ') continue;
      signs++;
      if (signs > _maxSigns) {
        final kept = text.substring(0, i);
        return TextEditingValue(
          text: kept,
          selection: TextSelection.collapsed(offset: kept.length),
        );
      }
    }
    return newValue;
  }
}

/// «777 123 456»: a nine-digit local number in threes as it is typed, the
/// way it is read out. Anything longer (a number of another country) is left
/// as typed; the number is normalised before it is sent.
class _PhoneGroupsFormatter extends TextInputFormatter {
  const _PhoneGroupsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(' ', '');
    final caret = newValue.selection.baseOffset.clamp(0, newValue.text.length);
    var before = newValue.text.substring(0, caret).replaceAll(' ', '').length;
    // A backspace that took only a group's space takes the digit before it,
    // or the space would come back and the backspace would do nothing.
    final oldDigits = oldValue.text.replaceAll(' ', '');
    // Only a single character gone counts: a paste that leaves the same
    // digits (a number with its code, cleaned above) is not a backspace.
    if (newValue.text.length == oldValue.text.length - 1 &&
        digits == oldDigits &&
        before > 0) {
      digits = digits.substring(0, before - 1) + digits.substring(before);
      before -= 1;
    }
    if (digits.isEmpty) {
      return const TextEditingValue(
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    if (!RegExp(r'^[0-9٠-٩]{1,9}$').hasMatch(digits)) return newValue;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 3 || i == 6) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final text = buffer.toString();
    // The caret stays after the same digit it was after (a fix in the
    // middle of the number does not jump to its end).
    var offset = 0;
    for (var seen = 0; offset < text.length && seen < before; offset++) {
      if (text[offset] != ' ') seen++;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
