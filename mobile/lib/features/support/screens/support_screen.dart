import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/support_config.dart';
import '../../../core/diagnostics/diagnostic_report_sender.dart';
import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/phone/phone_links.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';

/// g10 «المساعدة»: the team on WhatsApp, the questions people ask most, and
/// the published privacy policy and terms (D26).
class SupportScreen extends StatelessWidget {
  const SupportScreen({
    super.key,
    this.whatsAppOverride,
    this.returnLocation = AppRouter.more,
    this.isProvider = false,
    this.isParticipant = false,
    this.canUseProviderOperations = false,
  });

  final String returnLocation;
  final bool isProvider;
  final bool isParticipant;
  final bool canUseProviderOperations;

  /// Fixed in tests; the app reads [SupportConfig.whatsApp].
  final String? whatsAppOverride;

  @override
  Widget build(BuildContext context) {
    final whatsApp = whatsAppChatUri(
      whatsAppOverride ?? SupportConfig.whatsApp,
    );
    final questions = isProvider
        ? _providerQuestions(context, hasOperations: canUseProviderOperations)
        : isParticipant
        ? _participantQuestions(context)
        : _ownerQuestions(context);
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: ListView(
        padding: AarastV3Density.pageInsets,
        children: [
          JourneySubHeader(
            title: context.text.supportTitle,
            onBack: () =>
                context.canPop() ? context.pop() : context.go(returnLocation),
          ),
          if (whatsApp != null) ...[
            const SizedBox(height: AarastV3Space.x1),
            _WhatsAppCard(uri: whatsApp),
          ],
          const JourneySectionTitle('أسئلة شائعة'),
          JourneyList(children: questions),
          const SizedBox(height: AarastV3Space.x3),
          Row(
            children: [
              Expanded(
                child: _PageChip(
                  key: const Key('support-privacy-link'),
                  label: 'الخصوصية',
                  icon: LucideIcons.lock,
                  path: '/privacy',
                ),
              ),
              const SizedBox(width: AarastV3Space.x2),
              Expanded(
                child: _PageChip(
                  key: const Key('support-terms-link'),
                  label: 'الشروط',
                  icon: LucideIcons.fileText,
                  path: '/terms',
                ),
              ),
            ],
          ),
          const _DiagnosticReportAction(),
        ],
      ),
    );
  }
}

List<_Question> _ownerQuestions(BuildContext context) => [
  _Question(
    question: context.text.supportOwnerInviteQuestion,
    answer: context.text.supportOwnerInviteAnswer(context.gender),
  ),
  _Question(
    question: context.text.supportOwnerPostponeQuestion(context.gender),
    answer: context.text.supportOwnerPostponeAnswer(context.gender),
  ),
  _Question(
    question: context.text.supportOwnerTransferQuestion,
    answer: context.text.supportOwnerTransferAnswer(context.gender),
  ),
  _Question(
    question: context.text.supportOwnerMoneyPrivacyQuestion,
    answer: context.text.supportOwnerMoneyPrivacyAnswer(context.gender),
  ),
  _Question(
    question: context.text.supportOwnerQuoteQuestion,
    answer: context.text.supportOwnerQuoteAnswer(context.gender),
  ),
];

List<_Question> _providerQuestions(
  BuildContext context, {
  required bool hasOperations,
}) => [
  _Question(
    question: context.text.supportProviderTrackQuestion,
    answer: context.text.supportProviderTrackAnswer,
  ),
  if (hasOperations) ...[
    _Question(
      question: context.text.supportProviderQuoteQuestion,
      answer: context.text.supportProviderQuoteAnswer,
    ),
    _Question(
      question: context.text.supportProviderBookingQuestion,
      answer: context.text.supportProviderBookingAnswer,
    ),
  ] else
    _Question(
      question: context.text.supportProviderReviseQuestion,
      answer: context.text.supportProviderReviseAnswer,
    ),
  _Question(
    question: context.text.supportProviderReceiveMoneyQuestion,
    answer: context.text.supportProviderReceiveMoneyAnswer,
  ),
];

List<_Question> _participantQuestions(BuildContext context) => [
  _Question(
    question: context.text.supportParticipantPlansQuestion,
    answer: context.text.supportParticipantPlansAnswer,
  ),
  _Question(
    question: context.text.supportParticipantPermissionsQuestion,
    answer: context.text.supportParticipantPermissionsAnswer,
  ),
  _Question(
    question: context.text.supportParticipantLeaveQuestion,
    answer: context.text.supportParticipantLeaveAnswer(context.gender),
  ),
];

class _WhatsAppCard extends StatelessWidget {
  const _WhatsAppCard({required this.uri});

  final Uri uri;

  @override
  Widget build(BuildContext context) {
    return AarastPressable(
      key: const Key('support-whatsapp'),
      onTap: () => _open(context, uri),
      borderRadius: BorderRadius.circular(AarastV3Radius.feature),
      semanticLabel: 'راسلنا على واتساب',
      child: JourneyBox(
        color: AarastV3Color.mintSoft,
        radius: 24,
        padding: const EdgeInsets.all(AarastV3Space.x4),
        child: Row(
          children: [
            const JourneyIconTile(
              icon: LucideIcons.messageCircle,
              color: AarastV3Color.onPrimary,
              soft: AarastV3Color.mint,
              size: AarastV3Size.mark,
              radius: 16,
            ),
            const SizedBox(width: AarastV3Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'راسلنا على واتساب',
                    style: JourneyType.of(
                      JourneyType.lead,
                      weight: JourneyType.bold,
                    ),
                  ),
                  Text(
                    // Isolated so the digit groups keep their order inside
                    // the Arabic line.
                    '\u2066${_shownNumber(uri)}\u2069',
                    style: JourneyType.of(
                      JourneyType.body,
                      weight: JourneyType.bold,
                      color: AarastV3Color.mint,
                    ),
                  ),
                  Text(
                    'نرد عادة خلال ساعة',
                    style: JourneyType.of(
                      JourneyType.small,
                      color: AarastV3Color.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «777 000 111» for a Yemeni number, the international form otherwise.
String _shownNumber(Uri whatsApp) {
  final digits = whatsApp.path.replaceAll('/', '');
  if (digits.length == 12 && digits.startsWith('967')) {
    final local = digits.substring(3);
    return '${local.substring(0, 3)} ${local.substring(3, 6)} '
        '${local.substring(6)}';
  }
  return '+$digits';
}

/// A question that opens its answer in place.
class _Question extends StatefulWidget {
  _Question({required this.question, required this.answer})
    : super(key: ValueKey(question));

  final String question;
  final String answer;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return AarastPressable(
      onTap: () => setState(() => _open = !_open),
      semanticLabel: _open
          ? '${widget.question}\n${widget.answer}'
          : widget.question,
      child: Padding(
        padding: AarastV3Density.chipInsets,
        child: Row(
          // Closed, the question sits on its icon's middle, as every list
          // row does; it stood at the top with an empty line under it.
          // Open, the answer runs down from the top.
          crossAxisAlignment: _open
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            JourneyIconTile(
              icon: LucideIcons.helpCircle,
              color: context.accent.primary,
              soft: context.accent.primarySoft,
              size: AarastV3Size.mark,
              radius: 12,
            ),
            const SizedBox(width: AarastV3Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.question,
                    style: JourneyType.of(
                      JourneyType.body,
                      weight: JourneyType.bold,
                    ),
                  ),
                  if (_open) ...[
                    const SizedBox(height: AarastV3Space.x1),
                    Text(
                      widget.answer,
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AarastV3Space.x2),
            Padding(
              padding: EdgeInsets.only(top: _open ? AarastV3Space.x2 : 0),
              child: Icon(
                _open ? LucideIcons.chevronDown : LucideIcons.chevronLeft,
                size: AarastV3Icon.md,
                color: AarastV3Color.textFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The published privacy policy or terms, opened in the browser.
class _PageChip extends StatelessWidget {
  const _PageChip({
    required this.label,
    required this.icon,
    required this.path,
    super.key,
  });

  final String label;
  final IconData icon;
  final String path;

  @override
  Widget build(BuildContext context) {
    return AarastPressable(
      onTap: () => _open(context, Uri.https(AppRouter.inviteAppLinkHost, path)),
      borderRadius: BorderRadius.circular(AarastV3Radius.card),
      semanticLabel: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: AarastV3Size.touch),
        decoration: BoxDecoration(
          color: AarastV3Color.paper,
          borderRadius: BorderRadius.circular(AarastV3Radius.card),
          border: Border.all(color: AarastV3Color.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: AarastV3Icon.md, color: AarastV3Color.ink),
            const SizedBox(width: AarastV3Space.x2),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: JourneyType.of(
                  JourneyType.body,
                  weight: JourneyType.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _open(BuildContext context, Uri uri) async {
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    AarastToast.showError(context, 'لم نتمكن من فتحها على هذا الجوال.');
  }
}

/// A crash report, sent only with fresh consent each time and only when this
/// build reports to the monitoring system (kept beside g10, D26).
class _DiagnosticReportAction extends StatefulWidget {
  const _DiagnosticReportAction();

  @override
  State<_DiagnosticReportAction> createState() =>
      _DiagnosticReportActionState();
}

class _DiagnosticReportActionState extends State<_DiagnosticReportAction> {
  bool _isSending = false;

  DiagnosticReportService? _readService() {
    try {
      return context.read<DiagnosticReportService>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = _readService();
    if (service == null || !service.isAvailable) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AarastV3Space.x4),
      child: Center(
        child: JourneyTextAction(
          key: const Key('diagnostic-report-send'),
          label: _isSending
              ? 'نرسل التقرير…'
              : context.say(
                  'أرسل تقرير عطل لفريقنا',
                  'أرسلي تقرير عطل لفريقنا',
                ),
          onPressed: _isSending ? null : () => _confirmAndSend(service),
        ),
      ),
    );
  }

  Future<void> _confirmAndSend(DiagnosticReportService service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AarastDialog(
        key: const Key('diagnostic-report-consent-dialog'),
        title: Text(context.say('ترسل تقرير عطل؟', 'ترسلين تقرير عطل؟')),
        content: const Text(
          'فيه آخر 15 دقيقة من عمل التطبيق، 300 حدث على الأكثر: أسماء '
          'العمليات ونتائجها ومساراتها ومددها.\n\n'
          'ليس فيه اسمك ولا رقمك ولا رمز الدخول ولا محتوى خطتك. يذهب '
          'إلى نظام متابعة الأعطال، ولا يُحفظ ملف في جوالك.',
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            key: const Key('diagnostic-report-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('لا'),
          ),
          FilledButton(
            key: const Key('diagnostic-report-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.say('أرسله', 'أرسليه')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSending = true);
    final result = await service.send();
    if (!mounted) return;
    setState(() => _isSending = false);
    switch (result) {
      case DiagnosticReportSendResult.sent:
        AarastToast.showSuccess(context, 'وصل التقرير، شكرًا لك.');
      case DiagnosticReportSendResult.empty:
        AarastToast.showInfo(context, 'لا جديد يستحق الإرسال.');
      case DiagnosticReportSendResult.failed:
        AarastToast.showError(
          context,
          context.say(
            'لم يصل التقرير، ولم يُحفظ. أعد المحاولة حين يتحسن الاتصال.',
            'لم يصل التقرير، ولم يُحفظ. أعيدي المحاولة حين يتحسن الاتصال.',
          ),
        );
    }
  }
}
