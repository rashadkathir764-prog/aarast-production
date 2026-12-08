import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/forms/latin_digits_formatter.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../data/provider_own_bookings.dart';
import '../providers/provider_own_bookings_provider.dart';
import 'provider_own_booking_screen.dart' show typedWhole;

/// D189: what heads every receipt he sends: his business name, phone,
/// address, registration, a fixed line at the foot, and where numbering
/// starts (only before his first receipt).
class ProviderReceiptSettingsScreen extends StatefulWidget {
  const ProviderReceiptSettingsScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => const ProviderReceiptSettingsScreen(),
        ),
      );

  @override
  State<ProviderReceiptSettingsScreen> createState() =>
      _ProviderReceiptSettingsScreenState();
}

class _ProviderReceiptSettingsScreenState
    extends State<ProviderReceiptSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _registration = TextEditingController();
  final _footer = TextEditingController();
  final _firstNo = TextEditingController();
  ProviderReceiptProfile? _filledFrom;

  @override
  void initState() {
    super.initState();
    final own = context.read<ProviderOwnBookingsProvider>();
    _fill(own.receipt);
    _read();
  }

  /// D189 (5): an unread header is never written over from an empty form:
  /// the form waits for the read, and a failed read says so with a retry.
  Future<void> _read() async {
    final own = context.read<ProviderOwnBookingsProvider>();
    await own.loadReceipt();
    if (mounted && _filledFrom == null) _fill(own.receipt);
  }

  void _fill(ProviderReceiptProfile? profile) {
    if (profile == null) return;
    setState(() {
      _filledFrom = profile;
      _business.text = profile.businessName ?? '';
      _phone.text = profile.phone ?? '';
      _address.text = profile.address ?? '';
      _registration.text = profile.registration ?? '';
      _footer.text = profile.footer ?? '';
      _firstNo.text = '${profile.firstReceiptNo}';
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _business,
      _phone,
      _address,
      _registration,
      _footer,
      _firstNo,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final own = context.watch<ProviderOwnBookingsProvider>();
    final text = aarastText;
    final profile = own.receipt;
    final numberingOpen = profile?.numberingOpen ?? true;
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      resizeToAvoidBottomInset: true,
      bottomNavigationBar: AarastV3FormActionBar(
        key: const Key('own-receipt-settings-save'),
        label: text.ownSaveReceipt,
        loading: own.isSubmitting,
        onPressed: own.isSubmitting || _filledFrom == null ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: AarastV3Density.pageInsets,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            JourneySubHeader(
              title: text.ownReceiptSettings,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            AarastV3FocusPrompt(
              eyebrow: text.ownReceiptTitle,
              question: text.ownReceiptQuestion,
              supportingText: text.ownReceiptSettingsSub,
              icon: LucideIcons.receipt,
            ),
            const SizedBox(height: AarastV3Space.x2),
            if (_filledFrom == null && own.receiptLoadFailed) ...[
              JourneyNote(
                key: const Key('own-receipt-settings-error'),
                text: text.ownReceiptProfileFailed,
                icon: LucideIcons.alertTriangle,
                color: AarastV3Color.danger,
                soft: AarastV3Color.dangerSoft,
              ),
              const SizedBox(height: AarastV3Space.x2),
              JourneyButton(
                key: const Key('own-receipt-settings-retry'),
                label: text.ownRetry,
                icon: LucideIcons.refreshCw,
                background: AarastV3Color.paper,
                foreground: AarastV3Color.primary,
                expand: true,
                onPressed: _read,
              ),
            ] else if (_filledFrom == null)
              AarastSkeleton.form(fields: 4, inline: true)
            else ...[
              AarastV3FormSurface(
                children: [
                  _field(_business, text.ownFieldBusiness, LucideIcons.store),
                  const SizedBox(height: AarastV3Field.gap),
                  JourneyTextField(
                    key: const Key('own-receipt-phone'),
                    controller: _phone,
                    label: text.ownFieldBusinessPhone,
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
                  _field(_address, text.ownFieldAddress, LucideIcons.mapPin),
                  const SizedBox(height: AarastV3Field.gap),
                  _field(
                    _registration,
                    text.ownFieldRegistration,
                    LucideIcons.fileBadge,
                  ),
                ],
              ),
              const SizedBox(height: AarastV3Space.x3),
              AarastV3FormSurface(
                children: [
                  JourneyTextField(
                    key: const Key('own-receipt-footer'),
                    controller: _footer,
                    label: text.ownFieldFooter,
                    hint: text.ownFieldFooterHint,
                    icon: LucideIcons.fileText,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 300,
                  ),
                  const SizedBox(height: AarastV3Field.gap),
                  JourneyTextField(
                    key: const Key('own-receipt-first-no'),
                    controller: _firstNo,
                    label: text.ownFieldFirstNo,
                    helper: numberingOpen
                        ? text.ownFieldFirstNoHelper
                        : text.ownFieldFirstNoLocked(
                            '${profile?.nextReceiptNo ?? ''}',
                          ),
                    icon: LucideIcons.hash,
                    enabled: numberingOpen,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.right,
                    inputFormatters: [
                      const LatinDigitsFormatter(),
                      LengthLimitingTextInputFormatter(6),
                    ],
                    validator: (value) {
                      final number = typedWhole(value ?? '');
                      return number == null || number < 1
                          ? text.ownErrorAmount
                          : null;
                    },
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
            ],
            const SizedBox(height: AarastV3Space.x6),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon,
  ) => JourneyTextField(
    controller: controller,
    label: label,
    icon: icon,
    textInputAction: TextInputAction.next,
    inputFormatters: [LengthLimitingTextInputFormatter(120)],
  );

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    releaseFieldFocus();
    String? clean(TextEditingController controller) =>
        controller.text.trim().isEmpty ? null : controller.text.trim();
    final own = context.read<ProviderOwnBookingsProvider>();
    final saved = await own.saveReceipt(
      ProviderReceiptProfile(
        businessName: clean(_business),
        phone: clean(_phone),
        address: clean(_address),
        registration: clean(_registration),
        footer: clean(_footer),
        firstReceiptNo:
            typedWhole(_firstNo.text) ?? own.receipt?.firstReceiptNo ?? 1,
      ),
    );
    if (!mounted || !saved) return;
    AarastToast.showSuccess(context, aarastText.ownSavedReceipt);
    Navigator.of(context).maybePop();
  }
}
